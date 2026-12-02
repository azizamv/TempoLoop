//
//  TimeFormat.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import Foundation

enum TimeFormat {
    /// "mm.ss.cc" (minutes, seconds, hundredths), matching the designs.
    static func clock(_ time: TimeInterval) -> String {
        let t = max(time, 0)
        let minutes = Int(t) / 60
        let seconds = Int(t) % 60
        let hundredths = Int((t - t.rounded(.down)) * 100)
        return String(format: "%02d.%02d.%02d", minutes, seconds, hundredths)
    }
}
