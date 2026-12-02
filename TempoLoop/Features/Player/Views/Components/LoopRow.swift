//
//  LoopRow.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI

enum LoopPalette {
    /// Placeholder colors until they move into the DesignSystem.
    static let colors: [Color] = [.blue, .red, .green, .orange, .teal, .pink]

    static func color(forNumber number: Int) -> Color {
        colors[(number - 1) % colors.count]
    }
}

struct LoopRow: View {
    let number: Int
    let loop: Loop
    let isActive: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text("\(number)")
                .font(.title3.bold())
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(LoopPalette.color(forNumber: number), in: RoundedRectangle(cornerRadius: 6))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(loop.name).font(.headline)
                Text("\(TimeFormat.clock(loop.startTime)) - \(TimeFormat.clock(loop.endTime))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isActive {
                Image(systemName: "repeat").foregroundStyle(.purple)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
