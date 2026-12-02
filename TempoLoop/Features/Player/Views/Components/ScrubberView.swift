//
//  ScrubberView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI

struct ScrubberView: View {
    let viewModel: PlayerVM
    @State private var dragTime: TimeInterval?

    var body: some View {
        let playback = viewModel.playback

        VStack(spacing: 6) {
            WaveformView(
                playback: playback,
                peaks: viewModel.waveform,
                isLoading: viewModel.isLoadingWaveform,
                loopMarks: viewModel.loopMarks,
                draft: viewModel.isAddingLoop ? viewModel.draftRegion : nil,
                dragTime: $dragTime
            )
            .frame(height: 80)

            TimelineView(.periodic(from: .now, by: 0.1)) { _ in
                let time = dragTime ?? playback.currentTime
                HStack {
                    Text(TimeFormat.clock(time))
                    Spacer()
                    Text("-" + TimeFormat.clock(playback.duration - time))
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            }

            if viewModel.waveformFailed {
                Text("Waveform unavailable for this file. Playback still works.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
