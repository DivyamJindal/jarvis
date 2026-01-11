import Foundation

class ActionExecutor {
    private let browserController: BrowserController
    private let spotifyController: SpotifyController

    init(browserController: BrowserController, spotifyController: SpotifyController) {
        self.browserController = browserController
        self.spotifyController = spotifyController
    }

    func execute(_ intent: String, params: [String: String]) async {
        switch intent {
        case "open_youtube":
            await browserController.openURL("https://www.youtube.com")

        case "open_amazon":
            await browserController.openURL("https://www.amazon.com")

        case "open_google":
            await browserController.openURL("https://www.google.com")

        case "search_google":
            if let query = params["query"] {
                await browserController.searchGoogle(query: query)
            }

        case "play_song":
            if let songKey = params["song_key"] {
                await spotifyController.playSongByKey(songKey)
            }

        case "unknown":
            // Do nothing for unknown intents - just speak the response
            break

        default:
            print("Unhandled intent: \(intent)")
        }
    }
}
