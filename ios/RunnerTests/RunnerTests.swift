import NetworkExtension
import XCTest

@testable import Hiddify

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
