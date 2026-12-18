# Mit dem DualSense chatten

[Zur Einrichtung](../README.md#installation) · [Architekturdiagramm](Architektur.png)

## Im Spiel

1. **Kanal auswählen.** Öffne WoW Forever und wähle den gewünschten Chat, etwa Gilde oder Gruppe. WoW bestimmt, welcher Kanal beim nächsten Öffnen aktiv ist. Schließe andere Eingabefelder und verwirf alte Entwürfe mit Esc.
2. **Halten und sprechen.** Drücke das Touchpad mechanisch herunter. Sobald „Sprich jetzt“ erscheint, sprich in das Standardmikrofon des Macs. Die Aufnahme ist auf 60 Sekunden begrenzt.
3. **Loslassen und lesen.** Warte, bis der Text im Chatfeld steht. Kontrolliere besonders Ortsnamen, Kanal und Empfänger. „Say“ ist für Spieler in der Nähe sichtbar. Bei „Tell“ prüfe den Namen.
4. **Bestätigen.** Klicke innerhalb von 30 Sekunden nach dem Einfügen einmal kurz auf das Touchpad. Lass es nach höchstens 0,6 Sekunden wieder los. Bleib in WoW und warte kurz, ohne weitere Tasten zu drücken.
5. **Weiterspielen.** Die App prüft den Text, drückt bei Übereinstimmung einmal Enter und danach Esc. Du kannst wieder mit dem linken Stick laufen. Der Chatverlauf zeigt, ob die Nachricht tatsächlich rausging.

**Abbrechen** geht mit Esc. Ein App-Wechsel beendet die ausstehende Bestätigung. Nach 30 Sekunden startet ein erneuter Druck wieder ein Diktat. Schließe vorher den alten Entwurf. Ein zu langer Bestätigungsklick lässt innerhalb des Zeitfensters einen neuen Versuch zu.

**Korrigieren** kannst du den Text direkt im Chatfeld. Weil die App nur das unveränderte Diktat bestätigt, sende bearbeiteten Text selbst im Spiel. Falls Return zuerst nur den Fokus aktiviert, prüfe das Feld vor einem weiteren Tastendruck.

## Mikrofonmenü

Öffne das Mikrofonsymbol in der Menüleiste. Wenn es verdeckt ist, öffne die laufende App erneut.

| Eintrag | Funktion |
| --- | --- |
| Controller-Taste | Touchpad, Create, L3, R3, L1 oder R1. Aufnahme und Bestätigung verwenden dieselbe Taste. WoW erhält die Eingaben ebenfalls. Wähle eine freie Taste. |
| Automatisch senden | Ohne zweiten Klick nach dem Textabgleich senden. Die Kanalprüfung entfällt. Diese Einstellung bleibt nach einem Neustart erhalten. |
| Testmodus | Nur die Vorschau der Erkennung anzeigen, auch außerhalb von WoW. Zum Spielen wieder ausschalten. |
| Letztes Diktat kopieren | Holt den zuletzt erkannten Text aus dem Arbeitsspeicher in die Zwischenablage. |
| Zugriff einrichten | Öffnet die Einrichtung für fehlende macOS-Berechtigungen. |

Die Automatik verwendet einen eigenen Ablauf. Sie prüft den eingefügten Text sofort und sendet bei Übereinstimmung. Sie führt den abschließenden Esc-Schritt des manuellen Ablaufs nicht aus. Bei fehlgeschlagener Prüfung bleibt die manuelle Bestätigung verfügbar.

## Testen ohne Versand

Beende die App zuerst im Mikrofonmenü. Starte für eine Simulation mit Textprüfung im Terminal diesen Befehl.

```bash
open ~/Applications/WoWStimme.app --args --simulate-send --probe-focus
```

Diktiere und bestätige wie im Spiel. Bei Erfolg erscheint „Entwurf bestätigt“. Die App blockiert Enter und lässt den Text stehen. **WoWs eigene Tasten Enter und Kreuz können weiterhin senden.** Schließe den Entwurf mit Esc.

Für reine Entwürfe genügt `--draft-only`. Mit `--simulate-send` allein testest du den kurzen Klick ohne erneute Fokussierung und Textprüfung. Zum Beenden des jeweiligen Modus die App schließen und normal öffnen. Dann gilt wieder die gespeicherte Automatik-Einstellung.

## Eigener WoW-Wortschatz

Kopiere [Wortschatz.json](../Resources/Wortschatz.json) bei Bedarf nach `~/Library/Application Support/WoWStimme/Wortschatz.json`. Behalte eine vorhandene persönliche Datei und ergänze sie direkt. Die nächste Aufnahme lädt sie neu. Bei fehlender oder ungültiger Datei verwendet die App die mitgelieferte Version.

Die ersten 100 Begriffe aus `places`, `instances` und `terms` helfen der Spracherkennung. Ergänze häufige Fehlhörer unter `aliases`, etwa „Shadow Fang Keep“ mit dem Ziel „Shadowfang Keep“. Mehrdeutige Wörter wie „Red“ werden nur in bestimmten Ortsangaben zu „Ratchet“.

## Wenn etwas hakt

| Beobachtung | Nächster Schritt |
| --- | --- |
| Keine Aufnahme | Verbindung des DualSense, ausgewählte Taste, Standardmikrofon und Freigaben prüfen. |
| Chat öffnet sich nicht | Add-on aktivieren, freie Kombination Ctrl + Shift + F10 prüfen und nach Lua-Updates `/reload` ausführen. |
| „Entwurf nicht bestätigt“ | Text und Kanal prüfen. Kopieren war nicht möglich oder der Inhalt wich ab. Gegebenenfalls selbst im Spiel senden. |
| Der Text verschwindet | Im Chatverlauf prüfen, bevor du erneut sendest. Das Mikrofonmenü hält das letzte Diktat bereit. |
| Nach Neubau fehlt der Zugriff | Unter Systemeinstellungen → Datenschutz & Sicherheit Mikrofon, Spracherkennung und Bedienungshilfen prüfen. Falls nötig den alten Eintrag unter Bedienungshilfen durch die installierte App ersetzen. |
| Add-on-Warnung | Prüfen, ob die aktuelle Lua-Datei installiert ist. Nach `/reload` sollte die Meldung „WoWStimme bereit“ mit „OPENCHAT, F10-Filter“ erscheinen. |
