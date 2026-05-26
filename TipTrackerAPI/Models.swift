//
//  MessageRequest.swift
//  TipTrackerAPI
//
//  Created by Paul Floyd on 25/05/2026.
//


import Foundation

// MARK: - Message Models
struct MessageRequest: Encodable {
    let chatId: Int
    let tgMsgId: Int
    let rawText: String
    let serviceName: String
    
    enum CodingKeys: String, CodingKey {
        case chatId = "chat_id"
        case tgMsgId = "tg_msg_id"
        case rawText = "raw_text"
        case serviceName = "service_name"
    }
}

struct MessageResponse: Decodable {
    let status: String
    let dbId: Int
    
    enum CodingKeys: String, CodingKey {
        case status
        case dbId = "db_id"
    }
}

// MARK: - Tip Request Model (Updated)
struct TipRequest: Encodable {
    let messageId: Int // Keep variable name same so UI doesn't break
    let msgTipSummary: String
    let parsedSummary: String
    let raceDate: String
    let raceTime: String
    let horseName: String
    let stakePts: Double
    let betType: String
    let advOdds: String
    let advPlaces: Int?
    
    enum CodingKeys: String, CodingKey {
        case messageId = "tg_msg_id"
        case msgTipSummary = "msg_tip_summary"
        case parsedSummary = "parsed_summary"
        case raceDate = "race_date"
        case raceTime = "race_time"
        case horseName = "horse_name"
        case stakePts = "stake_pts"
        case betType = "bet_type"
        case advOdds = "adv_odds"
        case advPlaces = "adv_places"
    }
}

// MARK: - Tip Response Model
struct TipResponse: Decodable {
    let status: String
}

// MARK: - Race Results Models
struct RaceResultsContainer: Decodable {
    let runners: [RaceRunnerResponse]
}

struct RaceRunnerResponse: Decodable, Identifiable {
    var id: String { horse } // Uses horse name as unique identifier for SwiftUI lists
    let position: String     // Handled as String to match "1", "2", "3" from your backend
    let horse: String
    let sp: String
}

// MARK: - Fetched Tip Model (Updated to match exact live database payload)
struct FetchedTip: Decodable, Identifiable {
    let id: String           // CHANGED: Handled as String to accommodate "2998_1"
    let tgMsgId: Int
    let tipNumber: Int
    let isDeleted: Bool
    let arrivedAt: String
    let raceDate: String
    let raceTime: String
    let horseName: String
    let stakePts: Double
    let betType: String
    let advOdds: String
    let advPlaces: Int?      // Safely decodes null values into Swift nil
    let parsedSummary: String
    let msgTipSummary: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case tgMsgId = "tg_msg_id"
        case tipNumber = "tip_number"
        case isDeleted = "is_deleted"
        case arrivedAt = "arrived_at"
        case raceDate = "race_date"
        case raceTime = "race_time"
        case horseName = "horse_name"
        case stakePts = "stake_pts"
        case betType = "bet_type"
        case advOdds = "adv_odds"
        case advPlaces = "adv_places"
        case parsedSummary = "parsed_summary"
        case msgTipSummary = "msg_tip_summary"
    }
}

