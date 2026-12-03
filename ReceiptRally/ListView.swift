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
    // The R in CRUD. Fills the array with every document in "purchases" and keeps it up to date:
    // when ANY user on ANY device adds, changes, or deletes a purchase, this list changes by itself.
    @FirestoreQuery(collectionPath: "purchases") private var purchases: [Purchase]
    @State private var sheetIsPresented = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(purchases) { purchase in
                    NavigationLink {
                        DetailView(purchase: purchase) // tap a row → edit that purchase
                    } label: {
                        VStack(alignment: .leading) {
                            Text(purchase.storeName)
                                .font(.title2)
                            HStack {
                                Text(purchase.amount, format: .currency(code: "USD"))
                                Spacer()
                                Text(purchase.date.formatted(date: .abbreviated, time: .omitted))
                            }
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            deleteData(purchase)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Purchases")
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
                    DetailView(purchase: Purchase()) // a brand-new, blank purchase
                }
            }
        }
    }

    func deleteData(_ purchase: Purchase) {
        guard let id = purchase.id else {
            print("😡 ERROR: Tried to delete a purchase that has no id.")
            return
        }
        Task {
            do {
                try await Firestore.firestore().collection("purchases").document(id).delete()
            } catch {
                print("😡 ERROR: Could not delete \(purchase.storeName). \(error.localizedDescription)")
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
