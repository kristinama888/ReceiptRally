//
//  PurchaseMapView.swift
//  ReceiptRally
//

import SwiftUI
import MapKit
import FirebaseFirestore

struct PurchaseMapView: View {
    @FirestoreQuery(collectionPath: "purchases") private var purchases: [Purchase]
    @State private var cameraPosition: MapCameraPosition = .automatic

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition) {
                ForEach(mappablePurchases) { purchase in
                    Marker(purchase.storeName, coordinate: purchase.coordinate)
                }
            }
            .navigationTitle("Map")
        }
    }

    var mappablePurchases: [Purchase] {
        return purchases.filter { purchase in
            return !(purchase.latitude == 0 && purchase.longitude == 0)
        }
    }
}

#Preview {
    PurchaseMapView()
}
