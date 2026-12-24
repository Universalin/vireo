import AppKit

/// A mod is a folder with mod.json and either a "url" or a "script".
struct Mod: Decodable {
    var keyword: String
    var name: String
    var url: String?
    var script: String?
    var folder: URL = URL(fileURLWithPath: "/")
    enum CodingKeys: String, CodingKey { case keyword, name, url, script }
}

enum Mods {
    static let folder = appHome.appendingPathComponent("Mods", isDirectory: true)

    /// Copies the bundled example mods on first launch.
    static func installExamples() {
        let fm = FileManager.default
        guard !fm.fileExists(atPath: folder.path),
              let bundled = Bundle.main.resourceURL?.appendingPathComponent("Mods") else { return }
        try? fm.copyItem(at: bundled, to: folder)
    }

    /// Creates a new script mod from a template and returns its folder.
    static func create() -> URL? {
        let fm = FileManager.default
        var number = 1
        while fm.fileExists(atPath: folder.appendingPathComponent("muj-mod-\(number)").path) { number += 1 }
        let dir = folder.appendingPathComponent("muj-mod-\(number)", isDirectory: true)
        let json = """
        { "keyword": "mod\(number)", "name": "Můj mód \(number)", "script": "run.sh" }

        """
        let script = """
        # $1 je text, který napíšeš za klíčové slovo.
        # Každý řádek výstupu: nadpis<TAB>popis<TAB>hodnota (Enter ji zkopíruje nebo otevře odkaz).
        printf '%s\\t%s\\n' "Ahoj $1" "Uprav run.sh"

        """
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            try json.write(to: dir.appendingPathComponent("mod.json"), atomically: true, encoding: .utf8)
            try script.write(to: dir.appendingPathComponent("run.sh"), atomically: true, encoding: .utf8)
        } catch { return nil }
        return dir
    }

    /// Installs a mod from the built-in gallery.
    static func install(_ idea: ModIdea) {
        let dir = folder.appendingPathComponent(idea.id, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let json = "{ \"keyword\": \"\(idea.id)\", \"name\": \"\(idea.name)\", \"script\": \"run.sh\" }\n"
        try? json.write(to: dir.appendingPathComponent("mod.json"), atomically: true, encoding: .utf8)
        try? (idea.script + "\n").write(to: dir.appendingPathComponent("run.sh"), atomically: true, encoding: .utf8)
    }

    static func all() -> [Mod] {
        let dirs = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return dirs.compactMap { dir in
            guard let data = try? Data(contentsOf: dir.appendingPathComponent("mod.json")),
                  var mod = try? JSONDecoder().decode(Mod.self, from: data) else { return nil }
            mod.folder = dir
            return mod
        }.sorted { $0.keyword < $1.keyword }
    }

    /// Runs the mod script with the query as $1. Each output line: title, subtitle, value (tab separated).
    static func run(_ mod: Mod, query: String) -> [[String]] {
        guard let name = mod.script, !name.contains("/") else { return [] }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = [mod.folder.appendingPathComponent(name).path, query]
        process.currentDirectoryURL = mod.folder
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return [] }
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
            if process.isRunning { process.terminate() }
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
            .split(separator: "\n").prefix(8)
            .map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
    }
}
