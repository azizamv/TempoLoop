//
//  Loops.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import Foundation
import SwiftData

@Model
final class Loop {
    var id: UUID
    var name: String
    /// Loop boundaries, in seconds from the start of the song.
    var startTime: TimeInterval
    var endTime: TimeInterval
    /// Display order within the song (0-based).
    var position: Int
    var song: Song?

    init(
        id: UUID = UUID(),
        name: String,
        startTime: TimeInterval,
        endTime: TimeInterval,
        position: Int
    ) {
        self.id = id
        self.name = name
        self.startTime = startTime
        self.endTime = endTime
        self.position = position
    }
}
