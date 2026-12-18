import AppKit
import Carbon.HIToolbox

func message(_ raw: String, vocabulary: Vocabulary? = nil) -> String? {
    let single = raw.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).joined(separator: " ")
    let cleaned = TranscriptPostProcessor().process(single).trimmingCharacters(in: .whitespacesAndNewlines)
    let text = vocabulary?.correct(cleaned) ?? cleaned
    guard text.contains(where: { $0.isLetter || $0.isNumber }),
          !text.hasPrefix("/"), !text.contains("|"), text.utf8.count <= 255,
          text.rangeOfCharacter(from: .controlCharacters) == nil else { return nil }
    return text
}

func game() -> pid_t? {
    guard let app = NSWorkspace.shared.frontmostApplication,
          app.bundleIdentifier == "com.blizzard.worldofwarcraft" else { return nil }
    return app.processIdentifier
}

let simulateSend = CommandLine.arguments.contains("--simulate-send")
let draftOnly = simulateSend || CommandLine.arguments.contains("--draft-only")

@discardableResult
func key(_ code: Int, _ pid: pid_t, command: Bool = false) -> Bool {
    guard !draftOnly || (code != kVK_Return && code != kVK_ANSI_KeypadEnter),
          game() == pid, AXIsProcessTrusted() else { return false }
    guard let events = keyboardEvents(code, command: command), game() == pid else { return false }
    for event in events { event.postToPid(pid) }
    return true
}

func keyboardEvents(_ code: Int, command: Bool = false) -> [CGEvent]? {
    // WoW also tracks modifier keys separately from the flags on a keystroke.
    let modifiers: [(Int, CGEventFlags)] = code == kVK_F10
        ? [(kVK_Control, .maskControl), (kVK_Shift, .maskShift)]
        : command ? [(kVK_Command, .maskCommand)] : []
    var events = [CGEvent]()
    var flags = CGEventFlags()
    func append(_ key: Int, down: Bool, modifier: Bool = false) -> Bool {
        guard let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(key), keyDown: down)
        else { return false }
        if modifier { event.type = .flagsChanged }
        event.flags = flags
        if key == kVK_F10 {
            // macOS supplies U+0010 for F10. WoW can insert it after OPENCHAT.
            var empty: UniChar = 0
            event.keyboardSetUnicodeString(stringLength: 0, unicodeString: &empty)
        }
        events.append(event)
        return true
    }
    for (key, flag) in modifiers {
        flags.insert(flag)
        guard append(key, down: true, modifier: true) else { return nil }
    }
    guard append(code, down: true), append(code, down: false) else { return nil }
    for (key, flag) in modifiers.reversed() {
        flags.remove(flag)
        guard append(key, down: false, modifier: true) else { return nil }
    }
    return events
}

enum DraftResult: String {
    case match, unavailable, different
    static func check(_ expected: String, _ read: String?) -> DraftResult {
        guard let read else { return .unavailable }
        return read == expected ? .match : .different
    }
}

final class Paste {
    let board = NSPasteboard.general
    var revision = -1
    var saved = [NSPasteboardItem]()

    func insert(_ text: String, pid: pid_t, automatic: Bool,
                valid: @escaping () -> Bool, done: @escaping (Bool?) -> Void) {
        guard key(kVK_F10, pid) else { done(nil); return }
        DispatchQueue.main.asyncAfter(deadline: .now()+0.4) { [self] in
            guard valid(), game() == pid else { done(nil); return }
            save()
            board.clearContents()
            board.setString(text, forType: .string)
            revision = board.changeCount
            guard key(kVK_ANSI_V, pid, command: true) else { restore(); done(nil); return }
            // Arm confirmation immediately, independently of clipboard restoration.
            if !automatic {
                done(false)
                DispatchQueue.main.asyncAfter(deadline: .now()+0.4) { [self] in restore() }
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now()+0.4) { [self] in
                guard valid(), game() == pid, board.changeCount == revision
                else { restore(); done(false); return }
                // Never send an existing draft, a truncated message or a failed paste.
                guard key(kVK_ANSI_A, pid, command: true), key(kVK_ANSI_C, pid, command: true)
                else { restore(); done(false); return }
                DispatchQueue.main.asyncAfter(deadline: .now()+0.25) { [self] in
                    let copied = board.changeCount != revision && board.string(forType: .string) == text
                    if copied { revision = board.changeCount }
                    restore()
                    guard valid(), game() == pid else { done(nil); return }
                    key(kVK_RightArrow, pid)
                    done(copied && key(kVK_Return, pid))
                }
            }
        }
    }

    func save() {
        saved = (board.pasteboardItems ?? []).compactMap { original in
            let item = NSPasteboardItem()
            for type in original.types {
                if let data = original.data(forType: type) { item.setData(data, forType: type) }
            }
            return item.types.isEmpty ? nil : item
        }
    }

    func checkDraft(_ text: String, pid: pid_t, done: @escaping (DraftResult) -> Void) {
        save()
        revision = board.changeCount
        guard key(kVK_ANSI_A, pid, command: true), key(kVK_ANSI_C, pid, command: true)
        else { done(.unavailable); return }
        DispatchQueue.main.asyncAfter(deadline: .now()+0.18) { [self] in
            let current = board.changeCount
            let result = DraftResult.check(text, current != revision ? board.string(forType: .string) : nil)
            if result == .match {
                revision = current
                restore()
            }
            if game() == pid { key(kVK_RightArrow, pid) }
            done(result)
        }
    }

    func restore() {
        guard board.changeCount == revision else { return }
        board.clearContents()
        if !saved.isEmpty { board.writeObjects(saved) }
    }
}
