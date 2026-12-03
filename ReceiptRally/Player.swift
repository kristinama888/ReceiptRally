//
//  Player.swift
//  ReceiptRally
//

import Foundation
import FirebaseFirestore

struct Player: Codable, Identifiable {
    @DocumentID var id: String? // the uid of the account this player belongs to
    var name = ""
}
