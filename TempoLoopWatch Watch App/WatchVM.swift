//
//  WatchVM.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import Foundation
import Observation
import TempoLoopShared

@MainActor
@Observable
final class WatchVM {
    private let remote: WatchRemote

    init(remote: WatchRemote) {
        self.remote = remote
    }

    var songs: [SongSummary] { remote.state.songs }
    var snapshot: PlaybackSnapshot { remote.state.snapshot }
    var isReachable: Bool { remote.isReachable }
    var statusMessage: String? { remote.statusMessage }
    var speedOptions: [Double] { PlaybackSpeed.options }

    func select(_ song: SongSummary) { remote.send(.selectSong(id: song.id)) }
    func togglePlayPause() { remote.send(snapshot.isPlaying ? .pause : .play) }
    func skipBackward() { remote.send(.skipBackward) }
    func skipForward() { remote.send(.skipForward) }
    func setSpeed(_ speed: Double) { remote.send(.setSpeed(speed)) }
    func toggleLoop() { remote.send(.toggleLoop) }
    func previousLoop() { remote.send(.previousLoop) }
    func nextLoop() { remote.send(.nextLoop) }
    func refresh() { remote.requestState() }

    static func speedLabel(_ speed: Double) -> String {
        speed == 1 ? "1.0x" : "\(speed)x"
    }
}
