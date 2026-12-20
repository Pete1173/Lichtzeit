// LED-Flimmern: Engine + Direktmodus.
// 4–12 Hz · ≤ Dimmung.maximum · weiche Sinuswelle · Sofort-Aus.
import SwiftUI
import AVFoundation
import UIKit
import QuartzCore

final class Flackersteuerung: ObservableObject {
    static let minHz = 4.0
    static let maxHz = 12.0          // 13–25 Hz bewusst nicht freigegeben

    @Published private(set) var laeuft = false
    @Published var hinweis: String?

    private let lampe: Lampe
    private var link: CADisplayLink?
    private var proxy: LinkProxy?
    private var startZeit = 0.0
    private var freq = 8.0
    private var amp = 0.0
    var fehler: (() -> Void)?

    init(_ lampe: Lampe) { self.lampe = lampe }

    func starte(hz: Double, amplitude: Double) {
        freq = min(Self.maxHz, max(Self.minHz, hz))
        amp = min(1, max(0, amplitude))
        guard !laeuft, UIApplication.shared.applicationState == .active else { return }
        startZeit = ProcessInfo.processInfo.systemUptime
        let p = LinkProxy(self)
        proxy = p
        let l = CADisplayLink(target: p, selector: #selector(LinkProxy.takt(_:)))
        l.add(to: .main, forMode: .common)
        link = l
        laeuft = true
    }

    func aktualisiere(hz: Double, amplitude: Double) {
        freq = min(Self.maxHz, max(Self.minHz, hz))
        amp = min(1, max(0, amplitude))
    }

    fileprivate func takt() {
        guard UIApplication.shared.applicationState == .active else { stop(); return }
        guard ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue else {
            stop()
            hinweis = "Das Gerät ist zu warm. Die Taschenlampe wurde abgeschaltet."
            return
        }
        let t = ProcessInfo.processInfo.systemUptime - startZeit
        let welle = 0.5 - 0.5 * cos(2 * .pi * freq * t)
        let pegel = welle * amp * Dimmung.maximum
        do { try lampe.setze(pegel) }
        catch {
            stop(); fehler?()
            hinweis = "Die Taschenlampe konnte nicht angesteuert werden."
        }
    }

    func stop() {
        link?.invalidate(); link = nil; proxy = nil
        if laeuft { laeuft = false }
        _ = lampe.aus()
    }

    deinit { stop() }

    private final class LinkProxy {
        weak var ziel: Flackersteuerung?
        init(_ z: Flackersteuerung) { ziel = z }
        @objc func takt(_ l: CADisplayLink) { ziel?.takt() }
    }
}

struct FlimmerDirekt: View {
    @Environment(\.dismiss) private var zu
    @Environment(\.scenePhase) private var phase
    @AppStorage("flimmerAck") private var ack = false

    @StateObject private var flacker = Flackersteuerung(Ruecklicht())
    @State private var hz = 8.0
    @State private var staerke = 0.6
    @State private var dauerMin = 10
    @State private var verbleibend = 0.0
    @State private var startZeit: Date?
    @State private var vorherWach: Bool?
    @State private var warnung = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("LED-Flimmern").font(buchTitel)
                    Text("Echtes Taschenlampen-Flimmern im Alpha-Bereich. Nur bei geschlossenen Augen, mit Abstand und diffusem Licht. Nie auf offene Augen oder andere Personen richten.")
                        .font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Frequenz").font(.subheadline)
                            Spacer()
                            Text("\(Int(hz)) Hz").font(.subheadline.monospacedDigit()).foregroundStyle(jade)
                        }
                        Slider(value: $hz, in: Flackersteuerung.minHz...Flackersteuerung.maxHz, step: 1)
                            .onChange(of: hz) { _, _ in aktualisieren() }
                        Text("4–12 Hz · 13–25 Hz bleibt gesperrt").font(.caption2).foregroundStyle(nebel)

                        HStack {
                            Text("Stärke").font(.subheadline)
                            Spacer()
                            Text("\(Int(staerke * 100)) %").font(.subheadline.monospacedDigit()).foregroundStyle(jade)
                        }
                        Slider(value: $staerke, in: 0.1...1)
                            .onChange(of: staerke) { _, _ in aktualisieren() }
                        Text("Maximal ein Viertel der LED-Helligkeit").font(.caption2).foregroundStyle(nebel)

                        HStack {
                            Text("Dauer").font(.subheadline)
                            Spacer()
                            Picker("Dauer", selection: $dauerMin) {
                                ForEach([3, 5, 10, 15, 20, 30], id: \.self) { m in Text("\(m) Min.").tag(m) }
                            }.pickerStyle(.menu).tint(jade)
                        }

                        HStack(spacing: 8) {
                            ForEach(["Sanft", "Alpha", "Tief", "Kante"], id: \.self) { name in
                                Button { preset(name) } label: {
                                    Text(name).font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                                        .background(Color.white.opacity(0.08), in: Capsule())
                                }.buttonStyle(.plain)
                            }
                        }
                    }.flaeche()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Sicherheit").font(.headline)
                        Text("Flackerlicht kann bei photosensibler Epilepsie Anfälle auslösen – auch ohne bekannte Diagnose. Nicht nutzen bei Epilepsie, Lichtempfindlichkeit oder lichtbedingter Migräne. Bei Unwohlsein sofort Stopp und das Gerät weglegen. Kein Medizinprodukt.")
                            .font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)
                    }.flaeche()
                }.padding(20)
            }
            .nachthimmel()
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    Text(flacker.laeuft ? uhr(verbleibend) : "Bereit")
                        .font(.title3.monospacedDigit()).foregroundStyle(jade)
                    Button { flacker.laeuft ? stop() : start() } label: {
                        Label(flacker.laeuft ? "Stopp" : "Start",
                              systemImage: flacker.laeuft ? "stop.fill" : "flashlight.on.fill")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 17)
                            .background(flacker.laeuft ? Color.red : jade, in: Capsule())
                            .foregroundStyle(tinte)
                    }
                }.padding(.horizontal, 20).padding(.vertical, 11).background(.ultraThinMaterial)
            }
            .navigationTitle("LED-Flimmern").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schließen") { stop(); zu() } } }
            .onDisappear { stop() }
            .onChange(of: phase) { _, neu in if neu != .active { stop() } }
            .onReceive(Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()) { _ in tick() }
            .alert("Flimmerlicht – einmalig bestätigen", isPresented: $warnung) {
                Button("Abbrechen", role: .cancel) {}
                Button("Verstanden, starten") { ack = true; begin() }
            } message: {
                Text("Flackerlicht kann bei photosensibler Epilepsie Anfälle auslösen. Nicht bei Epilepsie, Lichtempfindlichkeit oder lichtbedingter Migräne. Nur geschlossene Augen, Abstand, nie auf andere Personen. Bei Unwohlsein sofort beenden.")
            }
            .alert("LED-Flimmern", isPresented: Binding(get: { flacker.hinweis != nil },
                                                       set: { if !$0 { flacker.hinweis = nil } })) {
                Button("OK") { flacker.hinweis = nil }
            } message: { Text(flacker.hinweis ?? "") }
        }
    }

    private func preset(_ name: String) {
        switch name {
        case "Sanft": hz = 6;  staerke = 0.5
        case "Alpha": hz = 8;  staerke = 0.6
        case "Tief":  hz = 10; staerke = 0.7
        case "Kante": hz = 12; staerke = 0.8
        default: break
        }
        aktualisieren()
    }

    private func aktualisieren() {
        if flacker.laeuft { flacker.aktualisiere(hz: hz, amplitude: staerke) }
    }

    private func start() {
        if !ack { warnung = true; return }
        begin()
    }

    private func begin() {
        vorherWach = UIApplication.shared.isIdleTimerDisabled
        UIApplication.shared.isIdleTimerDisabled = true
        flacker.starte(hz: hz, amplitude: staerke)
        startZeit = Date()
        verbleibend = Double(dauerMin * 60)
    }

    private func tick() {
        guard flacker.laeuft else { if startZeit != nil { stop() }; return }
        guard let s = startZeit else { return }
        let rest = Double(dauerMin * 60) - Date().timeIntervalSince(s)
        verbleibend = max(0, rest)
        if rest <= 0 { stop() }
    }

    private func stop() {
        flacker.stop()
        startZeit = nil
        if let w = vorherWach { UIApplication.shared.isIdleTimerDisabled = w; vorherWach = nil }
    }
}
