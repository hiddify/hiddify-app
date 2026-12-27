package main

import (
	"net"
	"runtime"
	"strings"
	"sync/atomic"

	"github.com/armanlife/arman-vpn-client/core/internal/egress"
)

// Android's VPNService excludes Hiddify's UID. On macOS, the TUN belongs
// to a separate process and only exists after the core starts. Identify
// its interface by hiddify-core's config.TunAddresses before dialing.
var macTunnel atomic.Bool

func setTunnelMode(on bool) {
	if runtime.GOOS != "darwin" {
		return
	}
	macTunnel.Store(on)
	if !on {
		egress.ClearTun()
	}
}

func bindOutsideTunnel() error {
	if !macTunnel.Load() {
		return nil
	}
	interfaces, err := net.Interfaces()
	if err != nil {
		return err
	}
	for _, iface := range interfaces {
		if !strings.HasPrefix(iface.Name, "utun") || iface.Flags&net.FlagUp == 0 {
			continue
		}
		addrs, err := iface.Addrs()
		if err != nil {
			continue
		}
		for _, addr := range addrs {
			ip, _, err := net.ParseCIDR(addr.String())
			if err == nil && (ip.String() == "172.19.0.1" || ip.String() == "fdfe:dcba:9876::1") {
				if index, _, ok := egress.Tun(); !ok || index != uint32(iface.Index) {
					egress.SetTun(uint32(iface.Index), 0)
				}
				return nil
			}
		}
	}
	return egress.ErrNoNetwork
}
