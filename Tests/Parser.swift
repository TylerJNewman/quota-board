import Foundation

@main enum Check {
    static func main() throws {
        let data = Data("""
        {"schemaVersion":1,"providers":[
          {"name":"First","enabled":true,"windows":[{"label":"Weekly","remainingPercent":75}]},
          {"name":"Second","enabled":true,"accounts":[
            {"windows":[{"label":"Short","usedPercent":100},{"label":"X","idle":true,"usedPercent":0}]},
            {"windows":[],"error":"unavailable"}]},
          {"name":"Hidden","enabled":false}
        ]}
        """.utf8)
        let rows = try Snapshot.parse(data)
        precondition(rows.count == 3 && rows[0].windows[0].used == 25)
        precondition(rows[1].windows[0].used == 100 && rows[1].windows[1].used == nil)
        precondition(rows[2].windows.isEmpty && rows[1].name != rows[2].name)
        precondition(Limit(label:"Unknown",usedPercent:101).used == nil)
        let choices = try Selection.parse(Data(#"[{"provider":"codex","label":"Home","index":1}]"#.utf8))
        precondition(choices.first?.index == 1)
        precondition((try? Selection.parse(Data(#"[{"provider":"x","label":"Y","index":0}]"#.utf8))) == nil)
        let usage = Data("""
        [{"provider":"codex","usage":{"primary":null,"secondary":{"windowMinutes":10080,"usedPercent":42},
          "extraWindows":[{"title":"Custom","window":{"usedPercent":0}}]}}]
        """.utf8)
        let limits = try Usage.parse(usage,provider:"codex")
        precondition(limits.map(\.label) == ["Weekly","Custom"])
        precondition((try? Usage.parse(usage,provider:"claude")) == nil)
        print("Passed dashboard, account selection, missing and invalid data checks")
    }
}
