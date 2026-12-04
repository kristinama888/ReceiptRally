//
//  PurchaseMapView.swift
//  ReceiptRally
//

import SwiftUI
import MapKit
import FirebaseAuth
import FirebaseFirestore

struct StoreSpending: Identifiable {
    var id: String // the store name, used to group purchases together
    var coordinate: CLLocationCoordinate2D
    var totalAmount: Double
}

struct StoreCluster: Identifiable {
    var id: String // the merged store names, sorted and joined — stable across recomputations
    var coordinate: CLLocationCoordinate2D
    var totalAmount: Double
}

struct PurchaseMapView: View {
    @FirestoreQuery(collectionPath: "purchases", predicates: [.whereField("ownerUID", isEqualTo: Auth.auth().currentUser?.uid ?? "")]) private var purchases: [Purchase]
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var visibleRegion: MKCoordinateRegion? // the part of the map currently on screen

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition) {
                ForEach(storeClusters) { cluster in
                    Annotation(cluster.totalAmount.formatted(.currency(code: "USD")), coordinate: cluster.coordinate) {
                        storeBubble(cluster)
                    }
                }
                .annotationTitles(.hidden) // the title above is for VoiceOver only; the price is already inside storeBubble
            }
            .onMapCameraChange(frequency: .onEnd) { context in
                visibleRegion = context.region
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

    func storeBubble(_ cluster: StoreCluster) -> some View {
        return VStack(spacing: 0) {
            Text(cluster.totalAmount, format: .currency(code: "USD"))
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
            // Group by name AND rounded coordinate, so two different locations sharing a store
            // name (like two different Starbucks) get their own bubble instead of merging.
            let roundedLatitude = (purchase.latitude * 10000).rounded() / 10000
            let roundedLongitude = (purchase.longitude * 10000).rounded() / 10000
            let key = "\(purchase.storeName)|\(roundedLatitude)|\(roundedLongitude)"
            var entry = totalsByStore[key] ?? StoreSpending(id: key, coordinate: purchase.coordinate, totalAmount: 0)
            entry.totalAmount += purchase.amount
            totalsByStore[key] = entry
        }
        return Array(totalsByStore.values)
    }

    var storeClusters: [StoreCluster] {
        var clusters = storeSpending.map { store in
            return StoreCluster(id: store.id, coordinate: store.coordinate, totalAmount: store.totalAmount)
        }
        guard let span = visibleRegion?.span else {
            return clusters // the map hasn't reported its zoom level yet, so show one bubble per store
        }
        let mergeDistance = max(span.latitudeDelta, span.longitudeDelta) * 0.06 // about one bubble-width on screen
        while let pair = firstMergeablePair(in: clusters, within: mergeDistance) {
            let first = clusters[pair.0]
            let second = clusters[pair.1]
            let mergedCoordinate = CLLocationCoordinate2D(
                latitude: (first.coordinate.latitude + second.coordinate.latitude) / 2,
                longitude: (first.coordinate.longitude + second.coordinate.longitude) / 2
            )
            let mergedID = [first.id, second.id].sorted().joined(separator: "+")
            clusters[pair.0] = StoreCluster(id: mergedID, coordinate: mergedCoordinate, totalAmount: first.totalAmount + second.totalAmount)
            clusters.remove(at: pair.1)
        }
        return clusters
    }

    // Finds the first two clusters closer together than mergeDistance, so storeClusters can combine them.
    func firstMergeablePair(in clusters: [StoreCluster], within mergeDistance: Double) -> (Int, Int)? {
        for i in clusters.indices {
            for j in clusters.indices where j > i {
                let latDifference = clusters[i].coordinate.latitude - clusters[j].coordinate.latitude
                let lonDifference = clusters[i].coordinate.longitude - clusters[j].coordinate.longitude
                let distance = (latDifference * latDifference + lonDifference * lonDifference).squareRoot()
                if distance < mergeDistance {
                    return (i, j)
                }
            }
        }
        return nil
    }
}

#Preview {
    PurchaseMapView()
}
