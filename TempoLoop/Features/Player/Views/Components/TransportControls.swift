//
//  TransportControls.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI

struct TransportControls: View {
    let viewModel: PlayerVM

    var body: some View {
        HStack(spacing: 32) {
            Button("Back 5 seconds", systemImage: "gobackward.5") {
                viewModel.skip(by: -PlayerVM.skipInterval)
            }

            Button {
                viewModel.togglePlayPause()
            } label: {
                Image(systemName: viewModel.playback.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title)
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .background(.purple, in: Circle())
            }
            .accessibilityLabel(viewModel.playback.isPlaying ? "Pause" : "Play")

            Button("Forward 5 seconds", systemImage: "goforward.5") {
                viewModel.skip(by: PlayerVM.skipInterval)
            }
        }
        .labelStyle(.iconOnly)
        .font(.title2)
        .tint(.purple)
    }
}
