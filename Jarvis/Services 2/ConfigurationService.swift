import Foundation

struct AppConfiguration: Codable {
    var songs: [String: SongConfig]
    var browserActions: [String: String]

    static let `default` = AppConfiguration(
        songs: [
            "cue the song": SongConfig(
                track: "Back in Black",
                artist: "AC/DC",
                spotifyURI: "spotify:track:08mG3Y1vljYA6bvDt4Wqkj"
            ),
            "play my jam": SongConfig(
                track: "Back in Black",
                artist: "AC/DC",
                spotifyURI: "spotify:track:08mG3Y1vljYA6bvDt4Wqkj"
            )
        ],
        browserActions: [
            "open youtube": "https://www.youtube.com",
            "open google": "https://www.google.com",
            "open amazon": "https://www.amazon.com"
        ]
    )
}

class ConfigurationService {
    static let shared = ConfigurationService()

    private let configFileName = "jarvis_config.json"
    private var configuration: AppConfiguration

    private var configFileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let jarvisDir = appSupport.appendingPathComponent("Jarvis", isDirectory: true)

        // Ensure directory exists
        try? FileManager.default.createDirectory(at: jarvisDir, withIntermediateDirectories: true)

        return jarvisDir.appendingPathComponent(configFileName)
    }

    private init() {
        configuration = Self.loadConfiguration() ?? AppConfiguration.default
    }

    private static func loadConfiguration() -> AppConfiguration? {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let configURL = appSupport
            .appendingPathComponent("Jarvis", isDirectory: true)
            .appendingPathComponent("jarvis_config.json")

        guard FileManager.default.fileExists(atPath: configURL.path) else {
            return nil
        }

        do {
            let data = try Data(contentsOf: configURL)
            return try JSONDecoder().decode(AppConfiguration.self, from: data)
        } catch {
            print("Failed to load configuration: \(error)")
            return nil
        }
    }

    func save() {
        do {
            let data = try JSONEncoder().encode(configuration)
            try data.write(to: configFileURL, options: .atomic)
        } catch {
            print("Failed to save configuration: \(error)")
        }
    }

    // MARK: - Songs

    func getSongConfig(for phrase: String) -> SongConfig? {
        return configuration.songs[phrase.lowercased()]
    }

    func setSongConfig(for phrase: String, config: SongConfig) {
        configuration.songs[phrase.lowercased()] = config
        save()
    }

    func removeSongConfig(for phrase: String) {
        configuration.songs.removeValue(forKey: phrase.lowercased())
        save()
    }

    func getAllSongMappings() -> [String: SongConfig] {
        return configuration.songs
    }

    // MARK: - Browser Actions

    func getBrowserURL(for phrase: String) -> String? {
        return configuration.browserActions[phrase.lowercased()]
    }

    func setBrowserAction(for phrase: String, url: String) {
        configuration.browserActions[phrase.lowercased()] = url
        save()
    }

    // MARK: - Reset

    func resetToDefaults() {
        configuration = AppConfiguration.default
        save()
    }
}
