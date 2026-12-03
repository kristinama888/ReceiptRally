//
//  PurchaseMapView.swift
//  ReceiptRally
//

import SwiftUI
import MapKit
import FirebaseFirestore

struct StoreSpending: Identifiable {
    var id: String // the store name, used to group purchases together
    var coordinate: CLLocationCoordinate2D
    var totalAmount: Double
}

struct PurchaseMapView: View {
    @FirestoreQuery(collectionPath: "purchases") private var purchases: [Purchase]
    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition) {
                ForEach(storeSpending) { store in
                    Annotation(store.id, coordinate: store.coordinate) {
                        storeBubble(store)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("My Map of Purchases")
                        .font(.headline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .clipShape(.rect(cornerRadius: 8))
                }
            }
        }
    }

    func storeBubble(_ store: StoreSpending) -> some View {
        return VStack(spacing: 0) {
            Text(store.totalAmount, format: .currency(code: "USD"))
                .font(.caption)
                .bold()
                .foregroundStyle(.black)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white)
                .clipShape(.rect(cornerRadius: 8))
            Image(systemName: "arrowtriangle.down.fill")
                .foregroundStyle(.white)
                .font(.caption2)
                .offset(y: -2)
        }
    }

    var mappablePurchases: [Purchase] {
        return purchases.filter { purchase in
            return !(purchase.latitude == 0 && purchase.longitude == 0)
        }
    }

    var storeSpending: [StoreSpending] {
        var totalsByStore: [String: StoreSpending] = [:]
        for purchase in mappablePurchases {
            var entry = totalsByStore[purchase.storeName] ?? StoreSpending(id: purchase.storeName, coordinate: purchase.coordinate, totalAmount: 0)
            entry.totalAmount += purchase.amount
            totalsByStore[purchase.storeName] = entry
        }
        return Array(totalsByStore.values)
    }
}

#Preview {
    PurchaseMapView()
}
