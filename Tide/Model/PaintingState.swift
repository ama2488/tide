import SwiftUI

/// Exactly how today's painting looks. Built continuously from the cycle day,
/// so the whole cycle reads as one slowly changing painting and no two days
/// are alike:
/// - colors blend between neighboring moments' palettes, day by day
/// - each season's gesture grows through the season
/// - weather thickens or thins as the season goes on
/// - crossover days carry a fading echo of the season before
struct PaintingState {
    /// Four blended wash colors, deepest first, as hex.
    let hexes: [UInt32]
    /// 0 = light painting, 1 = deep painting (blended, so it shifts gradually).
    let darkness: Double
    let motif: MomentArt.Motif
    /// The previous season's gesture, fading out on crossover days.
    let echo: MomentArt.Motif?
    let echoAmount: Double
    /// 0–1: how far through the current season today is.
    let growth: Double
    let weather: MomentArt.Weather
    /// 0–1: how much weather.
    let weatherAmount: Double
    let moonPhase: Double
    let seed: Int

    var colors: [Color] { hexes.map { Color(hex: $0) } }
    var lightText: Bool { darkness > 0.5 }

    /// The bare paper: warm white by day, deep ink-dark at night.
    static func paper(night: Bool) -> UInt32 { night ? 0x141210 : 0xF6F1E7 }

    /// The waves along the top of a pop-up, back to front: the day's three
    /// deepest colors. By day they're let down with a little water; at night
    /// they sink toward blue-violet, with a touch of moonlight.
    func waves(night: Bool) -> [UInt32] {
        hexes.prefix(3).map { hex in
            night ? Self.mix(Self.mix(hex, 0x24203A, 0.28), 0xF8EBD2, 0.06)
                  : Self.mix(hex, Self.paper(night: false), 0.12)
        }
    }

    /// The paper the washes sit on: light for light days, deep for deep ones, blended between.
    var base: (top: Color, bottom: Color) {
        (Color(hex: Self.mix(hexes[3], hexes[0], darkness)),
         Color(hex: Self.mix(hexes[2], hexes[1], darkness)))
    }

    static func make(day rawDay: Int, calendar: CycleCalendar) -> PaintingState {
        let length = max(calendar.cycleLength, 1)
        let day = min(max(rawDay, 1), length)
        let moment = calendar.moment(forDay: day)
        let art = moment.content.art

        // --- colors: blend between the palettes anchored at each moment's middle day
        var anchors: [(position: Double, hexes: [UInt32], dark: Double)] = []
        for m in Moment.allCases {
            guard let r = calendar.days(of: m) else { continue }
            let a = m.content.art
            anchors.append(((Double(r.lowerBound) + Double(r.upperBound)) / 2, a.palette, a.lightText ? 1 : 0))
        }
        anchors.sort { $0.position < $1.position }
        if let first = anchors.first, let last = anchors.last {
            // wrap around the cycle so the last days flow back into day 1
            anchors.insert((last.position - Double(length), last.hexes, last.dark), at: 0)
            anchors.append((first.position + Double(length), first.hexes, first.dark))
        }

        let x = Double(day)
        var blended = art.palette
        var darkness = art.lightText ? 1.0 : 0.0
        if let i = anchors.indices.dropLast().first(where: { anchors[$0].position <= x && x <= anchors[$0 + 1].position }) {
            let a = anchors[i], b = anchors[i + 1]
            let span = b.position - a.position
            let t = span > 0 ? smooth((x - a.position) / span) : 0
            blended = zip(a.hexes, b.hexes).map { mix($0, $1, t) }
            darkness = a.dark + (b.dark - a.dark) * t
        }

        // --- growth through the season
        let phase = moment.phase
        let bounds = calendar.bounds(of: phase)
        let seasonLength = max(bounds.end - bounds.start + 1, 1)
        let growth = min(max(Double(rawDay - bounds.start) + 0.5, 0) / Double(seasonLength), 1)

        // --- weather builds or thins with the season
        let weatherAmount: Double = switch phase {
        case .menstrual: 1 - 0.6 * growth
        case .follicular: 0.3 + 0.7 * growth
        case .ovulatory: 0.65 + 0.35 * growth
        case .luteal: moment == .beforeBleeding ? 0.45 : 0.25 + 0.75 * growth
        }

        // --- echo of yesterday's gesture on the day it changes
        let yesterday = day == 1 ? length : day - 1
        let previous = calendar.moment(forDay: yesterday).content.art.motif
        let echo = previous != art.motif ? previous : nil

        return PaintingState(
            hexes: blended,
            darkness: darkness,
            motif: art.motif,
            echo: echo,
            echoAmount: echo == nil ? 0 : 0.45,
            growth: growth,
            weather: art.weather,
            weatherAmount: weatherAmount,
            moonPhase: min(Double(day - 1) / Double(length), 0.999),
            seed: rawDay
        )
    }

    // MARK: helpers

    private static func smooth(_ t: Double) -> Double { t * t * (3 - 2 * t) }

    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        func channel(_ shift: UInt32) -> UInt32 {
            let ca = Double((a >> shift) & 0xFF), cb = Double((b >> shift) & 0xFF)
            return UInt32((ca + (cb - ca) * t).rounded()) << shift
        }
        return channel(16) | channel(8) | channel(0)
    }
}

extension PaintingState {
    /// The painting behind the welcome screens: a soft dawn, with the moon
    /// in whatever phase that step shows.
    static func onboarding(moonPhase: Double, seed: Int) -> PaintingState {
        PaintingState(
            hexes: [0xB9808E, 0xE3A487, 0xF0C4A4, 0xF7E4D3],
            darkness: 0,
            motif: .ripples,
            echo: nil,
            echoAmount: 0,
            growth: 0.5,
            weather: .motes,
            weatherAmount: 0.4,
            moonPhase: moonPhase,
            seed: seed
        )
    }
}
