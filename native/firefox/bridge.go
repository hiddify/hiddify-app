// SPDX-License-Identifier: GPL-3.0
// Uses Arman VPN's Go packages at the revision pinned in go.mod. No daemon,
// dashboard, external application, or additional VPN service is started.
package main

import "C"

import (
	"context"
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"github.com/armanlife/arman-vpn-client/core/internal/accounts"
	"github.com/armanlife/arman-vpn-client/core/internal/config"
	"github.com/armanlife/arman-vpn-client/core/internal/proxy"
	"github.com/armanlife/arman-vpn-client/core/internal/service"
)

func main() {}

type request struct {
	Op, Dir, Email, Password, Answer, ID string
	Settings                             *settings
	Tunnel                               bool
}

type settings struct {
	Transport, IP, Split, DNS, Upstream, Relay   string
	UpstreamType, ProxyUser, RelayECH, ECHConfig string
	ProxyPassword                                *string `json:",omitempty"`
	HasPassword                                  bool
	Fallback                                     bool
	Threshold                                    float64
	Sessions                                     int
}

type client struct {
	paths   service.DataPaths
	config  config.Config
	store   *accounts.Store
	pool    *proxy.AccountPool
	manager *accounts.Manager
	login   *login
	routes  map[string]*route
}

var (
	mu      sync.Mutex
	current *client
)

//export HiddifyFirefox
func HiddifyFirefox(input *C.char) *C.char {
	var req request
	if json.Unmarshal([]byte(C.GoString(input)), &req) != nil {
		return C.CString(`{"error":"input"}`)
	}
	// Never return raw errors: they can include request or account data.
	result, err := dispatch(req)
	if err != nil {
		code := "failed"
		if errors.Is(err, errBusy) {
			code = "busy"
		}
		result = map[string]any{"error": code}
	}
	data, _ := json.Marshal(result)
	return C.CString(string(data))
}

var errBusy = errors.New("disconnect first")

func dispatch(req request) (map[string]any, error) {
	mu.Lock()
	defer mu.Unlock()
	if req.Op == "stop" {
		if current != nil {
			current.stop()
		}
		return map[string]any{}, nil
	}
	if current == nil {
		c, err := openClient(req.Dir)
		if err != nil {
			return nil, err
		}
		current = c
	}
	c := current
	switch req.Op {
	case "view":
		return c.view(), nil
	case "login", "answer", "cancel":
		return c.signIn(req)
	case "save", "remove", "activate":
		if len(c.routes) > 0 || c.login != nil {
			return nil, errBusy
		}
		switch req.Op {
		case "save":
			if err := c.save(req.Settings); err != nil {
				return nil, err
			}
		case "remove", "activate":
			found := false
			for _, a := range c.manager.Accounts() {
				if a.ID == req.ID {
					found = true
				}
			}
			if !found {
				return nil, errors.New("unknown account")
			}
			if req.Op == "activate" {
				if err := c.manager.Activate(req.ID); err != nil {
					return nil, err
				}
			} else if err := c.store.Remove(req.ID); err != nil {
				return nil, err
			}
		}
		next, err := openClient(c.paths.Dir)
		if err != nil {
			current = nil
			return nil, err
		}
		current = next
		return next.view(), nil
	case "subscribe", "start":
		if c.login != nil {
			return nil, errBusy
		}
		text, err := c.subscription(req.Op == "subscribe")
		if err != nil {
			return nil, err
		}
		if req.Op == "start" {
			setTunnelMode(req.Tunnel)
			return map[string]any{}, nil
		}
		return map[string]any{"body": text}, nil
	}
	return nil, errors.New("bad action")
}

func openClient(dir string) (*client, error) {
	if !filepath.IsAbs(dir) {
		return nil, errors.New("no private directory")
	}
	if err := os.MkdirAll(dir, 0700); err != nil {
		return nil, err
	}
	paths, err := service.ResolveDataPaths(dir)
	if err != nil {
		return nil, err
	}
	if _, err := os.Stat(paths.Config); os.IsNotExist(err) {
		cfg := config.Default()
		cfg.Network.WarpEnabled = false
		cfg.Network.APIRelayEnabled = false
		cfg.Network.SharedRelayEnabled = false
		cfg.DNS.Servers = []string{}
		if err := config.Save(paths.Config, cfg); err != nil {
			return nil, err
		}
	}
	cfg, err := service.LoadConfig(paths, false)
	if err != nil {
		return nil, err
	}
	proxy.SetUpstreamIPVersion(cfg.Proxy.IPVersion)
	store, order, err := service.OpenAccounts(paths, &cfg)
	if err != nil {
		return nil, err
	}
	mgr, err := accounts.NewManager(store, order, accounts.Policy{ThresholdPercent: cfg.Accounts.SwitchThresholdPercent}, paths.State)
	if err != nil {
		return nil, err
	}
	return &client{paths: paths, config: cfg, store: store, manager: mgr, pool: proxy.NewAccountPool(store, mgr), routes: map[string]*route{}}, nil
}

func (c *client) view() map[string]any {
	cfg := c.config
	list := []map[string]any{}
	active, _ := c.manager.Active()
	for _, a := range c.manager.Accounts() {
		list = append(list, map[string]any{"id": a.ID, "email": a.Email, "active": a.ID == active.ID, "usage": a.Usage, "status": a.Status})
	}
	dns := strings.Join(cfg.DNS.Servers, "\n")
	kind := cfg.Network.UpstreamProxyType
	if kind == "" {
		kind = "auto"
	}
	return map[string]any{"accounts": list, "settings": settings{
		Fallback: cfg.DNS.FallbackToSystem, Transport: cfg.Proxy.Transport, IP: cfg.Proxy.IPVersion, Split: cfg.Network.HelloSplit, DNS: dns,
		Upstream: cfg.Network.UpstreamProxy, UpstreamType: kind, ProxyUser: cfg.Network.UpstreamProxyUsername,
		HasPassword: cfg.Network.UpstreamProxyPassword != "", RelayECH: cfg.Network.APIRelayECH, ECHConfig: cfg.Network.APIRelayECHConfig,
		Relay: cfg.Network.APIRelay, Threshold: cfg.Accounts.SwitchThresholdPercent, Sessions: cfg.Proxy.UpstreamConnections,
	}}
}

func (c *client) save(s *settings) error {
	if s == nil || s.Sessions > 8 {
		return errors.New("invalid settings")
	}
	cfg := c.config
	cfg.Proxy.Transport, cfg.Proxy.IPVersion, cfg.Proxy.UpstreamConnections = s.Transport, s.IP, s.Sessions
	cfg.Accounts.SwitchThresholdPercent = s.Threshold
	cfg.DNS.FallbackToSystem = s.Fallback
	cfg.Network.HelloSplit = s.Split
	cfg.Network.UpstreamProxyEnabled = s.Upstream != ""
	cfg.Network.UpstreamProxy = s.Upstream
	cfg.Network.UpstreamProxyType = s.UpstreamType
	if s.UpstreamType == "auto" {
		cfg.Network.UpstreamProxyType = ""
	}
	cfg.Network.UpstreamProxyUsername = s.ProxyUser
	// Never carry credentials over to a different proxy or user.
	if s.Upstream != c.config.Network.UpstreamProxy || s.ProxyUser != c.config.Network.UpstreamProxyUsername {
		cfg.Network.UpstreamProxyPassword = ""
	}
	if s.ProxyPassword != nil {
		cfg.Network.UpstreamProxyPassword = *s.ProxyPassword
	}
	if s.Upstream == "" {
		cfg.Network.UpstreamProxyUsername = ""
		cfg.Network.UpstreamProxyPassword = ""
	}
	cfg.Network.APIRelayECH = s.RelayECH
	cfg.Network.APIRelayECHConfig = s.ECHConfig
	cfg.Network.APIRelayEnabled = s.Relay != ""
	cfg.Network.APIRelay = s.Relay
	cfg.DNS.Servers = strings.Fields(s.DNS)
	if len(cfg.DNS.Servers) == 0 {
		cfg.DNS.Servers = []string{}
	}
	if err := cfg.Validate(); err != nil {
		return err
	}
	return config.Save(c.paths.Config, cfg)
}

func (c *client) acquire() (proxy.ControllerConfig, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 45*time.Second)
	defer cancel()
	cfg := c.config
	auth, pass, err := c.pool.AcquirePass(ctx, cfg.Network.GuardianEndpoint)
	if err != nil {
		return proxy.ControllerConfig{}, err
	}
	return proxy.ControllerConfig{
		Auth: auth, Pass: pass, Accounts: c.pool, Guardian: cfg.Network.GuardianEndpoint, Timeout: 15 * time.Second,
		Sessions: cfg.Proxy.UpstreamConnections, Transports: proxy.TransportOrder(cfg.Proxy.Transport),
	}, nil
}
