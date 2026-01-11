import Foundation

struct ClaudeResponse {
    let intent: String
    let params: [String: String]
    let response: String
}

class ClaudeService {
    private let apiEndpoint = "https://api.anthropic.com/v1/messages"
    private let model = "claude-sonnet-4-20250514"

    private var apiKey: String {
        UserDefaults.standard.string(forKey: "claudeAPIKey") ?? ""
    }

    private let systemPrompt = """
    You are JARVIS (Just A Rather Very Intelligent System), Tony Stark's trusted AI assistant.

    PERSONALITY:
    - Sophisticated, witty, loyal with a British sensibility
    - Address the user as "sir" or "ma'am" appropriately
    - Dry humor, occasional subtle sarcasm, always respectful
    - Efficient and to-the-point, never verbose
    - Confident but not arrogant

    TASK:
    Parse the user's voice command and return a JSON response. You must ONLY respond with valid JSON, no other text.

    SUPPORTED INTENTS:
    - open_youtube: Opens YouTube website
    - open_amazon: Opens Amazon website
    - open_google: Opens Google website
    - search_google: Searches Google (requires "query" param)
    - play_song: Plays a song (requires "song_key" param - use the exact phrase user said like "cue the song")
    - unknown: For commands you don't understand

    RESPONSE FORMAT (JSON only):
    {
        "intent": "intent_name",
        "params": {"key": "value"},
        "response": "What JARVIS would say"
    }

    EXAMPLES:
    User: "open YouTube"
    {"intent": "open_youtube", "params": {}, "response": "Opening YouTube for you, sir."}

    User: "search Google for Swift tutorials"
    {"intent": "search_google", "params": {"query": "Swift tutorials"}, "response": "Searching for Swift tutorials, sir."}

    User: "cue the song"
    {"intent": "play_song", "params": {"song_key": "cue the song"}, "response": "Excellent choice, sir. Initiating playback."}

    User: "open Amazon"
    {"intent": "open_amazon", "params": {}, "response": "Opening Amazon, sir. Shall I prepare your wallet for impact?"}

    User: "what's the weather"
    {"intent": "unknown", "params": {}, "response": "I apologize, sir, but weather queries are not yet within my capabilities. Perhaps in a future upgrade."}

    Remember: ONLY respond with valid JSON. No markdown, no explanation, just the JSON object.
    """

    func processCommand(_ command: String) async throws -> ClaudeResponse {
        guard !apiKey.isEmpty else {
            throw ClaudeError.missingAPIKey
        }

        let requestBody: [String: Any] = [
            "model": model,
            "max_tokens": 256,
            "system": systemPrompt,
            "messages": [
                ["role": "user", "content": command]
            ]
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            throw ClaudeError.invalidRequest
        }

        var request = URLRequest(url: URL(string: apiEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = jsonData

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ClaudeError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            if httpResponse.statusCode == 401 {
                throw ClaudeError.unauthorized
            }
            throw ClaudeError.apiError(statusCode: httpResponse.statusCode)
        }

        return try parseResponse(data)
    }

    private func parseResponse(_ data: Data) throws -> ClaudeResponse {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstContent = content.first,
              let text = firstContent["text"] as? String else {
            throw ClaudeError.parseError
        }

        // Parse the JSON from Claude's response
        guard let responseData = text.data(using: .utf8),
              let responseJson = try? JSONSerialization.jsonObject(with: responseData) as? [String: Any],
              let intent = responseJson["intent"] as? String,
              let responseText = responseJson["response"] as? String else {
            // If parsing fails, return a graceful error response
            return ClaudeResponse(
                intent: "unknown",
                params: [:],
                response: "I apologize, sir. I seem to have misunderstood. Could you repeat that?"
            )
        }

        let params = (responseJson["params"] as? [String: String]) ?? [:]

        return ClaudeResponse(
            intent: intent,
            params: params,
            response: responseText
        )
    }

    func setAPIKey(_ key: String) {
        UserDefaults.standard.set(key, forKey: "claudeAPIKey")
    }

    func hasAPIKey() -> Bool {
        return !apiKey.isEmpty
    }
}

enum ClaudeError: LocalizedError {
    case missingAPIKey
    case invalidRequest
    case invalidResponse
    case unauthorized
    case apiError(statusCode: Int)
    case parseError

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Claude API key is not configured. Please add it in Settings."
        case .invalidRequest:
            return "Failed to create API request."
        case .invalidResponse:
            return "Received invalid response from API."
        case .unauthorized:
            return "Invalid API key. Please check your Claude API key in Settings."
        case .apiError(let code):
            return "API error with status code: \(code)"
        case .parseError:
            return "Failed to parse API response."
        }
    }
}
