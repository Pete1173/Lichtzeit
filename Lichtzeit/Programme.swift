// ════════════════════════════════════════════════════════════════
// Lichtzeit/Programme.swift  ·  NEUE DATEI
// Zeitgesteuerte Programme für Display-, LED- und Sprach-Schritte.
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
    var hz: Double? = nil              // led: 4–12 (Startfrequenz)
    var hzBis: Double? = nil           // led: 4–12 (optionale Zielfrequenz für sanfte Rampe)
    var staerke: Double? = nil         // 0–1
    var max: Double? = nil             // led-Limit 0.1–1.0
}

extension ProgrammSchritt: Codable {
    private enum K: String, CodingKey {
        case dauer, quelle, verlauf, muster, flimmern, hz, hzBis, staerke, max
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: K.self)
        dauer    = (try? c.decode(Double.self, forKey: .dauer)) ?? 0
        quelle   = (try? c.decode(String.self, forKey: .quelle)) ?? "display"
        verlauf  = (try? c.decode(String.self, forKey: .verlauf)) ?? "atem"
        muster   = try? c.decode(String.self, forKey: .muster)
        flimmern = try? c.decode(Bool.self,   forKey: .flimmern)
        hz       = try? c.decode(Double.self, forKey: .hz)
        hzBis    = try? c.decode(Double.self, forKey: .hzBis)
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
        try? c.encode(hzBis, forKey: .hzBis)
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
    func effektiveHz(bei lokalT: Double, dauer: Double) -> Double {
        let startHz = Self.clampHz(hz ?? 8)
        guard let ziel = hzBis else { return startHz }
        let endHz = Self.clampHz(ziel)
        let u = Swift.min(1, Swift.max(0, lokalT / Swift.max(0.001, dauer)))
        let s = u * u * (3 - 2 * u)
        return Self.clampHz(startHz + (endHz - startHz) * s)
    }
    func lichtwahl(bei lokalT: Double = 0, dauer: Double = 1) -> Lichtwahl {
        let istLED = quelle.lowercased() == "led"
        var lw = Lichtwahl(verlauf: Self.parseVerlauf(verlauf))
        lw.staerke = Self.clamp01(staerke ?? 0.6)
        if istLED {
            lw.quelle = .led
            lw.muster = .aus
            lw.flimmern = flimmern ?? true
            lw.flimmerHz = effektiveHz(bei: lokalT, dauer: dauer)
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

struct ProgrammAnsage: Codable, Equatable {
    var zeit: Double
    var datei: String
    var text: String
}

struct Programm: Codable, Identifiable, Equatable {
    var name: String
    var klang: Int? = nil                  // Klangwelt 0–3, nil = keine Musik
    var schritte: [ProgrammSchritt]
    var ansagen: [ProgrammAnsage]? = nil   // optionale zeitgesteuerte Sprach-Cues
    var id: String { name }
    var gesamt: Double { schritte.reduce(0) { $0 + Swift.max(0, $1.dauer) } }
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
        Programm(
            name: "Weites Licht",
            klang: 1,
            schritte: [
                ProgrammSchritt(dauer: 120, quelle: "led", verlauf: "atem",  flimmern: false, staerke: 0.65, max: 0.35),
                ProgrammSchritt(dauer: 150, quelle: "led", verlauf: "ruhe",  flimmern: true,  hz: 6,  hzBis: 8,  staerke: 0.72, max: 0.48),
                ProgrammSchritt(dauer: 105, quelle: "led", verlauf: "ruhe",  flimmern: true,  hz: 8,  hzBis: 10, staerke: 0.78, max: 0.55),
                ProgrammSchritt(dauer: 105, quelle: "led", verlauf: "ruhe",  flimmern: true,  hz: 10, hzBis: 8,  staerke: 0.75, max: 0.52),
                ProgrammSchritt(dauer: 60,  quelle: "led", verlauf: "see",   flimmern: true,  hz: 8,  hzBis: 6,  staerke: 0.60, max: 0.40),
                ProgrammSchritt(dauer: 60,  quelle: "led", verlauf: "abend", flimmern: false, staerke: 0.50, max: 0.30),
            ],
            ansagen: [
                ProgrammAnsage(zeit: 8,   datei: "prog_weites_0", text: "Mach es dir bequem. Halte dein iPhone mit angenehmem Abstand vor dein Gesicht und schließe sanft die Augen."),
                ProgrammAnsage(zeit: 55,  datei: "prog_weites_1", text: "Mit jedem Ausatmen darf der Tag ein Stück weiter in den Hintergrund treten."),
                ProgrammAnsage(zeit: 125, datei: "prog_weites_2", text: "Das Licht beginnt jetzt ganz ruhig zu atmen und in einen gleichmäßigen Takt zu gleiten."),
                ProgrammAnsage(zeit: 200, datei: "prog_weites_3", text: "Lass deinen Blick hinter den geschlossenen Augen ganz weich werden – wie in eine weite Landschaft."),
                ProgrammAnsage(zeit: 280, datei: "prog_weites_4", text: "Jetzt hast du einige Minuten ganz für dich. Lass dich vom Klang und dem Takt tragen."),
                ProgrammAnsage(zeit: 405, datei: "prog_weites_5", text: "Bleib einfach bei dem, was gerade da ist – ob Farben, Bewegung, Stille oder einfach ein ruhiger Atem."),
                ProgrammAnsage(zeit: 485, datei: "prog_weites_6", text: "Langsam wird der Takt wieder ruhiger und weicher. Die Eindrücke dürfen langsam verblassen."),
                ProgrammAnsage(zeit: 545, datei: "prog_weites_7", text: "Komm mit deiner Aufmerksamkeit langsam wieder zurück in deinen Körper."),
                ProgrammAnsage(zeit: 582, datei: "prog_weites_8", text: "Wenn das Licht ganz erloschen ist, öffne in deinem eigenen Tempo die Augen."),
            ]
        ),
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
            let d = Swift.max(0, s.dauer)
            if t < acc + d {
                let lokal = Swift.max(0, t - acc)
                return Zustand(index: i, lokalT: lokal, dauer: d, wahl: s.lichtwahl(bei: lokal, dauer: d))
            }
            acc += d
        }
        let last = programm.schritte.count - 1
        let d = Swift.max(0, programm.schritte[last].dauer)
        return Zustand(index: last, lokalT: d, dauer: d, wahl: programm.schritte[last].lichtwahl(bei: d, dauer: d))
    }
}

// MARK: - Klang- & Sprachspieler

final class Klangspieler: ObservableObject {
    @Published private(set) var spielt = false
    private var player: AVAudioPlayer?
    private var stimme: AVAudioPlayer?
    private var zielLaut: Float = 0.6
    private var geduckt = false
    private var duckJob: DispatchWorkItem?

    func start(_ index: Int, lautstaerke: Float) {
        let idx = min(3, max(0, index))
        guard let url = Bundle.main.url(forResource: "klang\(idx)", withExtension: "m4a") else { return }
        stopSofort()
        zielLaut = min(1, max(0, lautstaerke))
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let p = try AVAudioPlayer(contentsOf: url)
            p.numberOfLoops = -1
            p.volume = 0
            p.prepareToPlay()
            p.play()
            p.setVolume(zielLaut, fadeDuration: 1.5)
            player = p
            spielt = true
        } catch {
            spielt = false
        }
    }

    @discardableResult
    func spreche(_ datei: String, lautstaerke: Float) -> TimeInterval? {
        guard let url = Bundle.main.url(forResource: datei, withExtension: "m4a") else { return nil }
        stimme?.stop()
        duckJob?.cancel()
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let sp = try AVAudioPlayer(contentsOf: url)
            sp.volume = min(1, max(0, lautstaerke))
            sp.prepareToPlay()
            guard sp.play() else { return nil }
            stimme = sp
            if let p = player {
                geduckt = true
                p.setVolume(zielLaut * 0.58, fadeDuration: 0.55)
                let job = DispatchWorkItem { [weak self] in
                    guard let self else { return }
                    self.geduckt = false
                    self.player?.setVolume(self.zielLaut, fadeDuration: 1.1)
                }
                duckJob = job
                DispatchQueue.main.asyncAfter(deadline: .now() + sp.duration + 0.35, execute: job)
            }
            return sp.duration
        } catch {
            return nil
        }
    }

    func setStimmeVolume(_ v: Float) {
        stimme?.volume = min(1, max(0, v))
    }

    func stopStimme() {
        duckJob?.cancel(); duckJob = nil
        stimme?.stop(); stimme = nil
        if geduckt {
            geduckt = false
            player?.setVolume(zielLaut, fadeDuration: 0.4)
        }
    }

    func stop(fade: TimeInterval = 0.8) {
        duckJob?.cancel(); duckJob = nil; geduckt = false
        stimme?.stop(); stimme = nil
        guard let p = player else { spielt = false; return }
        spielt = false
        player = nil
        p.setVolume(0, fadeDuration: fade)
        DispatchQueue.main.asyncAfter(deadline: .now() + fade + 0.05) { p.stop() }
    }

    func stopSofort() {
        duckJob?.cancel(); duckJob = nil; geduckt = false
        stimme?.stop(); stimme = nil
        player?.stop()
        player = nil
        spielt = false
    }

    func setVolume(_ v: Float) {
        zielLaut = min(1, max(0, v))
        let faktor: Float = geduckt ? 0.58 : 1.0
        player?.setVolume(zielLaut * faktor, fadeDuration: 0.15)
    }

    deinit { stopSofort() }
}

// MARK: - Ansicht

struct ProgrammDirekt: View {
    @Environment(\.dismiss) private var zu
    @Environment(\.scenePhase) private var phase
    @EnvironmentObject private var buch: Buch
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
    @State private var mitStimme = true
    @State private var stimmeLaut = 0.92
    @State private var naechsteAnsage = 0
    @State private var zeile = ""
    @State private var gesprochenBis = 0.0
    @State private var notizEintrag: Eintrag?

    @State private var aktuelleWahl: Lichtwahl? = nil
    @State private var aktuelleSek = 0.0
    @State private var aktuelleDauer = 1.0
    @State private var aktuelleQuelle: Quelle = .led
    @State private var aktuelleHz: Double = 0
    @State private var aktuelleHell: Double = 0

    private var programm: Programm { programme[auswahl] }
    private var hatAnsagen: Bool { !(programm.ansagen ?? []).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Programme").font(buchTitel)
                    Text("Vordefinierte Abläufe steuern Display, LED, Klangwelt und auf Wunsch deutsche Sprachführung über die Zeit. Alle Lichtwerte bleiben innerhalb der Schutzgrenzen: 4–12 Hz und das gewählte LED-Limit.")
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
                                    Text(aktuelleHz > 0 ? String(format: "LED · %.1f Hz", aktuelleHz) : "LED · Dauerlicht")
                                        .font(.footnote.monospacedDigit()).foregroundStyle(jade)
                                    if !zeile.isEmpty {
                                        Text(zeile)
                                            .font(.caption).foregroundStyle(nebel)
                                            .multilineTextAlignment(.center)
                                            .padding(.horizontal, 16)
                                            .lineLimit(3)
                                    }
                                }
                            }
                        } else if fertig {
                            VStack(spacing: 12) {
                                Text("Fertig").font(.title3).foregroundStyle(jade)
                                Button {
                                    let min = max(1, Int(round(programm.gesamt / 60)))
                                    let e = Eintrag(reise: 0, minuten: min, absicht: programm.name)
                                    buch.speichere(e)
                                    notizEintrag = e
                                } label: {
                                    Label("Im Tagebuch festhalten", systemImage: "book.closed.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 16).padding(.vertical, 10)
                                        .background(jade.opacity(0.16), in: Capsule())
                                        .foregroundStyle(jade)
                                }
                            }
                        } else {
                            Text("Bereit").font(.title3).foregroundStyle(nebel)
                        }
                    }

                    if laeuft || t > 0 {
                        ProgressView(value: min(1, t / max(0.001, programm.gesamt))).tint(jade)
                        Text("Rest " + uhr(max(0, programm.gesamt - t)))
                            .font(.footnote.monospacedDigit()).foregroundStyle(nebel)
                    }

                    if programm.klang != nil || hatAnsagen {
                        VStack(alignment: .leading, spacing: 10) {
                            if let k = programm.klang {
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
                            }
                            if hatAnsagen {
                                if programm.klang != nil { Divider() }
                                Toggle("Deutsche Stimme", isOn: $mitStimme)
                                    .onChange(of: mitStimme) { _, ein in
                                        if !ein { musik.stopStimme(); zeile = "" }
                                    }
                                if mitStimme {
                                    HStack(spacing: 9) {
                                        Image(systemName: "person.wave.2").foregroundStyle(nebel)
                                        Slider(value: $stimmeLaut, in: 0...1)
                                            .onChange(of: stimmeLaut) { _, v in musik.setStimmeVolume(Float(v)) }
                                    }
                                }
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
            .onChange(of: auswahl) { _, _ in if laeuft { stop() }; t = 0; fertig = false; zeile = "" }
            .sheet(item: $notizEintrag) { e in Notiz(e: e) }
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
            if lw.flimmern {
                let startHz = Int(ProgrammSchritt.clampHz(s.hz ?? 8))
                if let bis = s.hzBis, Int(ProgrammSchritt.clampHz(bis)) != startHz {
                    return "LED-Flimmern · \(startHz)–\(Int(ProgrammSchritt.clampHz(bis))) Hz · \(lw.verlauf.rawValue)"
                }
                return "LED-Flimmern · \(startHz) Hz · \(lw.verlauf.rawValue)"
            }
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
        naechsteAnsage = 0; zeile = ""; gesprochenBis = 0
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
        if t > gesprochenBis && !zeile.isEmpty { zeile = "" }
        if mitStimme, let liste = p.ansagen, naechsteAnsage < liste.count {
            let cue = liste[naechsteAnsage]
            if t >= cue.zeit {
                naechsteAnsage += 1
                if t - cue.zeit < 3.0 {
                    if let d = musik.spreche(cue.datei, lautstaerke: Float(stimmeLaut)) {
                        zeile = cue.text
                        gesprochenBis = t + d + 1.4
                    }
                }
            }
        }
    }

    private func stop() {
        timer?.invalidate(); timer = nil
        flacker.stop()
        musik.stop(fade: 0.8)
        laeuft = false
        aktuelleWahl = nil
        zeile = ""
        if let w = vorherWach { UIApplication.shared.isIdleTimerDisabled = w; vorherWach = nil }
    }

    private func beenden(fertig f: Bool) {
        stop()
        fertig = f
    }
}
