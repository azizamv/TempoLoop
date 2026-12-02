//
//  Song.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import Foundation
import SwiftData

@Model
final class Song {
    @Attribute(.unique) var id: UUID
    var title: String
    var artist: String
    /// Name of the copied audio file inside the app's storage. Not a full path.
    var fileName: String
    var duration: TimeInterval
    var dateAdded: Date

    /// Deleting a song also deletes its loops.
    @Relationship(deleteRule: .cascade, inverse: \Loop.song)
    var loops: [Loop] = []

    init(
        id: UUID = UUID(),
        title: String,
        artist: String,
        fileName: String,
        duration: TimeInterval,
        dateAdded: Date = .now
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.fileName = fileName
        self.duration = duration
        self.dateAdded = dateAdded
    }
}
