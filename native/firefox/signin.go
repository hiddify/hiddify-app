// SPDX-License-Identifier: GPL-3.0
// Firefox Accounts verification flow adapted from Arman VPN (internal/service/signin_flow.go).
package main

import (
	"context"
	"errors"
	"strings"
	"time"

	"github.com/armanlife/arman-vpn-client/core/internal/fxa"
	"github.com/armanlife/arman-vpn-client/core/internal/service"
)

type login struct {
	ctx     context.Context
	cancel  context.CancelFunc
	answers chan string
	events  chan map[string]any
}

func (c *client) signIn(r request) (map[string]any, error) {
	l := c.login
	switch r.Op {
	case "cancel":
		if l != nil {
			l.cancel()
			c.login = nil
		}
		return c.view(), nil
	case "login":
		if len(c.routes) > 0 {
			return nil, errBusy
		}
		if l != nil {
			l.cancel()
		}
		ctx, cancel := context.WithTimeout(context.Background(), 15*time.Minute)
		l = &login{ctx: ctx, cancel: cancel, answers: make(chan string), events: make(chan map[string]any, 1)}
		c.login = l
		go func() {
			email, token, err := l.run(fxa.NormalizeEmail(r.Email), r.Password)
			event := map[string]any{"error": "login"}
			if err == nil {
				event = map[string]any{"token": token, "email": email}
			}
			select {
			case l.events <- event:
			case <-ctx.Done():
			}
		}()
	case "answer":
		if l == nil {
			return nil, errors.New("no sign-in")
		}
		select {
		case l.answers <- strings.TrimSpace(r.Answer):
		case <-l.ctx.Done():
			c.login = nil
			return nil, l.ctx.Err()
		}
	}
	select {
	case event := <-l.events:
		if event["step"] != nil {
			return event, nil
		}
		l.cancel()
		c.login = nil
		token, ok := event["token"].(*fxa.TokenResponse)
		if !ok {
			return event, nil
		}
		now := time.Now()
		a, _, err := c.store.Add(event["email"].(string), &fxa.SavedTokens{
			AccessToken: token.AccessToken, RefreshToken: token.RefreshToken, Scope: token.Scope, ExpiresIn: token.ExpiresIn, ObtainedAt: now,
		}, now)
		if err != nil {
			return nil, err
		}
		c.pool.Forget(a.ID)
		_, order, err := service.OpenAccounts(c.paths, &c.config)
		if err != nil {
			return nil, err
		}
		if err = c.manager.Reload(order); err != nil {
			return nil, err
		}
		if err = c.manager.Activate(a.ID); err != nil {
			return nil, err
		}
		return c.view(), nil
	case <-l.ctx.Done():
		c.login = nil
		return nil, l.ctx.Err()
	}
}

func (l *login) ask(step, image string, retry bool) (string, error) {
	select {
	case l.events <- map[string]any{"step": step, "image": image, "retry": retry}:
	case <-l.ctx.Done():
		return "", l.ctx.Err()
	}
	select {
	case answer := <-l.answers:
		return answer, nil
	case <-l.ctx.Done():
		return "", l.ctx.Err()
	}
}

func (l *login) run(email, password string) (string, *fxa.TokenResponse, error) {
	ctx := fxa.WithCaptchaSolver(l.ctx, func(_ context.Context, image string) (string, error) {
		return l.ask("captcha", image, false)
	})
	resp, err := fxa.Login(ctx, email, password)
	email = fxa.SignedInEmail(email, resp, err)
	for i := 0; fxa.Errno(err) == fxa.ErrnoRequestBlocked && i < 5; i++ {
		if i == 0 {
			if err := fxa.SendUnblockCode(ctx, email); err != nil {
				return "", nil, err
			}
		}
		code, e := l.ask("unblock", "", i > 0)
		if e != nil {
			return "", nil, e
		}
		resp, err = fxa.LoginWithUnblockCode(ctx, email, password, code)
		email = fxa.SignedInEmail(email, resp, err)
	}
	if err != nil {
		return "", nil, err
	}
	defer func() {
		cleanup, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		_ = fxa.DestroySession(cleanup, resp.SessionToken)
	}()
	if !resp.Verified {
		if resp.VerificationMethod == "email" {
			if _, err = l.ask("link", "", false); err != nil {
				return "", nil, err
			}
		} else {
			step, verify := "email", fxa.VerifySession
			if resp.VerificationMethod == "totp-2fa" {
				step, verify = "totp", fxa.VerifyTOTP
			}
			for rejected := 0; rejected < 5; {
				code, e := l.ask(step, "", err != nil)
				if e != nil {
					return "", nil, e
				}
				err = verify(ctx, resp.SessionToken, code)
				if err == nil {
					break
				}
				status, number := fxa.HTTPStatus(err), fxa.Errno(err)
				switch {
				case status == 429:
					return "", nil, err
				case errors.Is(err, fxa.ErrTOTPRejected), number == 105, number == 152, number == 183:
					rejected++
				case status == 0, status >= 500, status == 406, number == 107:
					// Keep the session; these failures do not count as rejected codes.
				default:
					return "", nil, err
				}
			}
			if err != nil {
				return "", nil, err
			}
		}
	}
	token, err := fxa.OAuthTokenDirect(ctx, resp.SessionToken)
	return email, token, err
}
