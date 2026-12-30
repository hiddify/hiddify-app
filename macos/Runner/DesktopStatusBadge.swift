import AppKit

/// The Dock icon tells the connection's status by the color of its logo (DesktopBadgeStatus in Dart).
/// - none: disconnected — the real app icon
/// - pending: on the way, or connected with no proxy that answers — amber
/// - ok: connected with a valid ping — green
/// - error: the connection failed — red
enum DesktopStatusBadge {
  private static var cleanIcon: NSImage?

  static func setStatus(_ status: String) {
    // Dock updates must run on the main thread; invokeMethod already does, but
    // stay explicit so a background caller cannot leave a stale green mark.
    let apply = {
      NSApp.dockTile.badgeLabel = nil
      // Drop any custom dockTile contentView from older builds.
      NSApp.dockTile.contentView = nil

      switch status {
      case "ok":
        NSApp.applicationIconImage = icon(status, red: 0x44, green: 0xA3, blue: 0x34)
      case "pending":
        NSApp.applicationIconImage = icon(status, red: 0xDD, green: 0x85, blue: 0x00)
      case "error":
        NSApp.applicationIconImage = icon(status, red: 0xE5, green: 0x48, blue: 0x4D)
      default:
        // nil restores the bundle AppIcon — assigning a cached copy often leaves
        // the previous (green) Dock image on macOS.
        NSApp.applicationIconImage = nil
      }
      NSApp.dockTile.display()
    }

    if Thread.isMainThread {
      apply()
    } else {
      DispatchQueue.main.async(execute: apply)
    }
  }

  /// Back-compat for older Dart that only knew connected/disconnected.
  static func setConnected(_ connected: Bool) {
    setStatus(connected ? "ok" : "none")
  }

  /// Unmarked app icon from the bundle (never a previously drawn badge).
  private static func baseIcon() -> NSImage {
    if let cleanIcon {
      return cleanIcon
    }
    // Prefer the named application icon; fall back to whatever is currently set
    // only before we have ever drawn a mark.
    let named = NSImage(named: NSImage.applicationIconName)
    let icon = named ?? NSApp.applicationIconImage ?? NSImage(size: NSSize(width: 128, height: 128))
    cleanIcon = icon.copy() as? NSImage ?? icon
    return cleanIcon!
  }

  private static var icons: [String: NSImage] = [:]

  /// The app icon with its logo in this color instead of blue. The rest, white and the grays of its
  /// shading, stays as it is. It has 512 pixels, twice what the largest Dock shows on a Retina
  /// screen, whichever screen the app is on.
  private static func icon(_ status: String, red: Double, green: Double, blue: Double) -> NSImage {
    if let icon = icons[status] {
      return icon
    }
    let pixels = 512
    let base = baseIcon()
    guard
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let data = context.data
    else {
      return base
    }
    context.interpolationQuality = .high
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    base.draw(
      in: NSRect(x: 0, y: 0, width: pixels, height: pixels), from: .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()

    // How blue a pixel is, 0 for a gray and 1 for the logo (#455FE9), tells how much it gets of the
    // change to the new color, so the logo's soft edges blend as before.
    let logo = (red: 69.0, green: 95.0, blue: 233.0)
    let bytes = data.assumingMemoryBound(to: UInt8.self)
    for y in 0..<pixels {
      for x in 0..<pixels {
        let pixel = bytes + y * context.bytesPerRow + x * 4
        let blueness = (Double(pixel[2]) - Double(pixel[0])) / (logo.blue - logo.red)
        if blueness <= 0 { continue }
        // the colors are multiplied by alpha, so none is above it
        let alpha = Double(pixel[3])
        pixel[0] = UInt8(min(max(Double(pixel[0]) + blueness * (red - logo.red), 0), alpha))
        pixel[1] = UInt8(min(max(Double(pixel[1]) + blueness * (green - logo.green), 0), alpha))
        pixel[2] = UInt8(min(max(Double(pixel[2]) + blueness * (blue - logo.blue), 0), alpha))
      }
    }
    guard let image = context.makeImage() else {
      return base
    }
    let icon = NSImage(cgImage: image, size: NSSize(width: 128, height: 128))
    icons[status] = icon
    return icon
  }
}
