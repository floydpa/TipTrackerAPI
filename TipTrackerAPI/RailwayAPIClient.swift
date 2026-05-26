//
//  RailwayAPIClient.swift
//  TipTrackerAPI
//
//  Created by Paul Floyd on 25/05/2026.
//


import Foundation

class RailwayAPIClient {
    static let shared = RailwayAPIClient()
    
    private let baseURL: URL
    private let workerToken: String
    
    private init() {
        // Reads the URL securely from Info.plist / xcconfig
        guard let urlString = Bundle.main.object(forInfoDictionaryKey: "RailwayURL") as? String,
              let url = URL(string: urlString) else {
            fatalError("RailwayURL is missing or misconfigured in Secrets.xcconfig / Info.plist")
        }
        
        // Reads the security token securely from Info.plist / xcconfig
        guard let token = Bundle.main.object(forInfoDictionaryKey: "WorkerToken") as? String else {
            fatalError("WorkerToken is missing or misconfigured in Secrets.xcconfig / Info.plist")
        }
        
        self.baseURL = url
        self.workerToken = token
    }
    
    private var encoder: JSONEncoder { JSONEncoder() }
    private var decoder: JSONDecoder { JSONDecoder() }
    
    // 1. POST /worker/messages (Updated with Header Authentication)
    func addTestMessage(_ message: MessageRequest) async throws -> MessageResponse {
        let url = baseURL.appendingPathComponent("/worker/messages")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Injecting the custom validation token required by FastAPI
        request.setValue(workerToken, forHTTPHeaderField: "x-worker-token")
        
        request.httpBody = try encoder.encode(message)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response)
        return try decoder.decode(MessageResponse.self, from: data)
    }
    
    // POST /worker/details
    func addTipDetail(_ tip: TipRequest) async throws -> TipResponse {
        let url = baseURL.appendingPathComponent("/worker/details")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "accept")
        
        // Inject validation token required by FastAPI
        request.setValue(workerToken, forHTTPHeaderField: "x-worker-token")
        request.setValue(workerToken, forHTTPHeaderField: "x_worker_token")
        
        request.httpBody = try encoder.encode(tip)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // Catch-all to pull exact FastAPI validation message if it fails
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 422 {
            if let validationErrorDetail = String(data: data, encoding: .utf8) {
                throw NSError(domain: "FastAPIValidationError", code: 422, userInfo: [NSLocalizedDescriptionKey: "Validation Failed: \(validationErrorDetail)"])
            }
        }
        
        try validateResponse(response)
        
        // Decodes {"status": "success"} cleanly without expecting full objects
        return try decoder.decode(TipResponse.self, from: data)
    }

    // 3. GET /tips (Updated to support an optional 'since_date' query parameter)
    func fetchAllTips(sinceDate: String? = nil) async throws -> [FetchedTip] {
        let url = baseURL.appendingPathComponent("/tips")
        
        // Check if a date parameter was provided and cleanly inject it into the URL query
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if let date = sinceDate {
            components?.queryItems = [URLQueryItem(name: "since_date", value: date)]
        }
        
        guard let finalURL = components?.url else {
            throw NSError(domain: "URLError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to construct tips query URL"])
        }
        
        var request = URLRequest(url: finalURL)
        request.setValue("application/json", forHTTPHeaderField: "accept")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response)
        return try decoder.decode([FetchedTip].self, from: data)
    }

    // 4. GET /tips/{tg_msg_id} (Updated path tracking to match backend clarity)
    func fetchTipsForMessage(id: Int) async throws -> [FetchedTip] {
        let url = baseURL.appendingPathComponent("/tips/\(id)")
        
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "accept")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response)
        return try decoder.decode([FetchedTip].self, from: data)
    }

    // 5. GET /results/{date}/{course}/{time}
    func fetchRaceResults(date: String, course: String, time: String) async throws -> RaceResultsContainer {
        // Cleanly handle spaces in course names (e.g., "Market Rasen" becomes "Market%20Rasen")
        let encodedCourse = course.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? course
        
        let url = baseURL.appendingPathComponent("/results/\(date)/\(encodedCourse)/\(time)")
        
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "accept")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response)
        
        return try decoder.decode(RaceResultsContainer.self, from: data)
    }
    
    private func validateResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "NetworkError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid server response"])
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw NSError(domain: "NetworkError", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "Server returned status code \(httpResponse.statusCode)"])
        }
    }
}
