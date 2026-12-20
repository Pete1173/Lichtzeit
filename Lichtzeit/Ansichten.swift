import SwiftUI
import AVFoundation

let jade=Color(red:0.60,green:0.92,blue:0.85)
let tinte=Color(red:0.035,green:0.075,blue:0.136)
let nebel=Color(red:0.72,green:0.79,blue:0.85)
let buchTitel=Font.system(size:32,weight:.medium,design:.serif)
extension View {
    func flaeche()->some View { padding(18).background(.white.opacity(0.055),in:RoundedRectangle(cornerRadius:22)).overlay(RoundedRectangle(cornerRadius:22).stroke(.white.opacity(0.07))) }
    func klein()->some View {font(.system(size:11,weight:.semibold)).tracking(1.7).foregroundStyle(jade)}
    func nachthimmel()->some View {background(LinearGradient(colors:[Color(red:0.06,green:0.15,blue:0.215),tinte,tinte],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea())}
}
struct Knopf:ButtonStyle {
    func makeBody(configuration:Configuration)->some View {
        configuration.label.font(.headline).frame(maxWidth:.infinity).padding(.vertical,17).background(jade,in:Capsule()).foregroundStyle(tinte).opacity(configuration.isPressed ? 0.72:1)
    }
}
@main struct LichtzeitApp:App {
    @StateObject private var player=Klangraum()
    @StateObject private var buch=Buch()
    var body: some Scene {
        WindowGroup {
            Start().environmentObject(player).environmentObject(buch)
                .environment(\.locale,Locale(identifier:"de_DE")).preferredColorScheme(.dark).tint(jade)
        }
    }
}

struct Start:View {
    @EnvironmentObject var p:Klangraum
    @EnvironmentObject var buch:Buch
    @State private var hilfe=false
    @State private var flimmern=false
    @State private var auswahl:Reise?
    @State private var tab=0
    @State private var reflexGeladen=false
    @State private var notiz:Eintrag?
    @State private var voll=false
    @AppStorage("favoriten") var sterne=0
    @Environment(\.scenePhase) private var phase
    var geschafft:Set<Int>{Set(buch.liste.map(\.reise))}
    var reise:Reise {Reise.alle.prefix(4).first(where:{!geschafft.contains($0.id)}) ?? Reise.alle[4]}
    var body:some View {
        TabView(selection:$tab){
            uebersicht.tag(0).tabItem {Label("Für dich",systemImage:"sun.horizon.fill")}
            bibliothek.tag(1).tabItem {Label("Reisen",systemImage:"square.stack.fill")}
            Group {
                if reflexGeladen {
                    LichtreflexAnsicht(aktiv: tab == 3 && phase == .active && !voll)
                } else {
                    Color(red: 7.0/255.0, green: 4.0/255.0, blue: 15.0/255.0).ignoresSafeArea()
                }
            }.tag(3).tabItem {Label("Lichtreflex",systemImage:"sparkles")}
            tagebuch.tag(2).tabItem {Label("Tagebuch",systemImage:"book.closed.fill")}
        }
        .onChange(of:tab){_,neu in if neu == 3 {reflexGeladen=true}}
        .sheet(item:$auswahl){r in
            Einstellen(r:r){w in
                auswahl=nil
                DispatchQueue.main.asyncAfter(deadline:.now()+0.38) {
                    guard phase == .active else{return}
                    p.beginne(w){e in buch.speichere(e)}
                    if p.aktiv != nil {voll=true}
                }
            }
        }
        .onChange(of:phase){_,neu in if neu != .active {p.hintergrund()} }
        .sheet(isPresented:$hilfe){Hinweise()}
        .sheet(isPresented:$flimmern){FlimmerDirekt()}
        .sheet(item:$notiz){e in Notiz(e:e)}
        .fullScreenCover(isPresented:$voll){Wiedergabe()}
        .onChange(of:p.ergebnis){_,fertig in
            guard let fertig else{return}
            voll=false
            DispatchQueue.main.asyncAfter(deadline:.now()+0.48) {notiz=fertig;p.ergebnis=nil}
        }
        .alert("Tagebuch nicht verfügbar",isPresented:$buch.fehler){Button("OK",role:.cancel){}}message:{Text("Die Einträge konnten nicht gelesen oder gesichert werden.")}
        .alert("Wiedergabe",isPresented:Binding(get:{p.fehler != nil && !voll},set:{if !$0 {p.fehler=nil}})){Button("OK"){p.fehler=nil}} message:{Text(p.fehler ?? "")}
        #if DEBUG && targetEnvironment(simulator)
        .onAppear {
            let args=ProcessInfo.processInfo.arguments
            if args.contains("-Detail") {auswahl=Reise.alle[1]}
            if args.contains("-Hilfe") {hilfe=true}
            if args.contains("-Lichtreflex") || args.contains("-LichtreflexStart") {reflexGeladen=true; tab=3}
            if args.contains("-Lichttest") || args.contains("-LEDtest") {
                var w=Wahl(Reise.alle[args.contains("-Bluete") ? 2:0]);w.minuten=3
                if args.contains("-LEDtest") {w.licht.quelle = .led}
                if args.contains("-MusterWandel") {w.licht.muster = .wandel}
                if args.contains("-MusterSpirale") {w.licht.muster = .spirale}
                if args.contains("-MusterGitter") {w.licht.muster = .gitter}
                if args.contains("-MusterTunnel") {w.licht.muster = .tunnel}
                p.sprache=0.001;p.pegel=0.001
                DispatchQueue.main.asyncAfter(deadline:.now()+0.55) {
                    p.beginne(w){e in buch.speichere(e)}; voll=true
                    if args.contains("-PauseTest") {
                        DispatchQueue.main.asyncAfter(deadline:.now()+2.0) {
                            p.pause()
                            let info="laeuft=\(p.laeuft) quelle=\(p.aktiv?.licht.quelle.rawValue ?? "nil") muster=\(p.aktiv?.licht.aktivesMuster.rawValue ?? "nil")"
                            try? info.write(to:URL.documentsDirectory.appending(path:"pause-test.txt"),atomically:true,encoding:.utf8)
                        }
                    }
                    if args.contains("-LichtAusTest") {
                        DispatchQueue.main.asyncAfter(deadline:.now()+2.0) {
                            p.lichtAus()
                            let info="laeuft=\(p.laeuft) quelle=\(p.aktiv?.licht.quelle.rawValue ?? "nil") muster=\(p.aktiv?.licht.aktivesMuster.rawValue ?? "nil")"
                            try? info.write(to:URL.documentsDirectory.appending(path:"lichtaus-test.txt"),atomically:true,encoding:.utf8)
                        }
                    }
                    if args.contains("-HintergrundTest") {
                        DispatchQueue.main.asyncAfter(deadline:.now()+3.5) {
                            let info="laeuft=\(p.laeuft) phase=\(UIApplication.shared.applicationState.rawValue) quelle=\(p.aktiv?.licht.quelle.rawValue ?? "nil")"
                            try? info.write(to:URL.documentsDirectory.appending(path:"hintergrund-test.txt"),atomically:true,encoding:.utf8)
                        }
                    }
                }
            }
            if args.contains("-Klangtest") {
                var w=Wahl(Reise.alle[0]); w.minuten=3;w.licht.quelle = .aus
                p.sprache=0.001;p.pegel=0.001
                p.beginne(w){e in buch.speichere(e)}; voll=true
                DispatchQueue.main.asyncAfter(deadline:.now()+23){p.pause();p.springe(175);p.weiter()}
            }
        }
        #endif
    }
    var kopf:some View {
        HStack(spacing:9){
            Image(systemName:"sun.horizon").font(.title2).foregroundStyle(jade)
            Text("Lichtzeit").font(.system(size:23,weight:.medium,design:.serif))
            Spacer()
            Button{hilfe=true}label:{Image(systemName:"questionmark.circle").font(.title2).frame(width:44,height:44)}.accessibilityLabel("Licht, Sicherheit und Studien")
        }
    }
    var uebersicht:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18){
                kopf
                Button{auswahl=reise}label:{
                    ZStack(alignment:.bottomLeading){
                        Bild(r:reise,hoehe:259)
                        LinearGradient(colors:[.clear,tinte.opacity(0.08),.black.opacity(0.86)],startPoint:.top,endPoint:.bottom)
                        VStack(alignment:.leading,spacing:7){
                            Text(reise.id < 4 ? "DEINE REISE  ·  \(reise.id+1) VON 4" : "FÜR DICH").klein()
                            Text(reise.name).font(buchTitel).minimumScaleFactor(0.8).lineLimit(1)
                            HStack {
                                Text("\(reise.zeit) Min.  ·  \(reise.thema)").font(.subheadline)
                                Spacer()
                            }
                        }.padding(.trailing,56).padding(20)
                        HStack{Spacer();Image(systemName:"play.fill").font(.title3).foregroundStyle(tinte).frame(width:49,height:49).background(jade,in:Circle())}.padding(18)
                    }.clipShape(RoundedRectangle(cornerRadius:26))
                }.buttonStyle(.plain)
                Button{hilfe=true}label:{
                    HStack(spacing:13) {
                        Image(systemName:"lightbulb.max.fill").font(.title2).foregroundStyle(jade)
                        VStack(alignment:.leading,spacing:4){
                            Text("Licht und Klang").font(.headline)
                            Text("Lichtverläufe, Sicherheit und Studien").font(.footnote).foregroundStyle(nebel)
                        }
                        Spacer();Image(systemName:"chevron.right").font(.footnote.bold()).foregroundStyle(nebel)
                    }.padding(15).background(jade.opacity(0.08),in:RoundedRectangle(cornerRadius:19))
                }.buttonStyle(.plain)
                Button{flimmern=true}label:{
                    HStack(spacing:13) {
                        Image(systemName:"flashlight.on.fill").font(.title2).foregroundStyle(jade)
                        VStack(alignment:.leading,spacing:4){
                            Text("LED-Flimmern").font(.headline)
                            Text("Direktmodus für die Taschenlampe (4–12 Hz)").font(.footnote).foregroundStyle(nebel)
                        }
                        Spacer();Image(systemName:"chevron.right").font(.footnote.bold()).foregroundStyle(nebel)
                    }.padding(15).background(jade.opacity(0.08),in:RoundedRectangle(cornerRadius:19))
                }.buttonStyle(.plain)
                HStack {
                    Text("Deine ersten Schritte").font(.system(size:23,weight:.medium,design:.serif))
                    Spacer()
                    Text("\(geschafft.filter{$0<4}.count) / 4").font(.subheadline.monospacedDigit()).foregroundStyle(nebel)
                }.padding(.top,5)
                HStack(spacing:5){ForEach(0..<4){i in Capsule().fill(geschafft.contains(i) ? jade:Color.white.opacity(0.15)).frame(height:3)}}.padding(.top,-8)
                ForEach(Reise.alle.prefix(4)){ r in zeile(r) }
            }.padding(.horizontal,20).padding(.bottom,26)
        }.nachthimmel()
    }
    @ViewBuilder func zeile(_ r:Reise)->some View {
        Button{auswahl=r}label:{
            HStack(spacing:14){
                Bild(r:r,hoehe:65).frame(width:78).clipShape(RoundedRectangle(cornerRadius:14))
                VStack(alignment:.leading,spacing:6){
                    Text(r.name).font(.headline).multilineTextAlignment(.leading)
                    Text("\(r.thema) · \(r.zeit) Min.").font(.footnote).foregroundStyle(nebel)
                }
                Spacer()
                Image(systemName:geschafft.contains(r.id) ? "checkmark.circle.fill":"chevron.right").foregroundStyle(geschafft.contains(r.id) ? jade:nebel)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    @State private var nurHerzen=false
    var bibliothek:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:21){
                kopf
                Text("Alle Reisen").font(buchTitel)
                Picker("Auswahl",selection:$nurHerzen){
                    Text("Alle").tag(false); Text("Favoriten").tag(true)
                }.pickerStyle(.segmented)
                if nurHerzen && sterne==0 {Text("Mit dem Herz auf der Detailseite merkst du dir eine Reise.").foregroundStyle(nebel)}
                ForEach(Reise.alle){r in if !nurHerzen || (sterne & (1<<r.id)) != 0 {zeile(r)}}
                Text("Alle Übungen und Klangwelten kannst du auch ohne Internet hören.").font(.footnote).foregroundStyle(nebel)
            }.padding(.horizontal,20).padding(.bottom,28)
        }.nachthimmel()
    }
    var tagebuch:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:20){
                kopf
                Text("Tagebuch").font(buchTitel)
                Text("\(buch.liste.count) Reisen  ·  \(buch.liste.reduce(0){$0+$1.minuten}) Minuten").foregroundStyle(jade)
                if buch.liste.isEmpty {
                    VStack(alignment:.leading,spacing:14){
                        Image(systemName:"pencil.and.scribble").font(.largeTitle).foregroundStyle(jade)
                        Text("Was bleibt?").font(.title2)
                        Text("Nach jeder Reise kannst du einen Gedanken festhalten. Deine Einträge werden in dieser App auf deinem iPhone gespeichert.").foregroundStyle(nebel)
                    }.flaeche()
                }
                ForEach(buch.liste){e in
                    Button{notiz=e}label:{
                        VStack(alignment:.leading,spacing:9) {
                            Text(e.datum.formatted(date:.abbreviated,time:.shortened)).font(.caption).foregroundStyle(nebel)
                            HStack{Text(Reise.alle[e.reise].name).font(.headline);Spacer();Text("\(e.minuten) Min.").foregroundStyle(jade)}
                            Text(e.notiz.isEmpty ? "Notiz ergänzen":e.notiz).foregroundStyle(nebel).lineLimit(3).multilineTextAlignment(.leading)
                        }.flaeche()
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal,20).padding(.bottom,28)
        }.nachthimmel()
    }
}
struct Bild:View {
    let r:Reise
    let hoehe:CGFloat
    var body:some View {
        GeometryReader{g in
            Image(uiImage:r.bild).resizable().scaledToFill().frame(width:g.size.width,height:g.size.height).clipped().accessibilityHidden(true)
        }.frame(height:hoehe)
    }
}
struct Notiz:View {
    @EnvironmentObject var buch:Buch
    @Environment(\.dismiss) var zu
    @State var e:Eintrag
    @State var bestaetige=false
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:18){
                    Bild(r:Reise.alle[e.reise],hoehe:138).clipShape(RoundedRectangle(cornerRadius:18))
                    Text(Reise.alle[e.reise].name).font(buchTitel)
                    Text("\(e.minuten) Minuten · "+e.datum.formatted(date:.abbreviated,time:.shortened)).foregroundStyle(nebel)
                    if !e.absicht.isEmpty {Text("Dein Wunsch").klein();Text(e.absicht)}
                    Text("Was nimmst du mit?").font(.headline)
                    TextField("Ein Gedanke, ein Gefühl …",text:$e.notiz,axis:.vertical).lineLimit(4...12).flaeche()
                    Button("Speichern"){buch.speichere(e);zu()}.buttonStyle(Knopf())
                    Button("Eintrag löschen",role:.destructive){bestaetige=true}.frame(maxWidth:.infinity)
                }.padding(22)
            }.nachthimmel().navigationTitle("Tagebuch").navigationBarTitleDisplayMode(.inline).toolbar{Button("Schließen"){zu()}}
            .confirmationDialog("Eintrag löschen?",isPresented:$bestaetige,titleVisibility:.visible){Button("Löschen",role:.destructive){buch.entferne(e);zu()}}
        }
    }
}
