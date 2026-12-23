import Foundation
import LoomSIMD

struct ScenePhases3D {
    static let clockWrap: Double = 4096
    static let gustEase: Double = 0.6

    var time: Double?
    var gust: Double = 1
    var wind: Double = 1
    var gustTurns: Double = 0
    var sway: Double = 0
    var clouds = SIMD2<Double>(0, 0)

    static func windFactor(_ wind: F3) -> Float {
        let strength = simd_length(F3(wind.x, 0, wind.z))
        return strength > 1e-3 ? min(2, 0.4 + strength * 0.3) : 1
    }

    static func wraps(_ time: Double) -> Float { Float((time / clockWrap).rounded(.down)) }

    static func clock(_ time: Double) -> Float { Float(time.truncatingRemainder(dividingBy: clockWrap)) }

    mutating func advance(to now: Double, windFactor: Float, gust wantedGust: Float, cloudVelocity: (Double) -> SIMD2<Double>) {
        let wantedWind = Double(windFactor), wantedGust = Double(wantedGust)
        if let last = time, now >= last, now - last < 5 {
            let dt = now - last
            let ease = 1 - exp(-dt / Self.gustEase)
            wind += (wantedWind - wind) * ease
            gust += (wantedGust - gust) * ease
            gustTurns += 0.55 * wind * gust * dt
            sway = (sway + 1.05 * gust * dt).truncatingRemainder(dividingBy: 2 * .pi)
            clouds -= cloudVelocity(gust) * dt
        } else {
            wind = wantedWind
            gust = wantedGust
            gustTurns = 0.55 * wind * gust * now
            sway = (1.05 * gust * now).truncatingRemainder(dividingBy: 2 * .pi)
            clouds = -cloudVelocity(gust) * now
        }
        time = now
    }
}
