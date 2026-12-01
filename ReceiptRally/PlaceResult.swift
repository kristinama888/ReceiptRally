//
//  PlaceResult.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 12/1/26.
//

import Foundation

// What PlaceSearchButton hands back after the user picks a place.
struct PlaceResult: Identifiable, Hashable {
    let id: String // Google's Place ID for this place
    let name: String // for example "Boston College"
    let address: String // for example "140 Commonwealth Ave, Chestnut Hill, MA 02467, USA"
    let latitude: Double
    let longitude: Double
}
