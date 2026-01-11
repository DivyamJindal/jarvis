import Foundation
import AppKit

struct SongConfig: Codable {
    let track: String
    let artist: String
    let spotifyURI: String?
}

class SpotifyController {
    // Pre-configured song mappings
    private var songMappings: [String: SongConfig] = [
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
    ]

    init() {
        loadCustomMappings()
    }

    private func loadCustomMappings() {
        // Load any custom song mappings from UserDefaults or config file
        if let data = UserDefaults.standard.data(forKey: "songMappings"),
           let mappings = try? JSONDecoder().decode([String: SongConfig].self, from: data) {
            songMappings.merge(mappings) { _, new in new }
        }
    }

    func saveSongMapping(key: String, config: SongConfig) {
        songMappings[key.lowercased()] = config

        if let data = try? JSONEncoder().encode(songMappings) {
            UserDefaults.standard.set(data, forKey: "songMappings")
        }
    }

    func playSongByKey(_ key: String) async {
        let normalizedKey = key.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        if let config = songMappings[normalizedKey] {
            if let uri = config.spotifyURI {
                await playSpotifyURI(uri)
            } else {
                await searchAndPlay(track: config.track, artist: config.artist)
            }
        } else {
            // Try to play as a direct search
            await searchAndPlay(track: key, artist: "")
        }
    }

    func playSpotifyURI(_ uri: String) async {
        let script = """
        tell application "Spotify"
            activate
            play track "\(uri)"
        end tell
        """

        await executeAppleScript(script)
    }

    func searchAndPlay(track: String, artist: String) async {
        let searchQuery = artist.isEmpty ? track : "\(track) \(artist)"
        let escapedQuery = searchQuery.replacingOccurrences(of: "\"", with: "\\\"")

        let script = """
        tell application "Spotify"
            activate
            delay 0.5
        end tell

        tell application "System Events"
            tell process "Spotify"
                keystroke "l" using command down
                delay 0.3
                keystroke "\(escapedQuery)"
                delay 0.5
                key code 36
                delay 1
                key code 36
            end tell
        end tell
        """

        await executeAppleScript(script)
    }

    func play() async {
        let script = """
        tell application "Spotify"
            play
        end tell
        """
        await executeAppleScript(script)
    }

    func pause() async {
        let script = """
        tell application "Spotify"
            pause
        end tell
        """
        await executeAppleScript(script)
    }

    func nextTrack() async {
        let script = """
        tell application "Spotify"
            next track
        end tell
        """
        await executeAppleScript(script)
    }

    func previousTrack() async {
        let script = """
        tell application "Spotify"
            previous track
        end tell
        """
        await executeAppleScript(script)
    }

    func setVolume(_ level: Int) async {
        let clampedLevel = max(0, min(100, level))
        let script = """
        tell application "Spotify"
            set sound volume to \(clampedLevel)
        end tell
        """
        await executeAppleScript(script)
    }

    private func executeAppleScript(_ source: String) async {
        await MainActor.run {
            var error: NSDictionary?
            if let script = NSAppleScript(source: source) {
                script.executeAndReturnError(&error)
                if let error = error {
                    print("AppleScript error: \(error)")
                }
            }
        }
    }

    func isSpotifyRunning() -> Bool {
        let runningApps = NSWorkspace.shared.runningApplications
        return runningApps.contains { $0.bundleIdentifier == "com.spotify.client" }
    }

    func launchSpotify() {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.spotify.client") {
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        }
    }
}
