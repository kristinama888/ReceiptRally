//
//  Purchase.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 12/1/26.
//

import Foundation
import CoreLocation
import FirebaseFirestore

// One Purchase = one "document" in the Firestore collection named "purchases".
// It is a struct (SwiftData needed a class; Firestore does not).
// Codable: Swift can convert a Purchase to and from the fields Firestore stores.
// Identifiable: ForEach can tell purchases apart using id.
struct Purchase: Codable, Identifiable {
    @DocumentID var id: String? // Firestore fills this in with the document's name. It is nil until the purchase is saved.
    var storeName = ""
    var storeAddress = ""
    var latitude = 0.0
    var longitude = 0.0
    var amount = 0.0
    var date = Date()
    var imageURL = "" // the web address of the receipt photo in Cloud Storage ("" = no photo yet)
    var ownerUID: String? // the uid of the user who saved this purchase ("only the creator may change it")

    // A computed property is not saved to Firestore. Only the stored properties above are.
    var coordinate: CLLocationCoordinate2D { // the type MapKit uses for a point on a map
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
