//
//  FetchResultsFormView.swift
//  TipTrackerAPI
//
//  Created by Paul Floyd on 25/05/2026.
//


import SwiftUI

struct FetchResultsFormView: View {
    @Environment(\.dismiss) var dismiss
    var onCompletion: (String) -> Void
    
    @State private var course: String = ""
    @State private var raceDate: String = ""
    @State private var raceTime: String = ""
    
    @State private var isFetching = false
    @State private var inlineError: String? = nil
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Race Search Filters")) {
                    TextField("Course Name (e.g. Windsor)", text: $course)
                    
                    TextField("Race Date (DD/MM/YYYY)", text: $raceDate)
                        .keyboardType(.numbersAndPunctuation)
                    
                    TextField("Race Time (HH:MM)", text: $raceTime)
                        .keyboardType(.numbersAndPunctuation)
                }
                
                if let error = inlineError {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Fetch Race Results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isFetching {
                        ProgressView()
                    } else {
                        Button("Fetch") {
                            executeFetch()
                        }
                        .disabled(course.isEmpty || raceDate.isEmpty || raceTime.isEmpty)
                    }
                }
            }
        }
    }
    
    private func executeFetch() {
        // AUTOMATIC FORMATTING: Converts natural user input "25/05/2026" into backend format "25-05-2026"
        let formattedDate = raceDate.replacingOccurrences(of: "/", with: "-")
        
        isFetching = true
        inlineError = nil
        
        Task {
            do {
                let result = try await RailwayAPIClient.shared.fetchRaceResults(
                    date: formattedDate,
                    course: course,
                    time: raceTime
                )
                
                await MainActor.run {
                    isFetching = false
                    
                    if result.runners.isEmpty {
                        onCompletion("ℹ️ Request successful, but no runners were found back for this race.")
                    } else {
                        let runnerLines = result.runners.map { "#\($0.position): \($0.horse) (\($0.sp))" }.joined(separator: "\n")
                        onCompletion("🏁 Results for \(course) (\(raceTime)):\n\(runnerLines)")
                    }
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isFetching = false
                    inlineError = "Fetch Failed: \(error.localizedDescription)"
                }
            }
        }
    }
}
