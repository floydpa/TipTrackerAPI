//
//  AddTipFormView.swift
//  TipTrackerAPI
//
//  Created by Paul Floyd on 25/05/2026.
//

import SwiftUI

struct AddTipFormView: View {
    @Environment(\.dismiss) var dismiss
    
    let targetTelegramId: Int
    var onCompletion: (String) -> Void
    
    // Persist form history across openings using AppStorage
    @AppStorage("lastUsedCourse") private var course: String = ""
    @AppStorage("lastUsedRaceDate") private var raceDate: String = ""
    @AppStorage("lastUsedRaceTime") private var raceTime: String = ""
    
    // Selection parameters reset every time for fresh inputs
    @State private var horse: String = ""
    @State private var stakePoints: String = ""
    @State private var betType: String = "E/W"
    @State private var advisedOdds: String = ""
    @State private var advisedPlaces: String = ""
    
    @State private var isSending = false
    @State private var inlineError: String? = nil
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Race Details")) {
                    TextField("Course Name (e.g. Curragh)", text: $course)
                    TextField("Race Date (DD/MM/YYYY)", text: $raceDate)
                        .keyboardType(.numbersAndPunctuation)
                    TextField("Race Time (HH:MM in 24h format)", text: $raceTime)
                        .keyboardType(.numbersAndPunctuation)
                }
                
                Section(header: Text("Selection Parameters")) {
                    TextField("Horse Name", text: $horse)
                    TextField("Stake Points (e.g. 0.5 or 1.0)", text: $stakePoints)
                        .keyboardType(.decimalPad)
                    
                    Picker("Bet Type", selection: $betType) {
                        Text("Each-Way").tag("E/W")
                        Text("Win Only").tag("Win")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    
                    TextField("Advised Odds (Fractional - e.g. 40/1)", text: $advisedOdds)
                        .keyboardType(.numbersAndPunctuation)
                    
                    TextField("Advised Places (Optional - e.g. 5)", text: $advisedPlaces)
                        .keyboardType(.numberPad)
                }
                
                if let error = inlineError {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add Tip to ID: \(targetTelegramId)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isSending {
                        ProgressView()
                    } else {
                        Button("Submit") {
                            processAndSubmitTip()
                        }
                        .disabled(course.isEmpty || raceDate.isEmpty || raceTime.isEmpty || horse.isEmpty || advisedOdds.isEmpty)
                    }
                }
            }
            // Automatically prefill today's date if the field is running completely blank
            .onAppear {
                if raceDate.isEmpty {
                    raceDate = getTodaysDateString()
                }
            }
        }
    }
    
    private func processAndSubmitTip() {
        guard let stake = Double(stakePoints) else {
            inlineError = "Stake points must be a valid number (e.g. 0.5)"
            return
        }
        
        let optionalPlaces = Int(advisedPlaces)
        let cleanBetTypeSummary = betType == "E/W" ? "e/w" : "win"
        let cleanTime12h = formatTo12HourClock(raceTime)
        
        var parsedSum = "\(course) \(raceTime) - \(horse) \(stakePoints)pt \(cleanBetTypeSummary) @ \(advisedOdds)"
        if let places = optionalPlaces {
            parsedSum += " with \(places) places"
        }
        
        var msgTipSum = "\(cleanTime12h) - \(horse) \(stakePoints)pt \(betType) \(advisedOdds)"
        if let places = optionalPlaces {
            msgTipSum += " with \(places) places"
        }
        
        let targetTipPayload = TipRequest(
            messageId: targetTelegramId,
            msgTipSummary: msgTipSum,
            parsedSummary: parsedSum,
            raceDate: raceDate,
            raceTime: raceTime,
            horseName: horse,
            stakePts: stake,
            betType: betType,
            advOdds: advisedOdds,
            advPlaces: optionalPlaces
        )
        
        isSending = true
        inlineError = nil
        
        Task {
            do {
                _ = try await RailwayAPIClient.shared.addTipDetail(targetTipPayload)
                await MainActor.run {
                    isSending = false
                    onCompletion("✅ Custom Tip Submitted Successfully!\nHorse: \(horse)\nOdds: \(advisedOdds)\nLinked to Envelope ID: \(targetTelegramId)")
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isSending = false
                    inlineError = "Submission Error: \(error.localizedDescription)"
                }
            }
        }
    }
    
    private func formatTo12HourClock(_ standard24hTime: String) -> String {
        let components = standard24hTime.components(separatedBy: ":")
        guard components.count == 2,
              let hour24 = Int(components[0]),
              let minute = Int(components[1]) else {
            return standard24hTime
        }
        
        let hour12 = hour24 > 12 ? (hour24 - 12) : (hour24 == 0 ? 12 : hour24)
        let minuteStr = String(format: "%02d", minute)
        return "\(hour12).\(minuteStr)"
    }
    
    // Helper to get today's date formatted perfectly as DD/MM/YYYY
    private func getTodaysDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter.string(from: Date())
    }
}
