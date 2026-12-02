//
//  WatchBridge.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import Foundation
import Observation
import WatchConnectivity
import TempoLoopShared

@MainActor
final class WatchBridge: NSObject {
    private let controller: PlaybackController
    private let session: WCSession?

    init(controller: PlaybackController) {
        self.controller = controller
        self.session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
    }

    func start() {
        guard let session else { return }
        session.delegate = self
        session.activate()
        observeChanges()
    }

    // MARK: - Sending state

    /// Re-runs whenever anything the Watch displays changes.
    private func observeChanges() {
        withObservationTracking {
            _ = controller.snapshot()
            _ = controller.libraryRevision
        } onChange: { [weak self] in
            // Fires just before the change lands, so hop and read the new values.
            Task { @MainActor in
                self?.pushState()
                self?.observeChanges()
            }
        }
    }

    private func pushState() {
        guard let session,
              session.activationState == .activated,
              session.isPaired,
              session.isWatchAppInstalled
        else { return }

        let state = WatchState(songs: controller.songSummaries(), snapshot: controller.snapshot())
        do {
            let dictionary = try WatchMessage.state(state).asDictionary()
            // Latest state for the Watch to read whenever it launches...
            try session.updateApplicationContext(dictionary)
            // ...plus an instant delivery if it's open right now. If this fails the
            // Watch still gets the context above, so there is nothing to handle.
            if session.isReachable {
                session.sendMessage(dictionary, replyHandler: nil, errorHandler: nil)
            }
        } catch {
            assertionFailure("Couldn't send state to the Watch: \(error)")
        }
    }

    // MARK: - Receiving

    private func handle(_ message: WatchMessage) {
        switch message {
        case .command(let command): controller.handle(command)
        case .requestState: pushState()
        case .state: break // the phone never receives state
        }
    }

    /// Runs on WatchConnectivity's background queue: decode here, then hop to the main actor.
    private nonisolated func receive(_ dictionary: [String: Any]) {
        // Malformed messages are ignored.
        guard let message = try? WatchMessage(dictionary: dictionary) else { return }
        Task { @MainActor in self.handle(message) }
    }
}

extension WatchBridge: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in self.pushState() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // Required after the user switches to a different paired Watch.
        session.activate()
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.pushState() }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        receive(message)
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        replyHandler([:])
        receive(message)
    }
}
