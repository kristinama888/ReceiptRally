//
//  TimeFilter.swift
//  ReceiptRally
//

import Foundation

enum TimeFilter: String, CaseIterable, Identifiable {
    case last7Days = "Last 7 Days"
    case lastMonth = "Last Month"
    case lastYear = "Last Year"
    case allTime = "All Time"

    var id: String {
        return rawValue
    }

    // nil means no cutoff, so every purchase passes the filter
    var cutoffDate: Date? {
        switch self {
        case .last7Days:
            return Calendar.current.date(byAdding: .day, value: -7, to: Date())
        case .lastMonth:
            return Calendar.current.date(byAdding: .month, value: -1, to: Date())
        case .lastYear:
            return Calendar.current.date(byAdding: .year, value: -1, to: Date())
        case .allTime:
            return nil
        }
    }
}
