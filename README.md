# WoWStimme

Mit dem DualSense in WoW Forever auf dem Mac chatten. Halte das Touchpad gedrückt, sprich und lass los. Lies den Entwurf und prüfe den Kanal. **Ein kurzer zweiter Klick bestätigt den Versand.** Danach schließt die App das Chatfeld, damit du wieder laufen kannst.

[Bedienungsanleitung](docs/Bedienung.md) · [Architektur und Fehlerdiagnose](docs/Architektur.md) · [Entwicklung](#entwicklung)

![Vom DualSense in den WoW-Chat mit manueller Bestätigung](docs/Architektur.png)

## Installation

Du brauchst einen Mac mit lokaler deutscher Spracherkennung, einen verbundenen DualSense, ein Mikrofon und WoW Forever. Zum Bauen brauchst du die Xcode Command Line Tools mit Swift. Die App verwendet keine externen Sprachdienste und braucht keinen API-Schlüssel.

1. Klone das private Repository und baue die App.

   ```bash
   git clone https://github.com/miho-87/WoWStimme.git
   cd WoWStimme
   scripts/build.sh
   ```

2. Beende eine laufende WoWStimme über das Mikrofonmenü. Kopiere die App aus dem Build-Ordner in deinen persönlichen Programme-Ordner. Dieser Schritt aktualisiert eine vorhandene Installation.

   ```bash
   mkdir -p "$HOME/Applications"
   ditto "$HOME/Library/Developer/WoWStimme/WoWStimme.app" "$HOME/Applications/WoWStimme.app"
   open "$HOME/Applications/WoWStimme.app" --args --setup
   ```

3. Erlaube Mikrofon, Spracherkennung und Bedienungshilfen. Nach einem neuen lokalen Build kann macOS die Freigaben erneut verlangen.
4. Kopiere den gesamten Ordner [AddOns/WoWStimme](AddOns/WoWStimme) nach `World of Warcraft/_forever_/Interface/AddOns/`. Direkt unter `AddOns/WoWStimme/` müssen die Dateien `WoWStimme.toc` und `WoWStimme.lua` liegen. Aktiviere das Add-on in der Charakterauswahl. Starte das Spiel bei Erstinstallation neu. Für eine aktualisierte Lua-Datei genügt `/reload`.
5. Teste zunächst die [Simulation mit Textprüfung](docs/Bedienung.md#testen-ohne-versand). Die Bestätigung per Touchpad ist die Standardeinstellung. Die Automatik ist optional.

## Entwicklung

| Pfad | Inhalt |
| --- | --- |
| [Sources/WoWStimme](Sources/WoWStimme) | Swift-Code für Aufnahme, Texterkennung, Controller und Eingabe |
| [Resources](Resources) | App-Icon, Info.plist und deutscher WoW-Wortschatz |
| [AddOns/WoWStimme](AddOns/WoWStimme) | WoW-Tastenbelegung und Filter für F10-Zeichen |
| [Vendor/Blitztext](Vendor/Blitztext) | Sechs übernommene Swift-Dateien und MIT-Lizenz |
| [Tests](Tests) | Lua-Test mit nachgebildeten WoW-Funktionen |
| [scripts](scripts) | Build, Tests und Grafikquellen |

Alle Skripte laufen vom Projekt aus. Der Standard-Build liegt außerhalb synchronisierter Dokumente unter `~/Library/Developer/WoWStimme`. Mit `BUILD_DIR` lässt sich ein anderer lokaler Ordner wählen. Build und Tests ändern die installierte App und das Spiel nicht.

- `scripts/test.sh` baut und prüft die Signatur, führt die integrierten Swift-Tests in drei Modi aus und startet den Lua-Test. Dafür muss `lua` im Suchpfad liegen oder `LUA` auf einen Lua-Interpreter zeigen. Die Tests verwenden den mitgelieferten Wortschatz.
- `scripts/artwork.sh` erzeugt Diagramm und Icon mit AppKit und iconutil aus [Artwork.swift](scripts/Artwork.swift). Die fertigen Grafiken sind eingecheckt.
- Der [manuelle Spieltest](docs/Architektur.md#spieltest) prüft den Controllerfokus und die Rückkehr ins Spiel. Diese Schritte können die lokalen Tests nicht nachbilden.

Die Textbereinigung stammt aus [Blitztext](Vendor/Blitztext/README.md). Persönliche Einstellungen, Diktate, Build-Produkte und Diagnoseprotokolle gehören nicht ins Repository.
