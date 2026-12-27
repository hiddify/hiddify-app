package main

import (
	"context"
	"encoding/json"
	"io"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/armanlife/arman-vpn-client/core/internal/controlplane"
)

type fakeAccounts struct {
	t        *testing.T
	rejected bool
}

func (f *fakeAccounts) RoundTrip(req *http.Request) (*http.Response, error) {
	body := "{}"
	switch req.URL.Path {
	case "/v1/account/login":
		body = `{"sessionToken":"` + strings.Repeat("ab", 32) + `","verified":false,"verificationMethod":"totp-2fa"}`
	case "/v1/session/verify/totp":
		if f.rejected {
			body = `{"success":true}`
		} else {
			f.rejected = true
			body = `{"success":false}`
		}
	case "/v1/oauth/token":
		body = `{"access_token":"fixture-access","refresh_token":"fixture-refresh","expires_in":3600}`
	case "/v1/session/destroy":
	default:
		f.t.Errorf("unexpected request %s", req.URL.Path)
	}
	return &http.Response{Request: req, StatusCode: 200, Header: make(http.Header), Body: io.NopCloser(strings.NewReader(body))}, nil
}

func TestManualCaptcha(t *testing.T) {
	c, err := openClient(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	for _, cancelPrompt := range []bool{false, true} {
		ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
		l := &login{ctx: ctx, cancel: cancel, answers: make(chan string), events: make(chan map[string]any, 1)}
		c.login = l
		const image = "data:image/png;base64,ZmFrZQ=="
		finished := make(chan string, 1)
		go func() {
			answer, err := l.ask("captcha", image, false)
			if err == nil {
				l.events <- map[string]any{"step": "email"}
			}
			finished <- answer
		}()
		select {
		case event := <-l.events:
			if event["image"] != image || event["step"] != "captcha" {
				t.Fatal("wrong image prompt")
			}
		case <-ctx.Done():
			t.Fatal("missing prompt")
		}
		req := request{Op: "answer", Answer: " manual "}
		want := "manual"
		if cancelPrompt {
			req = request{Op: "cancel"}
			want = ""
		}
		view, err := c.signIn(req)
		if err != nil || (!cancelPrompt && view["step"] != "email") || (cancelPrompt && c.login != nil) {
			t.Fatal("captcha transition failed")
		}
		if got := <-finished; got != want {
			t.Fatal("wrong manual answer")
		}
		cancel()
	}
}

func TestVerificationAndLogout(t *testing.T) {
	c, err := openClient(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	controlplane.SetTransport(&fakeAccounts{t: t})
	defer controlplane.SetTransport(nil)
	ask := func(r request) map[string]any {
		t.Helper()
		view, err := c.signIn(r)
		if err != nil {
			t.Fatal(err)
		}
		raw, _ := json.Marshal(view)
		if strings.Contains(string(raw), "fixture-") {
			t.Fatal("secret in UI response")
		}
		return view
	}
	start := request{Op: "login", Email: "test@example.invalid", Password: "fixture-password"}
	if ask(start)["step"] != "totp" {
		t.Fatal("expected TOTP")
	}
	if ask(request{Op: "answer", Answer: "000000"})["retry"] != true {
		t.Fatal("wrong code must allow retry")
	}
	result := ask(request{Op: "answer", Answer: "123456"})
	if result["error"] != nil || c.manager.Len() != 1 {
		t.Fatal("account missing")
	}
	a, ok := c.manager.Active()
	if !ok {
		t.Fatal("account was not activated")
	}
	current = c
	defer func() { current = nil }()
	view, err := dispatch(request{Op: "remove", ID: a.ID})
	if err != nil || len(view["accounts"].([]map[string]any)) != 0 {
		t.Fatal("account was not removed")
	}
}
