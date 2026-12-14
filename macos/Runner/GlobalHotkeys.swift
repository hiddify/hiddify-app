import Carbon
import FlutterMacOS

/// Global hotkeys, channel `com.hiddify.app/hotkeys` (lib/features/hotkeys/).
///
/// Dart sends them all with `setHotkeys` ([{id, key, modifiers}]), replacing the previous ones,
/// and gets back the ids that could not be registered; a press is sent to Dart as `pressed` with
/// the id. Carbon's RegisterEventHotKey needs no accessibility permission and works in the sandbox.
final class GlobalHotkeys {
  private let channel: FlutterMethodChannel
  private var registered: [EventHotKeyRef] = []
  private var handler: EventHandlerRef?

  /// "HDFY": the signature of this app's hotkeys.
  private static let signature: OSType = 0x4844_4659

  /// The virtual keys (Carbon's kVK_*) by key name: where the key is on a US keyboard, whatever
  /// the layout.
  private static let keyCodes: [String: Int] = [
    "A": kVK_ANSI_A, "B": kVK_ANSI_B, "C": kVK_ANSI_C, "D": kVK_ANSI_D, "E": kVK_ANSI_E,
    "F": kVK_ANSI_F, "G": kVK_ANSI_G, "H": kVK_ANSI_H, "I": kVK_ANSI_I, "J": kVK_ANSI_J,
    "K": kVK_ANSI_K, "L": kVK_ANSI_L, "M": kVK_ANSI_M, "N": kVK_ANSI_N, "O": kVK_ANSI_O,
    "P": kVK_ANSI_P, "Q": kVK_ANSI_Q, "R": kVK_ANSI_R, "S": kVK_ANSI_S, "T": kVK_ANSI_T,
    "U": kVK_ANSI_U, "V": kVK_ANSI_V, "W": kVK_ANSI_W, "X": kVK_ANSI_X, "Y": kVK_ANSI_Y,
    "Z": kVK_ANSI_Z,
    "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3, "4": kVK_ANSI_4,
    "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8, "9": kVK_ANSI_9,
    "F1": kVK_F1, "F2": kVK_F2, "F3": kVK_F3, "F4": kVK_F4, "F5": kVK_F5, "F6": kVK_F6,
    "F7": kVK_F7, "F8": kVK_F8, "F9": kVK_F9, "F10": kVK_F10, "F11": kVK_F11, "F12": kVK_F12,
    "Space": kVK_Space,
  ]

  private static let modifierFlags: [String: Int] = [
    "ctrl": controlKey,
    "alt": optionKey,
    "shift": shiftKey,
    "meta": cmdKey,
  ]

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.hiddify.app/hotkeys", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard let self else {
        result(nil)
        return
      }
      switch call.method {
      case "setHotkeys":
        let hotkeys = call.arguments as? [[String: Any]] ?? []
        result(self.setHotkeys(hotkeys))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  deinit {
    unregisterAll()
    if let handler {
      RemoveEventHandler(handler)
    }
  }

  /// Registers [hotkeys], replacing the previous ones; returns the ids that failed.
  private func setHotkeys(_ hotkeys: [[String: Any]]) -> [Int] {
    unregisterAll()
    var failed: [Int] = []
    let ids = hotkeys.compactMap { $0["id"] as? Int }
    guard installHandler() else { return ids }
    for hotkey in hotkeys {
      guard let id = hotkey["id"] as? Int else { continue }
      let names = hotkey["modifiers"] as? [String] ?? []
      let modifiers = names.reduce(0) { $0 | (Self.modifierFlags[$1] ?? 0) }
      guard id >= 0, id <= Int(UInt32.max),
            let key = hotkey["key"] as? String,
            let keyCode = Self.keyCodes[key],
            modifiers != 0
      else {
        failed.append(id)
        continue
      }
      var ref: EventHotKeyRef?
      let hotKeyID = EventHotKeyID(signature: Self.signature, id: UInt32(id))
      // exclusive: fails when another app has registered the same combination
      let status = RegisterEventHotKey(
        UInt32(keyCode), UInt32(modifiers), hotKeyID, GetApplicationEventTarget(),
        OptionBits(kEventHotKeyExclusive), &ref)
      if status == noErr, let ref {
        registered.append(ref)
      } else {
        failed.append(id)
      }
    }
    return failed
  }

  private func unregisterAll() {
    for ref in registered {
      UnregisterEventHotKey(ref)
    }
    registered.removeAll()
  }

  /// Listens for kEventHotKeyPressed once; false when it can not.
  private func installHandler() -> Bool {
    if handler != nil { return true }
    var eventType = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let status = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, userData -> OSStatus in
        guard let event, let userData else { return OSStatus(eventNotHandledErr) }
        var hotKeyID = EventHotKeyID()
        let err = GetEventParameter(
          event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
          MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
        guard err == noErr, hotKeyID.signature == GlobalHotkeys.signature else {
          return OSStatus(eventNotHandledErr)
        }
        let hotkeys = Unmanaged<GlobalHotkeys>.fromOpaque(userData).takeUnretainedValue()
        hotkeys.pressed(Int(hotKeyID.id))
        return noErr
      },
      1, &eventType, Unmanaged.passUnretained(self).toOpaque(), &handler)
    return status == noErr
  }

  private func pressed(_ id: Int) {
    let send = { self.channel.invokeMethod("pressed", arguments: id) }
    if Thread.isMainThread {
      send()
    } else {
      DispatchQueue.main.async(execute: send)
    }
  }
}
