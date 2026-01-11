import AppKit
import Foundation

class BrowserController {

    func openURL(_ urlString: String) async {
        await MainActor.run {
            guard let url = URL(string: urlString) else {
                print("Invalid URL: \(urlString)")
                return
            }

            NSWorkspace.shared.open(url)
            print("Opened URL: \(urlString)")
        }
    }

    func searchGoogle(query: String) async {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let searchURL = "https://www.google.com/search?q=\(encodedQuery)"
        await openURL(searchURL)
    }

    func openYouTubeSearch(query: String) async {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let searchURL = "https://www.youtube.com/results?search_query=\(encodedQuery)"
        await openURL(searchURL)
    }

    func openAmazonSearch(query: String) async {
        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let searchURL = "https://www.amazon.com/s?k=\(encodedQuery)"
        await openURL(searchURL)
    }
}
