//
//  ExtensionPlatformInterface.swift
//  HiddifyPacketTunnel
//

import Darwin
import Foundation
import HiddifyCore
import Network
import NetworkExtension

/// Implements the core's platform callbacks using macOS NetworkExtension APIs.
/// Go invokes these callbacks synchronously from its worker threads; the locks below
/// guard the shared state, which supports the unchecked Sendable conformance.
final class ExtensionPlatformInterface: NSObject, PlatformInterface, @unchecked Sendable {
    private unowned let tunnel: ExtensionProvider
    private let monitorQueue = DispatchQueue(label: "app.hiddify.packet-tunnel.path")
    // Network snapshots are shared by the monitor queue and Go callbacks.
    private let pathLock = NSLock()
    // Serialize settings installation, DNS resets, and clearing cached settings.
    private let settingsLock = NSLock()
    private var monitor: NWPathMonitor?
    private var path: Network.NWPath?
    private var networkSettings: NEPacketTunnelNetworkSettings?

    init(_ tunnel: ExtensionProvider) { self.tunnel = tunnel }

    // MARK: - Tunnel configuration

    /// Applies the core's routes and DNS settings, then returns its utun descriptor.
    func openTun(_ options: TunOptions) throws -> Int32 {
        // NetworkExtension requires a remote address even though the core handles
        // the transport to the actual proxy server.
        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        settings.mtu = NSNumber(value: options.mtu)
        let v4 = options.inet4Address
        let v6 = options.inet6Address
        if !v4.isEmpty {
            let ipv4 = NEIPv4Settings(addresses: v4.map { $0.address }, subnetMasks: v4.map { $0.mask })
            if options.autoRoute {
                let routes = options.inet4RouteRange
                // Use the default route when the core supplies no explicit IPv4 ranges.
                ipv4.includedRoutes = routes.isEmpty ? [NEIPv4Route.default()] : routes.map {
                    NEIPv4Route(destinationAddress: $0.address, subnetMask: $0.mask)
                }
                ipv4.excludedRoutes = options.inet4RouteExcludeAddress.map {
                    NEIPv4Route(destinationAddress: $0.address, subnetMask: $0.mask)
                }
            }
            settings.ipv4Settings = ipv4
        }
        if !v6.isEmpty {
            let ipv6 = NEIPv6Settings(addresses: v6.map { $0.address }, networkPrefixLengths: v6.map {
                NSNumber(value: $0.prefix)
            })
            if options.autoRoute {
                let routes = options.inet6RouteRange
                ipv6.includedRoutes = routes.isEmpty ? [NEIPv6Route.default()] : routes.map {
                    NEIPv6Route(destinationAddress: $0.address, networkPrefixLength: NSNumber(value: $0.prefix))
                }
                ipv6.excludedRoutes = options.inet6RouteExcludeAddress.map {
                    NEIPv6Route(destinationAddress: $0.address, networkPrefixLength: NSNumber(value: $0.prefix))
                }
            }
            settings.ipv6Settings = ipv6
        } else if options.autoRoute {
            // With IPv6 disabled the core gives the tunnel no IPv6 address. Route IPv6 into the
            // tunnel anyway, as on iOS, or it would leave outside the VPN.
            let ipv6 = NEIPv6Settings(addresses: [], networkPrefixLengths: [])
            ipv6.includedRoutes = [NEIPv6Route.default()]
            settings.ipv6Settings = ipv6
        }
        // The TUN's DNS servers; none when its DNS mode is disabled.
        var dnsServers: [String] = []
        if options.autoRoute, options.dnsMode != DNSModeDisabled {
            dnsServers = options.dnsServerAddress
        }
        if !dnsServers.isEmpty {
            let dnsSettings = NEDNSSettings(servers: dnsServers)
            // The empty match domain makes this resolver apply to all DNS queries.
            dnsSettings.matchDomains = [""]
            dnsSettings.matchDomainsNoSearch = true
            settings.dnsSettings = dnsSettings
        }
        settingsLock.lock()
        defer { settingsLock.unlock() }
        try applyNetworkSettings(settings)
        networkSettings = settings
        // The core reads the utun socket directly. Fall back to the core's lookup
        // if packetFlow does not expose the descriptor.
        let fd = (tunnel.packetFlow.value(forKeyPath: "socket.fileDescriptor") as? NSNumber)?.int32Value
            ?? HiddifyCore.getTunnelFileDescriptor()
        guard fd >= 0 else { throw tunnelError("macOS did not provide a tunnel descriptor.") }
        return fd
    }

    private func applyNetworkSettings(_ settings: NEPacketTunnelNetworkSettings?) throws {
        try runBlocking(timeoutMessage: "macOS timed out while applying the VPN network settings.") { [self] in
            try await tunnel.setTunnelNetworkSettings(settings)
        }
    }

    // MARK: - Platform capabilities

    func localDNSTransport() -> (any LocalDNSTransport)? { nil }
    func usePlatformAutoDetectInterfaceControl() -> Bool { false }
    func autoDetectInterfaceControl(_ fd: Int32) throws {}
    func underNetworkExtension() -> Bool { true }
    // the Mac App Store build (AppStore.xcconfig); sing-box then refuses `loopback_address`
    func underAppStore() -> Bool {
        #if HIDDIFY_APP_STORE
            return true
        #else
            return false
        #endif
    }
    // the kill switch (MacOSVPNController.applyKillSwitch): the core's stack must know that all
    // traffic, its own outbound sockets' included, is routed into the tunnel
    func includeAllNetworks() -> Bool { tunnel.protocolConfiguration.includeAllNetworks }
    func readWIFIState() -> WIFIState { WIFIState(ssid: "", bssid: "") }
    func systemCertificates() -> [String] { [] }

    // MARK: - DNS cache

    func clearDNSCache() {
        settingsLock.lock()
        defer { settingsLock.unlock() }
        guard let networkSettings = networkSettings else { return }
        tunnel.reasserting = true
        defer { tunnel.reasserting = false }
        do {
            // The core clears its own DNS cache before this callback. Reapplying
            // the tunnel settings refreshes macOS's resolver state as well.
            try applyNetworkSettings(nil)
            try applyNetworkSettings(networkSettings)
        } catch {
            // A failed reset can leave network settings removed; stop the tunnel.
            tunnel.writeFatalError("(packet-tunnel) DNS cache reset failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Notifications

    // User notification delivery is not provided by this system extension.
    func sendNotification(_ notification: HiddifyCore.Notification) throws {}
    func cancelNotification(_ identifier: String, _ typeID: Int32) throws {}

    // MARK: - Not available in the packet tunnel

    private func notSupported(_ feature: String) -> NSError {
        tunnelError("\(feature) is not supported in the packet tunnel.")
    }

    func usePlatformShell() -> Bool { false }
    func checkPlatformShell() throws { throw notSupported("Platform shell") }
    func lookupUser(_ username: String) throws -> PlatformUser { throw notSupported("User lookup") }
    func openShellSession(_ user: PlatformUser, _ command: String, _ environ: [String],
                          _ term: String, _ rows: Int32, _ cols: Int32) throws -> (any ShellSession)? {
        throw notSupported("Shell session")
    }
    func lookupSFTPServer() throws -> String { throw notSupported("SFTP server") }
    func readSystemSSHHostKey() throws -> String { throw notSupported("System SSH host key") }
    func usePlatformBridge() -> Bool { false }
    func createBridge(_ options: BridgeOptions) throws -> (any BridgeSession)? {
        throw notSupported("Platform bridge")
    }
    func usePlatformAutoRedirect() -> Bool { false }
    func createAutoRedirect(_ options: Data, _ handler: AutoRedirectHandlerRef?) throws
        -> (any AutoRedirectSession)? {
        throw notSupported("Auto redirect")
    }
    func startNeighborMonitor(_ listener: NeighborUpdateListenerRef?) throws {}
    func closeNeighborMonitor(_ listener: NeighborUpdateListenerRef?) throws {}
    func registerMyInterface(_ name: String) {}
    func tailscaleHostname() -> String { ProcessInfo.processInfo.hostName }

    // MARK: - Process lookup

    func findConnectionOwner(_ ipProtocol: Int32, _ sourceAddress: String, _ sourcePort: Int32,
                             _ destinationAddress: String, _ destinationPort: Int32) throws -> ConnectionOwner {
        // Use the core's macOS process lookup; this platform does not provide procfs.
        try HiddifyCore.tunnelFindConnectionOwner(ipProtocol, sourceAddress, sourcePort)
    }

    // MARK: - Network interfaces

    /// Starts path monitoring and waits for the initial network-state report.
    func startDefaultInterfaceMonitor(_ listener: InterfaceUpdateListenerRef?) throws {
        guard let listener = listener else { return }
        closeMonitor()
        let monitor = NWPathMonitor()
        let initialUpdate = DispatchSemaphore(value: 0)
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self = self else { return }
            self.pathLock.lock()
            self.path = path
            self.pathLock.unlock()
            // Choosing utun as the upstream interface would route the engine's
            // outbound traffic back into the VPN.
            if path.status == .satisfied,
               let interface = path.availableInterfaces.first(where: {
                   !$0.name.hasPrefix("utun") && path.usesInterfaceType($0.type)
               }) ?? path.availableInterfaces.first(where: { !$0.name.hasPrefix("utun") }) {
                listener.updateDefaultInterface(interface.name, Int32(interface.index),
                                                path.isExpensive, path.isConstrained)
            } else {
                listener.updateDefaultInterface("", -1, false, false)
            }
            initialUpdate.signal()
        }
        self.monitor = monitor
        monitor.start(queue: monitorQueue)
        guard initialUpdate.wait(timeout: .now() + 10) == .success else {
            closeMonitor()
            throw tunnelError("macOS did not report an underlying network interface.")
        }
    }

    func closeDefaultInterfaceMonitor(_ listener: InterfaceUpdateListenerRef?) throws { closeMonitor() }
    func closeMonitor() {
        monitor?.cancel()
        monitor = nil
        pathLock.lock()
        path = nil
        pathLock.unlock()
    }

    /// Drops cached settings and monitoring state during provider cleanup.
    func reset() {
        // Coordinate with a DNS reset already holding the lock. Later DNS cache
        // callbacks see nil settings and return without starting another reset.
        settingsLock.lock()
        networkSettings = nil
        settingsLock.unlock()
        closeMonitor()
    }

    func getInterfaces() throws -> [HiddifyCore.NetworkInterface] {
        pathLock.lock()
        let interfaces = path?.availableInterfaces ?? []
        pathLock.unlock()
        // NWPath supplies interface names and types; getifaddrs supplies their
        // addresses, subnet masks, and flags.
        var addresses: [String: [String]] = [:]
        var flags: [String: Int32] = [:]
        var first: UnsafeMutablePointer<ifaddrs>?
        if getifaddrs(&first) == 0, let first = first {
            defer { freeifaddrs(first) }
            var current: UnsafeMutablePointer<ifaddrs>? = first
            while let entry = current {
                defer { current = entry.pointee.ifa_next }
                let name = String(cString: entry.pointee.ifa_name)
                flags[name] = Int32(entry.pointee.ifa_flags)
                guard let addr = entry.pointee.ifa_addr,
                      addr.pointee.sa_family == AF_INET || addr.pointee.sa_family == AF_INET6 else { continue }
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                    let address = String(cString: host).components(separatedBy: "%")[0]
                    // the core expects CIDR addresses, so convert each netmask
                    // into an IPv4 or IPv6 prefix length.
                    var prefix = addr.pointee.sa_family == AF_INET ? 32 : 128
                    if let mask = entry.pointee.ifa_netmask {
                        if addr.pointee.sa_family == AF_INET {
                            prefix = mask.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
                                $0.pointee.sin_addr.s_addr.nonzeroBitCount
                            }
                        } else {
                            var bits = mask.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { $0.pointee.sin6_addr }
                            prefix = withUnsafeBytes(of: &bits) { bytes in bytes.reduce(0) { $0 + $1.nonzeroBitCount } }
                        }
                    }
                    addresses[name, default: []].append("\(address)/\(prefix)")
                }
            }
        }
        return interfaces.filter { !$0.name.hasPrefix("utun") }.map { interface -> HiddifyCore.NetworkInterface in
            let type: Int32
            switch interface.type {
            case .wifi: type = InterfaceTypeWIFI
            case .cellular: type = InterfaceTypeCellular
            case .wiredEthernet: type = InterfaceTypeEthernet
            default: type = InterfaceTypeOther
            }
            return HiddifyCore.NetworkInterface(
                index: Int32(interface.index),
                mtu: 1500, // Fallback MTU for interface metadata.
                name: interface.name,
                addresses: addresses[interface.name] ?? [],
                flags: flags[interface.name] ?? 0,
                type: type,
                dnsServer: [],
                dnsSearchDomain: [],
                gateway: [],
                metered: false
            )
        }
    }
}
