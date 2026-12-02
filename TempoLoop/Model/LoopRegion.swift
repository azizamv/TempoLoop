//
//  LoopRegion.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import Foundation

/// A validated A-B section of a song, in seconds.
struct LoopRegion: Equatable, Sendable {
    static let minimumLength: TimeInterval = 0.5

    let start: TimeInterval
    let end: TimeInterval

    init?(start: TimeInterval, end: TimeInterval) {
        guard start >= 0, end - start >= Self.minimumLength else { return nil }
        self.start = start
        self.end = end
    }
}
