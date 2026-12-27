//
//  PacketTunnelProvider.swift
//  SingBoxPacketTunnel
//
//  Created by GFWFighter on 7/24/1402 AP.
//

import NetworkExtension

class PacketTunnelProvider: ExtensionProvider {

    private var upload: Int64 = 0
    private var download: Int64 = 0
    // private var trafficLock: NSLock = NSLock()
    
    // var trafficReader: TrafficReader!
    
    override func startTunnel(options: [String : NSObject]?) async throws {
//    override func startTunnel(options: [String : NSObject]?, completionHandler: @escaping (Error?) -> Void) {

        NSLog("H?C1")
        WidgetShared.forgetConnection()
        do {
            try await super.startTunnel(options: options)
        } catch {
            WidgetShared.saveServiceStatus("stopped")
            throw error
        }
        // the home screen widget follows the tunnel, also while the app does not run
        WidgetShared.saveServiceStatus("started")
        /*trafficReader = TrafficReader { [unowned self] traffic in
            trafficLock.lock()
            upload += traffic.up
            download += traffic.down
            trafficLock.unlock()
        }*/
    }
    
    override func stopTunnel(with reason: NEProviderStopReason) async {
        await super.stopTunnel(with: reason)
        WidgetShared.saveServiceStatus("stopped")
    }

    override func handleAppMessage(_ messageData: Data) async -> Data? {
        
        let message = String(data: messageData, encoding: .utf8)
//        NSLog("H?C2"+message??"")
        switch message {
        case "stats":
            return "\(upload),\(download)".data(using: .utf8)!
        default:
            return nil
        }
    }
}
