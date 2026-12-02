//
//  LoopView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI
import TempoLoopShared

struct LoopView: View {
    let viewModel: WatchVM

    var body: some View {
        VStack(spacing: 14) {
            Button {
                viewModel.toggleLoop()
            } label: {
                Image(systemName: "repeat")
                    .font(.title2)
                    .frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(.borderedProminent)
            .tint(viewModel.snapshot.isLoopEnabled ? .purple : .gray.opacity(0.4))
            .accessibilityLabel("A-B loop")
            .accessibilityValue(viewModel.snapshot.isLoopEnabled ? "On" : "Off")

            HStack {
                Button("Previous loop", systemImage: "chevron.left") {
                    viewModel.previousLoop()
                }
                .labelStyle(.iconOnly)

                Text(viewModel.snapshot.activeLoopName ?? "No loop")
                    .font(.headline)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)

                Button("Next loop", systemImage: "chevron.right") {
                    viewModel.nextLoop()
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.circle)
        }
        .navigationTitle("A - B Loop")
    }
}
