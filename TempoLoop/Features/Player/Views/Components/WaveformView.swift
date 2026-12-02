//
//  WaveformView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI

/// A saved loop, reduced to plain values so the drawing code never touches SwiftData.
nonisolated struct LoopMark: Identifiable, Equatable, Sendable {
    let id: UUID
    let start: TimeInterval
    let end: TimeInterval
    let color: Color
}

/// Everything needed to draw one frame of the waveform.
private nonisolated struct WaveformScene: Sendable {
    let peaks: [Float]
    let loopMarks: [LoopMark]
    let draftRange: ClosedRange<TimeInterval>?
    let duration: TimeInterval
    let playhead: TimeInterval

    func draw(in context: inout GraphicsContext, size: CGSize) {
        guard duration > 0, size.width > 0 else { return }

        func x(_ time: TimeInterval) -> CGFloat {
            CGFloat(min(max(time / duration, 0), 1)) * size.width
        }

        // Saved loops: translucent colored regions behind the bars.
        for mark in loopMarks {
            let rect = CGRect(x: x(mark.start), y: 0,
                              width: max(x(mark.end) - x(mark.start), 1), height: size.height)
            context.fill(Path(rect), with: .color(mark.color.opacity(0.35)))
        }

        // The loop being edited.
        if let draftRange {
            let left = x(draftRange.lowerBound)
            let right = x(draftRange.upperBound)
            let rect = CGRect(x: left, y: 0, width: max(right - left, 1), height: size.height)
            context.fill(Path(rect), with: .color(.purple.opacity(0.4)))
            context.draw(Text("A").font(.caption2.bold()).foregroundStyle(.white),
                         at: CGPoint(x: left + 3, y: 2), anchor: .topLeading)
            context.draw(Text("B").font(.caption2.bold()).foregroundStyle(.white),
                         at: CGPoint(x: right - 3, y: 2), anchor: .topTrailing)
        }

        // Amplitude bars, mirrored around the vertical center.
        let midY = size.height / 2
        if peaks.isEmpty {
            var line = Path()
            line.move(to: CGPoint(x: 0, y: midY))
            line.addLine(to: CGPoint(x: size.width, y: midY))
            context.stroke(line, with: .color(.white.opacity(0.3)), lineWidth: 1)
        } else {
            let step = size.width / CGFloat(peaks.count)
            var bars = Path()
            for (index, peak) in peaks.enumerated() {
                let half = max(CGFloat(peak) * size.height / 2, 0.5)
                let barX = (CGFloat(index) + 0.5) * step
                bars.move(to: CGPoint(x: barX, y: midY - half))
                bars.addLine(to: CGPoint(x: barX, y: midY + half))
            }
            context.stroke(bars, with: .color(.white.opacity(0.75)), lineWidth: max(step * 0.7, 0.5))
        }

        // Playhead.
        var head = Path()
        head.move(to: CGPoint(x: x(playhead), y: 0))
        head.addLine(to: CGPoint(x: x(playhead), y: size.height))
        context.stroke(head, with: .color(.purple), lineWidth: 2)
    }
}

struct WaveformView: View {
    let playback: PlaybackService
    let peaks: [Float]
    let isLoading: Bool
    let loopMarks: [LoopMark]
    let draft: LoopRegion?
    @Binding var dragTime: TimeInterval?

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width

            ZStack {
                TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { _ in
                    let scene = WaveformScene(
                        peaks: peaks,
                        loopMarks: loopMarks,
                        draftRange: draft.map { $0.start...$0.end },
                        duration: playback.duration,
                        playhead: dragTime ?? playback.currentTime
                    )
                    Canvas { context, size in
                        scene.draw(in: &context, size: size)
                    }
                }

                if isLoading {
                    ProgressView()
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        dragTime = time(at: value.location.x, width: width)
                    }
                    .onEnded { value in
                        playback.seek(to: time(at: value.location.x, width: width))
                        dragTime = nil
                    }
            )
        }
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .accessibilityElement()
        .accessibilityLabel("Waveform")
        .accessibilityHint("Swipe up or down to skip 5 seconds")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: playback.skip(by: 5)
            case .decrement: playback.skip(by: -5)
            @unknown default: break
            }
        }
    }

    private func time(at x: CGFloat, width: CGFloat) -> TimeInterval {
        guard width > 0 else { return 0 }
        let fraction = min(max(x / width, 0), 1)
        return Double(fraction) * playback.duration
    }
}
