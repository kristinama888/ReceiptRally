//
//  Team.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 12/1/26.
//

import Foundation
import CoreLocation
import FirebaseFirestore

// One Team = one "document" in the Firestore collection named "teams".
// It is a struct (SwiftData needed a class; Firestore does not).
// Codable: Swift can convert a Team to and from the fields Firestore stores.
// Identifiable: ForEach can tell teams apart using id.
struct Team: Codable, Identifiable {
    @DocumentID var id: String? // Firestore fills this in with the document's name. It is nil until the team is saved.
    var name = ""
    var university = ""
    var address = ""
    var latitude = 0.0
    var longitude = 0.0
    var imageURL = "" // the web address of the team photo in Cloud Storage ("" = no photo yet)

    // A computed property is not saved to Firestore. Only the stored properties above are.
    var coordinate: CLLocationCoordinate2D { // the type MapKit uses for a point on a map
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
