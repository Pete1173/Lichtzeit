// ════════════════════════════════════════════════════════════════
// Lichtzeit/Programme.swift  ·  NEUE DATEI
// Zeitgesteuerte Programme für Display- und LED-Schritte.
// Lädt programme.json aus dem Bundle, sonst eingebaute Programme.
// Bleibt in den Schutzgrenzen: 4–12 Hz, Limit 10–100 %, Sofort-Aus.
// ════════════════════════════════════════════════════════════════
import SwiftUI
import AVFoundation
import UIKit

// MARK: - Modell

struct ProgrammSchritt: Equatable {
    var dauer: Double
    var quelle: String = "display"     // "display" | "led"
    var verlauf: String = "atem"       // atem/ruhe/klang/bluete/abend/see
    var muster: String? = nil          // display: aus/wandel/spirale/gitter/tunnel
    var flimmern: Bool? = nil          // led: flimmern an/aus
    var hz: Double? = nil              // led: 4–12
    var staerke: Double? = nil         // 0–1
    var max: Double? = nil             // led-Limit 0.1–1.0
}

extension ProgrammSchritt: Codable {
    private enum K: String, CodingKey {
        case dauer, quelle, verlauf, muster, flimmern, hz, staerke, max
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: K.self)
        dauer    = (try? c.decode(Double.self, forKey: .dauer)) ?? 0
        quelle   = (try? c.decode(String.self, forKey: .quelle)) ?? "display"
        verlauf  = (try? c.decode(String.self, forKey: .verlauf)) ?? "atem"
        muster   = try? c.decode(String.self, forKey: .muster)
        flimmern = try? c.decode(Bool.self,   forKey: .flimmern)
        hz       = try? c.decode(Double.self, forKey: .hz)
        staerke  = try? c.decode(Double.self, forKey: .staerke)
        max      = try? c.decode(Double.self, forKey: .max)
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: K.self)
        try c.encode(dauer, forKey: .dauer)
        try c.encode(quelle, forKey: .quelle)
        try c.encode(verlauf, forKey: .verlauf)
        try? c.encode(muster, forKey: .muster)
        try? c.encode(flimmern, forKey: .flimmern)
        try? c.encode(hz, forKey: .hz)
        try? c.encode(staerke, forKey: .staerke)
        try? c.encode(max, forKey: .max)
    }
}

extension ProgrammSchritt {
    private static func parseVerlauf(_ s: String) -> Verlauf {
        if let v = Verlauf(rawValue: s) { return v }
        switch s.lowercased() {
        case "atem", "atemlicht": return .atem
        case "ruhe", "ruhepol": return .ruhe
        case "klang", "klangwelle": return .klang
        case "bluete", "blüte", "farbreise": return .bluete
        case "abend", "abendlicht": return .abend
        case "see", "seegang": return .see
        default: return .atem
        }
    }
    private static func parseMuster(_ s: String?) -> Muster {
        guard let s, !s.isEmpty else { return .aus }
        if let m = Muster(rawValue: s) { return m }
        switch s.lowercased() {
        case "wandel", "formenfluss": return .wandel
        case "spirale": return .spirale
        case "gitter": return .gitter
        case "tunnel": return .tunnel
        default: return .aus
        }
    }
    func lichtwahl() -> Lichtwahl {
        let istLED = quelle.lowercased() == "led"
        var lw = Lichtwahl(verlauf: Self.parseVerlauf(verlauf))
        lw.staerke = Self.clamp01(staerke ?? 0.6)
        if istLED {
            lw.quelle = .led
            lw.muster = .aus
            lw.flimmern = flimmern ?? true
            lw.flimmerHz = Self.clampHz(hz ?? 8)
            lw.flimmerMax = Self.clampMax(max ?? 0.5)
        } else {
            lw.quelle = .display
            lw.muster = Self.parseMuster(muster)
            lw.flimmern = false
        }
        return lw
    }
    static func clampHz(_ x: Double) -> Double { Swift.min(Flackersteuerung.maxHz, Swift.max(Flackersteuerung.minHz, x)) }
    static func clampMax(_ x: Double) -> Double { Swift.min(Flackersteuerung.maxPegelLimit, Swift.max(Flackersteuerung.minPegel, x)) }
    static func clamp01(_ x: Double) -> Double { Swift.min(1, Swift.max(0, x)) }
}

struct Programm: Codable, Identifiable, Equatable {
    var name: String
    var klang: Int? = nil                  // NEU: Klangwelt 0–3, nil = keine Musik
    var schritte: [ProgrammSchritt]
    var id: String { name }
    var gesamt: Double { schritte.reduce(0) { $0 + max(0, $1.dauer) } }
    static func == (l: Programm, r: Programm) -> Bool { l.name == r.name }
}

// MARK: - Katalog (JSON + eingebaute Programme)

enum ProgrammKatalog {
    static func laden() -> [Programm] {
        if let url = Bundle.main.url(forResource: "programme", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let liste = try? JSONDecoder().decode([Programm].self, from: data),
           !liste.isEmpty {
            return liste
        }
        return eingebaut
    }

    static let eingebaut: [Programm] = [
        Programm(name: "Sanfte Ankunft", klang: 0, schritte: [
            ProgrammSchritt(dauer: 120, quelle: "display", verlauf: "atem",  muster: "spirale", staerke: 0.6),
            ProgrammSchritt(dauer: 240, quelle: "led",     verlauf: "atem",  flimmern: true,  hz: 6,  staerke: 0.5, max: 0.4),
            ProgrammSchritt(dauer: 120, quelle: "display", verlauf: "ruhe",  muster: "gitter", staerke: 0.5),
            ProgrammSchritt(dauer: 90,  quelle: "led",     verlauf: "abend", flimmern: false, staerke: 0.4, max: 0.3),
        ]),
        Programm(name: "Alpha-Reise", klang: 1, schritte: [
            ProgrammSchritt(dauer: 90,  quelle: "display", verlauf: "atem",  muster: "wandel", staerke: 0.6),
            ProgrammSchritt(dauer: 240, quelle: "led",     verlauf: "atem",  flimmern: true,  hz: 8,  staerke: 0.6, max: 0.5),
            ProgrammSchritt(dauer: 240, quelle: "led",     verlauf: "ruhe",  flimmern: true,  hz: 10, staerke: 0.7, max: 0.6),
            ProgrammSchritt(dauer: 150, quelle: "led",     verlauf: "see",   flimmern: false, staerke: 0.5, max: 0.4),
        ]),
        Programm(name: "Abendklang", klang: 2, schritte: [
            ProgrammSchritt(dauer: 120, quelle: "display", verlauf: "ruhe",  muster: "spirale", staerke: 0.5),
            ProgrammSchritt(dauer: 180, quelle: "led",     verlauf: "atem",  flimmern: false, staerke: 0.4, max: 0.35),
            ProgrammSchritt(dauer: 180, quelle: "display", verlauf: "see",   muster: "gitter", staerke: 0.45),
            ProgrammSchritt(dauer: 90,  quelle: "led",     verlauf: "abend", flimmern: false, staerke: 0.3, max: 0.25),
        ]),
    ]
}

// MARK: - Laufwerk (aktiver Schritt zur Zeit t)

enum ProgrammLaufwerk {
    struct Zustand {
        var index: Int
        var lokalT: Double
        var dauer: Double
        var wahl: Lichtwahl
    }
    static func zustand(programm: Programm, bei t: Double) -> Zustand? {
        guard !programm.schritte.isEmpty else { return nil }
        var acc = 0.0
        for (i, s) in programm.schritte.enumerated() {
            let d = max(0, s.dauer)
            if t < acc + d {
                return Zustand(index: i, lokalT: t - acc, dauer: d, wahl: s.lichtwahl())
            }
            acc += d
        }
        let last = programm.schritte.count - 1
        let d = max(0, programm.schritte[last].dauer)
        return Zustand(index: last, lokalT: d, dauer: d, wahl: programm.schritte[last].lichtwahl())
    }
}

// MARK: - Ansicht

final class Klangspieler: ObservableObject {
    @Published private(set) var spielt = false
    private var player: AVAudioPlayer?

    func start(_ index: Int, lautstaerke: Float) {
        let idx = min(3, max(0, index))
        guard let url = Bundle.main.url(forResource: "klang\(idx)", withExtension: "m4a") else { return }
        stopSofort()
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let p = try AVAudioPlayer(contentsOf: url)
            p.numberOfLoops = -1
            p.volume = 0
            p.prepareToPlay()
            p.play()
            p.setVolume(min(1, max(0, lautstaerke)), fadeDuration: 1.5)
            player = p
            spielt = true
        } catch {
            spielt = false
        }
    }

    func stop(fade: TimeInterval = 0.8) {
        guard let p = player else { spielt = false; return }
        spielt = false
        player = nil
        p.setVolume(0, fadeDuration: fade)
        DispatchQueue.main.asyncAfter(deadline: .now() + fade + 0.05) { p.stop() }
    }

    func stopSofort() {
        player?.stop()
        player = nil
        spielt = false
    }

    func setVolume(_ v: Float) {
        player?.setVolume(min(1, max(0, v)), fadeDuration: 0.15)
    }

    deinit { stopSofort() }
}

struct ProgrammDirekt: View {
    @Environment(\.dismiss) private var zu
    @Environment(\.scenePhase) private var phase
    @AppStorage("flimmerAck") private var ack = false

    private let programme = ProgrammKatalog.laden()
    @StateObject private var flacker = Flackersteuerung(Ruecklicht())
    @StateObject private var musik = Klangspieler()

    @State private var auswahl = 0
    @State private var t = 0.0
    @State private var laeuft = false
    @State private var fertig = false
    @State private var timer: Timer?
    @State private var vorherWach: Bool?
    @State private var warnung = false
    @State private var musikLaut = 0.6

    @State private var aktuelleWahl: Lichtwahl? = nil
    @State private var aktuelleSek = 0.0
    @State private var aktuelleDauer = 1.0
    @State private var aktuelleQuelle: Quelle = .led
    @State private var aktuelleHz: Double = 0
    @State private var aktuelleHell: Double = 0

    private var programm: Programm { programme[auswahl] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Programme").font(buchTitel)
                    Text("Vordefinierte Abläufe steuern Display, LED und Klangwelt über die Zeit. Alle Lichtwerte bleiben innerhalb der Schutzgrenzen: 4–12 Hz und das gewählte LED-Limit.")
                        .font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)

                    HStack {
                        Text("Ablauf").font(.headline)
                        Spacer()
                        Picker("Programm", selection: $auswahl) {
                            ForEach(programme.indices, id: \.self) { i in
                                Text(programme[i].name).tag(i)
                            }
                        }.pickerStyle(.menu).tint(jade)
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(programm.schritte.indices, id: \.self) { i in
                            let s = programm.schritte[i]
                            HStack(spacing: 9) {
                                Image(systemName: s.quelle.lowercased() == "led" ? "flashlight.on.fill" : "rectangle.on.rectangle")
                                    .foregroundStyle(jade).frame(width: 20)
                                Text(schrittText(s)).font(.footnote).foregroundStyle(nebel)
                                Spacer()
                                Text(uhr(s.dauer)).font(.footnote.monospacedDigit()).foregroundStyle(nebel)
                            }
                        }
                    }.flaeche()

                    ZStack {
                        RoundedRectangle(cornerRadius: 22).fill(Color.black.opacity(0.35)).frame(height: 230)
                        if laeuft {
                            if aktuelleQuelle == .display, let w = aktuelleWahl {
                                Leuchten(wahl: w, sek: aktuelleSek, dauer: aktuelleDauer)
                                    .frame(height: 210)
                                    .clipShape(RoundedRectangle(cornerRadius: 18))
                            } else {
                                VStack(spacing: 10) {
                                    Circle()
                                        .fill(jade.opacity(0.2 + 0.8 * aktuelleHell))
                                        .frame(width: 92, height: 92)
                                        .blur(radius: 8)
                                    Text(aktuelleHz > 0 ? "LED · \(Int(aktuelleHz)) Hz" : "LED · Dauerlicht")
                                        .font(.footnote).foregroundStyle(jade)
                                }
                            }
                        } else {
                            Text(fertig ? "Fertig" : "Bereit").font(.title3).foregroundStyle(nebel)
                        }
                    }

                    if laeuft || t > 0 {
                        ProgressView(value: min(1, t / max(0.001, programm.gesamt))).tint(jade)
                        Text("Rest " + uhr(max(0, programm.gesamt - t)))
                            .font(.footnote.monospacedDigit()).foregroundStyle(nebel)
                    }

                    if let k = programm.klang {
                        VStack(alignment: .leading, spacing: 9) {
                            HStack {
                                Image(systemName: "music.note").foregroundStyle(jade)
                                Text("Klangwelt").font(.headline)
                                Spacer()
                                Text(klangName(k)).font(.subheadline).foregroundStyle(nebel)
                            }
                            HStack(spacing: 9) {
                                Image(systemName: "speaker.fill").foregroundStyle(nebel)
                                Slider(value: $musikLaut, in: 0...1)
                                    .onChange(of: musikLaut) { _, v in musik.setVolume(Float(v)) }
                                Image(systemName: "speaker.wave.3.fill").foregroundStyle(nebel)
                            }
                        }.flaeche()
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Sicherheit").font(.headline)
                        Text("Programme können LED-Flimmern enthalten. Flackerlicht kann bei photosensibler Epilepsie Anfälle auslösen – auch ohne bekannte Diagnose. Nicht nutzen bei Epilepsie, Lichtempfindlichkeit oder lichtbedingter Migräne. LED nur bei geschlossenen Augen, mit Abstand, nie auf andere Personen. Bei Unwohlsein sofort Stopp. Kein Medizinprodukt.")
                            .font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)
                    }.flaeche()
                }.padding(20)
            }
            .nachthimmel()
            .safeAreaInset(edge: .bottom) {
                Button { laeuft ? stop() : start() } label: {
                    Label(laeuft ? "Stopp" : "Start", systemImage: laeuft ? "stop.fill" : "play.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 17)
                        .background(laeuft ? Color.red : jade, in: Capsule())
                        .foregroundStyle(tinte)
                }
                .padding(.horizontal, 20).padding(.vertical, 11).background(.ultraThinMaterial)
            }
            .navigationTitle("Programme").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schließen") { stop(); zu() } } }
            .onDisappear { stop() }
            .onChange(of: phase) { _, neu in if neu != .active { stop() } }
            .onChange(of: auswahl) { _, _ in if laeuft { stop() } }
            .alert("Programm mit LED-Flimmern – einmalig bestätigen", isPresented: $warnung) {
                Button("Abbrechen", role: .cancel) {}
                Button("Verstanden, starten") { ack = true; begin() }
            } message: {
                Text("Dieses Programm kann LED-Flimmern enthalten. Flackerlicht kann bei photosensibler Epilepsie Anfälle auslösen. Nicht bei Epilepsie, Lichtempfindlichkeit oder lichtbedingter Migräne. LED nur bei geschlossenen Augen, mit Abstand, nie auf andere Personen. Bei Unwohlsein sofort beenden.")
            }
            .alert("LED-Programm", isPresented: Binding(get: { flacker.hinweis != nil },
                                                       set: { if !$0 { flacker.hinweis = nil } })) {
                Button("OK") { flacker.hinweis = nil }
            } message: { Text(flacker.hinweis ?? "") }
        }
    }

    private func klangName(_ k: Int) -> String {
        klaenge.indices.contains(k) ? klaenge[k] : "Klang \(k + 1)"
    }

    private func schrittText(_ s: ProgrammSchritt) -> String {
        let lw = s.lichtwahl()
        if lw.quelle == .led {
            if lw.flimmern { return "LED-Flimmern · \(Int(lw.flimmerHz)) Hz · \(lw.verlauf.rawValue)" }
            return "LED-Dauerlicht · \(lw.verlauf.rawValue)"
        }
        return "Display · \(lw.verlauf.rawValue)" + (lw.muster != .aus ? " · \(lw.muster.rawValue)" : "")
    }

    private func start() {
        if !ack { warnung = true; return }
        begin()
    }

    private func begin() {
        vorherWach = UIApplication.shared.isIdleTimerDisabled
        UIApplication.shared.isIdleTimerDisabled = true
        t = 0.0; fertig = false; laeuft = true
        if let k = programm.klang {
            musik.start(k, lautstaerke: Float(musikLaut))
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in tick() }
    }

    private func tick() {
        guard laeuft else { return }
        t += 0.2
        let p = programm
        if t >= p.gesamt { beenden(fertig: true); return }
        guard let z = ProgrammLaufwerk.zustand(programm: p, bei: t) else { return }
        let wahl = z.wahl
        aktuelleQuelle = wahl.quelle
        let hell = wahl.wert(z.lokalT, z.dauer)
        if wahl.quelle == .led {
            aktuelleWahl = nil
            aktuelleHell = hell
            aktuelleHz = wahl.flimmern ? wahl.flimmerHz : 0
            flacker.maxPegel = wahl.flimmerMax
            if wahl.flimmern {
                flacker.starte(hz: wahl.flimmerHz, amplitude: hell)
            } else {
                flacker.setzeStetig(hell)
            }
        } else {
            if flacker.laeuft { flacker.stop() }
            aktuelleWahl = wahl
            aktuelleSek = z.lokalT
            aktuelleDauer = z.dauer
        }
    }

    private func stop() {
        timer?.invalidate(); timer = nil
        flacker.stop()
        musik.stop(fade: 0.8)
        laeuft = false
        aktuelleWahl = nil
        if let w = vorherWach { UIApplication.shared.isIdleTimerDisabled = w; vorherWach = nil }
    }

    private func beenden(fertig f: Bool) {
        stop()
        fertig = f
    }
}
