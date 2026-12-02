//
//  AddLoopForm.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI

struct AddLoopForm: View {
    @Bindable var viewModel: PlayerVM

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add a New Loop").font(.headline)

            TextField("Loop name", text: $viewModel.draft.name)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)

            HStack(alignment: .top, spacing: 12) {
                LoopTimeField(
                    title: "Start",
                    time: $viewModel.draft.start,
                    range: 0...viewModel.playback.duration,
                    onUseCurrent: viewModel.setDraftStartToCurrent
                )
                Text("–").padding(.top, 36)
                LoopTimeField(
                    title: "End",
                    time: $viewModel.draft.end,
                    range: 0...viewModel.playback.duration,
                    onUseCurrent: viewModel.setDraftEndToCurrent
                )
            }

            Toggle("Preview loop", isOn: $viewModel.isPreviewing)
                .tint(.purple)

            if viewModel.draftRegion == nil {
                Text("The end must be at least 0.5 seconds after the start.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .onChange(of: viewModel.isPreviewing) { viewModel.applyPreview() }
        .onChange(of: viewModel.draftRegion) { viewModel.applyPreview() }
    }
}

struct LoopTimeField: View {
    let title: String
    @Binding var time: TimeInterval
    let range: ClosedRange<TimeInterval>
    let onUseCurrent: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(TimeFormat.clock(time)).font(.title3.monospacedDigit())
            Button("Use current", action: onUseCurrent)
                .font(.caption)
                .buttonStyle(.bordered)
            Stepper(value: $time, in: range, step: 0.1) {
                Text("Adjust \(title) time")
            }
            .labelsHidden()
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
    }
}
