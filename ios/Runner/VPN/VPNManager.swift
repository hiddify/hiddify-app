//
//  VPNManager.swift
//  Runner
//
//  Created by GFWFighter on 7/25/1402 AP.
//

import Foundation
import Combine
import NetworkExtension

enum VPNManagerAlertType: String {
    case RequestVPNPermission
    case RequestNotificationPermission
    case EmptyConfiguration
    case StartCommandServer
    case CreateService
    case StartService
}

struct VPNManagerAlert {
    let alert: VPNManagerAlertType?
    let message: String?
}

class VPNManager: ObservableObject {
    private var cancelBag: Set<AnyCancellable> = []
    
    private var observer: NSObjectProtocol?
    private var manager = NEVPNManager.shared()
    private var loaded: Bool = false
    private var timer: Timer?
            
    static let shared: VPNManager = VPNManager()
        
    @Published private(set) var state: NEVPNStatus = .invalid
    @Published private(set) var alert: VPNManagerAlert = .init(alert: nil, message: nil)
    
    @Published private(set) var upload: Int64 = 0
    @Published private(set) var download: Int64 = 0
    @Published private(set) var elapsedTime: TimeInterval = 0
    
    private var _connectTime: Date?
    private var connectTime: Date? {
        set {
            UserDefaults(suiteName: FilePath.groupName)?.set(newValue?.timeIntervalSince1970, forKey: "SingBoxConnectTime")
            _connectTime = newValue
        }
        get {
            if let _connectTime {
                return _connectTime
            }
            guard let interval = UserDefaults(suiteName: FilePath.groupName)?.value(forKey: "SingBoxConnectTime") as? TimeInterval else {
                return nil
            }
            return Date(timeIntervalSince1970: interval)
        }
    }
    private var readingWS: Bool = false
    
    @Published var isConnectedToAnyVPN: Bool = false
    
    init() {
        observer = NotificationCenter.default.addObserver(forName: .NEVPNStatusDidChange, object: nil, queue: nil) { [weak self] notification in
            guard let self else { return }
            guard let connection = notification.object as? NEVPNConnection else { return }
            // Ignore other apps' VPN sessions; only mirror our loaded manager.
            guard connection === self.manager.connection else { return }
            self.state = connection.status
        }
        
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            updateStats()
            elapsedTime = -1 * (connectTime?.timeIntervalSinceNow ?? 0)
        }
    }
                
    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        timer?.invalidate()
    }
    
    func setup() async throws {
        // guard !loaded else { return }
        loaded = true
        do {
            try await loadVPNPreference()
        } catch {
            print(error.localizedDescription)
        }
    }
    
    private func loadVPNPreference() async throws {
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            if let manager = managers.first {
                self.manager = manager
                // After relaunch NEVPNStatusDidChange may not fire; read the live tunnel status.
                self.state = manager.connection.status
                return
            }
            let newManager = NETunnelProviderManager()
            let `protocol` = NETunnelProviderProtocol()
            `protocol`.providerBundleIdentifier = Bundle.main.baseBundleIdentifier + ".HiddifyPacketTunnel"
            `protocol`.serverAddress = "localhost"
            newManager.protocolConfiguration = `protocol`
            newManager.localizedDescription = "Hiddify"
            try await newManager.saveToPreferences()
            try await newManager.loadFromPreferences()
            self.manager = newManager
            self.state = newManager.connection.status
        } catch {
            print(error.localizedDescription)	
        }
    }
    
    private func enableVPNManager() async throws {
        manager.isEnabled = true
        applyOnDemand(VPNConfig.shared.alwaysOn)
        applyKillSwitch()

        do {
            try await manager.saveToPreferences()
            try await manager.loadFromPreferences()
        } catch {
            print(error.localizedDescription)
        }
    }
    
    /// The kill switch, the way Apple provides one to a VPN app: with includeAllNetworks, iOS sends
    /// all traffic into the tunnel and drops it while the tunnel is down, until the user
    /// disconnects; excludeLocalNetworks lets the local network through when the user allows it.
    /// iOS still leaves Apple's push notifications (APNs) out, unless excludeAPNs is off (16.4+).
    /// The settings are the app's own (ConfigOptions.killSwitch*), which Flutter's
    /// shared_preferences keeps in the standard user defaults with a "flutter." prefix.
    private func applyKillSwitch() {
        let defaults = UserDefaults.standard
        applyKillSwitch(
            on: defaults.object(forKey: "flutter.kill-switch") as? Bool ?? false,
            allowLan: defaults.object(forKey: "flutter.kill-switch-allow-lan") as? Bool ?? true,
            applePush: defaults.object(forKey: "flutter.kill-switch-apple-push") as? Bool ?? false
        )
    }

    private func applyKillSwitch(on: Bool, allowLan: Bool, applePush: Bool) {
        guard let proto = manager.protocolConfiguration else { return }
        proto.includeAllNetworks = on
        proto.excludeLocalNetworks = on && allowLan
        if #available(iOS 16.4, *) {
            proto.excludeAPNs = !(on && applePush)
        }
    }

    /// The user turned the kill switch on or off: the saved profile follows at once. Off, iOS stops
    /// holding the traffic back for a tunnel that is down (a crashed extension that On-Demand keeps
    /// trying to bring back), instead of only from the next connect.
    func setKillSwitch(on: Bool, allowLan: Bool, applePush: Bool) async {
        guard loaded else { return }
        applyKillSwitch(on: on, allowLan: allowLan, applePush: applePush)
        do {
            try await manager.saveToPreferences()
        } catch {
            print(error.localizedDescription)
        }
    }

    /// Always-on is iOS On-Demand with a rule that connects on any network. It is turned on
    /// only by connect, and disconnect() turns it off, so the system never brings the tunnel
    /// back after the user stopped it.
    private func applyOnDemand(_ on: Bool) {
        if on {
            let rule = NEOnDemandRuleConnect()
            rule.interfaceTypeMatch = .any
            rule.probeURL = URL(string: "http://captive.apple.com")
            manager.onDemandRules = [rule]
        } else {
            manager.onDemandRules = []
        }
        manager.isOnDemandEnabled = on
    }

    func setAlwaysOn(_ on: Bool) async {
        VPNConfig.shared.alwaysOn = on
        guard loaded, manager.isOnDemandEnabled != on else { return }
        // Turning it on while disconnected waits for the next connect: On-Demand would
        // start the tunnel right away, without the user asking to connect.
        if on && state != .connected && state != .connecting && state != .reasserting { return }
        applyOnDemand(on)
        do {
            try await manager.saveToPreferences()
        } catch {
            print(error.localizedDescription)
        }
    }

    @MainActor private func set(upload: Int64, download: Int64) {
        self.upload = upload
        self.download = download
    }
    
    var isAnyVPNConnected: Bool {
        guard let cfDict = CFNetworkCopySystemProxySettings() else { return false }
        let nsDict = cfDict.takeRetainedValue() as NSDictionary
        guard let keys = nsDict["__SCOPED__"] as? NSDictionary else {
            return false
        }
        for key: String in keys.allKeys as! [String] {
            if key == "tap" || key == "tun" || key == "ppp" || key == "ipsec" || key == "ipsec0" {
                return true
            } else if key.starts(with: "utun") {
                return true
            }
        }
        return false
    }
    
    func reset() {
        loaded = false
        if state != .disconnected && state != .invalid {
            disconnect()
        }
        $state.filter { $0 == .disconnected || $0 == .invalid }.first().sink { [weak self] _ in
            Task { [weak self] () in
                self?.manager = .shared()
                do {
                    let managers = try await NETunnelProviderManager.loadAllFromPreferences()
                    for manager in managers ?? [] {
                        try await manager.removeFromPreferences()
                    }
                    try await self?.loadVPNPreference()
                } catch {
                    print(error.localizedDescription)
                }
            }
        }.store(in: &cancelBag)
        
    }
    
    
    private func updateStats() {
        let isAnyVPNConnected = self.isAnyVPNConnected
        if isConnectedToAnyVPN != isAnyVPNConnected {
            isConnectedToAnyVPN = isAnyVPNConnected
        }
        guard state == .connected else { return }
        guard let connection = manager.connection as? NETunnelProviderSession else { return }
        do {
            try connection.sendProviderMessage("stats".data(using: .utf8)!) { [weak self] response in
                guard
                    let response,
                    let response = String(data: response, encoding: .utf8)
                else { return }
                let responseComponents = response.components(separatedBy: ",")
                guard
                    responseComponents.count == 2,
                    let upload = Int64(responseComponents[0]),
                    let download = Int64(responseComponents[1])
                else { return }
                Task { [upload, download, weak self] () in
                    await self?.set(upload: upload, download: download)
                }
            }
        } catch {
            print(error.localizedDescription)
        }
    }
    
    func connect(with config: String, grpcServiceModePort: Int, disableMemoryLimit: Bool = false) async throws {
        
        await set(upload: 0, download: 0)
//        guard state == .disconnected else { return }
        do {
            try await enableVPNManager()
            let options: [String: NSObject] = [
                "Config": config as NSString,
                "GrpcServiceModePort": NSNumber(value: grpcServiceModePort),
                "DisableMemoryLimit": (disableMemoryLimit ? "YES" : "NO") as NSString,
            ]
            try manager.connection.startVPNTunnel(options: options)
            
        } catch {
            print(error.localizedDescription)
        }
        connectTime = .now
    }
    
    func disconnect() {
        if manager.isOnDemandEnabled {
            manager.isOnDemandEnabled = false
            manager.onDemandRules = []
            
            manager.saveToPreferences { error in
                if let error = error {
                    print("save error:", error)
                    return
                }
            }
        }

//        guard state == .connected else { return }
        manager.connection.stopVPNTunnel()
    }

    /// Status map matching StatusEventHandler / Dart `CoreStatus.fromEvent`.
    func statusPayload() -> [String: String] {
        switch state {
        case .reasserting, .connecting:
            return ["status": "Starting"]
        case .connected:
            return ["status": "Started"]
        case .disconnecting:
            return ["status": "Stopping"]
        case .disconnected, .invalid:
            return ["status": "Stopped"]
        @unknown default:
            return ["status": "Stopped"]
        }
    }

}
