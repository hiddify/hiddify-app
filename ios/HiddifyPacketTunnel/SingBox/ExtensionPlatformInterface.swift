//
//  ExtensionPlatformInterface.swift
//  SingBoxPacketTunnel
//
//  Created by GFWFighter on 7/25/1402 AP.
//

import Foundation
import HiddifyCore
import Network
import NetworkExtension
import UserNotifications

// The core calls these from its own threads; the tunnel's state they touch is the extension's.
public class ExtensionPlatformInterface: NSObject, PlatformInterface, @unchecked Sendable {
    
    
    private var tunnel: ExtensionProvider
    private var networkSettings: NEPacketTunnelNetworkSettings?

    init(_ tunnel: ExtensionProvider) {
        self.tunnel = tunnel
    }

    public func openTun(_ options: TunOptions) throws -> Int32 {
        try runBlocking { [self] in
            try await openTun0(options)
        }
    }

    private func openTun0(_ options: TunOptions) async throws -> Int32 {
        let prefs = tunnel.overridePreferences ?? ExtensionProvider.OverridePreferences()
        let autoRouteUseSubRangesByDefault = prefs.autoRouteUseSubRangesByDefault
        let excludeAPNs = prefs.excludeAPNsRoute
        let excludeDefaultRoute = prefs.excludeDefaultRoute
        let systemProxyEnabled = prefs.systemProxyEnabled

        
        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "::1")
        if options.autoRoute {
            settings.mtu = NSNumber(value: options.mtu)

            // the DNS servers of the TUN (none when its DNS mode is disabled), as sing-box-for-apple
            let dnsEnabled = options.dnsMode != DNSModeDisabled
            var dnsServers: [String] = dnsEnabled ? options.dnsServerAddress : []
            
            let ipv4Address = options.inet4Address.map(\.address)
            let ipv4Mask = options.inet4Address.map(\.mask)
            let ipv4Settings = NEIPv4Settings(addresses: ipv4Address, subnetMasks: ipv4Mask)
            var ipv4Routes: [NEIPv4Route] = []
            var ipv4ExcludeRoutes: [NEIPv4Route] = []

            if !options.inet4RouteAddress.isEmpty {
                for ipv4RoutePrefix in options.inet4RouteAddress {
                    ipv4Routes.append(NEIPv4Route(destinationAddress: ipv4RoutePrefix.address, subnetMask: ipv4RoutePrefix.mask))
                }
            } else if autoRouteUseSubRangesByDefault {
                ipv4Routes.append(NEIPv4Route(destinationAddress: "1.0.0.0", subnetMask: "255.0.0.0"))
                ipv4Routes.append(NEIPv4Route(destinationAddress: "2.0.0.0", subnetMask: "254.0.0.0"))
                ipv4Routes.append(NEIPv4Route(destinationAddress: "4.0.0.0", subnetMask: "252.0.0.0"))
                ipv4Routes.append(NEIPv4Route(destinationAddress: "8.0.0.0", subnetMask: "248.0.0.0"))
                ipv4Routes.append(NEIPv4Route(destinationAddress: "16.0.0.0", subnetMask: "240.0.0.0"))
                ipv4Routes.append(NEIPv4Route(destinationAddress: "32.0.0.0", subnetMask: "224.0.0.0"))
                ipv4Routes.append(NEIPv4Route(destinationAddress: "64.0.0.0", subnetMask: "192.0.0.0"))
                ipv4Routes.append(NEIPv4Route(destinationAddress: "128.0.0.0", subnetMask: "128.0.0.0"))
                ipv4Routes.append(NEIPv4Route.default())
            } else {
                ipv4Routes.append(NEIPv4Route.default())
            }

            for ipv4RoutePrefix in options.inet4RouteExcludeAddress {
                ipv4ExcludeRoutes.append(NEIPv4Route(destinationAddress: ipv4RoutePrefix.address, subnetMask: ipv4RoutePrefix.mask))
            }
            if excludeDefaultRoute, !ipv4Routes.isEmpty {
                if !ipv4ExcludeRoutes.contains(where: { it in
                    it.destinationAddress == "0.0.0.0" && it.destinationSubnetMask == "255.255.255.254"
                }) {
                    ipv4ExcludeRoutes.append(NEIPv4Route(destinationAddress: "0.0.0.0", subnetMask: "255.255.255.254"))
                }
            }
            if excludeAPNs, !ipv4Routes.isEmpty {
                if !ipv4ExcludeRoutes.contains(where: { it in
                    it.destinationAddress == "17.0.0.0" && it.destinationSubnetMask == "255.0.0.0"
                }) {
                    ipv4ExcludeRoutes.append(NEIPv4Route(destinationAddress: "17.0.0.0", subnetMask: "255.0.0.0"))
                }
           }
            ipv4Settings.includedRoutes = ipv4Routes
            ipv4Settings.excludedRoutes = ipv4ExcludeRoutes
            settings.ipv4Settings = ipv4Settings

            let ipv6Address = options.inet6Address.map(\.address)
            let ipv6Prefixes = options.inet6Address.map { NSNumber(value: $0.prefix) }
            let ipv6Settings = NEIPv6Settings(addresses: ipv6Address, networkPrefixLengths: ipv6Prefixes)
            var ipv6Routes: [NEIPv6Route] = []
            var ipv6ExcludeRoutes: [NEIPv6Route] = []

            if !options.inet6RouteAddress.isEmpty {
                for ipv6RoutePrefix in options.inet6RouteAddress {
                    ipv6Routes.append(NEIPv6Route(destinationAddress: ipv6RoutePrefix.address, networkPrefixLength: NSNumber(value: ipv6RoutePrefix.prefix)))
                }
            } else if autoRouteUseSubRangesByDefault {
                ipv6Routes.append(NEIPv6Route(destinationAddress: "100::", networkPrefixLength: 8))
                ipv6Routes.append(NEIPv6Route(destinationAddress: "200::", networkPrefixLength: 7))
                ipv6Routes.append(NEIPv6Route(destinationAddress: "400::", networkPrefixLength: 6))
                ipv6Routes.append(NEIPv6Route(destinationAddress: "800::", networkPrefixLength: 5))
                ipv6Routes.append(NEIPv6Route(destinationAddress: "1000::", networkPrefixLength: 4))
                ipv6Routes.append(NEIPv6Route(destinationAddress: "2000::", networkPrefixLength: 3))
                ipv6Routes.append(NEIPv6Route(destinationAddress: "4000::", networkPrefixLength: 2))
                ipv6Routes.append(NEIPv6Route(destinationAddress: "8000::", networkPrefixLength: 1))
                ipv6Routes.append(NEIPv6Route.default())
            } else {
                ipv6Routes.append(NEIPv6Route.default())
            }

            for ipv6RoutePrefix in options.inet6RouteExcludeAddress {
                ipv6ExcludeRoutes.append(NEIPv6Route(destinationAddress: ipv6RoutePrefix.address, networkPrefixLength: NSNumber(value: ipv6RoutePrefix.prefix)))
            }
            if excludeDefaultRoute, !ipv6Routes.isEmpty {
                if !ipv6ExcludeRoutes.contains(where: { it in
                    it.destinationAddress == "::" && it.destinationNetworkPrefixLength == 127
                }) {
                    ipv6ExcludeRoutes.append(NEIPv6Route(destinationAddress: "::", networkPrefixLength: 127))
                }
            }
            ipv6Settings.includedRoutes = ipv6Routes
            ipv6Settings.excludedRoutes = ipv6ExcludeRoutes
            settings.ipv6Settings = ipv6Settings

            // Hiddify's IPv6 fix: with an IPv6 TUN address, also offer an IPv6 DNS server (the TUN
            // address; DNS to it is hijacked) when the core gave none, for IPv6-only networks
            if dnsEnabled, let tunIPv6 = ipv6Address.first, !dnsServers.contains(where: { $0.contains(":") }) {
                dnsServers.append(tunIPv6)
            }
            let dnsSettings: NEDNSSettings? = dnsServers.isEmpty ? nil : NEDNSSettings(servers: dnsServers)

            // without a default route, the TUN's DNS must still answer every domain
            let hasDefaultRoute = ipv4Routes.contains(where: {
                $0.destinationAddress == "0.0.0.0" && $0.destinationSubnetMask == "0.0.0.0"
            })
            if !hasDefaultRoute {
                dnsSettings?.matchDomains = [""]
                dnsSettings?.matchDomainsNoSearch = true
            }
            settings.dnsSettings = dnsSettings
        }

        if options.httpProxyEnabled {
            let proxySettings = NEProxySettings()
            let proxyServer = NEProxyServer(address: options.httpProxyServer, port: Int(options.httpProxyServerPort))
            proxySettings.httpServer = proxyServer
            proxySettings.httpsServer = proxyServer
            if systemProxyEnabled {
                proxySettings.httpEnabled = true
                proxySettings.httpsEnabled = true
            }

            var bypassDomains = options.httpProxyBypassDomain

            if excludeAPNs {
                if !bypassDomains.contains(where: { it in
                    it == "push.apple.com"
                }) {
                    bypassDomains.append("push.apple.com")
                }
            }

            if !bypassDomains.isEmpty {
                proxySettings.exceptionList = bypassDomains
            }

            let matchDomains = options.httpProxyMatchDomain

            if !matchDomains.isEmpty {
                proxySettings.matchDomains = matchDomains
            }
            settings.proxySettings = proxySettings
        }

        networkSettings = settings
        try await tunnel.setTunnelNetworkSettings(settings)

        if let tunFd = tunnel.packetFlow.value(forKeyPath: "socket.fileDescriptor") as? Int32 {
            return tunFd
        }

        let tunFdFromLoop = HiddifyCore.getTunnelFileDescriptor()
        if tunFdFromLoop != -1 {
            return tunFdFromLoop
        } else {
            throw NSError(domain: "missing file descriptor", code: 0)
        }
    }

    public func usePlatformAutoDetectInterfaceControl() -> Bool {
        false
    }

    public func findConnectionOwner(_ ipProtocol: Int32, _ sourceAddress: String, _ sourcePort: Int32, _ destinationAddress: String, _ destinationPort: Int32) throws -> ConnectionOwner {
        throw NSError(domain: "ExtensionPlatformInterface", code: 0, userInfo: [NSLocalizedDescriptionKey: String(localized: "Not implemented")])
    }

    private var nwMonitor: NWPathMonitor?
    private var lastNetworkPath: String?

    // the core needs the current physical interface (Wi-Fi/cellular) to bind its connections to,
    // as sing-box-for-apple; it waits for the first update
    public func startDefaultInterfaceMonitor(_ listener: InterfaceUpdateListenerRef?) throws {
        guard let listener else {
            return
        }
        let monitor = NWPathMonitor()
        nwMonitor = monitor
        let semaphore = DispatchSemaphore(value: 0)
        monitor.pathUpdateHandler = { path in
            self.onUpdateDefaultInterface(listener, path)
            semaphore.signal()
            monitor.pathUpdateHandler = { path in
                self.onUpdateDefaultInterface(listener, path)
            }
        }
        monitor.start(queue: DispatchQueue.global())
        semaphore.wait()
    }

    private func onUpdateDefaultInterface(_ listener: InterfaceUpdateListenerRef, _ path: Network.NWPath) {
        let networkPath = describeNetworkPath(path)
        listener.updateNetworkPath(networkPath)
        if networkPath == lastNetworkPath {
            return
        }
        lastNetworkPath = networkPath
        guard path.status != .unsatisfied,
              let defaultInterface = path.availableInterfaces.first
        else {
            listener.updateDefaultInterface("", -1, false, false)
            return
        }
        listener.updateDefaultInterface(defaultInterface.name, Int32(defaultInterface.index), path.isExpensive, path.isConstrained)
    }

    private func describeNetworkPath(_ path: Network.NWPath) -> String {
        var components: [String] = []
        switch path.status {
        case .satisfied:
            components.append("satisfied")
        case .unsatisfied:
            components.append("unsatisfied(\(path.unsatisfiedReason))")
        case .requiresConnection:
            components.append("requiresConnection")
        @unknown default:
            components.append("unknown")
        }
        if !path.availableInterfaces.isEmpty {
            components.append("interfaces=" + path.availableInterfaces.map { "\($0.name)#\($0.index)/\($0.type)" }.joined(separator: ","))
        }
        if !path.gateways.isEmpty {
            components.append("gateways=" + path.gateways.map { "\($0)" }.sorted().joined(separator: ","))
        }
        if path.supportsIPv4 {
            components.append("ipv4")
        }
        if path.supportsIPv6 {
            components.append("ipv6")
        }
        if path.supportsDNS {
            components.append("dns")
        }
        if path.isExpensive {
            components.append("expensive")
        }
        if path.isConstrained {
            components.append("constrained")
        }
        return components.joined(separator: " ")
    }

    public func closeDefaultInterfaceMonitor(_: InterfaceUpdateListenerRef?) throws {
        nwMonitor?.cancel()
        nwMonitor = nil
        lastNetworkPath = nil
    }

    public func getInterfaces() throws -> [HiddifyCore.NetworkInterface] {
        guard let nwMonitor else {
            throw NSError(domain: "ExtensionPlatformInterface", code: 0, userInfo: [NSLocalizedDescriptionKey: String(localized: "NWMonitor not started")])
        }
        let path = nwMonitor.currentPath
        if path.status == .unsatisfied {
            return []
        }
        return path.availableInterfaces.map { it -> HiddifyCore.NetworkInterface in
            let type: Int32
            switch it.type {
            case .wifi:
                type = InterfaceTypeWIFI
            case .cellular:
                type = InterfaceTypeCellular
            case .wiredEthernet:
                type = InterfaceTypeEthernet
            default:
                type = InterfaceTypeOther
            }
            return HiddifyCore.NetworkInterface(
                index: Int32(it.index), mtu: 0, name: it.name, addresses: [], flags: 0, type: type,
                dnsServer: [], dnsSearchDomain: [], gateway: [], metered: false
            )
        }
    }

    public func underNetworkExtension() -> Bool {
        true
    }

    // iOS and tvOS builds ship through the App Store (and TestFlight); sing-box then refuses `loopback_address`
    public func underAppStore() -> Bool {
        true
    }

    public func includeAllNetworks() -> Bool {
        #if os(tvOS)
            return false
        #else
            // the kill switch sets it on the VPN profile (VPNManager.applyKillSwitch)
            return tunnel.protocolConfiguration.includeAllNetworks || (tunnel.overridePreferences?.includeAllNetworks ?? false)
        #endif
    }

    public func clearDNSCache() {
        guard let networkSettings else {
            return
        }
        runBlocking {
            self.tunnel.reasserting = true
            defer { self.tunnel.reasserting = false }
            await withCheckedContinuation { continuation in
                self.tunnel.setTunnelNetworkSettings(nil) { _ in
                    continuation.resume()
                }
            }
            await withCheckedContinuation { continuation in
                self.tunnel.setTunnelNetworkSettings(networkSettings) { _ in
                    continuation.resume()
                }
            }
        }
    }

    public func readWIFIState() -> WIFIState {
        WIFIState(ssid: "", bssid: "")
    }

    func reset() {
        networkSettings = nil
        nwMonitor?.cancel()
        nwMonitor = nil
        lastNetworkPath = nil
    }

    public func sendNotification(_ notification: HiddifyCore.Notification) throws {
        #if !os(tvOS)
            let center = UNUserNotificationCenter.current()
            let content = UNMutableNotificationContent()
            content.title = notification.title
            content.subtitle = notification.subtitle
            content.body = notification.body
            if !notification.openURL.isEmpty {
                content.userInfo["OPEN_URL"] = notification.openURL
                content.categoryIdentifier = "OPEN_URL"
            }
            content.interruptionLevel = .active
            let request = UNNotificationRequest(identifier: notification.identifier, content: content, trigger: nil)
            try runBlocking {
                try await center.requestAuthorization(options: [.alert])
                try await center.add(request)
            }
        #endif
    }

    public func localDNSTransport() -> (any LocalDNSTransport)? {
        nil
    }

    public func systemCertificates() -> [String] {
        []
    }

    public func autoDetectInterfaceControl(_: Int32) throws {}

    // MARK: - not available in the packet tunnel extension

    private func notSupported(_ feature: String) -> NSError {
        NSError(domain: "ExtensionPlatformInterface", code: 0, userInfo: [NSLocalizedDescriptionKey: "\(feature) is not supported in the packet tunnel"])
    }

    public func usePlatformShell() -> Bool {
        false
    }

    public func checkPlatformShell() throws {
        throw notSupported("Platform shell")
    }

    public func lookupUser(_: String) throws -> PlatformUser {
        throw notSupported("User lookup")
    }

    public func openShellSession(_: PlatformUser, _: String, _: [String], _: String, _: Int32, _: Int32) throws -> (any ShellSession)? {
        throw notSupported("Shell session")
    }

    public func lookupSFTPServer() throws -> String {
        throw notSupported("SFTP server")
    }

    public func readSystemSSHHostKey() throws -> String {
        throw notSupported("System SSH host key")
    }

    public func usePlatformBridge() -> Bool {
        false
    }

    public func createBridge(_: BridgeOptions) throws -> (any BridgeSession)? {
        throw notSupported("Platform bridge")
    }

    public func usePlatformAutoRedirect() -> Bool {
        false
    }

    public func createAutoRedirect(_: Data, _: AutoRedirectHandlerRef?) throws -> (any AutoRedirectSession)? {
        throw notSupported("Auto redirect")
    }

    public func startNeighborMonitor(_: NeighborUpdateListenerRef?) throws {}

    public func closeNeighborMonitor(_: NeighborUpdateListenerRef?) throws {}

    public func registerMyInterface(_: String) {}

    public func cancelNotification(_ identifier: String, _: Int32) throws {
        #if !os(tvOS)
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            center.removeDeliveredNotifications(withIdentifiers: [identifier])
        #endif
    }

    public func tailscaleHostname() -> String {
        ProcessInfo.processInfo.hostName
    }
}
