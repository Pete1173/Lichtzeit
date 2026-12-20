import SwiftUI

struct Leuchten: View {
    var wahl:Lichtwahl
    var sek:Double
    var dauer:Double
    @Environment(\.accessibilityReduceMotion) var wenig
    @State private var anker:(sek:Double, zeit:Date)?
    var body: some View {
        let aktiv = wahl.aktivesMuster
        TimelineView(.animation(minimumInterval: 1.0/30.0, paused: wenig || aktiv == .aus)) { phase in
            let dt: Double = {
                guard !wenig, aktiv != .aus, let a = anker, abs(a.sek - sek) < 0.5 else { return 0 }
                return min(0.30, max(0, phase.date.timeIntervalSince(a.zeit)))
            }()
            let zeit = min(dauer, max(0, sek + dt))
            let t = wenig ? 0.0 : zeit
            let intensitaet = wahl.wert(zeit, dauer)
            let muster = wahl.verlauf
            Canvas { ctx, sz in
                if aktiv == .aus {
                    zeichneKlassisch(ctx: &ctx, sz: sz, muster: muster, t: t, intensitaet: intensitaet)
                } else {
                    zeichneRaummuster(ctx: &ctx, sz: sz, muster: muster, raum: aktiv, t: t, intensitaet: intensitaet)
                }
            }
        }
        .onAppear { anker = (sek, .now) }
        .onChange(of: sek) { _, neu in anker = (neu, .now) }
        .accessibilityHidden(true)
    }

    private func ton(_ h: Double) -> Double {
        let x = h.truncatingRemainder(dividingBy: 1)
        return x < 0 ? x + 1 : x
    }

    private func zeichneKlassisch(ctx: inout GraphicsContext, sz: CGSize, muster: Verlauf, t: Double, intensitaet: Double) {
        let mitte=CGPoint(x:sz.width/2,y:sz.height/2)
        let r=min(sz.width,sz.height)/2
        let farbe: Double
        let blaetter:Int
        switch muster {
        case .atem: farbe=0.46;blaetter=8
        case .ruhe: farbe=0.57;blaetter=6
        case .klang: farbe=0.11;blaetter=9
        case .bluete: farbe=0.80+0.12*sin(t*0.08);blaetter=12
        case .see: farbe=0.51;blaetter=7
        case .abend: farbe=0.067;blaetter=5
        }
        let warm=Color(hue:farbe,saturation:0.59,brightness:0.98)
        let kontrast=Color(hue:farbe+(muster == .abend ? 0:0.071),saturation:0.65,brightness:0.96)
        let leucht=Color(hue:farbe,saturation:0.25,brightness:1)
        let gain=0.08+intensitaet*0.92
        ctx.fill(Path(CGRect(origin:.zero,size:sz)),with:.radialGradient(Gradient(colors:[warm.opacity(0.94*gain),kontrast.opacity(gain*0.48),.clear]),center:mitte,startRadius:0,endRadius:r*1.14))
        ctx.translateBy(x:mitte.x,y:mitte.y)
        ctx.opacity=gain
        for schale in 0..<4 {
            var ebene=ctx
            let s=Double(schale)
            let breite=r*(0.39-s*0.048+0.06*cos(t*0.17+s))
            let laenge=r*(0.89-s*0.14+0.069*sin(t*0.18+s))
            let blatt=Path(ellipseIn:CGRect(x:-breite*0.5,y:-laenge,width:breite,height:laenge*1.1))
            let richtung=schale%2==0 ? 1.0:-1.0
            ebene.rotate(by:.radians(s*0.38+richtung*0.03*t))
            for _ in 0..<blaetter {
                ebene.fill(blatt,with:.linearGradient(Gradient(colors:[(schale%2==0 ? warm:kontrast).opacity(0.18),leucht.opacity(0.028)]),startPoint:CGPoint(x:0,y:-laenge),endPoint:.zero))
                ebene.stroke(blatt,with:.color(leucht.opacity(0.26)),lineWidth:1.15)
                ebene.rotate(by:.radians(2*Double.pi/Double(blaetter)))
            }
        }
        for n in 0..<62 {
            let v=Double(n), winkel=v*2.39996+0.018*t
            let radius=r*(0.64+0.28*(v/62)+0.05*sin(t*0.27+v))
            let punkt=CGRect(x:cos(winkel)*radius,y:sin(winkel)*radius,width:1.6,height:1.6)
            ctx.fill(Path(ellipseIn:punkt),with:.color(leucht.opacity(0.62)))
        }
        let orb=r*(0.15+0.24*intensitaet)
        let g=Gradient(colors:[leucht,leucht.opacity(0.67),warm.opacity(0.19),.clear])
        ctx.fill(Path(ellipseIn:CGRect(x:-orb,y:-orb,width:2*orb,height:2*orb)),with:.radialGradient(g,center:.zero,startRadius:0,endRadius:orb))
    }

    private func zeichneRaummuster(ctx: inout GraphicsContext, sz: CGSize, muster: Verlauf, raum: Muster, t: Double, intensitaet: Double) {
        let mitte = CGPoint(x: sz.width / 2, y: sz.height / 2)
        let r = min(sz.width, sz.height) / 2
        let basis: Double
        switch muster {
        case .atem: basis = 0.46
        case .ruhe: basis = 0.57
        case .klang: basis = 0.11
        case .bluete: basis = 0.80
        case .see: basis = 0.51
        case .abend: basis = 0.067
        }
        let istAbend = muster == .abend
        let h1 = istAbend ? ton(0.067 + 0.014 * sin(t * 0.04)) : ton(basis + 0.09 * sin(t * 0.042))
        let h2 = istAbend ? ton(h1 + 0.028) : ton(h1 + 0.11 + 0.03 * cos(t * 0.031))
        let h3 = istAbend ? ton(h1 - 0.022) : ton(h1 + 0.24 + 0.04 * sin(t * 0.027))
        let c1 = Color(hue: h1, saturation: 0.62, brightness: 0.96)
        let c2 = Color(hue: h2, saturation: 0.66, brightness: 0.94)
        let c3 = Color(hue: h3, saturation: 0.58, brightness: 0.92)
        let leucht = Color(hue: h1, saturation: 0.24, brightness: 1.0)
        let gain = 0.08 + intensitaet * 0.92

        ctx.fill(
            Path(CGRect(origin: .zero, size: sz)),
            with: .radialGradient(
                Gradient(colors: [c1.opacity(0.88 * gain), c2.opacity(0.48 * gain), c3.opacity(0.20 * gain), .clear]),
                center: mitte,
                startRadius: 0,
                endRadius: r * 1.18
            )
        )
        ctx.translateBy(x: mitte.x, y: mitte.y)
        ctx.opacity = gain

        let g = raum.gewichte(zeit: t)

        if g.spirale > 0.01 {
            zeichneSpirale(ctx: ctx, r: r, t: t, w: g.spirale, c1: c1, c2: c2, c3: c3, leucht: leucht)
        }
        if g.gitter > 0.01 {
            zeichneGitter(ctx: ctx, r: r, t: t, w: g.gitter, c1: c1, c2: c2, c3: c3, leucht: leucht)
        }
        if g.tunnel > 0.01 {
            zeichneTunnel(ctx: ctx, r: r, t: t, w: g.tunnel, c1: c1, c2: c2, c3: c3, leucht: leucht)
        }

        let orb = r * (0.14 + 0.22 * intensitaet)
        let kern = Gradient(colors: [leucht.opacity(0.95), leucht.opacity(0.58), c1.opacity(0.18), .clear])
        ctx.fill(
            Path(ellipseIn: CGRect(x: -orb, y: -orb, width: 2 * orb, height: 2 * orb)),
            with: .radialGradient(kern, center: .zero, startRadius: 0, endRadius: orb)
        )
    }

    private func zeichneSpirale(ctx: GraphicsContext, r: Double, t: Double, w: Double, c1: Color, c2: Color, c3: Color, leucht: Color) {
        let familien: [(arme: Int, drehung: Double, windung: Double, farbe: Color, breite: Double)] = [
            (8, 0.045 * t, 2.35, c1, r * 0.055),
            (5, -0.032 * t + 0.4, -1.85, c2, r * 0.048)
        ]
        let schritte = 36
        for fam in familien {
            for arm in 0..<fam.arme {
                let basisWinkel = Double(arm) * 2 * Double.pi / Double(fam.arme) + fam.drehung
                var pfad = Path()
                for s in 0...schritte {
                    let u = Double(s) / Double(schritte)
                    let rad = r * (0.05 + 0.98 * pow(u, 1.15))
                    let welle = 0.24 * sin(u * 4.2 - t * 0.14 + Double(arm) * 0.5)
                    let phi = basisWinkel + fam.windung * u + welle
                    let p = CGPoint(x: cos(phi) * rad, y: sin(phi) * rad)
                    if s == 0 { pfad.move(to: p) } else { pfad.addLine(to: p) }
                }
                let g1 = Gradient(colors: [fam.farbe.opacity(0.20 * w), fam.farbe.opacity(0.14 * w), .clear])
                let g2 = Gradient(colors: [c3.opacity(0.16 * w), c3.opacity(0.10 * w), .clear])
                let g3 = Gradient(colors: [leucht.opacity(0.38 * w), leucht.opacity(0.24 * w), .clear])
                ctx.stroke(pfad, with: .radialGradient(g1, center: .zero, startRadius: 0, endRadius: r * 1.03), style: StrokeStyle(lineWidth: fam.breite, lineCap: .round, lineJoin: .round))
                ctx.stroke(pfad, with: .radialGradient(g2, center: .zero, startRadius: 0, endRadius: r * 1.03), style: StrokeStyle(lineWidth: fam.breite * 0.42, lineCap: .round, lineJoin: .round))
                ctx.stroke(pfad, with: .radialGradient(g3, center: .zero, startRadius: 0, endRadius: r * 1.03), style: StrokeStyle(lineWidth: 1.45, lineCap: .round, lineJoin: .round))
            }
        }
        for n in 0..<44 {
            let u = Double(n + 1) / 45.0
            let phi = Double(n) * 2.39996 + 0.025 * t
            let rad = r * (0.14 + 0.86 * sqrt(u) + 0.03 * sin(t * 0.22 + Double(n)))
            let rand = max(0, 1 - pow(rad / (r * 1.06), 2))
            let groesse = 1.6 + 2.4 * (1 - u)
            let punkt = CGRect(x: cos(phi) * rad - groesse / 2, y: sin(phi) * rad - groesse / 2, width: groesse, height: groesse)
            ctx.fill(Path(ellipseIn: punkt), with: .color((n % 2 == 0 ? leucht : c3).opacity(0.44 * rand * w)))
        }
    }

    private func zeichneGitter(ctx: GraphicsContext, r: Double, t: Double, w: Double, c1: Color, c2: Color, c3: Color, leucht: Color) {
        var ebene = ctx
        ebene.rotate(by: .radians(0.016 * t))
        let a = r * 0.23
        let sqrt3 = 1.7320508
        for q in -5...5 {
            for p in -5...5 {
                let fq = Double(q), fp = Double(p)
                let cx = a * (1.5 * fq)
                let cy = a * (sqrt3 * 0.5 * fq + sqrt3 * fp)
                let dist = hypot(cx, cy) / (r * 1.06)
                guard dist < 1.0 else { continue }
                let huelle = pow(cos(dist * Double.pi * 0.5), 1.15)
                let dx = 0.06 * a * sin(cy / a + t * 0.16)
                let dy = 0.06 * a * cos(cx / a - t * 0.14)
                let atem = 0.76 + 0.16 * sin(dist * 3.8 - t * 0.22)
                let zellR = a * 0.55 * atem
                let mx = cx + dx, my = cy + dy

                var zelle = Path()
                for k in 0..<6 {
                    let phi = Double(k) * Double.pi / 3.0 + 0.06 * sin(t * 0.12 + dist * 2.0)
                    let vx = mx + cos(phi) * zellR
                    let vy = my + sin(phi) * zellR
                    if k == 0 { zelle.move(to: CGPoint(x: vx, y: vy)) } else { zelle.addLine(to: CGPoint(x: vx, y: vy)) }
                }
                zelle.closeSubpath()

                let farbe: Color
                switch (q + p + 12) % 3 {
                case 0: farbe = c1
                case 1: farbe = c2
                default: farbe = c3
                }
                let pulsen = 0.65 + 0.35 * sin(dist * 3.2 - t * 0.18)
                ebene.fill(zelle, with: .color(farbe.opacity(0.28 * huelle * pulsen * w)))
                ebene.stroke(zelle, with: .color(leucht.opacity(0.35 * huelle * w)), lineWidth: 1.15)
                let kernR = zellR * 0.32
                ebene.fill(Path(ellipseIn: CGRect(x: mx - kernR, y: my - kernR, width: 2 * kernR, height: 2 * kernR)), with: .color(leucht.opacity(0.18 * huelle * pulsen * w)))
            }
        }
    }

    private func zeichneTunnel(ctx: GraphicsContext, r: Double, t: Double, w: Double, c1: Color, c2: Color, c3: Color, leucht: Color) {
        let strahlen = 12
        let segmente = 28
        for s in 0..<strahlen {
            let basis = Double(s) * 2 * Double.pi / Double(strahlen) + 0.015 * t
            var pfad = Path()
            for i in 0...segmente {
                let u = Double(i) / Double(segmente)
                let rad = r * (0.06 + 0.98 * u)
                let bogen = 0.18 * sin(u * Double.pi + t * 0.12 + Double(s) * 0.5)
                let phi = basis + bogen
                let p = CGPoint(x: cos(phi) * rad, y: sin(phi) * rad)
                if i == 0 { pfad.move(to: p) } else { pfad.addLine(to: p) }
            }
            let faden = s % 2 == 0 ? c1 : leucht
            let fg = Gradient(colors: [.clear, faden.opacity(0.26 * w), faden.opacity(0.14 * w), .clear])
            ctx.stroke(pfad, with: .radialGradient(fg, center: .zero, startRadius: r * 0.04, endRadius: r * 1.03), lineWidth: 1.1)
        }

        let ringe = 14
        let fluss = (t * 0.055).truncatingRemainder(dividingBy: 1.0)
        let punkte = 48
        for i in 0..<ringe {
            let f = (Double(i) + fluss) / Double(ringe)
            let rad = r * 1.08 * pow(f, 1.75)
            let huelle = sin(Double.pi * f)
            guard huelle > 0.01 else { continue }
            var ring = Path()
            for k in 0...punkte {
                let phi = Double(k) * 2 * Double.pi / Double(punkte)
                let wellung = 1.0 + 0.042 * sin(6 * phi + t * 0.18 + f * 3.2)
                let rr = rad * wellung
                let p = CGPoint(x: cos(phi) * rr, y: sin(phi) * rr)
                if k == 0 { ring.move(to: p) } else { ring.addLine(to: p) }
            }
            ring.closeSubpath()
            let farbe = i % 2 == 0 ? c2 : c3
            ctx.stroke(ring, with: .color(farbe.opacity(0.22 * huelle * w)), lineWidth: r * (0.020 + 0.044 * f))
            ctx.stroke(ring, with: .color(leucht.opacity(0.38 * huelle * w)), lineWidth: 1.3)
        }
    }
}

struct Lichtauswahl: View {
    @Binding var w: Lichtwahl
    let hilfe: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("Licht").font(.headline)
                Spacer()
                Button(action: hilfe) { Image(systemName: "info.circle").frame(width: 32, height: 26) }
                    .accessibilityLabel("Licht und Sicherheit")
            }
            Picker("Lichtquelle", selection: $w.quelle) {
                ForEach(Quelle.allCases) { q in Text(q.rawValue).tag(q) }
            }.pickerStyle(.segmented)

            if w.quelle != .aus {
                HStack {
                    Label("Verlauf", systemImage: w.verlauf.symbol).font(.subheadline)
                    Spacer()
                    Picker("Verlauf", selection: $w.verlauf) {
                        ForEach(Verlauf.allCases) { v in Text(v.rawValue).tag(v) }
                    }.labelsHidden().fixedSize()
                }
                Text(w.verlauf.info).font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)

                if w.quelle == .display {
                    HStack {
                        Label("Muster", systemImage: w.muster.symbol).font(.subheadline)
                        Spacer()
                        Picker("Muster", selection: $w.muster) {
                            ForEach(Muster.allCases) { m in Text(m.rawValue).tag(m) }
                        }.labelsHidden().fixedSize()
                    }
                    if w.muster != .aus {
                        Text(w.muster.info).font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack {
                    Image(systemName: "sun.min")
                    Slider(value: $w.staerke, in: 0.2...1).accessibilityLabel("Lichtstärke")
                    Image(systemName: "sun.max")
                }.foregroundStyle(nebel)

                if w.quelle == .led {
                    Toggle("Flimmern (Alpha-Bereich)", isOn: $w.flimmern)
                    if w.flimmern {
                        HStack {
                            Text("\(Int(w.flimmerHz)) Hz").font(.subheadline.monospacedDigit()).frame(width: 52, alignment: .leading)
                            Slider(value: $w.flimmerHz, in: 4...12, step: 1).accessibilityLabel("Flimmerfrequenz")
                        }
                        HStack {
                            Text("LED-Limit").font(.subheadline)
                            Spacer()
                            Text("\(Int(w.flimmerMax * 100)) %").font(.subheadline.monospacedDigit()).foregroundStyle(jade)
                        }
                        Slider(value: $w.flimmerMax, in: 0.1...1.0, step: 0.05)
                            .accessibilityLabel("Maximale LED-Helligkeit")
                        Text("Nur 4–12 Hz, weiche Sinuswelle. Die Helligkeit folgt dem Verlauf und bleibt unterhalb des gewählten Limits.")
                            .font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)
                        Text("Je höher das Limit, desto heller und wärmer wird das Gerät. Bitte nicht auf offene Augen richten.")
                            .font(.footnote).foregroundStyle(nebel).fixedSize(horizontal: false, vertical: true)
                        Text("Bei Epilepsie, Lichtempfindlichkeit oder lichtbedingter Migräne: Flimmern AUS lassen und „Nur Ton“ wählen.")
                            .font(.footnote.weight(.semibold)).foregroundStyle(jade).fixedSize(horizontal: false, vertical: true)
                    }
                    Text("Nur bei geschlossenen Augen, mit Abstand und diffusem Licht. Nie auf offene Augen oder andere Personen richten.")
                        .font(.footnote).foregroundStyle(jade).fixedSize(horizontal: false, vertical: true)
                }
                Text("Bei Lichtempfindlichkeit „Nur Ton“ wählen.").font(.caption).foregroundStyle(nebel)
            } else {
                Text("Die Musik kann auch bei gesperrtem Display weiterlaufen.").font(.subheadline).foregroundStyle(nebel)
            }
        }.flaeche()
    }
}
