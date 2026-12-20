import Foundation

enum Quelle: String, CaseIterable, Identifiable {
    case display="Display", led="LED", aus="Nur Ton"
    var id: String { rawValue }
    var symbol: String {
        switch self {case .display: return "sun.max"; case .led: return "flashlight.on.fill"; case .aus:return "headphones"}
    }
}
enum Verlauf: String, CaseIterable, Identifiable {
    case atem="Atemlicht",klang="Klangwelle",bluete="Farbreise",abend="Abendlicht",see="Seegang",ruhe="Ruhepol"
    var id: String {rawValue}
    static let empfohlen:[Verlauf]=[.atem,.ruhe,.bluete,.abend,.klang,.see]
    var symbol:String {
        switch self {
        case .atem:return "wind"
        case .klang:return "waveform"
        case .bluete:return "camera.macro"
        case .abend:return "moon.stars"
        case .see:return "water.waves"
        case .ruhe:return "circle.dotted"
        }
    }
    var info:String {
        switch self {
        case .atem: return "5 Sekunden heller, 5 Sekunden dunkler. Folge dem Licht beim Atmen nur, wenn es sich angenehm anfühlt."
        case .klang:return "Das Licht schwillt mit jedem neuen Akkord an. Eine Welle dauert 9 Sekunden."
        case .bluete:return "Drei langsame Wellen überlagern sich. Auf dem Display entfaltet sich eine Blüte in wechselnden Farben."
        case .abend:return "Niedrige Helligkeit, die in der ersten Hälfte der Reise bis auf null sinkt. Danach bleibt nur der Ton."
        case .see:return "Lange Wellen laufen übereinander. Die kürzere folgt der Brandung der Klangwelt Meeresluft."
        case .ruhe:return "Ein fast gleichmäßiges Licht mit einem leichten, 18 Sekunden langen Helligkeitsverlauf."
        }
    }
    func hinweis(_ t:Double)->String {
        switch self {
        case .atem: return t.truncatingRemainder(dividingBy:10)<5 ? "Einatmen" : "Ausatmen"
        default:return rawValue
        }
    }
    // Alle Werte sind dimensionslose Zielpegel. Die tatsächliche Beleuchtungsstärke
    // hängt von Gerät, Oberfläche und Entfernung ab. Keine Lux-Kalibrierung.
    func pegel(zeit t:Double,dauer d:Double)->Double {
        guard d>0, t>=0, t<d else {return 0}
        func s(_ x:Double)->Double {let v=min(1,max(0,x)); return v*v*(3-2*v)}
        func w(_ sek:Double,_ phase:Double=0)->Double {(1-cos(2*Double.pi*t/sek+phase))*0.5}
        let huelle=s(t/4)*s((d-t)/10)
        let wert:Double
        switch self {
        case .atem: wert=0.16+0.84*w(10)
        case .ruhe: wert=0.43+0.15*w(18)
        case .klang: wert=0.22+0.69*w(9)+0.09*w(36)
        case .bluete: wert=0.18+0.42*w(9)+0.23*w(16)+0.17*w(24,0.5)
        case .see:
            let flut = (1+cos(2*Double.pi*t*7/72+0.55*sin(2*Double.pi*t*3/72)+0.75))/2
            wert=0.17+0.48*flut*flut+0.35*w(24)
        case .abend:
            guard t < d*0.5 else {return 0}
            return 0.36*s(t/6)*(1-s((t-6)/max(1,d*0.5-6)))
        }
        return max(0,min(1,wert*huelle))
    }
}
enum Muster: String, CaseIterable, Identifiable {
    case aus="Standard", wandel="Formenfluss", spirale="Spirale", gitter="Gitter", tunnel="Tunnel"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .aus: return "circle"
        case .wandel: return "sparkles"
        case .spirale: return "hurricane"
        case .gitter: return "circle.hexagongrid"
        case .tunnel: return "target"
        }
    }
    var info: String {
        switch self {
        case .aus: return "Die gewohnte Lichtform des gewählten Verlaufs."
        case .wandel: return "Weiche räumliche Texturen aus Spirale, Gitter und Tunnel gehen langsam ineinander über."
        case .spirale: return "Gegenläufige, sanft fließende Spiralbögen auf dem Display."
        case .gitter: return "Ein weiches, atmendes Wabengitter mit fließenden Farbübergängen auf dem Display."
        case .tunnel: return "Konzentrische Ringe und zarte Linien ziehen ruhig aus der Mitte nach außen."
        }
    }
    struct Gewichte {
        let spirale, gitter, tunnel: Double
    }
    func gewichte(zeit t: Double) -> Gewichte {
        switch self {
        case .aus: return Gewichte(spirale: 0, gitter: 0, tunnel: 0)
        case .spirale: return Gewichte(spirale: 1, gitter: 0, tunnel: 0)
        case .gitter: return Gewichte(spirale: 0, gitter: 1, tunnel: 0)
        case .tunnel: return Gewichte(spirale: 0, gitter: 0, tunnel: 1)
        case .wandel:
            let u = 2 * Double.pi * max(0, t) / 54.0
            let a = pow((1 + cos(u)) * 0.5, 1.5)
            let b = pow((1 + cos(u - 2 * Double.pi / 3)) * 0.5, 1.5)
            let c = pow((1 + cos(u - 4 * Double.pi / 3)) * 0.5, 1.5)
            let s = max(1e-6, a + b + c)
            return Gewichte(spirale: a / s, gitter: b / s, tunnel: c / s)
        }
    }
}
struct Lichtwahl {
    var quelle: Quelle = .display
    var verlauf: Verlauf
    var muster: Muster = .aus
    var staerke = 0.58
    var flimmern = false
    var flimmerHz = 8.0
    var flimmerMax = 0.5            // einstellbares LED-Limit, Standard 50 %

    var aktivesMuster: Muster { quelle == .display ? muster : .aus }
    var aktivesFlimmern: Bool { quelle == .led && flimmern }

    func anzeige(_ t: Double) -> String {
        var teile = [verlauf.hinweis(t)]
        if aktivesMuster != .aus { teile.append(aktivesMuster.rawValue) }
        if aktivesFlimmern { teile.append("Flimmern \(Int(flimmerHz)) Hz") }
        return teile.joined(separator: " · ")
    }

    func wert(_ t: Double, _ d: Double) -> Double {
        quelle == .aus ? 0 : verlauf.pegel(zeit: t, dauer: d) * min(1, max(0, staerke))
    }
}

// Nur eine gleichmäßig gedimmte, durchgehend eingeschaltete LED. Auch beim
// Springen oder Verstellen der Stärke begrenzen wir die Änderung pro Sekunde.
struct Dimmung {
    private(set) var aktuell=0.0
    private var zuletzt: Double?
    static let maximum = 0.25
    mutating func schritt(ziel:Double,jetzt:Double)->Double {
        let dt=min(0.35,max(0,jetzt-(zuletzt ?? jetzt)))
        zuletzt=jetzt
        let delta=min(1,max(0,ziel))*Self.maximum-aktuell
        aktuell+=min(0.085*dt,max(-0.085*dt,delta))
        return min(Self.maximum,max(0,aktuell))
    }
}
