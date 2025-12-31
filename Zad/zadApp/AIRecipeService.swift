//
//  AIRecipeService.swift
//  test1
//
//  Created by shatha alyousef on 09/07/1447 AH.
//key= AIzaSyA7nTntUSmUopf0kPRI4zr6Jid34rPB6tM

import Foundation

final class AIRecipeService {

    // ⚠️ For learning only – do NOT ship with this in production
    private let apiKey =
    "AIzaSyAh4LP132HtzyAF_whdk5TPFskkJAeeDuQ"
    func generateRecipes(from ingredients: [String]) async throws -> [Recipe] {

        let prompt = """
        You are a cooking assistant.

        Ingredients available:
        \(ingredients.joined(separator: ", "))

        Generate up to 5 recipes.
        Return ONLY valid JSON (no markdown, no extra text)
        in this exact format:

        [
          {
            "title": "Recipe name",
            "ingredients": ["ingredient1", "ingredient2"],
            "steps": ["step 1", "step 2"],
            "matchScore": 5
          }
        ]
        """

        let model = "gemini-2.5-flash"

        let url = URL(
            string:
            "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)"
        )!

        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.4
            ]
        ]

        let data = try JSONSerialization.data(withJSONObject: body)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = data
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let (respData, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw GeminiError.badResponse
        }

        if !(200...299).contains(http.statusCode) {
            let raw = String(data: respData, encoding: .utf8) ?? "<no body>"
            print("Gemini HTTP \(http.statusCode):\n\(raw)")
            throw GeminiError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(GeminiResponse.self, from: respData)

        let text =
            decoded.candidates?.first?.content?.parts?.first?.text ?? ""

        guard let jsonData = text.data(using: .utf8) else {
            throw GeminiError.badJSON
        }

        return try JSONDecoder().decode([Recipe].self, from: jsonData)
    }
}

// MARK: - Gemini response models

struct GeminiResponse: Decodable {
    let candidates: [Candidate]?

    struct Candidate: Decodable {
        let content: Content?
    }

    struct Content: Decodable {
        let parts: [Part]?
    }

    struct Part: Decodable {
        let text: String?
    }
}

enum GeminiError: Error {
    case httpStatus(Int)
    case badResponse
    case badJSON
}
