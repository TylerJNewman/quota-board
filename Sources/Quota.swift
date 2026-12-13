import Foundation

struct Limit: Codable, Sendable {
    let label: String
    var usedPercent: Double?
    var remainingPercent: Double?
    var resetAt: String?
    var idle: Bool?

    var used: Double? {
        guard idle != true, let percent = remainingPercent.map({ 100 - $0 }) ?? usedPercent,
              (0...100).contains(percent) else { return nil }
        return percent
    }
}

struct Account: Sendable {
    let provider: String
    let name: String
    let windows: [Limit]

    var payload: [String: Any] {
        let values = windows.compactMap { window -> [String: Any]? in
            guard let used = window.used else { return nil }
            return ["title": window.label, "used": used, "reset": window.resetAt ?? ""]
        }
        return ["provider": provider, "name": name, "windows": values]
    }
}

enum FetchError: String, Error {
    case missing = "Install CodexBar or its CLI, then refresh. Run make demo to preview the board."
    case empty = "Enable a provider in CodexBar, then refresh."
    case invalid = "Could not read CodexBar's dashboard. Check codexbar dashboard in Terminal."
    case config = "Check ~/.config/quota-board/accounts.json against the README."
}

struct Snapshot: Decodable {
    struct Entry: Decodable {
        let windows: [Limit]?
    }
    struct Provider: Decodable {
        let name: String
        let enabled: Bool
        let windows: [Limit]?
        let accounts: [Entry]?
    }

    let schemaVersion: Int
    let providers: [Provider]

    static func parse(_ data: Data) throws -> [Account] {
        let snapshot = try JSONDecoder().decode(Self.self, from: data)
        guard snapshot.schemaVersion == 1 else { throw FetchError.invalid }
        let rows = snapshot.providers.filter(\.enabled).flatMap { provider -> [Account] in
            if let entries = provider.accounts, !entries.isEmpty {
                return entries.enumerated().map { index, entry in
                    Account(provider: provider.name, name: "Account \(index + 1)", windows: entry.windows ?? [])
                }
            }
            return [Account(provider: provider.name, name: "", windows: provider.windows ?? [])]
        }
        guard !rows.isEmpty else { throw FetchError.empty }
        return rows
    }
}

struct Selection: Decodable, Sendable {
    let provider: String
    let label: String
    let index: Int?

    static func parse(_ data: Data) throws -> [Selection] {
        guard let rows = try? JSONDecoder().decode([Selection].self, from: data),
              !rows.isEmpty, rows.count <= 24, rows.allSatisfy({
                  $0.provider.range(of: "^[a-z][a-z0-9-]{0,63}$", options: .regularExpression) != nil &&
                  (1...32).contains($0.label.count) && ($0.index ?? 1) > 0
              }) else { throw FetchError.config }
        return rows
    }

    func read(_ binary: URL) -> Account {
        var args = ["usage", "--provider", provider, "--json", "--json-only", "--no-credits"]
        if let index { args += ["--account-index", String(index)] }
        let name = provider.prefix(1).uppercased() + provider.dropFirst()
        let windows = (try? Usage.parse(CodexBar.run(binary, args), provider: provider)) ?? []
        return Account(provider: name, name: label, windows: windows)
    }
}

struct Usage: Decodable {
    struct Window: Decodable {
        let usedPercent: Double?
        let windowMinutes: Int?
        let resetsAt: String?
        let title: String?

        func limit(_ fallback: String) -> Limit {
            let duration = windowMinutes == 10080 ? "Weekly" : windowMinutes == 300 ? "5-hour" : fallback
            return Limit(label: title ?? duration, usedPercent: usedPercent, resetAt: resetsAt)
        }
    }
    struct Extra: Decodable {
        let title: String
        let window: Window
    }
    struct Values: Decodable {
        let primary: Window?
        let secondary: Window?
        let tertiary: Window?
        let extraWindows: [Extra]?
    }
    let provider: String
    let usage: Values?
    let rateWindowLabels: [String: String]?

    static func parse(_ data: Data, provider: String) throws -> [Limit] {
        let rows = try JSONDecoder().decode([Self].self, from: data)
        guard rows.count == 1, let row = rows.first, row.provider == provider, let values = row.usage else {
            throw FetchError.invalid
        }
        let slots = [("primary", values.primary), ("secondary", values.secondary), ("tertiary", values.tertiary)]
        var limits = slots.compactMap { key, w -> Limit? in
            guard let w else { return nil }
            var result = w.limit(key.capitalized)
            if let label = row.rateWindowLabels?[key] {
                result = Limit(label: label, usedPercent: w.usedPercent, resetAt: w.resetsAt)
            }
            return result
        }
        limits += (values.extraWindows ?? []).map { $0.window.limit($0.title) }
        return limits
    }
}

enum CodexBar {
    static func run(_ binary: URL, _ args: [String]) throws -> Data {
        let child = Process()
        child.executableURL = binary
        child.arguments = args
        child.standardInput = FileHandle.nullDevice
        child.standardError = FileHandle.nullDevice
        let output = Pipe()
        child.standardOutput = output
        try child.run()
        let deadline = DispatchWorkItem { if child.isRunning { child.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 45, execute: deadline)
        defer { deadline.cancel() }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        child.waitUntilExit()
        guard !data.isEmpty else { throw FetchError.invalid }
        return data
    }

    static func fetch() async throws -> [Account] {
        let files = FileManager.default
        let home = files.homeDirectoryForCurrentUser
        let paths = ["/opt/homebrew/bin/codexbar", "/usr/local/bin/codexbar",
                     "/Applications/CodexBar.app/Contents/Helpers/CodexBarCLI",
                     home.appendingPathComponent("Applications/CodexBar.app/Contents/Helpers/CodexBarCLI").path]
        guard let path = paths.first(where: files.isExecutableFile(atPath:)) else { throw FetchError.missing }
        let binary = URL(fileURLWithPath: path)
        let config = home.appendingPathComponent(".config/quota-board/accounts.json")
        if files.fileExists(atPath: config.path) {
            guard let data = try? Data(contentsOf: config) else { throw FetchError.config }
            let choices = try Selection.parse(data)
            var results: [Account] = []
            for start in stride(from: 0, to: choices.count, by: 4) {
                let batch = choices[start..<min(start+4, choices.count)]
                let ordered = await withTaskGroup(of: (Int, Account).self) { group in
                    for (i, selection) in batch.enumerated() {
                        group.addTask { (i, selection.read(binary)) }
                    }
                    var rows = [(Int, Account)]()
                    for await row in group { rows.append(row) }
                    return rows.sorted { $0.0 < $1.0 }.map(\.1)
                }
                results += ordered
            }
            return results
        }
        return try Snapshot.parse(run(binary, ["dashboard", "--identity", "redacted", "--no-cost", "--timeout", "25"]))
    }

    static func demo() -> [Account] {
        let now = Date()
        func limit(_ title: String, _ left: Double, _ minutes: Int?) -> Limit {
            Limit(label: title, remainingPercent: left,
                  resetAt: minutes.map { now.addingTimeInterval(Double($0)*60).ISO8601Format() })
        }
        return [
            Account(provider: "Codex", name: "Studio", windows: [limit("Weekly", 74, 4980)]),
            Account(provider: "Claude", name: "Home", windows: [limit("Weekly", 99.4, 4260)]),
            Account(provider: "Claude", name: "Studio", windows: [limit("Weekly", 44, 3000)]),
            Account(provider: "Antigravity", name: "Home", windows: [
                limit("Gemini weekly", 70, 5400), limit("Claude/GPT weekly", 48, 5640),
                limit("Gemini 5-hour", 99.9, 151), limit("Claude/GPT 5-hour", 100, nil)
            ]),
            Account(provider: "Antigravity", name: "Studio", windows: [
                limit("Gemini weekly", 0, 1800), limit("Claude/GPT weekly", 0, 2040)
            ])
        ]
    }
}
