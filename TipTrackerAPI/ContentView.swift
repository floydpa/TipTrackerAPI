//
//  ContentView.swift
//  TipTrackerAPI
//
//  Created by Paul Floyd on 25/05/2026.
//

import SwiftUI

struct ContentView: View {
    @State private var consoleLog: String = "Ready to test endpoints..."
    @State private var isLoading = false
    @State private var filterDateText: String = ""
    @State private var isShowingResultsForm = false
    
    // Controls the presentation of the interactive tip form sheet
    @State private var isShowingAddTipForm = false
    
    @AppStorage("nextTestMsgId") private var nextTestMsgId: Int = 3000
    
    private let tofChatId = 1361478580
    private let tofServiceName = "TOF"
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Console Log Window
                VStack(alignment: .leading) {
                    HStack {
                        Text("API Console Output")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Spacer()
                        
                        HStack(spacing: 12) {
                            Button(action: { if nextTestMsgId > 0 { nextTestMsgId -= 1 } }) {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundColor(.gray)
                            }
                            
                            Text("Target ID: \(nextTestMsgId)")
                                .font(.caption)
                                .bold()
                                .foregroundColor(.blue)
                            
                            Button(action: { nextTestMsgId += 1 }) {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    
                    ScrollView {
                        Text(consoleLog)
                            .font(.system(.footnote, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(8)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
                    .frame(height: 180)
                }
                .padding(.horizontal)
                
                if isLoading {
                    ProgressView("Communicating with Railway...")
                }
                
                // Testing Control Center
                List {
                    Section(header: Text("Write Suite (Targeting ID: \(nextTestMsgId))")) {
                        Button("1. Create Message Envelope") {
                            let targetId = nextTestMsgId
                            executeTask {
                                let testMsg = MessageRequest(
                                    chatId: tofChatId,
                                    tgMsgId: targetId,
                                    rawText: "Test iPhone Message envelope #\(targetId)",
                                    serviceName: tofServiceName
                                )
                                let result = try await RailwayAPIClient.shared.addTestMessage(testMsg)
                                return "✅ Envelope Created!\nSaved to DB ID: \(result.dbId)\nTelegram Msg ID locked: \(targetId)"
                            }
                        }
                        
                        // NEW: Opens our custom input sheet overlay
                        Button("2. Attach Tip to This Envelope...") {
                            isShowingAddTipForm = true
                        }
                        .foregroundColor(.green)
                    }
                    
                    Section("Read Suite") {
                        HStack {
                            Text("Since Date:")
                                .font(.footnote)
                                .foregroundColor(.secondary)
                            
                            TextField("YYYY-MM-DD (Optional)", text: $filterDateText)
                                .font(.footnote)
                                .keyboardType(.numbersAndPunctuation)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                            
                            if !filterDateText.isEmpty {
                                Button(action: { filterDateText = "" }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        
                        Button(filterDateText.isEmpty ? "3. Get All Tips List" : "3. Get Tips List (Filtered)") {
                            let sanitizedDate = filterDateText.trimmingCharacters(in: .whitespacesAndNewlines)
                            let parameterValue = sanitizedDate.isEmpty ? nil : sanitizedDate
                            
                            executeTask {
                                let tips = try await RailwayAPIClient.shared.fetchAllTips(sinceDate: parameterValue)
                                let filterLabel = parameterValue != nil ? "since \(parameterValue!)" : "(all entries)"
                                return "ℹ️ Backend contains \(tips.count) tips matching conditions \(filterLabel)."
                            }
                        }
                        
                        Button("4. Verify Tips for Target ID (\(nextTestMsgId))") {
                            let lookUpId = nextTestMsgId
                            executeTask {
                                let tips = try await RailwayAPIClient.shared.fetchTipsForMessage(id: lookUpId)
                                if tips.isEmpty {
                                    return "ℹ️ No tips found tied to Telegram Msg ID \(lookUpId)."
                                }
                                let tipDetails = tips.map { "• \($0.horseName) (\($0.advOdds))" }.joined(separator: "\n")
                                return "ℹ️ Found \(tips.count) tips tied to Telegram Msg ID \(lookUpId):\n\(tipDetails)"
                            }
                        }
                        
                        Button("5. Fetch Race Results Demo...") {
                            isShowingResultsForm = true
                        }
                        .foregroundColor(.orange)
                    }
                    
                    Section("Workflow Utility") {
                        Button("Advance to Next Sequence (+1)") {
                            nextTestMsgId += 1
                            consoleLog = "Advanced target track sequence to \(nextTestMsgId)."
                        }
                        .foregroundColor(.blue)
                        
                        Button("Reset Sequence to 3000") {
                            nextTestMsgId = 3000
                            consoleLog = "Counter reset back to standard test root (3000)."
                        }
                        .foregroundColor(.red)
                    }
                }
                .listStyle(InsetGroupedListStyle())
            }
            .navigationTitle("Railway API Tester")
            // Attaches the presentation sheet view container modal window
            .sheet(isPresented: $isShowingAddTipForm) {
                AddTipFormView(targetTelegramId: nextTestMsgId) { outcomeLog in
                    self.consoleLog = outcomeLog
                }
            }
            .sheet(isPresented: $isShowingResultsForm) {
                FetchResultsFormView { outcomeLog in
                    self.consoleLog = outcomeLog
                }
            }
        }
    }
    
    private func executeTask(_ operation: @escaping () async throws -> String) {
        isLoading = true
        Task {
            do {
                let output = try await operation()
                await MainActor.run {
                    self.consoleLog = output
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.consoleLog = "❌ Error:\n\(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
}


#Preview {
    ContentView()
}
