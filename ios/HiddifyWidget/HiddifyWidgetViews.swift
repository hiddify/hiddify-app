//
//  HiddifyWidgetViews.swift
//  HiddifyWidget
//
//  The widget's faces, one per size, laid out as the app's home page: the profile on top, the
//  Hi button in the middle (a tap connects or disconnects), the state and the ping under it, and
//  the active proxy at the bottom. Static views only: nothing animates or updates by itself, the
//  system draws them once per timeline reload.
//

import SwiftUI

// MARK: - Data

/// What a widget shows: the app's snapshot, with fallbacks for a widget added before the app ran.
struct WidgetData {
    var snapshot: WidgetSnapshot

    /// off, connecting, disconnecting, waiting, error, on
    var status: String { snapshot.status ?? "off" }
    var running: Bool { ["on", "waiting", "error"].contains(status) }
    var busy: Bool { status == "connecting" || status == "disconnecting" }
    var rtl: Bool { snapshot.rtl ?? false }

    func label(_ key: String) -> String { snapshot.l?[key] ?? Self.defaultLabels[key] ?? key }

    var statusText: String {
        if let text = snapshot.statusText, !text.isEmpty { return text }
        return label(["off", "connecting", "disconnecting"].contains(status) ? status : "on")
    }

    var profile: String? { snapshot.profile }
    var proxy: String? { snapshot.proxy }
    var proxyFaded: Bool { snapshot.proxyStale ?? false }

    /// The line over the proxy's name, as the app's proxy card: "VLESS · REALITY · Lowest ping".
    var proxyDetail: String? {
        let parts = [snapshot.type, snapshot.group].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The delay shown: only while the core runs and once it was measured.
    var ping: Int? {
        guard running, let ping = snapshot.ping, ping > 0 else { return nil }
        return ping
    }

    var pingTimeout: Bool { (ping ?? 0) >= 65000 }

    var pingColor: Color {
        guard let ping else { return .secondary }
        if pingTimeout || ping >= 1500 { return Palette.bad }
        return ping >= 800 ? Palette.mid : Palette.good
    }

    /// The Hi mark's color, as the app's connect button.
    var look: Palette.Look {
        switch status {
        case "on": return pingTimeout ? .degraded : .on
        case "error": return .error
        case "waiting": return .degraded
        case "connecting", "disconnecting": return .busy
        default: return .off
        }
    }

    /// What a tap on the Hi button does.
    var actionText: String { label(running || busy ? "disconnect" : "connect") }

    // taps, handled by lib/features/home_widget/home_widget_links.dart
    var homeURL: URL { Self.link("home") }
    var toggleURL: URL { profile == nil ? Self.link("add") : Self.link(running || busy ? "disconnect" : "connect") }
    var profilesURL: URL { Self.link(profile == nil ? "add" : "profiles") }
    var proxiesURL: URL { Self.link("proxies") }
    /// The 2x2's only tap before iOS 17, the toggle; from 17 its Hi button toggles and the rest
    /// opens the app.
    var smallFaceURL: URL {
        if #available(iOS 17.0, *), profile != nil { return homeURL }
        return toggleURL
    }

    private static func link(_ action: String) -> URL { URL(string: "hiddify://widget/\(action)")! }

    private static let defaultLabels = [
        "off": "Tap to connect",
        "connecting": "Connecting…",
        "disconnecting": "Disconnecting…",
        "on": "Connected",
        "profile": "Profile",
        "proxy": "Active proxy",
        "connect": "Connect",
        "disconnect": "Disconnect",
        "timeout": "Timeout",
        "insecure": "Not secure",
        "addProfile": "Add profile",
        "ping": "Ping",
    ]

    /// For the widget gallery and the placeholder.
    static let sample: WidgetData = {
        var s = WidgetSnapshot()
        s.status = "on"
        s.statusText = "Connected"
        s.ping = 86
        s.profile = "Hiddify Free"
        s.proxy = "Frankfurt · Fast"
        s.flag = "🇩🇪"
        s.type = "VLESS · XHTTP · REALITY"
        s.usage = 0.38
        s.usageText = "11.4 GiB / 30 GiB"
        s.remainText = "18 days remaining"
        return WidgetData(snapshot: s)
    }()
}

// MARK: - Look

/// The app's colors (lib/core/theme, ConnectionButton): its Material scheme from the brand blue,
/// and the colors of the Hi mark on the connect button.
enum Palette {
    static let brand = Color(hex: 0x455FE9)
    static let good = Color(hex: 0x2EAD4B)
    static let mid = Color(hex: 0xF29D0C)
    static let bad = Color(hex: 0xE5484D)

    enum Look {
        case off, busy, on, degraded, error

        /// top and bottom of the mark: the app lights its mark from above
        var colors: [Color] {
            switch self {
            case .off: return [Color(hex: 0x4A4D8B), Color(hex: 0x4A4D8B)]
            case .busy: return [Color(hex: 0x5B74F2), Color(hex: 0x455FE9)]
            case .on: return [Color(hex: 0x5DBB4F), Color(hex: 0x3E9A33)]
            case .degraded: return [Color(hex: 0xEDB650), Color(hex: 0xE3A63A)]
            case .error: return [Color(hex: 0xF26B70), Color(hex: 0xE53935)]
            }
        }
    }

    static func surface(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x121318) : Color(hex: 0xFBF8FF) }
    static func card(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x1F1F25) : .white }
    static func outline(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x90909A) : Color(hex: 0x767680) }
    static func pill(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x292A2F) : Color(hex: 0xEFEDF4) }
    static func primary(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0xBAC3FF) : Color(hex: 0x4A57A9) }
    static func track(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x3A4596).opacity(0.6) : Color(hex: 0xDDE1FF) }
    /// The button's face: white in both themes, as in the app.
    static let face = Color(hex: 0xFDFDFE)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

// MARK: - Font

private struct WidgetPersianKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The app shows Persian in Shabnam (AppLocaleX.preferredFontFamily): the widget does too.
    var widgetPersian: Bool {
        get { self[WidgetPersianKey.self] }
        set { self[WidgetPersianKey.self] = newValue }
    }
}

/// The app's font at [size]: Shabnam for Persian, the system's otherwise. Shabnam has Persian
/// letters and digits only; Latin falls back to the system's, as in the app.
private struct WidgetFont: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight
    @Environment(\.widgetPersian) private var persian

    func body(content: Content) -> some View {
        content.font(persian ? .custom("Shabnam FD-WOL", size: size * 1.04).weight(weight) : .system(size: size, weight: weight))
    }
}

extension View {
    /// A changed text fades into the new one when the widget redraws (iOS 16 and up).
    @ViewBuilder func fadesOnChange() -> some View {
        if #available(iOS 16.0, *) {
            contentTransition(.opacity)
        } else {
            self
        }
    }

    func wfont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> some View {
        modifier(WidgetFont(size: size, weight: weight))
    }
}

// MARK: - Pieces

/// A tap target that opens the app at [destination]. Drawn as its label alone when the faces are
/// rendered to images for review (WIDGET_RENDER), where a Link draws nothing.
struct WidgetLink<Label: View>: View {
    let destination: URL
    @ViewBuilder let label: () -> Label

    var body: some View {
        #if WIDGET_RENDER
        label()
        #else
        Link(destination: destination, label: label)
        #endif
    }
}

/// The Hi button's tap target. From iOS 17 it connects or disconnects in the widget itself
/// (ToggleVPNIntent) and the app stays closed; before, and with no profile yet, it opens the app.
struct WidgetToggle<Label: View>: View {
    let data: WidgetData
    @ViewBuilder let label: () -> Label

    var body: some View {
        #if WIDGET_RENDER
        label()
        #else
        if #available(iOS 17.0, *), data.profile != nil {
            // no invalidatableContent() on the label: on iOS 26 a tap on content so marked is not
            // the button's, it falls through to the face's widgetURL and opens the app. The tap
            // still shows at once: the intent writes "connecting" or "disconnecting" and reloads.
            Button(intent: ToggleVPNIntent()) { label() }.buttonStyle(.plain)
        } else {
            Link(destination: data.toggleURL, label: label)
        }
        #endif
    }
}

/// The app's connect button, small: a white raised disc with the Hi mark in the state's color.
struct HiButton: View {
    let look: Palette.Look
    let size: CGFloat
    /// Shows the chain hop's badge on the rim, as the app's button.
    var chain: WidgetData? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Palette.face, Color(hex: 0xF1F1F4)], startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(scheme == .dark ? 0.55 : 0.16), radius: size * 0.09, y: size * 0.04)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.05), lineWidth: 0.5))
            HiddifyLogo(style: AnyShapeStyle(LinearGradient(colors: look.colors, startPoint: .top, endPoint: .bottom)))
                .frame(width: size * 0.5, height: size * 0.5)
        }
        .frame(width: size, height: size)
        .overlay {
            // while it connects or disconnects, an open ring round the button in the busy blue:
            // the tap was taken. A widget draws no running animation; the ring goes, with the
            // system's transition, when the tunnel is up or down.
            if look == .busy {
                Circle()
                    .trim(from: 0, to: 0.72)
                    .stroke(Palette.Look.busy.colors.last ?? .blue, style: StrokeStyle(lineWidth: max(2, size * 0.045), lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(-size * 0.07)
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .topLeading) {
            // on the rim at the top left, half on the button, as in the app
            if let chain {
                let badge = size * 0.36
                ChainBadge(data: chain, size: badge)
                    .offset(x: size * 0.146 - badge / 2, y: size * 0.146 - badge / 2)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The state, as under the app's button.
struct StatusText: View {
    let data: WidgetData
    var size: CGFloat = 15

    var body: some View {
        Text(data.statusText)
            .fadesOnChange()
            .wfont(size, .semibold)
            .foregroundColor(.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
    }
}

/// The ping in its pill, as the app's: a Wi-Fi mark and the delay. Nothing while there is none.
struct PingPill: View {
    let data: WidgetData
    var compact = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if let ping = data.ping {
            HStack(spacing: compact ? 4 : 6) {
                Image(systemName: data.pingTimeout ? "wifi.exclamationmark" : "wifi")
                    .wfont(compact ? 10 : 12, .semibold)
                    .foregroundColor(data.pingColor)
                if data.pingTimeout {
                    Text(data.label("timeout")).wfont(compact ? 11 : 13, .semibold)
                } else {
                    (Text(verbatim: "\(ping)").font(.system(size: compact ? 11 : 13, weight: .semibold))
                        + Text(verbatim: " ms").font(.system(size: compact ? 10 : 12)).foregroundColor(.secondary))
                        .monospacedDigit()
                }
            }
            .foregroundColor(.primary)
            .lineLimit(1)
            // shrinks before it cuts the number: a narrow column never shows "8…"
            .minimumScaleFactor(0.7)
            .padding(.horizontal, compact ? 8 : 12)
            .padding(.vertical, compact ? 3 : 5)
            .background(Capsule().fill(Palette.pill(scheme)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(data.label("ping")) \(data.pingTimeout ? data.label("timeout") : "\(ping) ms")")
        }
    }
}

/// The profile, as the app's profile card: outlined, the name with the drop-down mark, then the
/// subscription's use when there is room.
struct ProfileCard: View {
    let data: WidgetData
    var showUsage = true
    var compact = false
    /// Takes the height it is given, its content centered: the 4x2's cards share its height.
    var fill = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let warn = data.snapshot.subWarn ?? false
        VStack(alignment: .leading, spacing: compact ? 4 : 7) {
            HStack(spacing: 6) {
                if data.profile == nil {
                    Image(systemName: "plus").wfont(compact ? 12 : 14, .semibold)
                }
                Text(data.profile ?? data.label("addProfile"))
                    .wfont(compact ? 13 : 16, .medium)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "arrowtriangle.down.fill")
                    .wfont(compact ? 7 : 8)
                    .foregroundColor(.primary.opacity(0.8))
            }
            .foregroundColor(.primary)
            if showUsage, data.profile != nil, let usageText = data.snapshot.usageText {
                if let usage = data.snapshot.usage {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.track(scheme))
                            Capsule()
                                .fill(warn ? Palette.bad : Palette.primary(scheme))
                                .frame(width: max(4, geo.size.width * min(max(usage, 0), 1)))
                        }
                    }
                    .frame(height: 4)
                }
                HStack {
                    Text(usageText).environment(\.layoutDirection, .leftToRight)
                    Spacer(minLength: 6)
                    Text(data.snapshot.remainText ?? "").foregroundColor(warn ? Palette.bad : .primary.opacity(0.8))
                }
                .wfont(11)
                .foregroundColor(.primary.opacity(0.8))
                .lineLimit(1)
            }
        }
        .padding(.horizontal, compact ? 10 : 14)
        .padding(.vertical, compact ? 7 : 10)
        .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: compact ? 14 : 18, style: .continuous).fill(Palette.surface(scheme)))
        .overlay(RoundedRectangle(cornerRadius: compact ? 14 : 18, style: .continuous).strokeBorder(Palette.outline(scheme), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(data.label("profile")): \(data.profile ?? data.label("addProfile"))")
    }
}

/// The active proxy, as the app's proxy card: raised, the flag, the type over the name, and the
/// mark that it opens the list. With a chain, the hop's row joins it as in the app: the unblocker
/// above the server (the server dials through it), extra security below (it dials through the
/// server). The 4x2 has room only to name the hop over the server.
struct ProxyCard: View {
    let data: WidgetData
    var compact = false
    var fill = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let unblocker = data.snapshot.chain == "unblocker"
        let hopRow = data.snapshot.chain != nil
        VStack(spacing: 0) {
            if hopRow && unblocker { HopRow(data: data, compact: compact) }
            server
                .frame(maxHeight: fill ? .infinity : nil)
            if hopRow && !unblocker { HopRow(data: data, compact: compact) }
        }
        .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil, alignment: .leading)
        .background(Palette.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: compact ? 14 : 16, style: .continuous))
        .background(
            RoundedRectangle(cornerRadius: compact ? 14 : 16, style: .continuous)
                .fill(Palette.card(scheme))
                .shadow(color: .black.opacity(scheme == .dark ? 0.4 : 0.10), radius: 4, y: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(data.label("proxy")): \(data.proxy ?? "—")")
    }

    private var server: some View {
        HStack(spacing: compact ? 8 : 12) {
            Group {
                if let flag = data.snapshot.flag {
                    Text(flag).wfont(compact ? 20 : 26)
                } else {
                    Image(systemName: "globe")
                        .wfont(compact ? 16 : 20, .medium)
                        .foregroundColor(Palette.primary(scheme))
                }
            }
            .frame(width: compact ? 24 : 32)
            VStack(alignment: .leading, spacing: 2) {
                if !compact, data.proxyDetail != nil || data.snapshot.insecure == true {
                    HStack(spacing: 5) {
                        if data.snapshot.insecure == true {
                            Label(data.label("insecure"), systemImage: "lock.open.fill")
                                .wfont(10, .semibold)
                                .foregroundColor(Palette.bad)
                                .lineLimit(1)
                                .fixedSize()
                        }
                        if let detail = data.proxyDetail {
                            Text(detail)
                                .wfont(12, .medium)
                                .foregroundColor(Palette.primary(scheme))
                                .lineLimit(1)
                        }
                    }
                } else if compact && data.snapshot.chain == nil {
                    // with a chain the hop's row says the rest
                    Text(data.label("proxy"))
                        .wfont(10.5, .medium)
                        .foregroundColor(Palette.primary(scheme))
                        .lineLimit(1)
                }
                Text(data.proxy ?? "—")
                    .wfont(compact ? 13 : 15, .medium)
                    .foregroundColor(.primary)
                    .opacity(data.proxyFaded || data.proxy == nil ? 0.55 : 1)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.forward")
                .wfont(compact ? 12 : 14, .semibold)
                .foregroundColor(.primary.opacity(0.7))
        }
        .padding(.horizontal, compact ? 10 : 14)
        .padding(.vertical, compact ? 7 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The chain hop's row on the proxy card, as the app's: on its chain's tint, the hop's flag and
/// half hidden IP, and its name in a pill.
struct HopRow: View {
    let data: WidgetData
    var compact = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let tint = data.chainTint(scheme)
        HStack(spacing: compact ? 8 : 12) {
            Group {
                if let flag = data.snapshot.chainFlag {
                    Text(flag).wfont(compact ? 15 : 20)
                } else {
                    Image(systemName: "point.3.connected.trianglepath.dotted").wfont(compact ? 11 : 14, .medium).foregroundColor(tint)
                }
            }
            .frame(width: compact ? 24 : 32)
            // the 4x2 has room for the flag and the name; the IP waits for the 4x4
            if !compact, let ip = data.snapshot.chainIp {
                Text(ip).wfont(compact ? 11 : 13, .medium).foregroundColor(tint).lineLimit(1).environment(\.layoutDirection, .leftToRight)
            }
            Spacer(minLength: 4)
            if let symbol = data.chainSymbol {
                HStack(spacing: compact ? 3 : 5) {
                    Image(systemName: symbol).wfont(compact ? 9.5 : 11, .semibold)
                    Text(data.snapshot.chainName ?? "").wfont(compact ? 10.5 : 12, .semibold).lineLimit(1)
                }
                .foregroundColor(tint)
                .padding(.horizontal, compact ? 7 : 10)
                .padding(.vertical, compact ? 2 : 4)
                .background(Capsule().fill(tint.opacity(0.16)))
                .fixedSize()
            }
        }
        .padding(.leading, compact ? 10 : 14)
        .padding(.trailing, compact ? 8 : 10)
        .padding(.vertical, compact ? 3 : 6)
        .frame(maxWidth: .infinity)
        .background(tint.opacity(scheme == .dark ? 0.14 : 0.10))
    }
}

/// The chain hop's look, as the app's badge (ChainType.colors, _ChainBadge): extra security a
/// shield in green, the unblocker a door in orange; red when it failed, grey while it waits.
extension WidgetData {
    var chainSymbol: String? {
        guard let chain = snapshot.chain else { return nil }
        let state = snapshot.chainState ?? "off"
        if chain == "unblocker" {
            return state == "on" || state == "connecting" ? "door.left.hand.open" : "door.left.hand.closed"
        }
        switch state {
        case "on": return "checkmark.shield.fill"
        case "failed": return "xmark.shield.fill"
        default: return "shield.fill"
        }
    }

    /// The hop's text and tint: its chain's color, readable on the card in both themes.
    func chainTint(_ scheme: ColorScheme) -> Color {
        switch snapshot.chainState ?? "off" {
        case "failed": return Palette.bad
        case "waiting", "off": return Color(hex: scheme == .dark ? 0xA9A9B4 : 0x77777F)
        default:
            if snapshot.chain == "unblocker" { return Color(hex: scheme == .dark ? 0xFFA25E : 0xE06A1B) }
            return Color(hex: scheme == .dark ? 0x6FDC9B : 0x23955A)
        }
    }

    var chainColors: [Color] {
        switch snapshot.chainState ?? "off" {
        case "failed": return [Color(hex: 0xFF6B6B), Color(hex: 0xE5484D)]
        case "waiting", "off": return [Color(hex: 0xA3A3AD), Color(hex: 0x8E8E99)]
        default:
            return snapshot.chain == "unblocker"
                ? [Color(hex: 0xFF8A3D), Color(hex: 0xFFB347)]
                : [Color(hex: 0x5BD68A), Color(hex: 0x3CC8E0)]
        }
    }
}

/// The chain hop on the Hi button: its glyph on a white seal.
struct ChainBadge: View {
    let data: WidgetData
    let size: CGFloat

    var body: some View {
        if let symbol = data.chainSymbol {
            ZStack {
                Circle()
                    .fill(Palette.face)
                    .shadow(color: data.chainColors[0].opacity(0.45), radius: size * 0.18)
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                Image(systemName: symbol)
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(LinearGradient(colors: data.chainColors, startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .frame(width: size, height: size)
        }
    }
}

// MARK: - Faces

/// 2x2: the profile, the Hi button with the state and ping, the proxy. iOS gives a small widget
/// one tap target: it connects or disconnects, as the button.
struct SmallFace: View {
    let data: WidgetData

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text(data.profile ?? data.label("addProfile"))
                    .wfont(12, .medium)
                    .lineLimit(1)
                Image(systemName: "arrowtriangle.down.fill").wfont(6).opacity(0.7)
            }
            .foregroundColor(.primary)
            Spacer(minLength: 4)
            WidgetToggle(data: data) {
                VStack(spacing: 0) {
                    HiButton(look: data.look, size: 62, chain: data)
                    Spacer(minLength: 4)
                    // a 2x2 has no room for the state and the ping side by side: either was cut to
                    // "Conn…" or "8…". Once there is a ping the button's color says the state, so
                    // the ping takes its place.
                    if data.ping != nil {
                        PingPill(data: data, compact: true)
                    } else {
                        StatusText(data: data, size: 13)
                    }
                }
            }
            .accessibilityLabel("\(data.actionText), \(data.statusText)")
            if let proxy = data.proxy {
                HStack(spacing: 3) {
                    if let flag = data.snapshot.flag { Text(flag) }
                    Text(proxy).opacity(data.proxyFaded ? 0.55 : 1)
                }
                .wfont(11)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 4x2: the Hi button with the state and ping on the start side; the profile on top and the proxy
/// below it on the end side, each opening its list in the app.
struct MediumFace: View {
    let data: WidgetData

    var body: some View {
        HStack(spacing: 12) {
            WidgetToggle(data: data) {
                VStack(spacing: 6) {
                    HiButton(look: data.look, size: 70, chain: data)
                    StatusText(data: data, size: 13)
                    PingPill(data: data, compact: true)
                }
                .frame(width: 104)
                .frame(maxHeight: .infinity)
            }
            .accessibilityLabel("\(data.actionText), \(data.statusText)")
            VStack(spacing: 8) {
                WidgetLink(destination: data.profilesURL) {
                    ProfileCard(data: data, compact: true, fill: true)
                }
                WidgetLink(destination: data.proxiesURL) {
                    ProxyCard(data: data, compact: true, fill: true)
                }
            }
        }
    }
}

/// 4x4: the app's home page: the profile with its subscription on top, the Hi button in the
/// middle with the state and the ping under it, as in the app, and the proxy at the bottom.
struct LargeFace: View {
    let data: WidgetData

    var body: some View {
        VStack(spacing: 0) {
            WidgetLink(destination: data.profilesURL) { ProfileCard(data: data) }
            Spacer(minLength: 6)
            WidgetToggle(data: data) {
                VStack(spacing: 7) {
                    HiButton(look: data.look, size: 100, chain: data)
                    StatusText(data: data, size: 16)
                    PingPill(data: data)
                }
            }
            .accessibilityLabel("\(data.actionText), \(data.statusText)")
            Spacer(minLength: 6)
            WidgetLink(destination: data.proxiesURL) { ProxyCard(data: data) }
        }
    }
}

// MARK: - Lock screen

/// Round: the Hi mark and the ping.
struct CircularFace: View {
    let data: WidgetData

    var body: some View {
        VStack(spacing: 1) {
            HiddifyLogo(style: AnyShapeStyle(Color.primary)).frame(width: 20, height: 20).opacity(data.running ? 1 : 0.5)
            if let ping = data.ping, !data.pingTimeout {
                Text(verbatim: "\(ping)").wfont(12, .bold).monospacedDigit()
                Text(verbatim: "ms").wfont(8, .semibold).opacity(0.8)
            } else {
                Text(verbatim: "—").wfont(10, .semibold).opacity(0.8)
            }
        }
    }
}

/// The state with the Hi mark, then the proxy and the ping.
struct RectangularFace: View {
    let data: WidgetData

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 5) {
                HiddifyLogo(style: AnyShapeStyle(Color.primary)).frame(width: 14, height: 14)
                Text(data.statusText).lineLimit(1)
            }
            .wfont(15, .bold)
            Text([data.snapshot.flag, data.proxy ?? data.profile].compactMap { $0 }.joined(separator: " "))
                .wfont(13)
                .lineLimit(1)
                .opacity(0.85)
            if let ping = data.ping {
                Text(data.pingTimeout ? data.label("timeout") : "\(data.label("ping")) · \(ping) ms")
                    .wfont(13, .medium).monospacedDigit().opacity(0.85)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Above the clock: the state and the ping, in one line.
struct InlineFace: View {
    let data: WidgetData

    var body: some View {
        let ping = data.ping.map { data.pingTimeout ? data.label("timeout") : "\($0) ms" }
        Label(
            [data.statusText, ping].compactMap { $0 }.joined(separator: " · "),
            systemImage: data.running ? "checkmark.shield.fill" : "shield.slash"
        )
    }
}
