import NetworkExtension
import XCTest

@testable import Hiddify

/// Which stops turn On-Demand off and stop the tunnel.
class VPNStopTests: XCTestCase {

  func testCleanupAfterTheTunnelEndedKeepsOnDemand() {
    let cleanup = VPNStop(arguments: ["byUser": NSNumber(value: false)])
    XCTAssertFalse(cleanup.shouldStop(status: .disconnected))
  }

  func testAStopByTheUserAlwaysStops() {
    XCTAssertTrue(VPNStop(arguments: ["byUser": true]).shouldStop(status: .disconnected))
    XCTAssertTrue(VPNStop(arguments: nil).shouldStop(status: .disconnected))
  }

  func testCleanupOfALiveTunnelStopsIt() {
    let cleanup = VPNStop(arguments: ["byUser": false])
    for status in [NEVPNStatus.connecting, .connected, .reasserting, .disconnecting] {
      XCTAssertTrue(cleanup.shouldStop(status: status))
    }
  }
}

/// The home screen widget's Hi button: its tap ends with what the tunnel came to, as iOS redraws the
/// widget for free only then.
class WidgetVPNTests: XCTestCase {

  /// A tunnel that has each status from its second on.
  private func tunnel(_ steps: [(TimeInterval, NEVPNStatus)]) -> () -> NEVPNStatus {
    let began = Date()
    return { steps.last { Date().timeIntervalSince(began) >= $0.0 }!.1 }
  }

  func testWaitsForASlowTunnel() async {
    let slow = tunnel([(0, .disconnected), (0.2, .connecting), (6, .connected)])
    let status = await WidgetVPN.answer(start: true, status: slow)
    XCTAssertEqual(status, "started")
  }

  func testATunnelThatFailedToStart() async {
    let failed = tunnel([(0, .disconnected), (0.2, .connecting), (0.5, .disconnected)])
    let status = await WidgetVPN.answer(start: true, status: failed)
    XCTAssertEqual(status, "stopped")
  }

  func testATunnelThatStops() async {
    let stopping = tunnel([(0, .connected), (0.2, .disconnecting), (0.5, .disconnected)])
    let status = await WidgetVPN.answer(start: false, status: stopping)
    XCTAssertEqual(status, "stopped")
  }

  func testGivesUpAtTheLimit() async {
    let status = await WidgetVPN.answer(start: true, within: 0.5, status: { .connecting })
    XCTAssertNil(status)
  }

  func testEndsWhenCancelled() async {
    let began = Date()
    let tap = Task { await WidgetVPN.answer(start: true, within: 5, status: { .connecting }) }
    tap.cancel()
    let status = await tap.value
    XCTAssertNil(status)
    XCTAssertLessThan(Date().timeIntervalSince(began), 2)
  }
}

/// The widget follows the tunnel's core once iOS suspended the app (#3110).
class WidgetConnectionTests: XCTestCase {

  private func snapshot(_ status: String, ping: Int?) -> WidgetSnapshot {
    var snapshot = WidgetSnapshot()
    snapshot.status = status
    snapshot.statusText = "the app's text"
    snapshot.ping = ping
    snapshot.proxy = "old"
    snapshot.profile = "profile"
    snapshot.l = ["g_lowest": "Fastest"]
    return snapshot
  }

  private let connected = WidgetConnection(
    status: "on", ping: 173, proxy: "server", group: "lowest", type: "WARP", country: "de")

  func testAPingAfterTheAppSleptEndsTheWait() {
    for newer in [true, false] {
      var shown = snapshot("waiting", ping: 0)
      shown.follow(connected, newer: newer)
      XCTAssertEqual(shown.status, "on")
      XCTAssertNil(shown.statusText)
      XCTAssertEqual(shown.ping, 173)
      XCTAssertEqual(shown.proxy, "server")
      XCTAssertEqual(shown.group, "Fastest")
      XCTAssertEqual(shown.flag, "🇩🇪")
      XCTAssertEqual(shown.profile, "profile")
    }
  }

  func testTheNewerOneCounts() {
    var shown = snapshot("on", ping: 90)
    shown.follow(connected, newer: false)
    XCTAssertEqual(shown, snapshot("on", ping: 90))
    shown.follow(connected, newer: true)
    XCTAssertEqual(shown.ping, 173)
    XCTAssertEqual(shown.proxy, "server")
  }

  func testNothingIsConnectedWhileOffOrOnTheWay() {
    for status in ["off", "connecting", "disconnecting"] {
      var shown = snapshot(status, ping: nil)
      shown.follow(connected, newer: true)
      XCTAssertEqual(shown, snapshot(status, ping: nil))
    }
  }

  func testANewPingAloneReloadsNothing() {
    var next = connected
    next.ping = 180
    XCTAssertFalse(next.tellsMore(than: connected))
    next.ping = 65535
    XCTAssertTrue(next.tellsMore(than: connected))
    next = connected
    next.proxy = "another"
    XCTAssertTrue(next.tellsMore(than: connected))
    XCTAssertTrue(connected.tellsMore(than: nil))
  }

  func testATapWaitsForTheFirstPing() async {
    let began = Date()
    await WidgetVPN.settled(within: 5) { Date().timeIntervalSince(began) < 0.5 ? "waiting" : "on" }
    XCTAssertGreaterThanOrEqual(Date().timeIntervalSince(began), 0.5)
    XCTAssertLessThan(Date().timeIntervalSince(began), 3)
    await WidgetVPN.settled(within: 0.3) { nil }
  }
}

/// What the Hi button shows at once when tapped, before the tunnel answers.
class WidgetTapTests: XCTestCase {

  private func snapshot(_ status: String?, holdToStop: Bool = false) -> WidgetSnapshot {
    var snapshot = WidgetSnapshot()
    snapshot.status = status
    snapshot.statusText = "the app's text"
    snapshot.ping = 120
    snapshot.holdToStop = holdToStop
    return snapshot
  }

  func testATapConnects() {
    for status in [nil, "off"] {
      var shown = snapshot(status)
      XCTAssertFalse(shown.tap(armed: false))
      XCTAssertEqual(shown.status, "connecting")
      XCTAssertNil(shown.statusText)
    }
  }

  func testATapDisconnects() {
    for status in ["on", "waiting", "error", "connecting"] {
      var shown = snapshot(status)
      XCTAssertFalse(shown.tap(armed: false))
      XCTAssertEqual(shown.status, "disconnecting")
      XCTAssertNil(shown.ping)
    }
  }

  func testATapWhileDisconnectingChangesNothing() {
    var shown = snapshot("disconnecting")
    XCTAssertFalse(shown.tap(armed: false))
    XCTAssertEqual(shown, snapshot("disconnecting"))
  }

  func testHoldToStopAsksForASecondTap() {
    var shown = snapshot("on", holdToStop: true)
    XCTAssertTrue(shown.tap(armed: false))
    XCTAssertEqual(shown, snapshot("on", holdToStop: true))
    XCTAssertFalse(shown.tap(armed: true))
    XCTAssertEqual(shown.status, "disconnecting")
  }
}

/// Whether the tunnel starts its core from the last request or waits for the app's Start.
class TunnelStartTests: XCTestCase {

  func testStartsWithoutTheAppRestoreTheLastRequest() {
    XCTAssertEqual(TunnelStart(options: nil), .system)
    XCTAssertEqual(TunnelStart(options: [:]), .system)
  }

  /// iOS passes options of its own in an On-Demand start.
  func testAnOnDemandStartRestoresTheLastRequest() {
    XCTAssertEqual(TunnelStart(options: ["is-on-demand": NSNumber(value: 1)]), .system)
  }

  func testTheAppStartsTheCoreItself() {
    XCTAssertEqual(TunnelStart(options: [TunnelStart.portOption: NSNumber(value: 17079)]), .app)
  }
}
