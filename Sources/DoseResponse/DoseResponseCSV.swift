import Foundation

/// CSV loader for dose-response data. Accepts `dose,response` rows with an
/// optional header line and `#` comments. Whitespace around fields is
/// trimmed; blank lines are skipped.
public enum DoseResponseCSV {

    public static func parse(_ text: String) throws -> [DoseResponsePoint] {
        var points: [DoseResponsePoint] = []
        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.split(separator: "#", maxSplits: 1).first.map(String.init) ?? ""
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            let fields = trimmed.split(separator: ",", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            if fields.count != 2 { continue } // header or malformed line
            guard let dose = Double(fields[0]), let response = Double(fields[1]) else { continue }
            points.append(DoseResponsePoint(dose: dose, response: response))
        }
        return points
    }

    public static func load(_ url: URL) throws -> [DoseResponsePoint] {
        try parse(String(contentsOf: url, encoding: .utf8))
    }
}
