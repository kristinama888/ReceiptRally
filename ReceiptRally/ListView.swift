//
//  ListView.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 11/29/26.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct ListView: View {
    // The R in CRUD. Fills the array with every document in "teams" and keeps it up to date:
    // when ANY user on ANY device adds, changes, or deletes a team, this list changes by itself.
    @FirestoreQuery(collectionPath: "teams") private var teams: [Team]
    @State private var sheetIsPresented = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(teams) { team in
                    NavigationLink {
                        DetailView(team: team) // tap a row → edit that team
                    } label: {
                        VStack(alignment: .leading) {
                            Text(team.name)
                                .font(.title2)
                            Text(team.university)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            deleteData(team)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Hackathon Teams:")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { // the left side of the bar
                    Button("Sign Out") {
                        signOut()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", systemImage: "plus") {
                        sheetIsPresented = true
                    }
                }
            }
            .sheet(isPresented: $sheetIsPresented) {
                NavigationStack { // a sheet needs its own NavigationStack or its toolbar won't show
                    DetailView(team: Team()) // a brand-new, blank team
                }
            }
        }
    }

    func deleteData(_ team: Team) {
        guard let id = team.id else {
            print("😡 ERROR: Tried to delete a team that has no id.")
            return
        }
        Task {
            do {
                try await Firestore.firestore().collection("teams").document(id).delete()
            } catch {
                print("😡 ERROR: Could not delete \(team.name). \(error.localizedDescription)")
            }
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut() // ContentView is listening, so it switches to LoginView
        } catch {
            print("😡 ERROR: Could not sign out. \(error.localizedDescription)")
        }
    }
}

#Preview {
    ListView()
}
