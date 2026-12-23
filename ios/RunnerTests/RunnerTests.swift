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
