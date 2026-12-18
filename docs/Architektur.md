# Architektur und Fehlerdiagnose

![Aufnahme, Chatentwurf, Bestätigung und Rückkehr ins Spiel](Architektur.png)

## Zuständigkeiten

- [main.swift](../Sources/WoWStimme/main.swift) verbindet Apples GameController mit dem Menü, AVAudioEngine und der lokalen Spracherkennung für de-DE. Ein Wechsel der aktiven App, ein Verbindungsabbruch oder ein Abbruch des Diktats macht ausstehende Arbeit ungültig.
- [Vocabulary.swift](../Sources/WoWStimme/Vocabulary.swift) liefert Erkennungshinweise und ersetzt ganze Wortgruppen, längere zuerst. [Chat.swift](../Sources/WoWStimme/Chat.swift) nutzt die Blitztext-Bereinigung und verwirft unter anderem leere Texte, Steuerzeichen, führende Schrägstriche, senkrechte Striche und Nachrichten über 255 UTF-8-Bytes.
- [WoWStimme.lua](../AddOns/WoWStimme/WoWStimme.lua) bindet beim Login die freie Kombination Ctrl + Shift + F10 an WoWs OPENCHAT. Der Filter entfernt ein am Ende auftauchendes F10-Zeichen (U+F70D oder U+0010). Das Add-on setzt keinen Controllerfokus und sendet keine Nachrichten. Frühere direkte Eingriffe in die Chatsteuerung führten zu einer WoW-Sperre bei SetPreferredGamepadInteractTarget.
- [Confirmation.swift](../Sources/WoWStimme/Confirmation.swift) wertet Druck und Loslassen anhand der Systemlaufzeit aus. Das Bestätigungsfenster beginnt beim Einfügebefehl. Beide Ereignisse müssen innerhalb von 30 Sekunden liegen.

## Manueller Versand

1. Die App merkt sich die Prozess-ID des aktiven WoW-Fensters. Sie öffnet den Chat über OPENCHAT und fügt nach 400 ms mit ⌘V ein. Die Zwischenablage wird nach weiteren 400 ms wiederhergestellt, sofern sie unverändert blieb.
2. Ein kurzer Klick kann WoWs Tastaturfokus verschieben. Deshalb wartet die App nach dem Loslassen 220 ms und löst erneut OPENCHAT aus. Sie wartet weitere 220 ms, markiert mit ⌘A und kopiert mit ⌘C.
3. Nach 180 ms muss die Zwischenablage eine neue Kopie enthalten, die dem Diktat entspricht. Sonst bricht die App ab. Bei Übereinstimmung stellt sie die Zwischenablage wieder her. Beim Kopieren eines abweichenden Textes kann dieser in der Zwischenablage verbleiben.
4. Bei gleichbleibendem WoW-Prozess drückt die App Enter für etwa 85 ms. Rund 160 ms nach dem Loslassen folgt Esc. Das gibt die Controllersteuerung frei. Esc ist zeitgesteuert und erhält keine Zustellbestätigung vom Spiel. Deshalb vor einem erneuten Versuch den Chatverlauf prüfen.

Die App speichert keine Audiodateien. Das letzte erkannte Diktat bleibt im Arbeitsspeicher. Zwischenablage-Manager können vorübergehend kopierte Inhalte erfassen. Der Textvergleich prüft weder Kanal noch Empfänger.

## Spieltest

1. Die [Simulation mit Textprüfung](Bedienung.md#testen-ohne-versand) starten. Nach dem Klick muss der unveränderte Text ohne Sonderzeichen stehen bleiben.
2. Esc, App-Wechsel und einen zu langen Bestätigungsklick testen. Keine dieser Aktionen darf einen Versand auslösen.
3. Für den echten Test normal starten und Automatik ausschalten. Nur eine gewollte Nachricht selbst bestätigen. Im Verlauf genau eine Nachricht, keine Add-on-Warnung und freie Bewegung mit dem linken Stick prüfen.
4. Für lokale Diagnose die beendete App mit `open --stderr "$TMPDIR/WoWStimme.log" ~/Applications/WoWStimme.app --args --diagnostics` starten. Dieser Schalter sperrt den Versand **nicht**. Die App protokolliert Tasteneingaben, Fokusversuch, Prüfergebnis und Tastenausgabe ohne Diktattext. Ein protokolliertes Enter belegt nur das Auslösen der Taste.

Der manuelle Ablauf wurde mit DualSense und WoW Forever im Spiel getestet. Die automatische Variante ist separat zu prüfen.
