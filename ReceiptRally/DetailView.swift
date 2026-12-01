//
//  DetailView.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 11/29/26.
//

import SwiftUI
import PhotosUI
import MapKit
import FirebaseFirestore
import FirebaseStorage

struct DetailView: View {
    // NOT private, because ListView passes the team in: DetailView(team: team).
    // Team is a struct, so this screen gets its own COPY. Typing in the TextFields changes
    // only the copy. Nothing changes in Firestore until saveData() runs. That is why Cancel works.
    @State var team: Team
    @State private var selectedPhoto: PhotosPickerItem? // Part 5: the photo the user picked
    @State private var isUploading = false // Part 5: true while a photo is on its way to Cloud Storage
    @State private var cameraPosition: MapCameraPosition = .automatic // Part 6: the part of the world the map shows
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView { // with a map and a photo, the screen can be taller than the phone
            VStack(alignment: .leading) {
                Text("Team:")
                    .bold()
                TextField("team name", text: $team.name)
                    .textFieldStyle(.roundedBorder)
                    .padding(.bottom)

                // Part 6: the university comes from a place search, not from typing
                Text("University:")
                    .bold()
                HStack {
                    Text(team.university.isEmpty ? "none yet" : team.university)
                    Spacer()
                    PlaceSearchButton("Find") { place in
                        // This closure runs after the user picks a place. Copy what we need into the team.
                        team.university = place.name
                        team.address = place.address
                        team.latitude = place.latitude
                        team.longitude = place.longitude
                        showOnMap()
                    }
                    .buttonStyle(.glassProminent)
                }
                Text(team.address)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if team.latitude != 0.0 || team.longitude != 0.0 { // only show a map once we have a location
                    Map(position: $cameraPosition) {
                        Marker(team.university, coordinate: team.coordinate)
                    }
                    .frame(height: 200)
                    .clipShape(.rect(cornerRadius: 12))
                    .onAppear {
                        showOnMap()
                    }
                }

                // Part 5: the team photo
                PhotosPicker("Choose Team Photo", selection: $selectedPhoto, matching: .images)
                    .buttonStyle(.glassProminent)
                    .padding(.top)

                if isUploading {
                    ProgressView("Uploading photo…")
                } else if let url = URL(string: team.imageURL) { // URL(string:) is nil when imageURL is ""
                    AsyncImage(url: url) { image in // downloads the image from the web, then shows it
                        image
                            .resizable()
                            .scaledToFit()
                    } placeholder: {
                        ProgressView() // shown while the image downloads
                    }
                    .frame(maxWidth: .infinity)
                    .clipShape(.rect(cornerRadius: 12))
                }
            }
            .font(.title2)
            .padding()
        }
        .navigationBarBackButtonHidden() // we supply our own Cancel and checkmark buttons
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .cancel) {
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) {
                    saveData()
                }
                .disabled(team.name.isEmpty || isUploading)
            }
        }
        .onChange(of: selectedPhoto) { // runs each time the user picks a photo
            saveImage()
        }
    }

    func saveData() {
        Task {
            do {
                let teams = Firestore.firestore().collection("teams")
                var document = teams.document() // a new document with a new, random id (used for a new team)
                if let id = team.id {
                    document = teams.document(id) // this team was saved before, so use its existing document
                }
                let data = try Firestore.Encoder().encode(team) // convert the Team struct into fields Firestore can store
                try await document.setData(data) // send it to Firestore and wait for the server to confirm
                dismiss()
            } catch {
                print("😡 ERROR: Could not save \(team.name). \(error.localizedDescription)")
            }
        }
    }

    // Part 5: upload the picked photo to Cloud Storage, then remember its web address in the team.
    // The address is saved to Firestore later, when the user taps the checkmark.
    func saveImage() {
        guard let selectedPhoto else {
            return // nothing was picked, which is normal, so no error message
        }
        isUploading = true
        Task {
            do {
                guard let data = try await selectedPhoto.loadTransferable(type: Data.self) else {
                    print("😡 ERROR: Could not read the selected photo.")
                    isUploading = false
                    return
                }
                // Each photo gets its own file name inside a "teams" folder in Cloud Storage
                let photoReference = Storage.storage().reference().child("teams/\(UUID().uuidString).jpg")
                let _ = try await photoReference.putDataAsync(data) // upload, and wait until it finishes
                let url = try await photoReference.downloadURL() // ask Storage for the photo's web address
                team.imageURL = url.absoluteString
            } catch {
                print("😡 ERROR: Could not upload the photo. \(error.localizedDescription)")
            }
            isUploading = false
        }
    }

    // Part 6: point the map at the team's university, showing about 750 meters around it
    func showOnMap() {
        cameraPosition = .region(MKCoordinateRegion(center: team.coordinate, latitudinalMeters: 750, longitudinalMeters: 750))
    }
}

#Preview {
    NavigationStack {
        DetailView(team: Team(name: "Baldwin's Bytes", university: "Boston College", address: "140 Commonwealth Ave, Chestnut Hill, MA 02467", latitude: 42.3355488, longitude: -71.1684945))
    }
}
