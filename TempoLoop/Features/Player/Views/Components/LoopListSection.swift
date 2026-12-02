//
//  LoopListSection.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI

struct LoopListSection: View {
    let viewModel: PlayerVM

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("A - B Loop")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top, 12)

            Button {
                viewModel.beginAddingLoop()
            } label: {
                Label("Add an A-B Loop", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal)

            if viewModel.sortedLoops.isEmpty {
                ContentUnavailableView(
                    "No loop created",
                    systemImage: "repeat",
                    description: Text("Start by adding a new loop")
                )
            } else {
                List {
                    ForEach(Array(viewModel.sortedLoops.enumerated()), id: \.element.id) { index, loop in
                        Button {
                            viewModel.toggleLoop(loop)
                        } label: {
                            LoopRow(number: index + 1, loop: loop, isActive: viewModel.activeLoopID == loop.id)
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                viewModel.deleteLoop(loop)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
    }
}
