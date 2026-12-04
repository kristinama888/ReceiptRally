//
//  MainTabView.swift
//  ReceiptRally
//

import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            Tab("Leaderboard", systemImage: "trophy") {
                LeaderboardView()
            }
            Tab("My Receipts", systemImage: "list.bullet") {
                ListView()
            }
            Tab("Map", systemImage: "map") {
                PurchaseMapView()
            }
        }
        .tint(.indigo)
    }
}

#Preview {
    MainTabView()
}
