package main

import (
	"context"
	"crypto/x509"
	"encoding/json"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/armanlife/arman-vpn-client/core/internal/guardian"
	arman "github.com/armanlife/arman-vpn-client/core/internal/proxy"
	"github.com/armanlife/arman-vpn-client/core/internal/serverlist"
	"golang.org/x/net/proxy"
)

func TestCountrySubscription(t *testing.T) {
	country := func(code, name, host string) serverlist.Country {
		return serverlist.Country{Code: code, Name: name, Cities: []serverlist.City{{Servers: []serverlist.Server{{Hostname: host}, {Hostname: "quarantine.invalid", Quarantined: true}}}}}
	}
	input := []serverlist.Country{country("US", "United States", "one.invalid"), country("CA", "Canada", "two.invalid"), country("US", "United States", "three.invalid"), country("REC", "Recommended", "auto.invalid")}
	prev := []location{{Code: "US", Port: 23232, Secret: "example"}}
	got := locations(input, prev)
	if len(got) != 2 || got[0].Code != "CA" || got[1].Code != "US" || len(got[1].Servers) != 2 {
		t.Fatal("expected one route per country")
	}
	for _, l := range got {
		for _, s := range l.Servers {
			if s.CountryCode != l.Code || strings.Contains(s.Addr, "quarantine") {
				t.Fatal("wrong country or quarantined")
			}
		}
	}
	u, err := url.Parse(got[1].link())
	if err != nil || u.Scheme != "socks5" || u.Hostname() != "127.0.0.1" || u.Port() != "23232" || u.Fragment != "🇺🇸 Firefox US United States" || u.User.Username() != "US" {
		t.Fatal("invalid subscription link")
	}
	if p, _ := u.User.Password(); p != "example" {
		t.Fatal("refresh changed device credential")
	}
}

func TestRefreshRoutes(t *testing.T) {
	c := client{routes: map[string]*route{}}
	defer c.stop()
	for _, code := range []string{"US", "CA"} {
		ln, err := net.Listen("tcp4", "127.0.0.1:0")
		if err != nil {
			t.Fatal(err)
		}
		c.routes[code] = &route{listener: ln, loc: location{Code: code, Servers: []arman.Candidate{{Addr: "old.invalid"}}}}
	}
	old := c.routes["US"]
	kept := c.routes["CA"]
	c.refreshRoutes([]location{{Code: "CA", Servers: []arman.Candidate{{Addr: "new.invalid"}}}})
	if len(c.routes) != 1 || !old.closed || c.routes["CA"] != kept || kept.loc.Servers[0].Addr != "new.invalid" {
		t.Fatal("subscription refresh did not reconcile listeners")
	}
}

func TestProxyPassword(t *testing.T) {
	dir := t.TempDir()
	c, err := openClient(dir)
	if err != nil {
		t.Fatal(err)
	}
	cfg := c.view()["settings"].(settings)
	password := "fixture-password"
	cfg.Upstream, cfg.ProxyUser, cfg.ProxyPassword = "proxy.example.invalid:8080", "test", &password
	if err := c.save(&cfg); err != nil {
		t.Fatal(err)
	}
	c, err = openClient(dir)
	if err != nil {
		t.Fatal(err)
	}
	cfg = c.view()["settings"].(settings)
	view, _ := json.Marshal(cfg)
	if !cfg.HasPassword || strings.Contains(string(view), password) {
		t.Fatal("password lost or exposed")
	}
	cfg.Upstream = "other.invalid:8080"
	if err := c.save(&cfg); err == nil {
		t.Fatal("changed host accepted the previous password")
	}
	cfg.ProxyUser = ""
	if err := c.save(&cfg); err != nil {
		t.Fatal(err)
	}
	c, err = openClient(dir)
	if err != nil {
		t.Fatal(err)
	}
	if c.config.Network.UpstreamProxyPassword != "" {
		t.Fatal("reused proxy password for a different host")
	}
}

func TestNoAccount(t *testing.T) {
	c, err := openClient(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	if _, err := c.subscription(false); err == nil || len(c.routes) > 0 {
		t.Fatal("started without a login")
	}
	if _, err := c.subscription(true); err == nil {
		t.Fatal("downloaded without a login")
	}
	b, err := json.Marshal(c.view())
	if err != nil || strings.Contains(string(b), "token") || strings.Contains(string(b), "password") {
		t.Fatal("unsafe view")
	}
	if err := c.save(&settings{DNS: "https://dns.example/dns-query", Threshold: 95, Sessions: 1, IP: "ipv4", Transport: "h2", Split: "auto"}); err != nil {
		t.Fatal(err)
	}
}

func TestLoopbackRefusesUnauthenticatedClients(t *testing.T) {
	ln, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	r := &route{loc: location{Code: "CA", Secret: "example"}, listener: ln}
	r.serve()
	defer r.close()
	conn, err := net.DialTimeout("tcp", ln.Addr().String(), time.Second)
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	conn.SetDeadline(time.Now().Add(time.Second))
	if _, err = conn.Write([]byte{5, 1, 0}); err != nil {
		t.Fatal(err)
	}
	reply := make([]byte, 2)
	if n, err := io.ReadFull(conn, reply); err != nil || n != 2 || reply[0] != 5 || reply[1] != 255 {
		t.Fatal("no-auth SOCKS connection was not rejected")
	}
}

// Exercise both country routes at once, with TLS CONNECT servers returning
// distinct payloads. No Mozilla account or real pass is used here.
func TestCountryTunnels(t *testing.T) {
	roots := x509.NewCertPool()
	routes := []*route{}
	for _, code := range []string{"CA", "DE"} {
		server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
			if req.Method != "CONNECT" || req.Header.Get("Proxy-Authorization") != "Bearer fixture" {
				w.WriteHeader(http.StatusForbidden)
				return
			}
			conn, rw, err := w.(http.Hijacker).Hijack()
			if err != nil {
				return
			}
			defer conn.Close()
			rw.WriteString("HTTP/1.1 200 Connection Established\r\n\r\n" + code)
			rw.Flush()
			io.Copy(io.Discard, conn)
		}))
		defer server.Close()
		roots.AddCert(server.Certificate())
		ln, err := net.Listen("tcp4", "127.0.0.1:0")
		if err != nil {
			t.Fatal(err)
		}
		l := location{Code: code, Port: ln.Addr().(*net.TCPAddr).Port, Secret: "example", Servers: []arman.Candidate{{Addr: server.Listener.Addr().String(), CountryCode: code}}}
		pass := &guardian.ProxyPassInfo{RawToken: "fixture", Claims: guardian.ProxyPassClaims{Exp: time.Now().Add(time.Hour).Unix()}}
		r := &route{loc: l, listener: ln, base: arman.ControllerConfig{Pass: pass, Timeout: 3 * time.Second, Transports: []string{"h1"}}}
		r.serve()
		defer r.close()
		routes = append(routes, r)
	}
	arman.SetUpstreamRoots(roots)
	defer arman.SetUpstreamRoots(nil)
	for _, r := range routes {
		u, err := url.Parse(r.loc.link())
		if err != nil {
			t.Fatal(err)
		}
		dial, err := proxy.FromURL(u, &net.Dialer{Timeout: 3 * time.Second})
		if err != nil {
			t.Fatal(err)
		}
		conn, err := dial.Dial("tcp", "example.org:443")
		if err != nil {
			t.Fatal(err)
		}
		defer conn.Close()
		conn.SetDeadline(time.Now().Add(3 * time.Second))
		reply := make([]byte, 2)
		if _, err := io.ReadFull(conn, reply); err != nil || string(reply) != r.loc.Code {
			t.Fatalf("country %s: %v", r.loc.Code, err)
		}
	}
}

func TestLiveCountries(t *testing.T) {
	if os.Getenv("FIREFOX_LIVE") != "1" {
		t.Skip("requires Mozilla Remote Settings")
	}
	if _, err := openClient(t.TempDir()); err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	countries, err := serverlist.Fetch(ctx)
	if err != nil {
		t.Fatal(err)
	}
	countries, _ = serverlist.Filter(countries, serverlist.Environment{})
	list := locations(countries, nil)
	if len(list) == 0 {
		t.Fatal("no countries")
	}
	t.Logf("%d countries", len(list))
}
