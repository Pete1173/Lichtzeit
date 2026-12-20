import AVFoundation
import UIKit

protocol Lampe: AnyObject {
    func setze(_ pegel:Double) throws
    @discardableResult func aus()->Bool
}
enum LampenFehler:Error {case nichtVerfuegbar}
final class Ruecklicht:Lampe {
    private var geraet:AVCaptureDevice?
    private var letzterWert:Float = 0
    func setze(_ pegel:Double) throws {
        guard UIApplication.shared.applicationState == .active,
              ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue else {throw LampenFehler.nichtVerfuegbar}
        if pegel < 0.007 && geraet == nil {return}
        guard let led=geraet ?? AVCaptureDevice.default(.builtInWideAngleCamera,for:.video,position:.back),
              led.hasTorch,led.isTorchAvailable,led.isTorchModeSupported(.on),led.isTorchModeSupported(.off)
        else {throw LampenFehler.nichtVerfuegbar}
        if geraet == nil && (led.isTorchActive || led.torchMode == .on) {throw LampenFehler.nichtVerfuegbar}
        let neu=Float(min(1.0,max(0.007,pegel)))
        if geraet != nil && abs(neu-letzterWert)<0.004 {return}
        try led.lockForConfiguration()
        defer {led.unlockForConfiguration()}
        try led.setTorchModeOn(level:neu)
        geraet=led
        letzterWert=neu
    }
    @discardableResult func aus()->Bool {
        guard let led=geraet else{return true}
        do {
            try led.lockForConfiguration()
            defer {led.unlockForConfiguration()}
            led.torchMode = .off
            geraet=nil
            letzterWert=0
            return true
        } catch {return false}
    }
    deinit {aus()}
}

final class Lichtsteuerung {
    private let lampe: Lampe
    private let flacker: Flackersteuerung
    private var dimmer = Dimmung()
    private var warWach: Bool?
    private var ausVersuch: DispatchWorkItem?
    private(set) var gesperrt = false
    var fehler: (() -> Void)?

    init(_ lampe: Lampe = Ruecklicht()) {
        self.lampe = lampe
        self.flacker = Flackersteuerung(lampe)
        flacker.fehler = { [weak self] in self?.fehler?() }
    }

    func lauf(_ licht: Lichtwahl, sek: Double, dauer: Double) throws {
        guard licht.quelle != .aus,
              UIApplication.shared.applicationState == .active,
              ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue,
              !gesperrt else { stop(); return }
        if licht.verlauf == .abend && sek >= dauer / 2 { stop(); return }
        if warWach == nil {
            warWach = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
        }
        guard licht.quelle == .led else { flacker.stop(); return }

        let wert = licht.wert(sek, dauer)
        if licht.aktivesFlimmern {
            dimmer = Dimmung()
            flacker.maxPegel = min(1.0, max(0.1, licht.flimmerMax))
            if flacker.laeuft { flacker.aktualisiere(hz: licht.flimmerHz, amplitude: wert) }
            else { flacker.starte(hz: licht.flimmerHz, amplitude: wert) }
        } else {
            flacker.stop()
            let ausgabe = dimmer.schritt(ziel: wert, jetzt: ProcessInfo.processInfo.systemUptime)
            try lampe.setze(ausgabe)
        }
    }

    func stop() {
        flacker.stop()
        if let vorher = warWach { UIApplication.shared.isIdleTimerDisabled = vorher; warWach = nil }
        dimmer = Dimmung()
        guard !gesperrt else { return }
        abschalten(0)
    }

    private func abschalten(_ versuch: Int) {
        if lampe.aus() { gesperrt = false; ausVersuch = nil; return }
        gesperrt = true
        if versuch == 3 { fehler?() }
        let job = DispatchWorkItem { [weak self] in self?.abschalten(versuch + 1) }
        ausVersuch = job
        DispatchQueue.main.asyncAfter(deadline: .now() + (versuch < 4 ? 0.15 : 1.0), execute: job)
    }
}
