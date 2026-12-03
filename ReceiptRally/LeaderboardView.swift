//
//  LeaderboardView.swift
//  ReceiptRally
//

import SwiftUI
import FirebaseFirestore

enum LeaderboardMetric: String, CaseIterable, Identifiable {
    case receiptCount = "Receipts"
    case totalAmount = "Amount Spent"

    var id: String {
        return rawValue
    }
}

enum SortDirection: String, CaseIterable, Identifiable {
    case descending = "Highest First"
    case ascending = "Lowest First"

    var id: String {
        return rawValue
    }
}

struct LeaderboardRow: Identifiable {
    var id: String // the uid
    var name: String
    var receiptCount: Int
    var totalAmount: Double
}

struct LeaderboardView: View {
    @FirestoreQuery(collectionPath: "purchases") private var purchases: [Purchase]
    @FirestoreQuery(collectionPath: "users") private var players: [Player]
    @State private var metric: LeaderboardMetric = .receiptCount
    @State private var sortDirection: SortDirection = .descending

    var body: some View {
        NavigationStack {
            VStack {
                Picker("Sort by", selection: $metric) {
                    ForEach(LeaderboardMetric.allCases) { metric in
                        Text(metric.rawValue).tag(metric)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                Picker("Order", selection: $sortDirection) {
                    ForEach(SortDirection.allCases) { direction in
                        Text(direction.rawValue).tag(direction)
                    }
                }
                .pickerStyle(.menu)

                List {
                    ForEach(Array(rankedRows.enumerated()), id: \.element.id) { index, row in
                        leaderboardRow(row, rank: index + 1)
                            .listRowBackground(backgroundColor(forRank: index + 1))
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Leaderboard")
        }
    }

    func leaderboardRow(_ row: LeaderboardRow, rank: Int) -> some View {
        return HStack {
            Text(rankLabel(for: rank))
                .font(.title2)
                .frame(width: 40)

            VStack(alignment: .leading) {
                Text(row.name)
                    .bold()
                Text("\(row.receiptCount) receipts")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(row.totalAmount, format: .currency(code: "USD"))
                .bold()
        }
    }

    func rankLabel(for rank: Int) -> String {
        switch rank {
        case 1:
            return "🥇"
        case 2:
            return "🥈"
        case 3:
            return "🥉"
        default:
            return "\(rank)"
        }
    }

    func backgroundColor(forRank rank: Int) -> Color? {
        switch rank {
        case 1:
            return Color.yellow.opacity(0.25) // gold
        case 2:
            return Color.gray.opacity(0.25) // silver
        case 3:
            return Color.brown.opacity(0.25) // bronze
        default:
            return nil
        }
    }

    var rankedRows: [LeaderboardRow] {
        var rowsByUID: [String: LeaderboardRow] = [:]
        for purchase in purchases {
            guard let uid = purchase.ownerUID else {
                continue
            }
            let name = players.first(where: { $0.id == uid })?.name ?? "Unknown Player"
            var row = rowsByUID[uid] ?? LeaderboardRow(id: uid, name: name, receiptCount: 0, totalAmount: 0)
            row.receiptCount += 1
            row.totalAmount += purchase.amount
            rowsByUID[uid] = row
        }
        return rowsByUID.values.sorted { first, second in
            let firstValue = metric == .receiptCount ? Double(first.receiptCount) : first.totalAmount
            let secondValue = metric == .receiptCount ? Double(second.receiptCount) : second.totalAmount
            if sortDirection == .descending {
                return firstValue > secondValue
            } else {
                return firstValue < secondValue
            }
        }
    }
}

#Preview {
    LeaderboardView()
}
