#!/usr/bin/env python3
"""Exercise the production observer with deterministic notify delivery, without an iPhone.

Run with Python 3 and a Swift toolchain. Foundation/Dispatch are real; notify is a fake
because a delayed Darwin notification must be reproducible even after cancellation.
"""
from pathlib import Path
import argparse
import os
import subprocess
import tempfile

SOURCE = Path(__file__).resolve().parents[1] / "ios/HiddifyPacketTunnel/SingBox/ExtensionProvider.swift"
STUB = r'''
import Foundation
let NOTIFY_TOKEN_INVALID: Int32 = -1
let NOTIFY_STATUS_OK: UInt32 = 0
var callbacks: [(Int32) -> Void] = []
var tokens: [Int32] = []
var activeTokens: Set<Int32> = []
var nextToken: Int32 = 7
var state: UInt64 = 1
var registrationStatus: UInt32 = 0
var stateStatus: UInt32 = 0
func notify_register_dispatch(_ name: String, _ token: UnsafeMutablePointer<Int32>, _ queue: DispatchQueue, _ callback: @escaping (Int32) -> Void) -> UInt32 {
    token.pointee = nextToken
    nextToken += 1
    tokens.append(token.pointee)
    callbacks.append(callback)
    if registrationStatus == NOTIFY_STATUS_OK { activeTokens.insert(token.pointee) }
    return registrationStatus
}
func notify_get_state(_ token: Int32, _ output: UnsafeMutablePointer<UInt64>) -> UInt32 {
    guard activeTokens.contains(token) else { return 1 }
    output.pointee = state
    return stateStatus
}
@discardableResult func notify_cancel(_ token: Int32) -> UInt32 {
    activeTokens.remove(token)
    return 0
}
'''
TEST = r'''
var wakes = 0
private let observer = ScreenStateObserver { wakes += 1 }
assert(!observer.isObserving)
assert(observer.isScreenOn == nil)
observer.start()
observer.start()
assert(callbacks.count == 1)
let oldCallback = callbacks[0]
let oldToken = tokens[0]
oldCallback(oldToken)
assert(wakes == 1)
state = 0
oldCallback(oldToken)
assert(wakes == 1)
state = 1
stateStatus = 1
oldCallback(oldToken)
assert(wakes == 1)
stateStatus = 0
// A handler that already read the state successfully can outlive cancellation.
// Test this before token reuse so the upstream failure demonstrates that race.
let entered = DispatchSemaphore(value: 0)
let release = DispatchSemaphore(value: 0)
let stopped = DispatchSemaphore(value: 0)
let finished = DispatchSemaphore(value: 0)
private let blockingObserver = ScreenStateObserver {
    entered.signal()
    release.wait()
}
blockingObserver.start()
let pending = callbacks.last!
let pendingToken = tokens.last!
DispatchQueue.global().async { pending(pendingToken); finished.signal() }
assert(entered.wait(timeout: .now() + .seconds(5)) == .success)
DispatchQueue.global().async { blockingObserver.stop(); stopped.signal() }
assert(stopped.wait(timeout: .now() + .milliseconds(100)) == .timedOut,
       "stop returned while a wake was still running")
release.signal()
assert(stopped.wait(timeout: .now() + .seconds(5)) == .success)
assert(finished.wait(timeout: .now() + .seconds(5)) == .success)
observer.stop()
oldCallback(oldToken)
assert(wakes == 1, "callback acted after cancellation")
// Tokens normally increase in libnotify. Force reuse as an adversarial lifetime check.
nextToken = oldToken
observer.start()
oldCallback(oldToken)
assert(wakes == 1, "old registration woke a replacement tunnel with a reused token")
callbacks.last!(tokens.last!)
assert(wakes == 2)
observer.stop()
registrationStatus = 1
observer.start()
assert(!observer.isObserving)
assert(observer.isScreenOn == nil)
callbacks.last!(tokens.last!)
assert(wakes == 2)
print("PASS: active, screen-off, read failure, cancellation, token reuse, registration failure and in-flight stop")
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=SOURCE)
    args = parser.parse_args()
    text = args.source.read_text(encoding="utf-8")
    observer = text.split("private final class ScreenStateObserver {", 1)[1].split("/// Ends the tunnel", 1)[0]
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "main.swift"
        path.write_text(STUB + "\nprivate final class ScreenStateObserver {" + observer + TEST, encoding="utf-8")
        binary = Path(tmp) / ("observer-test.exe" if os.name == "nt" else "observer-test")
        subprocess.run(["swiftc", "-swift-version", "5", str(path), "-o", str(binary)], check=True, timeout=120)
        subprocess.run([str(binary)], check=True, timeout=30)


if __name__ == "__main__":
    main()
