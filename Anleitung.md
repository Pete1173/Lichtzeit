# Lichtzeit 2.0 · Für Pete

Lichtzeit steuert die deutsche Stimme, die Musik und die Beleuchtung in einer App. Alle sechs Reisen sind offline verfügbar. Du brauchst weder eine weitere App noch ein Konto oder Abo.

## Erste Reise

1. Wähle **Ankommen**. Als Einstieg sind **Display** und **Atemlicht** voreingestellt. Wenn du auf Licht empfindlich reagierst, wähle **Nur Ton**.
2. Stelle die Dauer mit den Tasten oder dem Plus und Minus zwischen 3 und 60 Minuten ein. Wähle die Musik und schalte die Stimme nach Wunsch ein oder aus. Die Hörprobe spielt zehn Sekunden ohne LED.
3. Tippe auf die Starttaste. Mit **Groß** vergrößerst du den Lichtbereich. Das Reglersymbol öffnet die Lautstärken für Musik und Stimme sowie die Lichtstärke. **Licht aus** beendet die Beleuchtung für diese Sitzung und lässt die Tonspur weiterlaufen.
4. Über das Kreuz gelangst du zur Pause mit der Option **Beenden**. Wenn du eine Reise ganz anhörst, erscheint der Tagebucheintrag für deine Notiz. Das Tagebuch wird im lokalen App-Speicher abgelegt.

## Wann die LED angeht

Wähle ausdrücklich **LED**. Richte die Rückseite des iPhones auf eine helle Wand. Erst nach „Mit LED starten“ und der anschließenden Bestätigung startet der Verlauf. Verwende nur indirektes Licht. Richte die LED nie auf Augen, Gesichter oder andere Personen. Die LED ist weiß. Auf dem Display siehst du die Farben und Muster.

Der Regler verändert die relative Stärke. Die App fordert höchstens ein Viertel des normierten LED-Stellbereichs an. Das ist keine Messung der tatsächlichen Helligkeit. Manche Geräte regeln in Stufen. Die App nimmt keine Fotos und keine Videos auf. Falls die LED nicht verfügbar ist, erscheint ein Hinweis und der Ton läuft weiter.

Bei einer Lichtreise bleibt der Bildschirm nur während der aktiven Wiedergabe wach. Die automatische Sperre des iPhones wird nicht dauerhaft verändert. Pause, App-Wechsel und manuelle Sperre unterbrechen Lichtreisen. Die Wiedergabe mit Licht wird nur in der App fortgesetzt. Bei „Nur Ton“ kann die Musik auch bei gesperrtem Display weiterlaufen.

**Bei Epilepsie, Lichtempfindlichkeit oder lichtbedingter Migräne nur den Ton nutzen.** Bei Unwohlsein die Sitzung sofort beenden. Atme bequem und ohne etwas zu erzwingen. Lichtzeit enthält keine schnelle Stroboskopfunktion. Die App wurde nicht als medizinisches Verfahren erprobt. [Hinweise der Epilepsy Foundation](https://www.epilepsy.com/what-is-epilepsy/seizure-triggers/photosensitivity)

## Reisen und Voreinstellungen

| Reise | Dauer | Lichtverlauf | Musik |
|---|---:|---|---|
| Ankommen | 10 Min. | Atemlicht | Morgenrot |
| Am stillen See | 10 Min. | Ruhepol | Kristall |
| Die erste Linie | 15 Min. | Farbreise | Morgenrot |
| Wenn es dunkel wird | 10 Min. | Abendlicht | Nachtblau |
| Ein klarer Moment | 5 Min. | Klangwelle | Kristall |
| Weite | 15 Min. | Seegang | Meeresluft |

Alle Kombinationen sind frei wählbar. Jede Reise hat neun neu geschriebene deutsche Ansagen. Die Länge der Pausen passt sich an die gewählte Dauer an. Die Stimme ist die synthetische Sprecherin Lea von vidIQ. Die vier Musikstücke wurden für Lichtzeit komponiert und als Stereoschleifen abgemischt. Unter „Zum Anhören“ liegen zusätzlich die sechs normalen Hörfassungen für den Mac.

## Quellen und Technik

In der App öffnet **Licht und Klang → Forschung** die wissenschaftliche Einordnung. [Die ausführlichen Notizen](Forschung.md) erklären die Unterschiede zwischen Laborbefunden und den eigenen Verläufen.

Das Xcode-Projekt **Lichtzeit.xcodeproj** baut eine iPhone-App ab iOS 18. Die Bundle-ID ist `de.pete.lichtzeit`. Das lokale Entwicklerprofil der installierten Version läuft am 23. September 2027 ab. Danach wird eine erneute Signierung und Installation nötig, gegebenenfalls früher, wenn die Signatur oder das Zertifikat ungültig wird. Verwende bei Updates dieselbe Bundle-ID und dasselbe Team, damit dein Tagebuch erhalten bleibt.

Alle Medien für den Build liegen unter `Lichtzeit/Audio`. Zum Bauen brauchst du keine Online-Sprachdienste. `Produktion` enthält die Werkzeuge und Ausgangsaufnahmen, `Pruefung` die Tests und Simulatoransichten. Die LED auf dem physischen Gerät wurde nicht aus der Ferne ausgelöst.
