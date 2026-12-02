//
//  WaveformGenerator.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import AVFoundation

nonisolated enum WaveformError: Error {
    case cannotRead
}

nonisolated enum WaveformGenerator {
    /// Returns `binCount` peak values between 0 and 1, one per equal slice of the song.
    @concurrent
    static func generate(from url: URL, binCount: Int) async throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let totalFrames = file.length
        guard totalFrames > 0, binCount > 0 else { return [] }

        let chunkSize: AVAudioFrameCount = 65_536
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: chunkSize) else {
            throw WaveformError.cannotRead
        }
        let channelCount = Int(file.processingFormat.channelCount)

        var peaks = [Float](repeating: 0, count: binCount)
        var framePosition: AVAudioFramePosition = 0

        while framePosition < totalFrames {
            try Task.checkCancellation()
            try file.read(into: buffer, frameCount: chunkSize)

            let framesRead = Int(buffer.frameLength)
            if framesRead == 0 { break }
            guard let channels = buffer.floatChannelData else { throw WaveformError.cannotRead }

            for i in 0..<framesRead {
                var sample: Float = 0
                for channel in 0..<channelCount {
                    sample = max(sample, abs(channels[channel][i]))
                }
                let absoluteFrame = framePosition + AVAudioFramePosition(i)
                let bin = min(Int(absoluteFrame * AVAudioFramePosition(binCount) / totalFrames), binCount - 1)
                if sample > peaks[bin] { peaks[bin] = sample }
            }
            framePosition += AVAudioFramePosition(framesRead)
        }

        // Scale so the loudest slice reaches full height.
        if let loudest = peaks.max(), loudest > 0 {
            peaks = peaks.map { $0 / loudest }
        }
        return peaks
    }
}
