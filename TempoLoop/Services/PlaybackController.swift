//
//  PlaybackController.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import Foundation
import Observation
import SwiftData
import TempoLoopShared

@MainActor
@Observable
final class PlaybackController {
    static let skipInterval: TimeInterval = 5

    let playback: PlaybackService
    private(set) var currentSong: Song?
    private(set) var selectedLoopID: UUID?
    private(set) var isLoopEnabled = false
    /// The last error from a Watch command. Not shown in the UI yet.
    private(set) var lastError: String?

    @ObservationIgnored private let context: ModelContext

    init(context: ModelContext, playback: PlaybackService? = nil) {
        self.context = context
        self.playback = playback ?? PlaybackService()
    }

    // MARK: - Derived state

    var loops: [Loop] {
        currentSong?.loops.sorted { $0.position < $1.position } ?? []
    }

    var selectedLoop: Loop? {
        loops.first { $0.id == selectedLoopID }
    }

    /// The loop that is actually playing, if any.
    var activeLoopID: UUID? {
        isLoopEnabled ? selectedLoopID : nil
    }

    // MARK: - Songs

    /// Loads the song unless it is already the current one, so re-opening a playing song doesn't restart it.
    func open(_ song: Song) throws {
        if currentSong?.id == song.id { return }
        do {
            let store = try SongFileStore()
            try playback.load(url: store.url(for: song.fileName))
            currentSong = song
            selectedLoopID = nil
            isLoopEnabled = false
        } catch {
            currentSong = nil
            selectedLoopID = nil
            isLoopEnabled = false
            throw error
        }
    }

    // MARK: - Loops

    /// A tap on a loop in the phone's list: select it and turn it on, or turn it off if it's already playing.
    func toggleLoop(_ loop: Loop) {
        if isLoopEnabled && selectedLoopID == loop.id {
            isLoopEnabled = false
        } else {
            selectedLoopID = loop.id
            isLoopEnabled = true
        }
        applyLoopState()
    }

    /// The Watch's loop button.
    func toggleLoopEnabled() {
        if selectedLoopID == nil { selectedLoopID = loops.first?.id }
        guard selectedLoopID != nil else { return }
        isLoopEnabled.toggle()
        applyLoopState()
    }

    func disableLoop() {
        isLoopEnabled = false
        applyLoopState()
    }

    func selectNextLoop() { moveSelection(by: 1) }
    func selectPreviousLoop() { moveSelection(by: -1) }

    func loopWillBeDeleted(_ id: UUID) {
        guard selectedLoopID == id else { return }
        selectedLoopID = nil
        isLoopEnabled = false
        applyLoopState()
    }

    // MARK: - Commands from the Watch

    func handle(_ command: PlaybackCommand) {
        switch command {
        case .play:
            do { try playback.play() } catch { lastError = error.localizedDescription }
        case .pause:
            playback.pause()
        case .skipBackward:
            playback.skip(by: -Self.skipInterval)
        case .skipForward:
            playback.skip(by: Self.skipInterval)
        case .setSpeed(let speed):
            playback.setSpeed(speed)
        case .selectSong(let id):
            selectSong(id: id)
        case .toggleLoop:
            toggleLoopEnabled()
        case .nextLoop:
            selectNextLoop()
        case .previousLoop:
            selectPreviousLoop()
        }
    }

    // MARK: - State for the Watch

    func snapshot() -> PlaybackSnapshot {
        PlaybackSnapshot(
            currentSong: currentSong.map { SongSummary(id: $0.id, title: $0.title, artist: $0.artist) },
            isPlaying: playback.isPlaying,
            speed: playback.speed,
            activeLoopName: selectedLoop?.name,
            isLoopEnabled: isLoopEnabled
        )
    }

    func songSummaries() -> [SongSummary] {
        let descriptor = FetchDescriptor<Song>(sortBy: [SortDescriptor(\.dateAdded, order: .reverse)])
        // If the fetch fails, the Watch simply shows an empty list.
        let songs = (try? context.fetch(descriptor)) ?? []
        return songs.map { SongSummary(id: $0.id, title: $0.title, artist: $0.artist) }
    }
    
    private(set) var libraryRevision = 0
    func libraryDidChange() {
        libraryRevision += 1
    }

    // MARK: - Private

    private func selectSong(id: UUID) {
        let descriptor = FetchDescriptor<Song>(predicate: #Predicate { $0.id == id })
        do {
            guard let song = try context.fetch(descriptor).first else { return }
            try open(song)
            try playback.play()
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func moveSelection(by step: Int) {
        let all = loops
        guard !all.isEmpty else { return }
        let current = all.firstIndex { $0.id == selectedLoopID } ?? (step > 0 ? -1 : 0)
        let next = ((current + step) % all.count + all.count) % all.count
        selectedLoopID = all[next].id
        applyLoopState()
    }

    /// Makes the audio engine match the selected/enabled state.
    private func applyLoopState() {
        if isLoopEnabled, let loop = selectedLoop {
            do {
                try playback.setLoop(start: loop.startTime, end: loop.endTime)
            } catch {
                isLoopEnabled = false
                playback.clearLoop()
                lastError = error.localizedDescription
            }
        } else {
            playback.clearLoop()
        }
    }
}
