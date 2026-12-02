//
//  PlaybackService.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import AVFoundation
import Observation
import TempoLoopShared

enum PlaybackError: LocalizedError {
    case cannotOpenFile
    case invalidLoop

    var errorDescription: String? {
        switch self {
        case .cannotOpenFile: "TempoLoop couldn't open this song's audio file."
        case .invalidLoop: "A loop must be at least half a second long and stay inside the song."
        }
    }
}

@MainActor
@Observable
final class PlaybackService {
    private(set) var isPlaying = false
    private(set) var duration: TimeInterval = 0
    private(set) var speed: Double = PlaybackSpeed.normal
    private(set) var loop: LoopRegion?

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let player = AVAudioPlayerNode()
    @ObservationIgnored private let timePitch = AVAudioUnitTimePitch()
    @ObservationIgnored private var file: AVAudioFile?
    @ObservationIgnored private var startFrame: AVAudioFramePosition = 0
    @ObservationIgnored private var pausedTime: TimeInterval = 0
    @ObservationIgnored private var generation = 0

    // Loop bookkeeping, in frames of the source file.
    @ObservationIgnored private var firstPassFrames: AVAudioFramePosition = 0
    @ObservationIgnored private var loopStartFrame: AVAudioFramePosition = 0
    @ObservationIgnored private var loopLengthFrames: AVAudioFramePosition = 0

    private nonisolated enum SegmentKind: Sendable {
        case toEndOfSong, firstLoopPass, loopRepeat
    }

    init() {
        engine.attach(player)
        engine.attach(timePitch)
    }

    /// Current playback position in seconds. Read it on demand; it is not observed.
    var currentTime: TimeInterval {
        guard let file else { return 0 }
        guard isPlaying,
              let nodeTime = player.lastRenderTime,
              let playerTime = player.playerTime(forNodeTime: nodeTime)
        else { return pausedTime }

        let played = playerTime.sampleTime
        let frame: AVAudioFramePosition
        if loop != nil, loopLengthFrames > 0 {
            frame = played < firstPassFrames
                ? startFrame + played
                : loopStartFrame + (played - firstPassFrames) % loopLengthFrames
        } else {
            frame = startFrame + played
        }
        let seconds = Double(frame) / file.processingFormat.sampleRate
        return min(max(seconds, 0), duration)
    }

    func load(url: URL) throws {
        stop()
        loop = nil

        let audioFile: AVAudioFile
        do {
            audioFile = try AVAudioFile(forReading: url)
        } catch {
            throw PlaybackError.cannotOpenFile
        }

        let format = audioFile.processingFormat
        engine.disconnectNodeOutput(player)
        engine.disconnectNodeOutput(timePitch)
        engine.connect(player, to: timePitch, format: format)
        engine.connect(timePitch, to: engine.mainMixerNode, format: format)
        timePitch.rate = Float(speed)

        file = audioFile
        duration = Double(audioFile.length) / format.sampleRate
        schedule(from: 0)
    }

    func play() throws {
        guard file != nil, !isPlaying else { return }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback)
        try session.setActive(true)

        if !engine.isRunning {
            try engine.start()
        }
        player.play()
        isPlaying = true
    }

    func pause() {
        guard isPlaying else { return }
        pausedTime = currentTime
        player.pause()
        isPlaying = false
    }

    func togglePlayPause() throws {
        if isPlaying { pause() } else { try play() }
    }

    func seek(to time: TimeInterval) {
        guard file != nil else { return }
        let wasPlaying = isPlaying
        // Stay slightly before the very end so there is always audio left to schedule.
        let target = min(max(time, 0), max(duration - 0.1, 0))
        schedule(from: target) // with a loop active, targets outside A-B snap to A
        if wasPlaying { player.play() }
    }

    func skip(by seconds: TimeInterval) {
        seek(to: currentTime + seconds)
    }

    func setSpeed(_ newSpeed: Double) {
        let clamped = min(max(newSpeed, 0.5), 1.0)
        speed = clamped
        timePitch.rate = Float(clamped)
    }

    func setLoop(start: TimeInterval, end: TimeInterval) throws {
        guard file != nil,
              let region = LoopRegion(start: start, end: end),
              region.end <= duration
        else { throw PlaybackError.invalidLoop }
        apply(loop: region)
    }

    func clearLoop() {
        guard loop != nil else { return }
        apply(loop: nil)
    }

    func stop() {
        generation += 1
        player.stop()
        engine.stop()
        isPlaying = false
        pausedTime = 0
    }

    // MARK: - Private

    private func apply(loop newLoop: LoopRegion?) {
        let wasPlaying = isPlaying
        let position = currentTime // read before anything is rescheduled
        loop = newLoop
        schedule(from: position)
        if wasPlaying { player.play() }
    }

    private func schedule(from time: TimeInterval) {
        guard let file else { return }

        generation += 1
        let token = generation
        player.stop()

        let sampleRate = file.processingFormat.sampleRate

        var begin = time
        if let loop, !(loop.start ..< loop.end).contains(time) {
            begin = loop.start
        }
        startFrame = AVAudioFramePosition(begin * sampleRate)
        pausedTime = begin

        if let loop {
            loopStartFrame = AVAudioFramePosition(loop.start * sampleRate)
            let loopEndFrame = min(AVAudioFramePosition(loop.end * sampleRate), file.length)
            loopLengthFrames = loopEndFrame - loopStartFrame
            firstPassFrames = loopEndFrame - startFrame

            enqueue(startingFrame: startFrame, frameCount: firstPassFrames, kind: .firstLoopPass, token: token)
            for _ in 0..<3 { enqueueLoopRepeat(token: token) }
        } else {
            let remaining = file.length - startFrame
            enqueue(startingFrame: startFrame, frameCount: remaining, kind: .toEndOfSong, token: token)
        }
    }

    private func enqueueLoopRepeat(token: Int) {
        enqueue(startingFrame: loopStartFrame, frameCount: loopLengthFrames, kind: .loopRepeat, token: token)
    }

    private func enqueue(
        startingFrame: AVAudioFramePosition,
        frameCount: AVAudioFramePosition,
        kind: SegmentKind,
        token: Int
    ) {
        guard let file, frameCount > 0 else { return }
        player.scheduleSegment(
            file,
            startingFrame: startingFrame,
            frameCount: AVAudioFrameCount(frameCount),
            at: nil,
            completionCallbackType: .dataPlayedBack
        ) { @Sendable [weak self] _ in
            // Called on an audio thread, so hop back to the main actor.
            Task { @MainActor in self?.segmentFinished(kind: kind, token: token) }
        }
    }

    private func segmentFinished(kind: SegmentKind, token: Int) {
        guard token == generation else { return } // stale callback from an interrupted schedule
        switch kind {
        case .toEndOfSong:
            isPlaying = false
            schedule(from: 0)
        case .firstLoopPass:
            break // the queued repeats are already playing next
        case .loopRepeat:
            enqueueLoopRepeat(token: token) // top the queue back up
        }
    }
}
