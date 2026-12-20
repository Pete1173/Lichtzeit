import Foundation

@main struct Pruefung {
    static func main(){
        for muster in Verlauf.allCases {
            for minuten in 3...60 {
                let dauer=Double(60*minuten)
                var vorher=0.0
                var led=Dimmung()
                var maxWert=0.0
                for i in 0...Int(dauer*5) {
                    let t=Double(i)/5
                    let wert=muster.pegel(zeit:t,dauer:dauer)
                    precondition((0...1).contains(wert))
                    if t==0 || t==dauer {precondition(wert==0)}
                    if muster == .abend && t>=dauer/2 {precondition(wert==0)}
                    if muster == .abend && t>=6.2 {precondition(wert<=vorher+1e-8)}
                    let alt=led.aktuell
                    let neu=led.schritt(ziel:wert,jetzt:t)
                    precondition(abs(alt-neu)<0.01701 && neu<=Dimmung.maximum && neu>=0)
                    precondition(abs(wert-vorher)<0.105)
                    maxWert=max(maxWert,wert)
                    vorher=wert
                }
                precondition(maxWert>0.3)
            }
            print(muster.rawValue,"58 Laufzeiten geprüft")
        }
        let zeit=Verlauf.atem
        precondition(abs(zeit.pegel(zeit:5,dauer:600)-1.0)<0.00001)
        precondition(abs(zeit.pegel(zeit:10,dauer:600)-0.16)<0.00001)
        precondition(zeit.hinweis(0)=="Einatmen" && zeit.hinweis(5)=="Ausatmen" && zeit.hinweis(10)=="Einatmen")
        precondition(Lichtwahl(quelle:.aus,verlauf:.klang).wert(50,600)==0)
        precondition(Lichtwahl(quelle:.aus,verlauf:.bluete,muster:.spirale).wert(50,600)==0)
        precondition(Lichtwahl(quelle:.aus,verlauf:.bluete,muster:.spirale).aktivesMuster == .aus)
        precondition(Lichtwahl(quelle:.led,verlauf:.bluete,muster:.spirale).aktivesMuster == .aus)
        precondition(Lichtwahl(quelle:.display,verlauf:.bluete).muster == .aus)
        precondition(Lichtwahl(quelle:.display,verlauf:.bluete).aktivesMuster == .aus)
        precondition(Lichtwahl(quelle:.display,verlauf:.bluete,muster:.wandel).aktivesMuster == .wandel)
        precondition(Lichtwahl(quelle:.display,verlauf:.atem).anzeige(1)=="Einatmen")
        precondition(Lichtwahl(quelle:.display,verlauf:.atem,muster:.spirale).anzeige(1)=="Einatmen · Spirale")
        precondition(Lichtwahl(quelle:.display,verlauf:.bluete,muster:.spirale).anzeige(1)=="Farbreise · Spirale")
        precondition(!Lichtwahl(quelle:.display,verlauf:.atem,flimmern:true).aktivesFlimmern)
        precondition(Lichtwahl(quelle:.led,verlauf:.atem,flimmern:true,flimmerHz:8).aktivesFlimmern)
        precondition(Lichtwahl(quelle:.led,verlauf:.atem,flimmern:true,flimmerHz:8).anzeige(1)=="Einatmen · Flimmern 8 Hz")
        for raum in Muster.allCases {
            var alt=raum.gewichte(zeit:0)
            for i in 0...600 {
                let t=Double(i)/5
                let g=raum.gewichte(zeit:t)
                for x in [g.spirale,g.gitter,g.tunnel] { precondition((0...1).contains(x)) }
                let summe=g.spirale+g.gitter+g.tunnel
                if raum == .aus { precondition(summe==0) }
                else { precondition(abs(summe-1.0)<1e-6) }
                precondition(abs(g.spirale-alt.spirale)<0.03)
                precondition(abs(g.gitter-alt.gitter)<0.03)
                precondition(abs(g.tunnel-alt.tunnel)<0.03)
                alt=g
                for verlauf in Verlauf.allCases {
                    let standard=Lichtwahl(quelle:.display,verlauf:verlauf,muster:.aus).wert(t,600)
                    let mitMuster=Lichtwahl(quelle:.display,verlauf:verlauf,muster:raum).wert(t,600)
                    precondition(abs(standard-mitMuster)<1e-12)
                }
            }
        }
        var sprung=Dimmung()
        for i in 0...300 {
            let v=sprung.aktuell
            let neu=sprung.schritt(ziel:i%7>1 ? 1:0,jetzt:Double(i)*1000)
            precondition(abs(neu-v)<0.03)
        }
        print("Alle Tests bestanden")
    }
}
