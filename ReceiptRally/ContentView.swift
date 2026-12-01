//
//  ContentView.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 11/29/26.
//

import SwiftUI
import FirebaseAuth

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
                ListView() // Part 7 changes this line to MainTabView()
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
            }
        }
    }
}

#Preview {
    ContentView()
}
