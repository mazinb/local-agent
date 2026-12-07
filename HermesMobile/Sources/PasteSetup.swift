import SwiftUI
import UIKit

/// Parses a Hermes setup prompt (or any "Server URL: … / API key: …" text)
/// into pairing fields. Kept dependency-light on purpose.
enum SetupInfoParser {
    static func parse(_ text: String) -> (name: String, baseURL: String, apiKey: String, dashboardURL: String)? {
        func section(_ pattern: String) -> String? {
            guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            guard let m = re.firstMatch(in: text, options: [], range: range),
                  m.numberOfRanges > 1,
                  let r = Range(m.range(at: 1), in: text) else { return nil }
            return String(text[r]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let url = section(#"(?:server\s*url|api\s*url|gateway)\s*[:=]\s*(\S+)"#),
              let key = section(#"(?:api\s*key|token)\s*[:=]\s*(\S+)"#) else { return nil }
        let dash = section(#"(?:dashboard\s*url|web\s*app)\s*[:=]\s*(\S+)"#) ?? ""
        let name = section(#"(?:name|label|alias)\s*[:=]\s*([^\n]+)"#) ?? ""
        return (name, url, key, dash)
    }
}

/// Paste-and-go pairing section. Owns its paste buffer; pushes parsed values
/// into the parent's bindings. Reused by onboarding and the Settings pair sheet.
struct PasteSetupSection: View {
    @Binding var name: String
    @Binding var baseURL: String
    @Binding var apiKey: String
    @Binding var dashboardURL: String
    @State private var pasted = ""
    @State private var parsedOk = false

    private var hint: String {
        switch parsedOk {
        case true: return ""
        case false where pasted.isEmpty:
            return "Paste the setup text from your Hermes — URL and key fill in automatically. Optional Dashboard URL too."
        default:
            return "Couldn't find a server URL + API key in that text. You can still fill the fields manually."
        }
    }

    var body: some View {
        Section("Or paste setup info") {
            TextEditor(text: $pasted)
                .font(.system(.footnote, design: .monospaced))
                .frame(minHeight: 80)
                .onChange(of: pasted) { _, v in
                    if let p = SetupInfoParser.parse(v) {
                        if !p.name.isEmpty { name = p.name }
                        baseURL = p.baseURL
                        apiKey = p.apiKey
                        dashboardURL = p.dashboardURL
                        parsedOk = true
                    } else {
                        parsedOk = false
                    }
                }
            if !hint.isEmpty {
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(parsedOk ? .green : .secondary)
            }
        }
    }
}