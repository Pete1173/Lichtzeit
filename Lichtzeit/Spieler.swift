import SwiftUI
import AVFoundation

struct Einstellen: View {
    @Environment(\.dismiss) var zu
    @EnvironmentObject var p:Klangraum
    @State var w:Wahl
    @State var hilfe=false
    @State var probe:AVAudioPlayer?
    @State var klangprobe:AVAudioPlayer?
    @State var hoeren=false
    @AppStorage("favoriten") var sterne=0
    @State private var ledStart=false
    @AppStorage("flimmerAck") private var flimmerAck = false
    @State private var flimmerStart = false
    @Environment(\.scenePhase) private var phase
    var beginnen:(Wahl)->Void
    init(r:Reise, beginnen:@escaping(Wahl)->Void) {
        _w=State(initialValue:Wahl(r));self.beginnen=beginnen
    }
    var favorit:Bool { sterne & (1<<w.reise.id) != 0 }
    private var startText:String {
        switch w.licht.quelle {
        case .display:return "Mit Display starten"
        case .led:return "Mit LED starten"
        case .aus:return "Nur Ton starten"
        }
    }
    func stopProbe() {
        probe?.stop(); klangprobe?.stop()
        if hoeren { try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation) }
        hoeren=false;probe=nil;klangprobe=nil
    }
    func vorhoeren() {
        if hoeren {stopProbe();return}
        do {
            let musik=try p.spieler("klang\(w.klang)")
            let stimme=try p.spieler("stimme\(w.reise.id)_0")
            let session=AVAudioSession.sharedInstance()
            try session.setCategory(.playback,mode:.default);try session.setActive(true)
            musik.volume=0;musik.play();musik.setVolume(Float(p.pegel),fadeDuration:0.6)
            klangprobe=musik;probe=stimme
            if w.mitStimme {stimme.volume=Float(p.sprache);stimme.play(atTime:stimme.deviceCurrentTime+0.9)}
            hoeren=true
            DispatchQueue.main.asyncAfter(deadline:.now()+9.0) {
                guard klangprobe === musik else{return}
                musik.setVolume(0,fadeDuration:1)
                DispatchQueue.main.asyncAfter(deadline:.now()+1.1){if klangprobe === musik {stopProbe()}}
            }
        } catch {stopProbe()}
    }
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:18){
                    Bild(r:w.reise,hoehe:123).clipShape(RoundedRectangle(cornerRadius:22))
                    Text(w.reise.thema.uppercased()).klein()
                    Text(w.reise.name).font(buchTitel).padding(.top,-12)
                    Text(w.reise.text).font(.subheadline).foregroundStyle(nebel).lineSpacing(3)
                    Lichtauswahl(w:$w.licht){stopProbe();hilfe=true}
                    VStack(alignment:.leading,spacing:13){
                        Stepper(value:$w.minuten,in:3...60){Text("Dauer  ·  \(w.minuten) Min.").font(.headline).monospacedDigit()}
                        HStack{
                            ForEach([5,10,15,20,30],id:\.self){m in
                                Button{w.minuten=m}label:{
                                    Text("\(m)").font(.subheadline.bold()).frame(maxWidth:.infinity).padding(.vertical,9)
                                        .background(w.minuten==m ? jade:Color.white.opacity(0.08),in:Capsule()).foregroundStyle(w.minuten==m ? tinte:Color.white)
                                }.accessibilityLabel("\(m) Minuten")
                            }
                        }
                        Divider()
                        HStack{
                            Text("Klangwelt")
                            Spacer()
                            Picker("Klangwelt",selection:$w.klang){ForEach(klaenge.indices,id:\.self){i in Text(klaenge[i]).tag(i)}}.labelsHidden()
                        }
                        Toggle("Deutsche Stimme",isOn:$w.mitStimme)
                        Button{vorhoeren()}label:{Label(hoeren ? "Hörprobe stoppen":"10 Sekunden vorhören",systemImage:hoeren ? "stop.circle.fill":"play.circle.fill").font(.subheadline.weight(.semibold))}.padding(.vertical,4)
                    }.flaeche()
                    TextField("Dein Wunsch für diese Reise (optional)",text:$w.absicht,axis:.vertical).flaeche()
                }.padding(20)
            }.scrollDismissesKeyboard(.interactively).nachthimmel()
            .safeAreaInset(edge: .bottom) {
                Button {
                    stopProbe()
                    if w.licht.quelle == .led {
                        if w.licht.flimmern {
                            if flimmerAck { beginnen(w) } else { flimmerStart = true }
                        } else {
                            ledStart = true
                        }
                    } else {
                        beginnen(w)
                    }
                } label: {
                    Label(startText + " · \(w.minuten) Min.", systemImage: "play.fill")
                }
                .buttonStyle(Knopf()).padding(.horizontal, 20).padding(.vertical, 11).background(.ultraThinMaterial)
            }
            .navigationTitle("Deine Reise").navigationBarTitleDisplayMode(.inline)
            .toolbar{
                ToolbarItem(placement:.cancellationAction){Button("Zurück"){zu()}}
                ToolbarItem(placement:.primaryAction){Button {sterne ^= (1<<w.reise.id)}label:{Image(systemName:favorit ? "heart.fill":"heart")}.accessibilityLabel(favorit ? "Aus Favoriten entfernen":"Als Favorit merken")}
            }
            .sheet(isPresented:$hilfe){Hinweise()}
            .onChange(of:w.klang){_,_ in stopProbe()}.onChange(of:w.mitStimme){_,_ in stopProbe()}
            .onChange(of:phase){_,neu in if neu != .active { stopProbe(); ledStart=false; flimmerStart=false }}
            .onDisappear{stopProbe()}
            .alert("LED auf eine Wand richten", isPresented: $ledStart) {
                Button("Abbrechen", role: .cancel) {}
                Button("Nur Ton") { w.licht.quelle = .aus; beginnen(w) }
                Button("LED und Ton starten") { beginnen(w) }
            } message: {
                Text("Nutze die hintere LED ausschließlich indirekt. Nie auf Augen oder andere Personen richten. Bei Lichtempfindlichkeit, Epilepsie oder durch Licht ausgelöster Migräne nur den Ton wählen. Bei Unwohlsein sofort abbrechen.")
            }
            .alert("Flimmerlicht – einmalig bestätigen", isPresented: $flimmerStart) {
                Button("Abbrechen", role: .cancel) {}
                Button("Nur Ton") { w.licht.quelle = .aus; beginnen(w) }
                Button("Verstanden, starten") { flimmerAck = true; beginnen(w) }
            } message: {
                Text("Die LED flimmert mit \(Int(w.licht.flimmerHz)) Hz (4–12 Hz, gedimmt). Flackerlicht kann bei photosensibler Epilepsie Anfälle auslösen. Nicht nutzen bei Epilepsie, Lichtempfindlichkeit oder lichtbedingter Migräne. Nur bei geschlossenen Augen, mit Abstand, nie auf offene Augen oder andere Personen. Bei Unwohlsein sofort beenden. Kein Medizinprodukt.")
            }
        }
    }
}


struct Wiedergabe:View {
    @EnvironmentObject var p:Klangraum
    @Environment(\.dismiss) var zu
    @State private var stopp=false
    @State private var regler=false
    @State private var fokus=false
    var body:some View {
        ZStack {
            tinte.ignoresSafeArea()
            if let w=p.aktiv {
                let t=max(0,p.position)
                let licht=w.licht.quelle != .aus
                if licht && p.laeuft {
                    Leuchten(wahl:w.licht,sek:t,dauer:w.dauer)
                        .frame(maxWidth:.infinity,maxHeight:.infinity).scaleEffect(fokus ? 1.34:1.04)
                        .offset(y:fokus ? 0:-86).ignoresSafeArea()
                        .allowsHitTesting(false)
                }
                VStack(spacing:12){
                    HStack {
                        Button {p.pause();stopp=true}label:{Image(systemName:"xmark").frame(width:44,height:44)}.accessibilityLabel("Reise beenden")
                        Spacer()
                        if licht {
                            Label(w.licht.quelle == .led ? "LED":"Display",systemImage:w.licht.quelle.symbol).font(.subheadline)
                        }else {Text("LICHTZEIT").klein()}
                        Spacer()
                        Button{regler=true}label:{Image(systemName:"slider.horizontal.3").frame(width:44,height:44)}.accessibilityLabel("Stärke und Lautstärke")
                    }.foregroundStyle(jade)
                    if !fokus || !licht {
                        Text(w.reise.name).font(buchTitel).lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength:0)
                        if !licht {
                            Image(uiImage:w.reise.bild).resizable().scaledToFill().frame(width:185,height:185).clipShape(Circle())
                        }else if !p.laeuft {
                            Button{p.weiter()}label:{Label("Weiter",systemImage:"play.fill").font(.title2).padding().background(.ultraThinMaterial,in:Capsule())}
                        }else {
                            Button{fokus=true}label:{Color.clear.frame(maxWidth:.infinity,maxHeight:.infinity).contentShape(Rectangle())}.accessibilityLabel("Große Lichtansicht")
                        }
                        Spacer(minLength:0)
                        if licht && p.laeuft {
                            Text(w.licht.anzeige(t)).font(.title3.weight(.medium)).foregroundStyle(jade)
                        }
                        Text(p.laeuft ? (p.zeile.isEmpty ? klaenge[w.klang]+(w.mitStimme ? "  ·  Deutsch":"  ·  Musik"):p.zeile) : "Pausiert")
                            .font(.subheadline).lineSpacing(3).foregroundStyle(nebel).multilineTextAlignment(.center).frame(minHeight:60)
                    } else {Spacer()}
                    if licht {
                        HStack{
                            Button{fokus.toggle()}label:{Label(fokus ? "Details":"Groß",systemImage:fokus ? "arrow.down.right.and.arrow.up.left":"arrow.up.left.and.arrow.down.right").padding(.horizontal,14).frame(height:44)}
                            Spacer()
                            Button{p.lichtAus();fokus=false}label:{Label("Licht aus",systemImage:"lightbulb.slash").padding(.horizontal,17).frame(height:44).background(.white.opacity(0.12),in:Capsule())}
                        }.foregroundStyle(.white).font(.subheadline.weight(.semibold))
                    }
                    HStack {
                        ProgressView(value:min(1,t/w.dauer)).tint(jade).accessibilityLabel("Fortschritt")
                        Text(uhr(w.dauer-t)).font(.body.monospacedDigit()).foregroundStyle(nebel)
                    }
                    HStack(spacing:39){
                        Button{p.springe(t-15)}label:{Image(systemName:"gobackward.15").font(.title)}.accessibilityLabel("15 Sekunden zurück")
                        Button{p.wechsel()}label:{Image(systemName:p.laeuft ? "pause.fill":"play.fill").font(.title).foregroundStyle(tinte).frame(width:64,height:64).background(jade,in:Circle())}.accessibilityLabel(p.laeuft ? "Pause":"Weiter")
                        Button{p.springe(t+15)}label:{Image(systemName:"goforward.15").font(.title)}.accessibilityLabel("15 Sekunden vor")
                    }.padding(.vertical,6)
                }.padding(.horizontal,24)
                .sheet(isPresented:$regler){Mischer()}
            }
        }.confirmationDialog("Reise beenden?",isPresented:$stopp,titleVisibility:.visible){
            Button("Beenden",role:.destructive){p.ende();zu()}
            Button("Zurück zur Pause",role:.cancel){}
        }message:{Text("Die Wiedergabe ist pausiert. Das Licht ist aus.")}
        .alert("Lichtzeit",isPresented:Binding(get:{p.fehler != nil},set:{if !$0 {p.fehler=nil}})){Button("OK"){p.fehler=nil}}message:{Text(p.fehler ?? "")}
        .onDisappear{if p.aktiv != nil {p.hintergrund()}}
    }
}

struct Mischer:View {
    @EnvironmentObject var p:Klangraum
    @Environment(\.dismiss) var zu
    var body:some View {
        VStack(alignment:.leading,spacing:12){
            Text("Deine Mischung").font(.title2.bold())
            if let w=p.aktiv,w.licht.quelle != .aus {
                Label("Licht",systemImage:w.licht.quelle.symbol)
                Slider(value:Binding(get:{p.aktiv?.licht.staerke ?? 0.58},set:{p.aktiv?.licht.staerke=$0}),in:0.2...1)
                Button("Licht ausschalten"){p.lichtAus();zu()}
            }
            Label("Musik",systemImage:"waveform")
            Slider(value:$p.pegel,in:0.08...1)
            if p.aktiv?.mitStimme == true {
                Label("Stimme",systemImage:"person.wave.2")
                Slider(value:$p.sprache,in:0...1)
            }
            Button("Fertig"){zu()}.frame(maxWidth:.infinity)
        }.padding(26).presentationDetents([.height(455),.large])
    }
}
