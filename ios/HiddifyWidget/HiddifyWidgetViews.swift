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
import WidgetKit

// MARK: - Data

/// What a widget shows: the app's snapshot, with fallbacks for a widget added before the app ran.
struct WidgetData {
    var snapshot: WidgetSnapshot
    /// The buttons under the large widget, by their key, as the user picked them in Edit Widget.
    var buttons: [String] = []
    /// The large widget shows the profile list in its place ([WidgetShared.picking]).
    var picking = false
    /// A first tap armed the kill switch's hold-to-stop: the next one stops ([WidgetShared.stopArmedUntil]).
    var armed = false
    /// A start without the app can not connect the active profile: the Hi button opens the app for it.
    var connectsInApp = false
    /// The running core can not be told of a change without the app: the buttons open the app.
    var coreUnreachable = false
    /// Since when the subscription's update runs, for its turning arrows ([WidgetShared.updatingSince]).
    var updatingSince: Date?
    /// How often the update's arrows have turned once this entry's turn ends (HiddifyEntry.timeline).
    var updateTurns = 0

    /// off, connecting, disconnecting, waiting, error, on
    var status: String { snapshot.status ?? "off" }
    var running: Bool { snapshot.running }
    var busy: Bool { status == "connecting" || status == "disconnecting" }
    /// Connected or on the way to it: the next tap stops.
    var up: Bool { running || status == "connecting" }
    var rtl: Bool { snapshot.rtl ?? false }

    func label(_ key: String) -> String { snapshot.l?[key] ?? Self.defaultLabels[key] ?? key }

    var statusText: String {
        if armed { return label("tapAgain") }
        if let text = snapshot.statusText, !text.isEmpty { return text }
        return label(["off", "connecting", "disconnecting"].contains(status) ? status : "on")
    }

    var profile: String? { snapshot.profile }
    var proxy: String? { snapshot.proxy }

    /// Whether the setting the button [key] turns on or off is on, as the app last said.
    func isOn(_ key: String) -> Bool { snapshot.toggles?[key] ?? false }
    /// Whether this device offers the button [key]: the app lists the settings it has.
    func offers(_ key: String) -> Bool { snapshot.toggles?[key] != nil }
    /// Whether a tap on the button [key] opens the app, which asks or warns first.
    func needsApp(_ key: String) -> Bool { coreUnreachable || snapshot.needsApp?.contains(key) ?? false }
    /// What shows under the Hi button: the ping once connected, where the green mark already
    /// says it; the state's words otherwise, also for an error or a wait, as on Android.
    var showsPing: Bool { status == "on" && ping != nil && !armed }

    /// The active profile has a subscription to update: its update button shows, from iOS 17, where
    /// a widget has buttons.
    var canUpdate: Bool {
        guard #available(iOS 17.0, *) else { return false }
        return profile != nil && snapshot.remote == true
    }

    /// The 2x2's line under the state, as Android's compactProxyLine: the group, then the server.
    var compactProxyLine: String? {
        guard let proxy else { return nil }
        let server = [snapshot.flag, proxy].compactMap { $0 }.joined(separator: " ")
        guard let group = snapshot.group, !group.isEmpty else { return server }
        return "\(group) · \(server)"
    }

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
        // armed, the mark turns red as on Android: the next tap stops
        if armed { return .error }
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

    /// The Hi button for VoiceOver: what a tap does, the state and the chain its badge shows.
    var spokenHi: String { [actionText, statusText, snapshot.chainText].compactMap { $0 }.joined(separator: ", ") }
    var spokenPing: String? { ping.map { "\(label("ping")) \(pingTimeout ? label("timeout") : "\($0) ms")" } }

    // taps, handled by lib/features/home_widget/home_widget_links.dart
    var homeURL: URL { Self.link("home") }
    var toggleURL: URL { profile == nil ? Self.link("add") : Self.link(running || busy ? "disconnect" : "connect") }
    var profilesURL: URL { Self.link(profile == nil ? "add" : "profiles") }
    var proxiesURL: URL { Self.link("proxies") }
    var updateURL: URL { Self.link("update") }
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
        "close": "Close",
        "openApp": "Open Hiddify",
        "tapAgain": "Tap again to stop",
        "a_update": "Update subscription",
        "a_extra": "Extra security",
        "a_unblocker": "Unblocker",
        "a_ipv6": "IPv6",
        "a_lan": "Connection sharing",
        "a_killswitch": "Kill switch",
        "a_mode": "Proxy mode",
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
    static func track(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x343F86).opacity(0.6) : Color(hex: 0xDDE1FF) }
    // as Android's widget_colors.xml
    static func cardStroke(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x2A2A31) : Color(hex: 0xE3E1EC) }
    static func actionOn(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x343F86) : Color(hex: 0xDDE1FF) }
    static func secondary(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0xC7C5D0) : Color(hex: 0x46464F) }
    static func updateOk(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x1F3B24) : Color(hex: 0xDDF3E0) }
    static func updateFailed(_ s: ColorScheme) -> Color { s == .dark ? Color(hex: 0x5C1A16) : Color(hex: 0xFFDAD6) }
    /// The widget's glass, lighter at the top (Android's widget_bg; a widget here is opaque).
    static func glass(_ s: ColorScheme) -> LinearGradient {
        LinearGradient(colors: s == .dark ? [Color(hex: 0x2A2B33), Color(hex: 0x121318)] : [.white, Color(hex: 0xF2F0F8)],
                       startPoint: .top, endPoint: .bottom)
    }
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

private struct WidgetTintedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The app shows Persian in Shabnam (AppLocaleX.preferredFontFamily): the widget does too.
    var widgetPersian: Bool {
        get { self[WidgetPersianKey.self] }
        set { self[WidgetPersianKey.self] = newValue }
    }

    /// The home screen is tinted or clear ([TintedFace]).
    var widgetTinted: Bool {
        get { self[WidgetTintedKey.self] }
        set { self[WidgetTintedKey.self] = newValue }
    }
}

/// The home screen tinted or clear (iOS 18): the system draws the widget in one color by each
/// view's opacity, so a filled card hides what is on it. There the face is drawn dark and its
/// brightness becomes its opacity: the cards fade to a trace, the words and marks stay, and the Hi
/// button is a ring round its mark.
@available(iOS 16.0, macOS 13.0, *)
struct TintedFace: ViewModifier {
    @Environment(\.widgetRenderingMode) private var mode

    func body(content: Content) -> some View {
        if mode == .accented {
            content
                .environment(\.colorScheme, .dark)
                .environment(\.widgetTinted, true)
                .luminanceToAlpha()
        } else {
            content
        }
    }
}

extension View {
    @ViewBuilder func tintedFace() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) { modifier(TintedFace()) } else { self }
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

/// The widget's empty room, which opens the app. iOS gives a tap beside a widget's buttons to the
/// nearest of them, not to the widget's own link (widgetURL): around the Hi button it connected or
/// disconnected.
struct OpenArea: View {
    let data: WidgetData

    var body: some View {
        WidgetLink(destination: data.homeURL) { Color.clear.contentShape(Rectangle()) }
            .accessibilityHidden(true)
    }
}

private struct ButtonBounds: PreferenceKey {
    static var defaultValue: Anchor<CGRect>?
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

extension View {
    /// The button in the middle of the width, with an [OpenArea] on each side of it.
    func betweenOpenAreas(_ data: WidgetData) -> some View {
        anchorPreference(key: ButtonBounds.self, value: .bounds) { $0 }
            .frame(maxWidth: .infinity)
            .overlayPreferenceValue(ButtonBounds.self) { anchor in
                GeometryReader { geo in
                    if let anchor {
                        HStack(spacing: 0) {
                            OpenArea(data: data)
                            Spacer(minLength: 0).frame(width: geo[anchor].width)
                            OpenArea(data: data)
                        }
                    }
                }
            }
    }
}

/// Opens or closes the widget's own profile list (WidgetPickIntent). From iOS 17; before, it draws
/// [label] alone.
struct WidgetPick<Label: View>: View {
    let open: Bool
    @ViewBuilder let label: () -> Label

    var body: some View {
        #if WIDGET_RENDER
        label()
        #else
        if #available(iOS 17.0, *) {
            Button(intent: WidgetPickIntent(open: open)) { label() }.buttonStyle(.plain)
        } else {
            label()
        }
        #endif
    }
}

/// The profile card with its taps: the card opens the large widget's own profile list, as on
/// Android, while there is a profile to pick; else, in the 4x2 and before iOS 17, the app's (or
/// adding one). Its update disc is a button of its own. The card itself is only drawn, and the taps
/// are laid over it side by side: a widget's button nested in another does nothing, and on iOS 27
/// one laid over another loses its taps to the one below.
struct ProfileOpener: View {
    let data: WidgetData
    var picks = false
    var compact = false
    var fill = false

    var body: some View {
        ProfileCard(data: data, compact: compact, fill: fill)
            .accessibilityHidden(true)
            .overlayPreferenceValue(DiscBounds.self) { anchor in
                GeometryReader { geo in
                    if let anchor {
                        let disc = geo[anchor]
                        // right to left the disc is at the card's right, and the bounds count from the left
                        let start = min(disc.minX, geo.size.width - disc.maxX)
                        HStack(spacing: 0) {
                            VStack(spacing: 0) {
                                UpdateDisc(data: data, size: disc.width)
                                    .padding(.leading, start)
                                    .padding(.top, disc.minY)
                                opener.accessibilityHidden(true)
                            }
                            .frame(width: start + disc.width)
                            opener
                        }
                    } else {
                        opener
                    }
                }
            }
    }

    private var opener: some View {
        opener {
            Color.clear.contentShape(Rectangle())
                .accessibilityElement()
                .accessibilityLabel(ProfileCard.spoken(data))
        }
    }

    @ViewBuilder private func opener<Label: View>(@ViewBuilder _ label: @escaping () -> Label) -> some View {
        if canPick {
            WidgetPick(open: true, label: label)
        } else if #available(iOS 17.0, *) {
            // the app's profile picker, as the 2x2's: one path, tested from a closed app
            WidgetAction(link: data.profilesURL.absoluteString, opensApp: true, label: label)
        } else {
            WidgetLink(destination: data.profilesURL, label: label)
        }
    }

    private var canPick: Bool {
        guard picks, #available(iOS 17.0, *) else { return false }
        return data.profile != nil && !(data.snapshot.profiles ?? []).isEmpty
    }
}

/// Where the profile card leaves room for its update disc.
struct DiscBounds: PreferenceKey {
    static var defaultValue: Anchor<CGRect>?
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// A widget button that runs the app's code for [link] (WidgetActionIntent), or opens the app for
/// it when the app must ask first ([opensApp], WidgetOpenIntent). From iOS 17; before, it draws
/// its label alone.
struct WidgetAction<Label: View>: View {
    let link: String
    var opensApp = false
    @ViewBuilder let label: () -> Label

    var body: some View {
        #if WIDGET_RENDER
        label()
        #else
        if #available(iOS 17.0, *) {
            if opensApp {
                Button(intent: WidgetOpenIntent(link: link)) { label() }.buttonStyle(.plain)
            } else {
                Button(intent: WidgetActionIntent(link: link)) { label() }.buttonStyle(.plain)
            }
        } else {
            label()
        }
        #endif
    }
}

/// The Hi button's tap target. From iOS 17 it connects or disconnects in the widget itself
/// (ToggleVPNIntent) and the app stays closed; before, with no profile yet, and when only the app
/// can connect the active one, it opens the app.
struct WidgetToggle<Label: View>: View {
    let data: WidgetData
    @ViewBuilder let label: () -> Label

    var body: some View {
        #if WIDGET_RENDER
        label()
        #else
        if #available(iOS 17.0, *), data.profile != nil, data.connectsInApp, !data.running, !data.busy {
            WidgetAction(link: data.toggleURL.absoluteString, opensApp: true, label: label)
        } else if #available(iOS 17.0, *), data.profile != nil {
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
    @Environment(\.widgetTinted) private var tinted

    var body: some View {
        ZStack {
            if tinted {
                // one color: a ring round the mark, the mark bright while connected
                Circle().strokeBorder(Color(white: 0.75), lineWidth: max(1.5, size * 0.04))
                HiddifyLogo(style: AnyShapeStyle(Color(white: look == .off ? 0.6 : 1)))
                    .frame(width: size * 0.5, height: size * 0.5)
            } else {
                Circle()
                    .fill(LinearGradient(colors: [Palette.face, Color(hex: 0xF1F1F4)], startPoint: .top, endPoint: .bottom))
                    .shadow(color: .black.opacity(scheme == .dark ? 0.55 : 0.16), radius: size * 0.09, y: size * 0.04)
                    .overlay(Circle().strokeBorder(Color.black.opacity(0.05), lineWidth: 0.5))
                HiddifyLogo(style: AnyShapeStyle(LinearGradient(colors: look.colors, startPoint: .top, endPoint: .bottom)))
                    .frame(width: size * 0.5, height: size * 0.5)
            }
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
            // "Tap again to stop" takes two lines in some languages; the Hi button gives the room
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.75)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The Hi button at [size], or smaller where its face is too low for it: a small iPhone's or an
/// iPad's, or under a state of two lines.
struct FittedHiButton: View {
    let data: WidgetData
    let size: CGFloat

    var body: some View {
        GeometryReader { geo in
            HiButton(look: data.look, size: min(size, geo.size.height), chain: data)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: size)
        .frame(minHeight: 40, maxHeight: size)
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
            .accessibilityLabel(data.spokenPing ?? "")
        }
    }
}

/// The subscription's update, a disc before the profile's name as the app's button before it: its
/// arrows on the light tint, turning while the app updates it, then a check or an error for as long
/// as the app's profile tile shows the outcome.
struct UpdateDisc: View {
    let data: WidgetData
    let size: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let updating = data.snapshot.updating == true
        let result = updating ? nil : data.snapshot.updateResult
        WidgetAction(link: data.updateURL.absoluteString, opensApp: data.coreUnreachable) {
            ZStack {
                Circle().fill(result == "ok" ? Palette.updateOk(scheme) : result == "failed" ? Palette.updateFailed(scheme) : Palette.actionOn(scheme))
                if let result {
                    Image(systemName: result == "ok" ? "checkmark" : "exclamationmark")
                        .font(.system(size: size * 0.5, weight: .semibold))
                        .foregroundColor(result == "ok" ? Palette.good : Palette.bad)
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                } else {
                    // Android's sync arrows run against the clock (widget_sync): mirrored, as SF's run with it
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: size * 0.5, weight: .semibold))
                        .foregroundColor(Palette.primary(scheme))
                        .scaleEffect(x: -1, y: 1)
                        // a widget runs no animation of its own, only the change from one entry of
                        // its timeline to the next: there is one each second, a turn further
                        .rotationEffect(.degrees(-360 * Double(data.updateTurns)))
                        .animation(updating ? .linear(duration: 1) : nil, value: data.updateTurns)
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityLabel(data.label("a_update"))
        .accessibilityValue(updating ? String(localized: "Updating…")
            : result == "failed" ? String(localized: "Failed to update profile") : "")
    }
}

/// The profile, as Android's profile card (widget_large, widget_medium), drawn by ProfileOpener:
/// the card of the proxy's, the update disc and the name with the drop-down mark, then the
/// subscription's use under a bar when there is room.
struct ProfileCard: View {
    let data: WidgetData
    var compact = false
    /// Takes the height it is given, its content centered: the 4x2's cards share its height.
    var fill = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let warn = data.snapshot.subWarn ?? false
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                if data.profile == nil {
                    Image(systemName: "plus").wfont(14, .semibold)
                        .frame(width: 18, height: 18)
                        .padding(.trailing, 6)
                } else if data.canUpdate {
                    // ProfileOpener lays the disc here
                    Color.clear
                        .frame(width: compact ? 24 : 28, height: compact ? 24 : 28)
                        .anchorPreference(key: DiscBounds.self, value: .bounds) { $0 }
                        .padding(.trailing, 5)
                }
                Text(data.profile ?? data.label("addProfile"))
                    .wfont(compact ? 14 : 16)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "arrowtriangle.down.fill")
                    .wfont(8)
                    .frame(width: 20, height: 20)
            }
            .foregroundColor(.primary)
            if data.profile != nil, let usageText = data.snapshot.usageText {
                VStack(spacing: 0) {
                    // the bar shows unlimited too, empty, as on Android: it parts the name from the use
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2).fill(Palette.track(scheme))
                            RoundedRectangle(cornerRadius: 2)
                                .fill(warn ? Palette.bad : Palette.primary(scheme))
                                .frame(width: geo.size.width * min(max(data.snapshot.usage ?? 0, 0), 1))
                        }
                    }
                    .frame(height: 4)
                    HStack(spacing: 8) {
                        Text(usageText).environment(\.layoutDirection, .leftToRight)
                        Spacer(minLength: 0)
                        // the 4x2's card has room for the use alone, as on Android
                        if !(fill && data.snapshot.usage != nil) {
                            Text(data.snapshot.remainText ?? "").foregroundColor(warn ? Palette.bad : Palette.secondary(scheme))
                        }
                    }
                    .wfont(11)
                    .foregroundColor(Palette.secondary(scheme))
                    .lineLimit(1)
                    .padding(.top, compact ? 5 : 8)
                }
                .padding(.leading, 4)
                .padding(.top, compact ? 5 : 8)
            }
        }
        .padding(.leading, compact ? 8 : 10)
        .padding(.trailing, compact ? 12 : 14)
        .padding(.vertical, compact ? 7 : 10)
        .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil, alignment: .leading)
        .widgetCard(scheme)
    }

    /// What VoiceOver says for the card.
    static func spoken(_ data: WidgetData) -> String {
        ["\(data.label("profile")): \(data.profile ?? data.label("addProfile"))", data.snapshot.usageText, data.snapshot.remainText]
            .compactMap { $0 }.joined(separator: ", ")
    }
}

extension View {
    /// Android's widget_proxy_card, for the profile's card too: the card's color with its stroke,
    /// on a soft rim, as a launcher draws no shadow.
    func widgetCard(_ scheme: ColorScheme) -> some View {
        background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Palette.card(scheme))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.cardStroke(scheme), lineWidth: 1))
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.black.opacity(0.08)).offset(y: 1))
        )
    }
}

/// The active proxy, as the app's proxy card: the flag, the type over the name, and the mark that
/// it opens the list. The 4x4 names a chain over the server, in its color; the 4x2 leaves it to the
/// Hi button's badge.
struct ProxyCard: View {
    let data: WidgetData
    var compact = false
    var fill = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        server
            .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil, alignment: .leading)
            .widgetCard(scheme)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(["\(data.label("proxy")): \(data.proxy ?? "—")",
                                 data.snapshot.insecure == true ? data.label("insecure") : nil,
                                 data.proxyDetail, data.snapshot.chainText].compactMap { $0 }.joined(separator: ", "))
    }

    private var server: some View {
        HStack(spacing: 0) {
            // the server's flag, or a globe while it has none
            Group {
                if let flag = data.snapshot.flag {
                    Text(flag).wfont(compact ? 16 : 20)
                } else {
                    Image(systemName: "globe")
                        .wfont(compact ? 14 : 18)
                        .foregroundColor(Palette.primary(scheme))
                }
            }
            .frame(width: compact ? 20 : 26, height: compact ? 20 : 26)
            .padding(.trailing, 8)
            VStack(alignment: .leading, spacing: 2) {
                // the type and the group over the name, as on Android, "Active proxy" while there
                // are none; on the 4x4 a chain's name in its place
                HStack(spacing: 6) {
                    if !compact, data.snapshot.insecure == true {
                        Text(data.label("insecure"))
                            .wfont(11, .medium)
                            .foregroundColor(Palette.bad)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    let named = data.snapshot.chain != nil && !compact
                    Text(named ? (data.snapshot.chainName ?? data.label("proxy")) : (data.proxyDetail ?? data.label("proxy")))
                        .wfont(12, .medium)
                        .foregroundColor(named ? data.chainTint(scheme) : Palette.primary(scheme))
                        .lineLimit(1)
                }
                Text(data.proxy ?? "—")
                    .wfont(compact ? 14 : 15)
                    .foregroundColor(.primary)
                    .opacity(data.proxy == nil ? 0.55 : 1)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.forward")
                .wfont(13, .semibold)
                .foregroundColor(.primary.opacity(0.7))
                .frame(width: 22, height: 22)
        }
        .padding(.leading, compact ? 12 : 14)
        .padding(.trailing, 8)
        .padding(.vertical, compact ? 7 : 11)
        .frame(maxWidth: .infinity, alignment: .leading)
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

/// 2x2: the profile, the Hi button with the state or the ping, the proxy. Before iOS 17 it is one
/// tap target, which connects or disconnects: it draws no other button.
struct SmallFace: View {
    let data: WidgetData
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                OpenArea(data: data)
                if data.canUpdate { UpdateDisc(data: data, size: 22).padding(.trailing, 3) }
                // opens the app's profile picker: a widget floats no dialog, as Android's does
                WidgetAction(link: data.profilesURL.absoluteString, opensApp: true) {
                    HStack(spacing: 0) {
                        Text(data.profile ?? data.label("addProfile"))
                            .wfont(12, .medium)
                            .lineLimit(1)
                        if #available(iOS 17.0, *) {
                            Image(systemName: "arrowtriangle.down.fill").wfont(6)
                                .frame(width: 16, height: 16)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .layoutPriority(1)
                OpenArea(data: data)
            }
            .fixedSize(horizontal: false, vertical: true)
            .foregroundColor(.primary)
            OpenArea(data: data).frame(minHeight: 4)
            WidgetToggle(data: data) {
                // Android's 2x2: the button 64, its state 4 under it; the room left is shared
                // evenly over and under them, so neither the top nor the bottom is crowded
                VStack(spacing: 4) {
                    FittedHiButton(data: data, size: 64)
                    // a 2x2 has no room for the state and the ping side by side: either was cut to
                    // "Conn…" or "8…". Once there is a ping the button's color says the state, so
                    // the ping takes its place.
                    if data.showsPing {
                        PingPill(data: data, compact: true)
                    } else {
                        StatusText(data: data, size: 13)
                    }
                }
            }
            .accessibilityLabel(data.spokenHi)
            .betweenOpenAreas(data)
            .layoutPriority(1)
            if !data.armed, let line = data.compactProxyLine {
                WidgetLink(destination: data.homeURL) {
                    Text(line)
                        .wfont(11)
                        .foregroundColor(Palette.secondary(scheme))
                        .lineLimit(1)
                        .padding(.top, 3)
                        .frame(maxWidth: .infinity)
                }
            }
            OpenArea(data: data)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // a little of the margin, for the Hi button at its full size over the ping and the proxy
        .padding(.vertical, -3)
    }
}

/// 4x2: the Hi button with the state and ping on the start side; the profile on top and the proxy
/// below it on the end side, each opening its list in the app.
struct MediumFace: View {
    let data: WidgetData

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                OpenArea(data: data)
                WidgetToggle(data: data) {
                    VStack(spacing: 6) {
                        HiButton(look: data.look, size: 70, chain: data)
                        if data.showsPing {
                            PingPill(data: data, compact: true)
                        } else {
                            StatusText(data: data, size: 13)
                        }
                    }
                }
                .accessibilityLabel(data.spokenHi)
                .betweenOpenAreas(data)
                .layoutPriority(1)
                OpenArea(data: data)
            }
            .frame(width: 104)
            VStack(spacing: 8) {
                ProfileOpener(data: data, compact: true, fill: true)
                WidgetLink(destination: data.proxiesURL) {
                    ProxyCard(data: data, compact: true, fill: true)
                }
            }
        }
    }
}

/// 4x4: the app's home page: the profile with its subscription on top, the Hi button in the
/// middle with the ping or the state under it, as in the app, and the proxy at the bottom; then the
/// row of buttons the user picked, which takes room from the Hi button.
struct LargeFace: View {
    let data: WidgetData

    var body: some View {
        GeometryReader { geo in
            if data.picking, !(data.snapshot.profiles ?? []).isEmpty {
                ProfileList(data: data, height: geo.size.height)
            } else {
                home(height: geo.size.height)
            }
        }
    }

    @ViewBuilder private func home(height: CGFloat) -> some View {
        let rows = ButtonRow.rows(data)
        VStack(spacing: 0) {
            // two rows of buttons on a small iPhone or an iPad take room from the profile's card too
            ProfileOpener(data: data, picks: true, compact: rows > 1 && height < 300)
            Spacer(minLength: 6)
            WidgetToggle(data: data) {
                VStack(spacing: rows == 0 ? 8 : 5) {
                    FittedHiButton(data: data, size: rows == 0 ? 100 : rows == 1 ? 80 : 68)
                    if data.showsPing {
                        PingPill(data: data, compact: rows > 1)
                    } else {
                        StatusText(data: data, size: rows > 1 ? 14 : 16)
                    }
                }
            }
            .accessibilityLabel(data.spokenHi)
            .betweenOpenAreas(data)
            .layoutPriority(1)
            OpenArea(data: data).frame(minHeight: 6)
            WidgetLink(destination: data.proxiesURL) { ProxyCard(data: data) }
            if rows > 0 {
                ButtonRow(data: data).padding(.top, 8)
            }
        }
    }
}

/// The buttons the user picked, as on Android: each lit in its setting's color while that is on,
/// then the button that opens the app; at most five in a row, shared out evenly over the rows.
/// They narrow where the row has no room for five: wider than the cards, it pushed all to one side.
struct ButtonRow: View {
    let data: WidgetData
    @Environment(\.colorScheme) private var scheme
    /// Tinted, a setting's color says nothing: a button that is on is bright on a light fill.
    /// There brightness is opacity ([TintedFace]): grays, not see-through white.
    @Environment(\.widgetTinted) private var tinted

    static func keys(_ data: WidgetData) -> [String] { data.buttons.filter { data.offers($0) } }

    /// The rows the buttons and the one that opens the app take: none without buttons.
    static func rows(_ data: WidgetData) -> Int {
        let count = keys(data).count
        return count == 0 ? 0 : (count + 1 + 4) / 5
    }

    var body: some View {
        let items: [String?] = Self.keys(data) + [nil]
        let rows = Self.rows(data)
        let perRow = (items.count + rows - 1) / rows
        let height: CGFloat = rows > 1 ? 30 : 34
        VStack(spacing: 6) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(Array(items[(row * perRow)..<min(items.count, (row + 1) * perRow)].enumerated()), id: \.offset) { _, key in
                        if let key {
                            button(key, height: height)
                        } else {
                            openApp(height: height)
                        }
                    }
                }
            }
        }
    }

    private func button(_ key: String, height: CGFloat) -> some View {
        let on = data.isOn(key)
        let color: Color = tinted ? Color(white: on ? 1 : 0.5)
            : !on ? Color(hex: 0x8E8E99)
            : key == "extra" ? Color(hex: 0x34C077)
            : key == "unblocker" ? Color(hex: 0xFF8A3D)
            : key == "killswitch" ? Palette.bad
            : Palette.brand
        return WidgetAction(link: "hiddify://widget/toggle/\(key)/\(on ? "off" : "on")", opensApp: data.needsApp(key)) {
            Group {
                if key == "ipv6" {
                    Text(verbatim: "IPv6").font(.system(size: 13, weight: .semibold))
                } else {
                    Image(systemName: Self.icon(key)).font(.system(size: 15, weight: .semibold))
                }
            }
            .foregroundColor(color)
            .frame(maxWidth: 58).frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                    .fill(on ? (tinted ? Color(white: 0.35) : Palette.track(scheme)) : Palette.card(scheme))
            )
            .overlay(
                RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                    .strokeBorder(on ? Color.clear : Palette.outline(scheme).opacity(0.35), lineWidth: 1)
            )
        }
        .accessibilityLabel(data.label("a_\(key)"))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func openApp(height: CGFloat) -> some View {
        WidgetLink(destination: data.homeURL) {
            Image(systemName: "arrow.up.forward.square")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(tinted ? .white : scheme == .dark ? Color(hex: 0x1B2678) : .white)
                .frame(maxWidth: 58).frame(height: height)
                .background(Capsule().fill(tinted ? Color(white: 0.35) : Palette.primary(scheme)))
        }
        .accessibilityLabel(data.label("openApp"))
    }

    /// The glyphs of Android's buttons (widget/WidgetConfig.kt), as SF Symbols.
    static func icon(_ key: String) -> String {
        switch key {
        case "extra": return "shield.fill"
        case "unblocker": return "door.left.hand.closed"
        case "lan": return "point.3.connected.trianglepath.dotted"
        case "killswitch": return "lock.fill"
        case "mode": return "arrow.left.arrow.right"
        default: return "circle"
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(["Hiddify", data.statusText, data.spokenPing].compactMap { $0 }.joined(separator: ", "))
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

// MARK: - Profile list

/// The large widget as the profile list (Android's 4x4 too): its title and close button, then the
/// profiles as the app lists them, each as its card, the active one outlined; a tap makes it the
/// active one without the app. A widget does not scroll: the first ones that fit, and a button to
/// the app's list when there are more.
struct ProfileList: View {
    let data: WidgetData
    /// The widget's own, in points: a small iPhone's is lower.
    let height: CGFloat
    @Environment(\.colorScheme) private var scheme

    /// The title over the cards with the space under it, and each card's height with its use or without.
    private static let title: CGFloat = 38
    private static func height(_ profile: WidgetProfile) -> CGFloat { profile.usageText == nil ? 32 : 60 }

    var body: some View {
        let profiles = data.snapshot.profiles ?? []
        let shown = Self.shown(profiles, active: data.snapshot.profileId, room: height - Self.title)
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(data.label("profile")).wfont(16, .semibold).foregroundColor(.primary)
                Spacer(minLength: 4)
                if profiles.count > shown.count {
                    WidgetLink(destination: data.profilesURL) { round("ellipsis") }
                        .accessibilityLabel(data.label("profile"))
                }
                WidgetPick(open: false) { round("xmark") }
                    .accessibilityLabel(data.label("close"))
            }
            .padding(.bottom, 2)
            ForEach(shown) { profile in
                WidgetAction(link: "hiddify://widget/profile/\(Self.escape(profile.id))", opensApp: data.coreUnreachable) {
                    ProfileRow(profile: profile, active: profile.id == data.snapshot.profileId)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func round(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .wfont(13, .semibold)
            .foregroundColor(.primary)
            .frame(width: 30, height: 30)
            .background(Circle().fill(Palette.track(scheme)))
    }

    /// The first ones that fit, with the active one in the last place when it comes later.
    static func shown(_ profiles: [WidgetProfile], active: String?, room: CGFloat) -> [WidgetProfile] {
        func fit(_ list: [WidgetProfile]) -> Bool {
            list.reduce(0) { $0 + height($1) } + CGFloat(max(list.count - 1, 0)) * 6 <= room
        }
        var shown: [WidgetProfile] = []
        for profile in profiles {
            guard fit(shown + [profile]) else { break }
            shown.append(profile)
        }
        if let active = profiles.first(where: { $0.id == active }), !shown.contains(where: { $0.id == active.id }) {
            while !shown.isEmpty, !fit(shown + [active]) {
                shown.removeLast()
            }
            shown.append(active)
        }
        return shown
    }

    /// The id as one segment of the link, as Android's Uri.encode.
    static func escape(_ id: String) -> String {
        id.addingPercentEncoding(withAllowedCharacters: CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")) ?? id
    }
}

/// A profile of the list as the app's profile card: its name, then its subscription's use.
struct ProfileRow: View {
    let profile: WidgetProfile
    let active: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let warn = profile.subWarn ?? false
        VStack(alignment: .leading, spacing: 5) {
            Text(profile.name)
                .wfont(14, .medium)
                .foregroundColor(.primary)
                .lineLimit(1)
            if let usageText = profile.usageText {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Palette.track(scheme))
                        // unlimited, or nothing used: the track alone, as Android's bar at 0
                        if let usage = profile.usage, usage > 0 {
                            Capsule()
                                .fill(warn ? Palette.bad : Palette.primary(scheme))
                                .frame(width: max(4, geo.size.width * min(usage, 1)))
                        }
                    }
                }
                .frame(height: 4)
                HStack {
                    Text(usageText).environment(\.layoutDirection, .leftToRight)
                    Spacer(minLength: 6)
                    Text(profile.remainText ?? "").foregroundColor(warn ? Palette.bad : .primary.opacity(0.8))
                }
                .wfont(11)
                .foregroundColor(.primary.opacity(0.8))
                .lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.surface(scheme)))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(active ? Palette.primary(scheme) : Palette.outline(scheme).opacity(0.35), lineWidth: active ? 1.5 : 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
