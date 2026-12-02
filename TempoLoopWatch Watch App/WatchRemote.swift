//
//  WatchRemote.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import Foundation
import Observation
import WatchConnectivity
import TempoLoopShared

@MainActor
@Observable
final class WatchRemote: NSObject {
    private(set) var state = WatchState()
    private(set) var isReachable = false
    private(set) var statusMessage: String?

    @ObservationIgnored private let session = WCSession.default

    func start() {
        session.delegate = self
        session.activate()
    }

    func send(_ command: PlaybackCommand) {
        transmit(.command(command))
    }

    func requestState() {
        transmit(.requestState)
    }

    // MARK: - Private

    private func transmit(_ message: WatchMessage) {
        guard session.activationState == .activated, session.isReachable else {
            statusMessage = "Open TempoLoop on your iPhone"
            return
        }
        do {
            let dictionary = try message.asDictionary()
            session.sendMessage(dictionary, replyHandler: nil) { [weak self] _ in
                Task { @MainActor in self?.statusMessage = "Couldn't reach your iPhone" }
            }
        } catch {
            statusMessage = "Couldn't send that command"
        }
    }

    private func apply(_ newState: WatchState) {
        state = newState
    }

    private func updateReachability(_ reachable: Bool) {
        isReachable = reachable
        if reachable {
            statusMessage = nil
            requestState()
        }
    }

    /// Runs off the main actor, so it only touches values passed in.
    private nonisolated static func decodeState(_ dictionary: [String: Any]) -> WatchState? {
        guard case .state(let state)? = try? WatchMessage(dictionary: dictionary) else { return nil }
        return state
    }
}

extension WatchRemote: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        let reachable = session.isReachable
        // The last state the phone stored for us, available even if the phone app isn't running.
        let stored = Self.decodeState(session.receivedApplicationContext)
        Task { @MainActor in
            if let stored { self.apply(stored) }
            self.updateReachability(reachable)
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in self.updateReachability(reachable) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let state = Self.decodeState(message) else { return }
        Task { @MainActor in self.apply(state) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let state = Self.decodeState(applicationContext) else { return }
        Task { @MainActor in self.apply(state) }
    }
}
