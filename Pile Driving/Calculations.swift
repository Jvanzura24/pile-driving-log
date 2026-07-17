import Foundation

enum Calc {
    /// Free-fall physics estimate: h = (g/8) * t^2, default g = 32.2 ft/s^2 -> k = 4.025
    static let defaultK = 4.025

    /// Blows slower than this are almost certainly a human pause (repositioning,
    /// switching the depth increment, adjusting leads, etc.) rather than a real
    /// hammer cycle — exclude them from stroke/rate averaging so a brief pause
    /// doesn't get misread as a multi-thousand-foot "stroke" via k*t^2.
    static let minPlausibleBPM: Double = 15 // ~4 sec between blows

    /// Absolute physical ceiling on stroke for any known pile hammer — a second
    /// safety net in case a custom k coefficient is set unusually high.
    static let maxPlausibleStrokeFt: Double = 15

    struct StrokeResult {
        var strokeFt: Double? = nil
        var bpm: Double? = nil
        var excluded = false
    }

    static func computeStroke(hammer: Hammer, intervalSec: Double) -> StrokeResult {
        guard intervalSec > 0 else { return StrokeResult() }
        let bpm = 60 / intervalSec
        if bpm < minPlausibleBPM { return StrokeResult(excluded: true) }

        if hammer.method == .table {
            let table = hammer.table
                .compactMap { row -> (bpm: Double, strokeFt: Double)? in
                    guard let b = Double(row.bpm), let s = Double(row.strokeFt) else { return nil }
                    return (b, s)
                }
                .sorted { $0.bpm < $1.bpm }
            guard let first = table.first, let last = table.last else { return StrokeResult(bpm: bpm) }
            if table.count == 1 || bpm <= first.bpm { return StrokeResult(strokeFt: first.strokeFt, bpm: bpm) }
            if bpm >= last.bpm { return StrokeResult(strokeFt: last.strokeFt, bpm: bpm) }
            for i in 0..<(table.count - 1) {
                let a = table[i], b = table[i + 1]
                if bpm >= a.bpm && bpm <= b.bpm {
                    let frac = (bpm - a.bpm) / (b.bpm - a.bpm)
                    return StrokeResult(strokeFt: a.strokeFt + frac * (b.strokeFt - a.strokeFt), bpm: bpm)
                }
            }
            return StrokeResult(bpm: bpm)
        }

        // formula method
        let k = Double(hammer.k) ?? defaultK
        let strokeFt = k * intervalSec * intervalSec
        if strokeFt > maxPlausibleStrokeFt { return StrokeResult(excluded: true) }
        return StrokeResult(strokeFt: strokeFt, bpm: bpm)
    }

    /// Given the multi-row "blows/ft @ stroke" driving criteria table and the
    /// current average stroke, find the applicable row: the highest stroke
    /// threshold at or below the actual stroke (matching how these criteria are
    /// read in the field — e.g. "50 blows/ft @ 7.5' stroke, 45 @ 8.0'..." means
    /// once you're driving at ~8.0' stroke or higher, 45 blows/ft is what counts).
    static func matchCriteriaRow(table: [CriteriaRow], avgStroke: Double?) -> (blows: Double, strokeFt: Double)? {
        guard let avgStroke else { return nil }
        let rows = table
            .compactMap { row -> (blows: Double, strokeFt: Double)? in
                guard let b = Double(row.blows), let s = Double(row.strokeFt) else { return nil }
                return (b, s)
            }
            .sorted { $0.strokeFt < $1.strokeFt }
        var match: (blows: Double, strokeFt: Double)? = nil
        for row in rows where avgStroke >= row.strokeFt {
            match = row
        }
        return match
    }

    /// Blows/ft criteria are defined per foot; scale to whatever fraction of a
    /// foot the current depth increment represents (e.g. 120 blows/ft -> 60
    /// blows in a 6" increment, 20 blows in a 2" increment).
    static func scaleBlowsToIncrement(_ blowsPerFoot: Double?, depthIncrement: Double) -> Double? {
        guard let blowsPerFoot else { return nil }
        return blowsPerFoot * (depthIncrement != 0 ? depthIncrement : 1)
    }

    static func avgStroke(hammer: Hammer, blows: [Blow]) -> Double? {
        guard blows.count > 1 else { return nil }
        var sum = 0.0
        var n = 0
        for i in 1..<blows.count {
            let iv = (blows[i].t - blows[i - 1].t) / 1000
            if let s = computeStroke(hammer: hammer, intervalSec: iv).strokeFt {
                sum += s
                n += 1
            }
        }
        return n > 0 ? sum / Double(n) : nil
    }

    struct FootStats {
        var avgStroke: Double?
        var avgBpm: Double?
        var durationS: Double
    }

    static func footStats(hammer: Hammer, foot: FootRecord) -> FootStats {
        var sumS = 0.0, sumB = 0.0
        var n = 0
        if foot.blows.count > 1 {
            for i in 1..<foot.blows.count {
                let iv = (foot.blows[i].t - foot.blows[i - 1].t) / 1000
                let r = computeStroke(hammer: hammer, intervalSec: iv)
                if let s = r.strokeFt, let b = r.bpm {
                    sumS += s
                    sumB += b
                    n += 1
                }
            }
        }
        let durS = foot.blows.count > 1 ? (foot.blows[foot.blows.count - 1].t - foot.blows[0].t) / 1000 : 0
        return FootStats(
            avgStroke: n > 0 ? sumS / Double(n) : nil,
            avgBpm: n > 0 ? sumB / Double(n) : nil,
            durationS: durS
        )
    }

    static func footElevation(pile: Pile, footMark: Double) -> Double? {
        let fd = pile.formData
        guard !fd.templateElevNA, let t = Double(fd.templateElev) else { return nil }
        return t - footMark
    }
}

// MARK: - Depth increment presets

struct IncrementPreset {
    let label: String
    let value: Double
}

let incrementPresets = [
    IncrementPreset(label: "1 ft", value: 1),
    IncrementPreset(label: "6 in", value: 0.5),
    IncrementPreset(label: "2 in", value: 2.0 / 12.0),
]

func incrementLabel(_ depthIncrement: Double) -> String {
    let v = depthIncrement != 0 ? depthIncrement : 1
    if let preset = incrementPresets.first(where: { abs($0.value - v) < 0.001 }) {
        return preset.label
    }
    let inches = v * 12
    return inches == inches.rounded() ? "\(Int(inches)) in" : String(format: "%.2f ft", v)
}

// MARK: - Formatting

func fmt0(_ n: Double?) -> String {
    guard let n, n.isFinite else { return "—" }
    return String(Int(n.rounded()))
}

func fmt1(_ n: Double?) -> String {
    guard let n, n.isFinite else { return "—" }
    return String(format: "%.1f", n)
}

/// Rounds a hammer stroke height to the nearest half foot — the granularity
/// stroke is read and recorded at in the field.
func roundStrokeHalf(_ n: Double?) -> Double? {
    guard let n, n.isFinite else { return nil }
    return (n * 2).rounded() / 2
}

/// Formats an average stroke height rounded to the nearest 0.5 ft (e.g. "7.5").
func fmtStroke(_ n: Double?) -> String {
    guard let r = roundStrokeHalf(n) else { return "—" }
    return String(format: "%.1f", r)
}

func fmt3(_ n: Double?) -> String {
    guard let n, n.isFinite else { return "—" }
    return String(format: "%.3f", n)
}

func fmtBlowsThreshold(_ n: Double?) -> String {
    guard let n, n.isFinite else { return "—" }
    return n == n.rounded() ? String(Int(n)) : String(format: "%.1f", n)
}

/// Plain number without trailing ".0" — for foot marks in exports.
func fmtNum(_ n: Double) -> String {
    n == n.rounded() ? String(Int(n)) : String(format: "%.3g", n)
}

private let clockFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "h:mm a"
    return f
}()

private let timeInputFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "HH:mm"
    return f
}()

func fmtClock(_ ms: Double) -> String {
    clockFormatter.string(from: Date(timeIntervalSince1970: ms / 1000))
}

func toTimeInputValue(_ ms: Double) -> String {
    timeInputFormatter.string(from: Date(timeIntervalSince1970: ms / 1000))
}

func fmtDuration(_ ms: Double?) -> String {
    guard let ms, ms.isFinite, ms >= 0 else { return "—" }
    let totalSec = Int(ms / 1000)
    let h = totalSec / 3600
    let m = (totalSec % 3600) / 60
    let s = totalSec % 60
    if h > 0 { return "\(h)h \(m)m \(s)s" }
    if m > 0 { return "\(m)m \(s)s" }
    return "\(s)s"
}
