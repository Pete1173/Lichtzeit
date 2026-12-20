import SwiftUI
import AVFoundation
import MediaPlayer

struct Reise: Identifiable {
    let id: Int
    let name, thema, text: String
    let zeit, klang: Int

    static let alle = [
        Reise(id:0, name:"Ankommen", thema:"Erste Schritte", text:"Folge deinem Atem und den leisen Klängen. Du musst nichts Bestimmtes sehen oder fühlen.", zeit:10, klang:0),
        Reise(id:1, name:"Am stillen See", thema:"Innere Ruhe", text:"Ein Tropfen fällt ins Wasser. Beobachte, wie Gedanken ihre Kreise ziehen und wieder verschwinden.", zeit:10, klang:1),
        Reise(id:2, name:"Die erste Linie", thema:"Kreativität", text:"Ein leeres Blatt, eine Farbe und eine Linie, die ihre eigene Richtung findet. Lass dich von deiner Vorstellung überraschen.", zeit:15, klang:0),
        Reise(id:3, name:"Wenn es dunkel wird", thema:"Abendruhe", text:"Nimm einen schönen Augenblick des Tages mit in die Nacht. Die letzten Klänge verklingen leise, ohne Weckton.", zeit:10, klang:2),
        Reise(id:4, name:"Ein klarer Moment", thema:"Konzentration", text:"Höre auf einen Ton und seinen Nachklang. Finde den nächsten kleinen Schritt für eine Aufgabe, die dir wichtig ist.", zeit:5, klang:1),
        Reise(id:5, name:"Weite", thema:"Loslassen", text:"Eine Reise an die Küste. Spüre den Sand, lausche der Brandung und lass deinen Blick bis zum Horizont wandern.", zeit:15, klang:3)
    ]
    private static let bilder = alle.map { $0.ladeBild() }
    var bild: UIImage {Self.bilder[id]}
    private func ladeBild()->UIImage {
        guard let file=Bundle.main.url(forResource:"bild\(id)",withExtension:"jpg"),
              let image=UIImage(contentsOfFile:file.path) else { return UIImage() }
        return image
    }
}
let klaenge = ["Morgenrot","Kristall","Nachtblau","Meeresluft"]
struct Wahl {
    var reise: Reise
    var minuten: Int
    var klang: Int
    var licht:Lichtwahl
    var mitStimme = true
    var absicht = ""
    var dauer: Double { Double(minuten * 60) }
    init(_ r:Reise) {
        reise=r; minuten=r.zeit; klang=r.klang
        licht=Lichtwahl(verlauf:Verlauf.empfohlen[r.id])
    }
}
struct Eintrag: Identifiable, Codable, Equatable {
    var id=UUID()
    var datum=Date()
    var reise:Int
    var minuten:Int
    var absicht:String
    var notiz=""
}
class Buch: ObservableObject {
    @Published private(set) var liste:[Eintrag]=[]
    @Published var fehler=false
    private let ort=URL.applicationSupportDirectory.appending(path:"Momente.json")
    init() {
        if FileManager.default.fileExists(atPath:ort.path) {
            do { liste=try JSONDecoder().decode([Eintrag].self,from:Data(contentsOf:ort)) }
            catch { fehler=true }
        }
    }
    func speichere(_ wert:Eintrag) {
        var neu=liste
        if let n=neu.firstIndex(where:{$0.id==wert.id}) {neu[n]=wert} else {neu.insert(wert,at:0)}
        schreibe(neu)
    }
    func entferne(_ wert:Eintrag) { schreibe(liste.filter{$0.id != wert.id}) }
    private func schreibe(_ neu:[Eintrag]) {
        do {
            try FileManager.default.createDirectory(at:ort.deletingLastPathComponent(),withIntermediateDirectories:true)
            try JSONEncoder().encode(neu).write(to:ort,options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            liste=neu
        } catch { fehler=true }
    }
}
func uhr(_ sek:Double)->String {let s=max(0,Int(ceil(sek)));return String(format:"%02d:%02d",s/60,s%60)}

final class Klangraum: NSObject, ObservableObject {
    @Published var aktiv: Wahl?
    @Published var laeuft=false
    @Published var position=0.0
    @Published var fehler:String?
    @Published var zeile=""
    @Published var ergebnis:Eintrag?
    @Published var pegel=0.61 { didSet { if laeuft {bett?.volume=Float(pegel)} } }
    @Published var sprache=0.95 { didSet {stimme?.volume=Float(sprache)} }
    private let lichtsteuerung=Lichtsteuerung()
    private var bett:AVAudioPlayer?
    private var stimmePausiert=false
    private var lichtReise:Bool { guard let w=aktiv else{return false};return w.licht.quelle != .aus }
    func lichtAus() {
        lichtsteuerung.stop()
        aktiv?.licht.quelle = .aus
    }
    func hintergrund() {
        if lichtReise {pause()}
        lichtsteuerung.stop()
    }
    private func lichtAktualisieren() {
        guard let w=aktiv,laeuft,lichtReise else{return}
        if w.licht.verlauf == .abend && position >= w.dauer/2 {lichtAus();return}
        guard UIApplication.shared.applicationState == .active else {hintergrund();return}
        do {try lichtsteuerung.lauf(w.licht,sek:position,dauer:w.dauer)}
        catch {
            lichtAus()
            fehler="Die LED ist gerade nicht verfügbar. Der Ton läuft weiter. Du kannst die Reise auch mit dem Display starten."
        }
    }
    @objc private func inaktiv(_ n:Notification) {hintergrund()}
    private var stimme:AVAudioPlayer?
    private var start=0.0, versatz=0.0
    private var takt:Timer?
    private var naechste=0
    private var gesprochenBis=0.0
    private var zeiten=[Double]()
    private var beiEnde:((Eintrag)->Void)?
    private let worte:[[String]] = {
        guard let url=Bundle.main.url(forResource:"Worte",withExtension:"json"),let data=try? Data(contentsOf:url) else {return []}
        return (try? JSONDecoder().decode([[String]].self,from:data)) ?? []
    }()
    private var jetzt:Double { ProcessInfo.processInfo.systemUptime }
    private var session:AVAudioSession { AVAudioSession.sharedInstance() }
    private var kontrolle:MPRemoteCommandCenter { MPRemoteCommandCenter.shared() }
    override init() {
        super.init()
        lichtsteuerung.fehler = { [weak self] in
            self?.fehler="Die LED konnte nicht ausgeschaltet werden. Bitte prüfe die Taschenlampe im Kontrollzentrum."
        }
        let n=NotificationCenter.default
        for ereignis in [UIApplication.willResignActiveNotification,UIApplication.didEnterBackgroundNotification,UIApplication.willTerminateNotification] {
            n.addObserver(self,selector:#selector(inaktiv),name:ereignis,object:nil)
        }
        n.addObserver(self,selector:#selector(unterbrechung),name:AVAudioSession.interruptionNotification,object:nil)
        n.addObserver(self,selector:#selector(ausgang),name:AVAudioSession.routeChangeNotification,object:nil)
        for k in [kontrolle.playCommand,kontrolle.pauseCommand,kontrolle.togglePlayPauseCommand] {
            k.addTarget { [weak self] event in
                DispatchQueue.main.async {
                    guard let self, self.aktiv != nil else {return}
                    if self.lichtReise && !self.laeuft {return}
                    if event.command == self.kontrolle.playCommand {self.weiter()}
                    else if event.command == self.kontrolle.pauseCommand {self.pause()} else {self.wechsel()}
                }
                return .success
            }
        }
        kontrolle.changePlaybackPositionCommand.addTarget { [weak self] e in
            guard let ev=e as? MPChangePlaybackPositionCommandEvent else {return .commandFailed}
            DispatchQueue.main.async { if let self, self.aktiv != nil {self.springe(ev.positionTime)} }
            return .success
        }
    }
    @objc private func unterbrechung(_ n:Notification) {
        if (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)==AVAudioSession.InterruptionType.began.rawValue {
            DispatchQueue.main.async { self.pause() }
        }
    }
    @objc private func ausgang(_ n:Notification) {
        if (n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)==AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
            DispatchQueue.main.async {self.pause()}
        }
    }
    func spieler(_ datei:String) throws -> AVAudioPlayer {
        guard let url=Bundle.main.url(forResource:datei,withExtension:"m4a") else {throw CocoaError(.fileNoSuchFile)}
        return try AVAudioPlayer(contentsOf:url)
    }
    func beginne(_ w:Wahl, fertig:@escaping(Eintrag)->Void) {
        ende()
        do {
            let musik=try spieler("klang\(w.klang)")
            musik.numberOfLoops = -1
            musik.volume=0
            musik.prepareToPlay()
            bett=musik
            beiEnde=fertig
            aktiv=w
            position=0
            zeiten=[1.0,0.085*w.dauer,0.20*w.dauer,0.32*w.dauer,0.46*w.dauer,0.58*w.dauer,0.68*w.dauer,0.84*w.dauer,w.dauer-15]
            weiter()
        } catch {fehler="Der Klang konnte nicht geladen werden."}
    }
    func wechsel(){ if laeuft {pause()} else {weiter()} }
    func pause(){
        lichtsteuerung.stop()
        guard laeuft else{return}
        position=versatz+jetzt-start
        laeuft=false; takt?.invalidate()
        stimmePausiert=stimme?.isPlaying == true
        bett?.pause(); stimme?.pause(); aktualisiere()
    }
    func weiter(){
        guard let musik=bett,!laeuft else{return}
        if lichtReise && UIApplication.shared.applicationState != .active {return}
        if lichtReise && lichtsteuerung.gesperrt {lichtAus()}
        do {
            try session.setCategory(.playback,mode:.default)
            try session.setActive(true)
            musik.volume=0
            guard musik.play() else {throw CocoaError(.fileReadUnknown)}
            musik.setVolume(Float(pegel),fadeDuration:position<=0 ? 2.4 : 0.6)
            if let spr=stimme,stimmePausiert {spr.play()}
            stimmePausiert=false
            versatz=position; start=jetzt
            laeuft=true
            lichtAktualisieren()
            let timer=Timer(timeInterval:0.22, repeats:true) { [weak self] _ in self?.tick() }
            takt=timer;RunLoop.main.add(timer,forMode:.common)
            aktualisiere()
        } catch {fehler="Die Audioausgabe ist gerade belegt. Bitte starte den Ton erneut."}
    }
    func springe(_ t:Double) {
        guard let w=aktiv else{return}
        stimmePausiert=false;stimme?.stop(); stimme=nil; zeile="";gesprochenBis=0
        position=min(w.dauer-0.8,max(0,t))
        versatz=position; start=jetzt
        bett?.currentTime=position.truncatingRemainder(dividingBy:max(1,bett?.duration ?? 72))
        bett?.volume=Float(pegel)
        if laeuft {lichtAktualisieren()}
        naechste=zeiten.firstIndex(where:{$0 >= position-0.4}) ?? zeiten.count
        aktualisiere()
    }
    private func tick(){
        guard let w=aktiv,laeuft else {return}
        position=versatz+jetzt-start
        if position >= w.dauer {
            let e=Eintrag(reise:w.reise.id,minuten:w.minuten,absicht:w.absicht)
            beiEnde?(e); ende(); ergebnis=e
            return
        }
        lichtAktualisieren()
        guard laeuft else{return}
        if position>w.dauer-9 {bett?.volume=Float(pegel*max(0,(w.dauer-position)/9))}
        if position>gesprochenBis && !zeile.isEmpty {zeile=""}
        guard w.mitStimme, naechste<zeiten.count,position>=zeiten[naechste] else{return}
        let i=naechste
        naechste+=1
        guard position-zeiten[i] < 3 else{return}
        do {
            let sp=try spieler("stimme\(w.reise.id)_\(i)")
            stimme=sp;sp.volume=Float(sprache);sp.play()
            gesprochenBis=position+sp.duration+1.6
            #if DEBUG && targetEnvironment(simulator)
            if ProcessInfo.processInfo.arguments.contains("-Klangtest") {
                let info="cue=\(i) phase=\(UIApplication.shared.applicationState.rawValue) musik=\(bett?.isPlaying == true) stimme=\(sp.isPlaying) zeit=\(position)"
                try? info.write(to:URL.documentsDirectory.appending(path:"test-\(i).txt"),atomically:true,encoding:.utf8)
            }
            #endif
            if worte.indices.contains(w.reise.id),worte[w.reise.id].indices.contains(i) {zeile=worte[w.reise.id][i]}
        } catch {fehler="Eine Ansage fehlt. Die Musik läuft weiter."}
    }
    private func aktualisiere() {
        guard let w=aktiv else {return}
        var info:[String:Any]=[MPMediaItemPropertyTitle:w.reise.name,MPMediaItemPropertyArtist:"Lichtzeit · "+klaenge[w.klang],MPMediaItemPropertyPlaybackDuration:w.dauer,MPNowPlayingInfoPropertyElapsedPlaybackTime:max(0,position),MPNowPlayingInfoPropertyPlaybackRate:laeuft ? 1.0:0.0]
        let image=w.reise.bild
        if image.size.width>0 {info[MPMediaItemPropertyArtwork]=MPMediaItemArtwork(boundsSize:image.size){_ in image}}
        MPNowPlayingInfoCenter.default().nowPlayingInfo=info
    }
    func ende() {
        lichtsteuerung.stop();stimmePausiert=false
        takt?.invalidate(); takt=nil
        stimme?.stop(); bett?.stop(); stimme=nil; bett=nil
        laeuft=false;position=0;naechste=0;gesprochenBis=0;zeile="";beiEnde=nil
        if aktiv != nil {
            MPNowPlayingInfoCenter.default().nowPlayingInfo=nil
            try? session.setActive(false,options:.notifyOthersOnDeactivation)
        }
        aktiv=nil
    }
}
