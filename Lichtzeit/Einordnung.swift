import SwiftUI
struct Hinweise:View {
    @Environment(\.dismiss) var zu
    @State private var seite=0
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:22){
                    Picker("Thema",selection:$seite){
                        Text("Anwendung").tag(0);Text("Licht").tag(1);Text("Forschung").tag(2)
                    }.pickerStyle(.segmented)
                    if seite==0 {anleitung}
                    if seite==1 {modi}
                    if seite==2 {forschung}
                }.padding(20).frame(maxWidth:.infinity,alignment:.leading)
            }.nachthimmel().navigationTitle("Licht und Klang").navigationBarTitleDisplayMode(.inline).toolbar {Button("Fertig"){zu()}}
            #if DEBUG && targetEnvironment(simulator)
            .onAppear {if ProcessInfo.processInfo.arguments.contains("-Studien"){seite=2}}
            #endif
        }
    }
    var anleitung:some View {
        Group {
            Text("Deine Lichtreise").font(buchTitel)
            Text("Alle sechs Reisen laufen offline. Jede hat eine eigene Lichtfolge. Du kannst sie mit jeder Klangwelt kombinieren.").foregroundStyle(nebel)
            eintrag("sun.max","Display","Ein farbiges Lichtmuster bewegt sich mit der Musik oder gibt dir einen Atemtakt. Tippe während der Reise auf „Groß“, um mehr vom Bild zu sehen.")
            eintrag("flashlight.on.fill","LED","Richte die Rückseite des iPhones auf eine helle Wand. Bestätige erst dann den Start. Verwende nur indirektes Licht. Richte die LED nie auf Augen oder andere Personen. Die LED ist weiß. Je nach Gerät kann sie in Stufen dimmen.")
            eintrag("headphones","Nur Ton","Für eine Reise ohne Licht wähle „Nur Ton“. Über die Regler kannst du die Mischung aus Musik und deutscher Stimme anpassen.")
            eintrag("pause.circle","Pause und Licht aus","Bei einer Lichtreise bleibt das Display wach. Beim Sperren oder Verlassen der App pausiert die Reise. „Licht aus“ schaltet die Beleuchtung für den Rest der Sitzung ab und lässt den Ton weiterlaufen.")
            Text("Bei Epilepsie, Lichtempfindlichkeit oder durch Licht ausgelöster Migräne nur den Ton nutzen. Bei Unwohlsein sofort aufhören. Atme bequem, ohne den Atem anzuhalten oder zu erzwingen.").font(.callout).flaeche()
            Text("Die App nimmt keine Bilder auf. Ton und Tagebuch bleiben in der App. Die Links unter Forschung öffnen externe Seiten.").font(.footnote).foregroundStyle(nebel)
        }
    }
    var modi:some View {
        Group {
            Text("Sechs Verläufe").font(buchTitel)
            ForEach(Verlauf.empfohlen){m in
                eintrag(m.symbol,m.rawValue,m.info)
            }
            Text("Optionale Muster").font(buchTitel).padding(.top,6)
            Text("Im Display-Modus kannst du jeden Verlauf optional mit einer ruhigen räumlichen Textur kombinieren. Helligkeitsgrenzen, Abschaltung und LED bleiben unverändert.").foregroundStyle(nebel)
            ForEach(Muster.allCases.filter{$0 != .aus}){m in
                eintrag(m.symbol,m.rawValue,m.info)
            }
            Text("„Lichtstärke“ verändert die Helligkeit innerhalb des gewählten Modus. Die App verändert die systemweite Displayhelligkeit nicht.").foregroundStyle(nebel).font(.footnote)
        }
    }
    var forschung:some View {
        Group {
            Text("Was ist untersucht?").font(buchTitel)
            Text("Lichtzeit nutzt langsame Übergänge. Das Erlebnis ist eigenständig und wurde nicht in einer klinischen Studie geprüft.").foregroundStyle(nebel)
            quelle("Was Lumenate beschreibt","Der Anbieter verbindet schnelles Flackerlicht und Musik mit inneren Bildern, Entspannung und dem Ausklang des Tages. Das sind die Ziele des Anbieters.","Angaben des Anbieters","https://support.lumenate.co/en/articles/9335121-how-can-lumenate-help-me-to-explore-relax-and-wind-down-for-sleep")
            quelle("Bilder und Rhythmus","20 Versuchspersonen beschrieben je nach Takt und Frequenz unterschiedlich starke geometrische Eindrücke unter Flackerlicht. Lichtzeit zeichnet langsame Muster direkt auf den Bildschirm. Eine vergleichbare Wirkung bei geschlossenen Augen ist nicht belegt.","Amaya u. a. · 2023","https://doi.org/10.1371/journal.pone.0284271")
            quelle("Geometrische Grundformen","In mathematischen Modellen und Laborstudien werden Spiralen, Gitter und Tunnel mit der Abbildung im primären visuellen Kortex und lateraler Hemmung erklärt. Lichtzeit überträgt keine Laborparameter auf Display oder LED; die optionalen Display-Muster sind rein gestalterische Texturen ohne zugesicherte Wirkung bei geschlossenen Augen.","Bressloff u. a. · 2001","https://doi.org/10.1098/rstb.2000.0769")
            quelle("Phosphene und Muster","Labor- und Rechenstudien untersuchten selbstorganisierte geometrische Muster unter Flackerlicht sowie Unterschiede zwischen Ganzflicker und Ganzfeld. Diese Befunde stammen aus kontrollierten Laborexperimenten und validieren keine App.","Rule u. a. · 2011","https://doi.org/10.1371/journal.pcbi.1002158")
            quelle("Labor und App","Auch Studien zu Wechselwirkungen mit physischen Mustern (Billock & Tsou, 2007) und Hirnoszillationen (Mauro u. a., 2015) arbeiteten mit kleinen Stichproben im Labor. Lichtzeit ist eine nicht validierte App mit langsamen Übergängen.","Mauro u. a. · 2015","https://doi.org/10.1523/JNEUROSCI.0390-15.2015")
            quelle("Musik und Licht","Bei 20 Teilnehmenden beeinflusste Flackerlicht die berichtete emotionale Reaktion auf Musik. Die neun Sekunden der Klangwelle ergeben sich aus dem Akkordwechsel unserer Stücke. Die Wirkung dieses Timings ist offen.","Montgomery u. a. · 2024","https://pubmed.ncbi.nlm.nih.gov/38420171/")
            quelle("Atmen im eigenen Tempo","Studien zu langsamem Atmen zeigen kurzfristige Veränderungen der Herzfrequenzvariabilität. Das Atemlicht bietet sechs Atemzüge pro Minute als freiwillige Orientierung. Untersucht wurde die Atmung. Der Lichtverlauf ist unser Entwurf.","Übersicht über 31 Studien","https://doi.org/10.1007/s12671-023-02294-2")
            quelle("Am Abend","Fachleute empfehlen vor dem Schlafengehen weniger Lichteinfall am Auge. Das Abendlicht beginnt gedämpft und wird bis zur Mitte ausgeblendet. Lichtzeit misst die Beleuchtungsstärke am Auge nicht. Ein Nutzen für den Schlaf wurde für diese App nicht nachgewiesen.","Brown u. a. · 2022","https://doi.org/10.1371/journal.pbio.3001571")
            quelle("Warum keine Stroboskopblitze?","Flackerlicht kann bei empfindlichen Menschen Anfälle auslösen. Eine Auswertung von Laboren und Anbietern erlaubt keine verlässliche Schätzung des individuellen Risikos. Deshalb verwendet Lichtzeit keine schnellen Blitze. Bei Lichtempfindlichkeit wähle „Nur Ton“.","Schwartzman u. a. · 2026","https://doi.org/10.1371/journal.pone.0359958")
            Link("Epilepsy Foundation · Lichtempfindlichkeit",destination:URL(string:"https://www.epilepsy.com/what-is-epilepsy/seizure-triggers/photosensitivity")!).font(.footnote)
        }
    }
    func eintrag(_ icon:String,_ titel:String,_ text:String)->some View {
        VStack(alignment:.leading,spacing:7){
            Label(titel,systemImage:icon).font(.headline).foregroundStyle(jade)
            Text(text).foregroundStyle(nebel).lineSpacing(3)
        }.fixedSize(horizontal:false,vertical:true)
    }
    func quelle(_ titel:String,_ text:String,_ name:String,_ link:String)->some View {
        VStack(alignment:.leading,spacing:10){
            Text(titel).font(.headline)
            Text(text).foregroundStyle(nebel).lineSpacing(2)
            if let url=URL(string:link){Link(destination:url){Label(name,systemImage:"arrow.up.right.circle").font(.subheadline)}}
        }.frame(maxWidth:.infinity,alignment:.leading).flaeche()
    }
}
