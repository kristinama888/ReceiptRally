//
//  ContentView.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 11/29/26.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

// ContentView is the app's "front door." It shows no content of its own.
// It asks Firebase one question: "Is someone signed in?" and shows the right screen.
struct ContentView: View {
    @State private var signedIn = false
    @State private var authChecked = false // false until Firebase has answered the first time

    var body: some View {
        Group {
            if !authChecked {
                ProgressView() // a spinner, shown for a moment while Firebase checks
            } else if signedIn {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .task { // .task runs its code when this view appears. Unlike .onAppear, its code is allowed to wait (await).
            // "for await" is a loop that waits. Firebase sends a value right away,
            // then a new value each time someone signs in or signs out.
            for await user in Auth.auth().authStateChanges {
                signedIn = (user != nil) // user is nil when no one is signed in
                authChecked = true
                if let user {
                    createPlayerIfNeeded(for: user)
                }
            }
        }
    }

    // Older accounts were created before Player documents existed, so they have
    // no document in the "users" collection. This checks for one and creates it
    // (named after the part of the email before the @) if it is missing.
    func createPlayerIfNeeded(for user: User) {
        Task {
            do {
                let document = Firestore.firestore().collection("users").document(user.uid)
                let snapshot = try await document.getDocument()
                if !snapshot.exists {
                    let email = user.email ?? ""
                    let name = email.components(separatedBy: "@").first ?? email
                    let player = Player(id: user.uid, name: name)
                    let data = try Firestore.Encoder().encode(player)
                    try await document.setData(data)
                }
            } catch {
                print("😡 ERROR: Could not check or create a Player for \(user.uid). \(error.localizedDescription)")
            }
        }
    }
}

#Preview {
    ContentView()
}
