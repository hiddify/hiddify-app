// SPDX-License-Identifier: GPL-3.0
package main

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"net"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/armanlife/arman-vpn-client/core/internal/config"
	"github.com/armanlife/arman-vpn-client/core/internal/proxy"
	"github.com/armanlife/arman-vpn-client/core/internal/securefile"
	"github.com/armanlife/arman-vpn-client/core/internal/serverlist"
)

// The subscription contains only device-local SOCKS credentials. Neither an
// OAuth token nor a Guardian pass is a share link.
type location struct {
	Code, Name, Secret string
	Port               int
	Servers            []proxy.Candidate
}

var countryCode = regexp.MustCompile("^[A-Z]{2}$")

func locations(countries []serverlist.Country, previous []location) []location {
	old := map[string]location{}
	for _, l := range previous {
		old[l.Code] = l
	}
	grouped := map[string]*location{}
	for _, candidate := range proxy.ConnectCandidates(countries) {
		code := strings.ToUpper(candidate.CountryCode)
		if !countryCode.MatchString(code) || candidate.IsRecommended() {
			continue
		}
		if grouped[code] == nil {
			l := old[code]
			l.Code, l.Name, l.Servers = code, strings.TrimSpace(candidate.CountryName), nil
			grouped[code] = &l
		}
		grouped[code].Servers = append(grouped[code].Servers, candidate)
	}
	out := make([]location, 0, len(grouped))
	for _, l := range grouped {
		out = append(out, *l)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].Code < out[j].Code })
	return out
}

func (l location) link() string {
	// Hiddify reads region filters from the flag in a proxy tag.
	flag := string(rune(0x1F1E6)+rune(l.Code[0]-'A')) + string(rune(0x1F1E6)+rune(l.Code[1]-'A'))
	tag := flag + " Firefox " + l.Code + " " + l.Name
	return (&url.URL{Scheme: "socks5", User: url.UserPassword(l.Code, l.Secret), Host: net.JoinHostPort("127.0.0.1", strconv.Itoa(l.Port)), Fragment: tag}).String()
}

func (c *client) subscription(refresh bool) (string, error) {
	if c.manager.Len() == 0 {
		return "", errors.New("sign in first")
	}
	file := filepath.Join(c.paths.Dir, "locations.json")
	var list []location
	body, err := os.ReadFile(file)
	if err == nil {
		err = json.Unmarshal(body, &list)
	}
	if err != nil && !(refresh && os.IsNotExist(err)) {
		return "", err
	}
	if refresh {
		ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
		defer cancel()
		countries, err := serverlist.Fetch(ctx)
		if err != nil {
			return "", err
		}
		countries, _ = serverlist.Filter(countries, serverlist.Environment{})
		list = locations(countries, list)
	}
	if len(list) == 0 {
		return "", errors.New("no countries")
	}
	activate := !refresh || len(c.routes) > 0
	pending := map[string]*route{}
	defer func() {
		for _, r := range pending {
			r.close()
		}
	}()
	var links []string
	for i := range list {
		l := &list[i]
		if len(l.Servers) == 0 || !countryCode.MatchString(l.Code) {
			return "", errors.New("invalid country")
		}
		if c.routes[l.Code] == nil {
			if !refresh && (l.Port == 0 || l.Secret == "") {
				return "", errors.New("missing credentials")
			}
			ln, err := net.Listen("tcp4", "127.0.0.1:"+strconv.Itoa(l.Port))
			if err != nil && refresh {
				ln, err = net.Listen("tcp4", "127.0.0.1:0")
			}
			if err != nil {
				return "", err
			}
			l.Port = ln.Addr().(*net.TCPAddr).Port
			if l.Secret == "" {
				b := make([]byte, 24)
				rand.Read(b)
				l.Secret = hex.EncodeToString(b)
			}
			pending[l.Code] = &route{listener: ln, loc: *l}
		}
		links = append(links, l.link())
	}
	if len(pending) > 0 && activate {
		// A ping sweep may use every country at once. Share the initial
		// pass, and dial a country only on its first authenticated request.
		base, err := c.acquire()
		if err != nil {
			return "", err
		}
		for _, r := range pending {
			r.base = base
		}
	}
	if refresh {
		data, err := json.Marshal(list)
		if err != nil {
			return "", err
		}
		if err = securefile.WritePrivate(file, data); err != nil {
			return "", err
		}
	}
	if activate {
		if refresh {
			c.refreshRoutes(list)
		}
		for code, r := range pending {
			c.routes[code] = r
			r.serve()
		}
		pending = nil
	}
	return strings.Join(links, "\n"), nil
}

// Preserve unchanged listeners and stop using withdrawn destinations.
func (c *client) refreshRoutes(list []location) {
	keep := make(map[string]bool, len(list))
	for _, l := range list {
		keep[l.Code] = true
		if r := c.routes[l.Code]; r != nil {
			r.mu.Lock()
			if !slices.Equal(r.loc.Servers, l.Servers) {
				r.loc.Servers = l.Servers
				if r.controller != nil {
					r.controller.Close()
					r.controller = nil
				}
			}
			r.mu.Unlock()
		}
	}
	for code, r := range c.routes {
		if !keep[code] {
			r.close()
			delete(c.routes, code)
		}
	}
}

type route struct {
	listener   net.Listener
	loc        location
	mu         sync.Mutex
	closed     bool
	base       proxy.ControllerConfig
	controller *proxy.Controller
}

func (r *route) serve() {
	srv := proxy.NewSOCKSServer(r, config.HandshakeTimeout, config.IdleTimeout, 256)
	srv.Auth = proxy.SOCKSCredentials(r.loc.Code, r.loc.Secret)
	go proxy.ServeSOCKS(r.listener, srv)
}

func (r *route) get() (*proxy.Controller, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.closed {
		return nil, net.ErrClosed
	}
	if r.controller != nil {
		return r.controller, nil
	}
	if err := bindOutsideTunnel(); err != nil {
		return nil, err
	}
	cfg := r.base
	if time.Until(cfg.Pass.ExpiresAt()) < time.Minute {
		ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
		defer cancel()
		auth, pass, err := cfg.Accounts.AcquirePass(ctx, cfg.Guardian)
		if err != nil {
			return nil, err
		}
		cfg.Auth, cfg.Pass = auth, pass
	}
	cfg.ChosenLocation = true
	cfg.Location = r.loc.Servers
	cfg.Failover = proxy.NewServerFailover("")
	var last error
	for _, server := range cfg.Location {
		target, err := proxy.NormalizeURL(server.Addr)
		if err != nil {
			return nil, err
		}
		cfg.Server, cfg.ProxyURL = server, target
		controller, err := proxy.NewController(cfg)
		if err != nil {
			last = err
			continue
		}
		r.controller = controller
		go controller.RunRenewalLoop()
		go controller.RunQuotaMonitorLoop()
		return controller, nil
	}
	return nil, last
}

func (r *route) OpenTunnel(authority string) (net.Conn, error) {
	controller, err := r.get()
	if err != nil {
		return nil, err
	}
	return controller.OpenTunnel(authority)
}

func (r *route) OpenUDP(authority, key string) (proxy.UDPTunnel, error) {
	controller, err := r.get()
	if err != nil {
		return nil, err
	}
	return controller.OpenUDP(authority, key)
}

func (r *route) close() {
	r.listener.Close()
	r.mu.Lock()
	defer r.mu.Unlock()
	r.closed = true
	if r.controller != nil {
		r.controller.Close()
	}
}

func (c *client) stop() {
	defer setTunnelMode(false)
	for code, r := range c.routes {
		r.close()
		delete(c.routes, code)
	}
}
