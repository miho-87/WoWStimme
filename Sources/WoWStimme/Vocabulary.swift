import Foundation

struct Vocabulary: Decodable {
    let places, instances, terms: [String]
    let aliases: [String: String]

    static let customURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("WoWStimme/Wortschatz.json")

    static func load() -> Vocabulary? {
        let bundled = Bundle.main.url(forResource: "Wortschatz", withExtension: "json")
        let urls = CommandLine.arguments.contains("--test") ? [bundled] : [customURL, bundled]
        for url in urls.compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url),
               let vocabulary = try? JSONDecoder().decode(Self.self, from: data) {
                return vocabulary
            }
        }
        return nil
    }

    var hints: [String] { Array((places + instances + terms).prefix(100)) }

    func correct(_ text: String) -> String {
        // Only disambiguate "Red" in location phrases. Keep names like Red Ridge intact.
        let located = text.replacingOccurrences(
            of: #"(?i)\b(in|nach|aus|bei|von|vor) (?:red|rett|rät)(?=$|[.,!?;:]| (?:und|am|beim|an|im|mit|zum|zur|auf|gelandet|angekommen|unterwegs|wieder)\b)"#,
            with: "$1 Ratchet", options: .regularExpression)
        var spellings: [String:String] = [:]
        for name in places + instances { spellings[name.lowercased()] = name }
        for (alias, name) in aliases where !alias.isEmpty { spellings[alias.lowercased()] = name }
        // Match whole phrases, longest first, with no cascading substitutions.
        let alternatives = spellings.keys.sorted { $0.count > $1.count }
            .map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        guard !alternatives.isEmpty,
              let regex = try? NSRegularExpression(pattern: "\\b(?:\(alternatives))\\b", options: .caseInsensitive)
        else { return located }
        let output = NSMutableString(string: located)
        for match in regex.matches(in: located, range: NSRange(location: 0, length: output.length)).reversed() {
            if let name = spellings[output.substring(with: match.range).lowercased()] {
                output.replaceCharacters(in: match.range, with: name)
            }
        }
        return output as String
    }
}
