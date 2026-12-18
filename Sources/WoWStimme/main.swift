import AppKit
import AVFoundation
import GameController
import Speech
import Carbon.HIToolbox

let diagnostics = CommandLine.arguments.contains("--diagnostics")
let choices = ["Touchpad", "Create", "L3", "R3", "L1", "R1"]
let prefs = UserDefaults.standard
let workspace = NSWorkspace.shared

final class Voice: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let speech = SFSpeechRecognizer(locale: Locale(identifier: "de-DE"))
    var engine: AVAudioEngine?
    var vocabulary: Vocabulary?
    var request: SFSpeechAudioBufferRecognitionRequest?
    var recognition: SFSpeechRecognitionTask?
    var controller: GCController?
    var selected: Int { choices.indices.contains(prefs.integer(forKey: "button")) ? prefs.integer(forKey: "button") : 0 }
    var auto: Bool { !draftOnly && prefs.bool(forKey: "automatic") }
    var test = false
    var target: pid_t?
    var generation = 0
    var busy = false
    var confirmation: Confirmation?
    var boundButton: Int?
    var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    func trace(_ event: String) {
        if simulateSend || diagnostics { NSLog("WoWStimme %@", event) }
    }
    var pressedAt: Date?
    var last = ""
    var notice = 0
    let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let label = NSTextField(wrappingLabelWithString: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        status.button?.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "WoWStimme")
        status.menu = NSMenu()
        status.menu?.delegate = self
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .black.withAlphaComponent(0.86)
        label.textColor = .white
        label.alignment = .center
        label.font = .systemFont(ofSize: 16, weight: .medium)
        panel.contentView?.addSubview(label)
        GCController.shouldMonitorBackgroundEvents = true
        for name in [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect] {
            NotificationCenter.default.addObserver(self, selector: #selector(connectPad), name: name, object: nil)
        }
        workspace.notificationCenter.addObserver(self, selector: #selector(focusChanged),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)
        connectPad()
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, (self.confirmation != nil || self.sending),
                  [kVK_Escape, kVK_Return, kVK_ANSI_KeypadEnter].contains(Int(event.keyCode)) else { return }
            self.trace("cancelled by keyboard")
            self.reset()
        }
        trace(draftOnly ? "started; Return blocked" : "manual diagnostics")
        if draftOnly || diagnostics {
            NSLog("WoWStimme permissions: mic=%d speech=%d ax=%d", AVCaptureDevice.authorizationStatus(for: .audio).rawValue, SFSpeechRecognizer.authorizationStatus().rawValue, AXIsProcessTrusted() ? 1 : 0)
        }
        if CommandLine.arguments.contains("--setup") && !allowed { setup() }
        else if !allowed { show("WoWStimme · Im Mikrofonmenü „Zugriff einrichten“ wählen", 10) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !allowed { setup() }
        else if let menu = status.menu {
            menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
        }
        return false
    }

    var allowed: Bool {
        AVCaptureDevice.authorizationStatus(for: .audio) == .authorized &&
        SFSpeechRecognizer.authorizationStatus() == .authorized && AXIsProcessTrusted()
    }

    func show(_ text: String, _ seconds: Double = 3) {
        notice += 1
        let n = notice
        guard let screen = NSScreen.main?.frame else { return }
        label.stringValue = text
        let width = min(560, screen.width - 40)
        let height = ceil(label.cell!.cellSize(forBounds: NSRect(x: 0,y: 0,width: width-32,height: 500)).height)+22
        panel.setFrame(NSRect(x: screen.midX-width/2, y: screen.maxY-height-85, width: width, height: height), display: true)
        label.frame = NSRect(x: 16,y: 11,width: width-32,height: height-22)
        panel.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now()+seconds) {
            if n == self.notice { self.panel.orderOut(nil) }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ name: String, _ action: Selector? = nil, _ checked: Bool = false) -> NSMenuItem {
            let item = menu.addItem(withTitle: name, action: action, keyEquivalent: "")
            item.target = self
            item.state = checked ? .on : .off
            return item
        }
        _ = add(controller == nil ? "DualSense nicht verbunden" : "DualSense · " + choices[selected])
        _ = add(draftOnly ? "Halten zum Sprechen" : "Halten zum Sprechen · kurz tippen zum Senden")
        if !allowed { _ = add("Zugriff einrichten …", #selector(setup)) }
        menu.addItem(.separator())
        let sub = NSMenu()
        for (i,name) in choices.enumerated() {
            let item = sub.addItem(withTitle: name, action: #selector(choose(_:)), keyEquivalent: "")
            item.target = self
            item.tag = i
            item.state = selected == i ? .on : .off
        }
        add("Controller-Taste").submenu = sub
        if draftOnly { _ = add(simulateSend ? "Versand gesperrt · Simulation" : "Versand gesperrt · nur Entwürfe") }
        else { _ = add("Automatisch senden", #selector(toggleAuto), auto) }
        _ = add("Testmodus · nur Vorschau, auch außerhalb von WoW", #selector(toggleTest), test)
        if !last.isEmpty { _ = add("Letztes Diktat kopieren", #selector(copyLast)) }
        menu.addItem(.separator())
        _ = add("WoWStimme beenden", #selector(quit))
    }

    @objc func setup() {
        AVCaptureDevice.requestAccess(for: .audio) { mic in
            DispatchQueue.main.async {
                guard mic else { self.settings("Microphone"); return }
                SFSpeechRecognizer.requestAuthorization { state in
                    DispatchQueue.main.async {
                        guard state == .authorized else { self.settings("SpeechRecognition"); return }
                        if !AXIsProcessTrusted() {
                            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
                            self.settings("Accessibility")
                        }
                    }
                }
            }
        }
    }
    func settings(_ pane: String) {
        workspace.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_" + pane)!)
    }
    @objc func quit() { reset(); NSApp.terminate(nil) }
    @objc func copyLast() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(last, forType: .string)
    }
    @objc func choose(_ item: NSMenuItem) { prefs.set(item.tag, forKey: "button"); connectPad() }
    @objc func toggleTest() { reset(); test.toggle(); show(test ? "Testmodus · kein Einfügen" : "Nur in WoW aktiv") }
    @objc func toggleAuto() { reset(); prefs.set(!auto, forKey: "automatic") }
    @objc func focusChanged() { if !test && target != nil && game() != target { reset() } }

    @objc func connectPad() {
        let next = GCController.controllers().first { $0.extendedGamepad is GCDualSenseGamepad }
        guard next !== controller || boundButton != selected else { return }
        boundButton = selected
        reset()
        controller?.physicalInputProfile.buttons.values.forEach { $0.pressedChangedHandler = nil }
        controller = next
        trace(next == nil ? "offline" : choices[selected])
        guard let pad = controller?.extendedGamepad as? GCDualSenseGamepad else { return }
        controller?.handlerQueue = .main
        let inputs: [GCControllerButtonInput?] = [pad.touchpadButton, pad.buttonOptions,
            pad.leftThumbstickButton, pad.rightThumbstickButton, pad.leftShoulder, pad.rightShoulder]
        inputs[selected]?.pressedChangedHandler = { [weak self] _,_,down in self?.press(down) }
    }

    var sending = false
    func confirmSend(_ pid: pid_t) {
        confirmation = nil
        busy = true
        sending = true
        trace("confirmed; waiting for controller release to settle")
        let id = generation
        DispatchQueue.main.asyncAfter(deadline: .now()+0.22) {
            guard self.generation == id, self.sending else { return }
            // The controller can move focus away from the visible draft.
            // Ask WoW to focus chat through its own OPENCHAT binding.
            guard game() == pid, key(kVK_F10, pid) else {
                self.fail("Chat nicht aktiv · bitte prüfen")
                return
            }
            self.trace("OPENCHAT posted for focus")
            DispatchQueue.main.asyncAfter(deadline: .now()+0.22) {
                guard self.generation == id, self.sending else { return }
                guard game() == pid else { self.reset(); return }
                Paste().checkDraft(self.last, pid: pid) { result in
                    guard self.generation == id, self.sending else { return }
                    self.trace("draft check " + result.rawValue)
                    guard result == .match else {
                        self.fail("Entwurf nicht bestätigt · bitte manuell prüfen")
                        return
                    }
                    if simulateSend {
                        self.reset()
                        self.show("Entwurf bestätigt · Simulation · nichts gesendet", 6)
                        return
                    }
                    self.postConfirmation(pid, id: id)
                }
            }
        }
    }

    func postConfirmation(_ pid: pid_t, id: Int) {
        guard game() == pid, !draftOnly, AXIsProcessTrusted(),
              let events = keyboardEvents(kVK_Return), events.count == 2,
              game() == pid else { fail("Enter blockiert · Chat prüfen"); return }
        sending = false
        events[0].postToPid(pid)
        trace("Enter down posted")
        DispatchQueue.main.asyncAfter(deadline: .now()+0.085) {
            events[1].timestamp = DispatchTime.now().uptimeNanoseconds
            events[1].postToPid(pid)
            self.trace("Enter up posted")
            guard self.generation == id else { return }
            DispatchQueue.main.asyncAfter(deadline: .now()+0.16) {
                guard self.generation == id else { return }
                if game() == pid && !prefs.bool(forKey: "keepChatOpen") {
                    if key(kVK_Escape, pid) { self.trace("Escape posted") }
                }
                self.reset()
            }
        }
    }

    func press(_ down: Bool) {
        trace(down ? "down" : "up")
        if let pending = confirmation {
            guard let pid = target, game() == pid else { reset(); return }
            if down && now >= pending.deadline {
                reset()
            } else {
                switch confirmation!.update(down: down, now: now) {
                case .waiting: break
                case .expired: reset(); show("Zeit abgelaufen · nichts gesendet")
                case .tooLong:
                    trace("held too long")
                    show("Bitte nur kurz klicken · nichts gesendet")
                case .confirmed:
                    if simulateSend && !CommandLine.arguments.contains("--probe-focus") {
                        reset()
                        trace("confirmed; Return blocked")
                        show("✓ Zweiter Klick erkannt · nur simuliert · nichts gesendet", 8)
                    } else {
                        confirmSend(pid)
                    }
                }
                return
            }
        }
        if down {
            guard !busy, pressedAt == nil, test || game() != nil else { return }
            reset()
            target = game()
            pressedAt = Date()
            start()
        } else if let date = pressedAt {
            pressedAt = nil
            if engine != nil {
                if Date().timeIntervalSince(date) < 0.18 { reset(); return }
                stopAudio()
                show("Erkenne Text …", 10)
                request?.endAudio()
                let id = generation
                DispatchQueue.main.asyncAfter(deadline: .now()+10) {
                    if self.generation == id && self.request != nil { self.fail("Keine Antwort der Spracherkennung") }
                }

            }
        }
    }

    func start() {
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
              SFSpeechRecognizer.authorizationStatus() == .authorized, test || AXIsProcessTrusted()
        else { fail("Im Mikrofonmenü „Zugriff einrichten“ wählen"); return }
        guard let speech, speech.supportsOnDeviceRecognition, speech.isAvailable
        else { fail("Lokale Spracherkennung für Deutsch nicht verfügbar"); return }
        let audio = AVAudioEngine()
        let input = audio.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { fail("Kein Mikrofon verfügbar"); return }
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.requiresOnDeviceRecognition = true
        req.addsPunctuation = true
        req.shouldReportPartialResults = false
        vocabulary = Vocabulary.load()
        req.contextualStrings = vocabulary?.hints ?? ["Ratchet", "Dungeon", "WoW", "Tank", "Loot"]
        request = req
        engine = audio
        busy = true
        let id = generation
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer,_ in req.append(buffer) }
        recognition = speech.recognitionTask(with: req) { result,error in
            DispatchQueue.main.async {
                guard id == self.generation, self.request != nil else { return }
                if let result, result.isFinal, self.engine == nil {
                    self.finish(result.bestTranscription.formattedString)
                } else if error != nil || result?.isFinal == true {
                    self.fail("Diktat abgebrochen · bitte erneut sprechen")
                }
            }
        }
        do { try audio.start() } catch { fail("Mikrofon konnte nicht starten"); return }
        show("●  Sprich jetzt · loslassen für Text", 60)
        DispatchQueue.main.asyncAfter(deadline: .now()+60) {
            if id == self.generation && self.engine != nil { self.fail("Zeitlimit · bitte kürzer diktieren") }
        }
    }

    func stopAudio() {
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        engine = nil
    }
    func reset() {
        if sending { trace("pending Enter cancelled") }
        sending = false
        generation += 1
        pressedAt = nil
        stopAudio()
        recognition?.cancel()
        recognition = nil
        request = nil
        target = nil
        busy = false
        if confirmation != nil { trace("confirmation cleared") }
        confirmation = nil
        panel.orderOut(nil)
    }
    func fail(_ reason: String) { reset(); show(reason) }
    func finish(_ raw: String) {
        request = nil
        recognition = nil
        last = raw
        guard let text = message(raw, vocabulary: vocabulary) else { fail("Leer, zu lang oder Steuerzeichen · nichts eingefügt"); return }
        last = text
        if test { reset(); show("Test · " + text, 10); return }
        guard let pid = target, game() == pid else { reset(); return }
        let id = generation
        let automatic = auto
        Paste().insert(text, pid: pid, automatic: automatic, valid: { self.generation == id }) { sent in
            guard id == self.generation else { return }
            guard let sent else { self.fail("Einfügen abgebrochen"); return }
            if sent || game() != pid { self.reset(); return }
            self.busy = false
            if draftOnly && !simulateSend {
                self.show("Versand gesperrt · Chat prüfen", 5)
                return
            }
            self.confirmation = Confirmation(now: self.now)
            self.trace("armed 30s")
            if simulateSend {
                self.show("Simulation · " + choices[self.selected] + " kurz klicken · Versand gesperrt", 30)
                return
            }
            self.show((automatic ? "Direktversand nicht bestätigt · " : "") + "Chat prüfen · " + choices[self.selected] + " kurz zum Senden", 5)
        }
    }
}

if CommandLine.arguments.contains("--test") {
    var click = Confirmation(now: 0)
    precondition(click.update(down: false, now: 0) == .waiting)
    precondition(click.update(down: true, now: 0.01) == .waiting)
    precondition(click.update(down: false, now: 0.1) == .confirmed)
    precondition(click.update(down: false, now: 0.2) == .waiting)
    precondition(click.update(down: true, now: 2) == .waiting)
    precondition(click.update(down: true, now: 2.7) == .waiting)
    precondition(click.update(down: false, now: 2.8) == .tooLong)
    precondition(click.update(down: true, now: 7) == .waiting)
    precondition(click.update(down: false, now: 7.55) == .confirmed)
    precondition(click.update(down: true, now: 29.9) == .waiting)
    precondition(click.update(down: false, now: 30) == .expired)
    if simulateSend { precondition(draftOnly) }
    print("Confirmation OK")
    precondition(DraftResult.check("Hallo", "Hallo") == .match)
    precondition(DraftResult.check("Hallo", nil) == .unavailable)
    precondition(DraftResult.check("Hallo", "Hallo!") == .different)
    let vocab = Vocabulary.load()!
    precondition(vocab.hints.count == 100 && Set(vocab.hints).count == 100)
    precondition(message("Ich bin in Red.", vocabulary: vocab) == "Ich bin in Ratchet.")
    precondition(message("Wir fliegen nach Ogrimmar und dann nach Ratschet", vocabulary: vocab) == "Wir fliegen nach Orgrimmar und dann nach Ratchet")
    precondition(message("Red Team in Red Ridge", vocabulary: vocab) == "Red Team in Red Ridge")
    precondition(message("Shadow Fang Keep, Zul Farrak und Black Rock Depths", vocabulary: vocab) == "Shadowfang Keep, Zul'Farrak und Blackrock Depths")
    precondition(message("D P S und Cool Down", vocabulary: vocab) == "DPS und Cooldown")
    precondition(message("/g nach Red", vocabulary: vocab) == nil)
    print("WoW vocabulary OK")
    for code in [kVK_Return, kVK_ANSI_KeypadEnter] {
        let pair = keyboardEvents(code)!
        precondition(pair.map(\.type) == [.keyDown, .keyUp])
        precondition(pair.allSatisfy { $0.getIntegerValueField(.keyboardEventKeycode) == code })
    }
    let shortcut = keyboardEvents(kVK_F10)!
    let f10 = shortcut.filter { $0.getIntegerValueField(.keyboardEventKeycode) == kVK_F10 }
    precondition(f10.map(\.type) == [.keyDown, .keyUp])
    for event in f10 {
        precondition(event.flags.contains([.maskControl, .maskShift]))
        var chars = [UniChar](repeating: 0, count: 8)
        var length = 0
        event.keyboardGetUnicodeString(maxStringLength: 8, actualStringLength: &length, unicodeString: &chars)
        precondition(length == 0)
    }
    print("F10 down/up: no text")
    precondition(message("/g Hallo") == nil && message("  /reload") == nil)
    precondition(message("Hallo\nWelt") == "Hallo Welt")
    precondition(message(" |c123") == nil && message("...") == nil)
    precondition(message(String(repeating: "ä", count: 128)) == nil)
    precondition(message(String(repeating: "a", count: 255)) != nil)
    precondition(message("Ähm hallo Welt") == "Hallo Welt")
    _ = NSApplication.shared
    let probe = Voice()
    let menu = NSMenu()
    probe.menuNeedsUpdate(menu)
    precondition(menu.items.contains { $0.submenu?.items.count == choices.count })
    if draftOnly {
        precondition(!probe.auto && menu.items.contains { $0.title.contains("Versand gesperrt") })
    } else { precondition(menu.items.contains { $0.title == "Automatisch senden" && $0.state == (probe.auto ? .on : .off) }) }
    probe.connectPad()
    RunLoop.current.run(until: Date().addingTimeInterval(1))
    probe.connectPad()
    print("OK", probe.controller?.vendorName ?? "offline", choices[probe.selected], "auto", probe.auto)
} else {
    let app = NSApplication.shared
    let voice = Voice()
    app.delegate = voice
    app.run()
}
