//
//  PlayerVM.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class PlayerVM {
    struct LoopDraft: Equatable {
        var name = ""
        var start: TimeInterval = 0
        var end: TimeInterval = 0
    }

    static let skipInterval = PlaybackController.skipInterval
    private static let waveformBinCount = 600

    let song: Song
    let controller: PlaybackController

    var errorMessage: String?
    var draft = LoopDraft()
    var isPreviewing = false
    private(set) var isAddingLoop = false
    private(set) var waveform: [Float] = []
    private(set) var isLoadingWaveform = false
    private(set) var waveformFailed = false

    init(song: Song, controller: PlaybackController) {
        self.song = song
        self.controller = controller
    }

    var playback: PlaybackService { controller.playback }
    var activeLoopID: UUID? { controller.activeLoopID }

    var sortedLoops: [Loop] {
        song.loops.sorted { $0.position < $1.position }
    }

    /// Saved loops as plain values for the waveform. Hidden while a loop is being added.
    var loopMarks: [LoopMark] {
        guard !isAddingLoop else { return [] }
        return sortedLoops.enumerated().map { index, loop in
            LoopMark(
                id: loop.id,
                start: loop.startTime,
                end: loop.endTime,
                color: LoopPalette.color(forNumber: index + 1)
            )
        }
    }

    /// The draft as a validated region, or nil if it isn't a usable loop yet.
    var draftRegion: LoopRegion? {
        guard let region = LoopRegion(start: draft.start, end: draft.end),
              region.end <= playback.duration
        else { return nil }
        return region
    }

    // MARK: - Lifecycle

    func prepare() {
        do {
            try controller.open(song)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Playback keeps going when the screen closes; only an unfinished draft is discarded.
    func didLeaveScreen() {
        if isAddingLoop { endAddingLoop() }
    }

    func loadWaveform() async {
        guard waveform.isEmpty, !isLoadingWaveform else { return }
        isLoadingWaveform = true
        defer { isLoadingWaveform = false }

        do {
            let store = try SongFileStore()
            let url = store.url(for: song.fileName)
            waveform = try await WaveformGenerator.generate(from: url, binCount: Self.waveformBinCount)
            waveformFailed = false
        } catch is CancellationError {
            // The screen closed while we were reading; nothing to report.
        } catch {
            waveformFailed = true
        }
    }

    // MARK: - Transport

    func togglePlayPause() {
        do { try playback.togglePlayPause() } catch { errorMessage = error.localizedDescription }
    }

    func skip(by seconds: TimeInterval) {
        playback.skip(by: seconds)
    }

    // MARK: - Saved loops

    func toggleLoop(_ loop: Loop) {
        controller.toggleLoop(loop)
    }

    func deleteLoop(_ loop: Loop) {
        guard let context = song.modelContext else { return }
        controller.loopWillBeDeleted(loop.id)
        context.delete(loop)
        save(context)
    }

    // MARK: - Adding a loop

    func beginAddingLoop() {
        controller.disableLoop()
        isPreviewing = false

        let now = playback.currentTime
        draft = LoopDraft(name: "", start: now, end: min(now + 10, playback.duration))
        isAddingLoop = true
    }

    func cancelAddingLoop() {
        endAddingLoop()
    }

    func setDraftStartToCurrent() { draft.start = playback.currentTime }
    func setDraftEndToCurrent() { draft.end = playback.currentTime }

    /// Called when the preview toggle or the draft's times change.
    func applyPreview() {
        if isPreviewing, let region = draftRegion {
            do {
                try playback.setLoop(start: region.start, end: region.end)
            } catch {
                errorMessage = error.localizedDescription
            }
        } else {
            playback.clearLoop()
        }
    }

    func saveDraft() {
        guard let region = draftRegion else { return }
        guard let context = song.modelContext else {
            errorMessage = "This song isn't attached to the database."
            return
        }

        let trimmed = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let nextPosition = (song.loops.map(\.position).max() ?? -1) + 1
        let loop = Loop(
            name: trimmed.isEmpty ? "Loop \(nextPosition + 1)" : trimmed,
            startTime: region.start,
            endTime: region.end,
            position: nextPosition
        )
        context.insert(loop)
        loop.song = song

        if save(context) {
            endAddingLoop()
        }
    }

    // MARK: - Private

    private func endAddingLoop() {
        isAddingLoop = false
        isPreviewing = false
        playback.clearLoop()
        draft = LoopDraft()
    }

    @discardableResult
    private func save(_ context: ModelContext) -> Bool {
        do {
            try context.save()
            return true
        } catch {
            errorMessage = "Couldn't save your changes: \(error.localizedDescription)"
            return false
        }
    }
}
