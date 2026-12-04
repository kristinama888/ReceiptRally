//
//  DetailView.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 11/29/26.
//

import SwiftUI
import PhotosUI
import MapKit
import CoreLocation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

struct DetailView: View {
    // NOT private, because ListView passes the purchase in: DetailView(purchase: purchase).
    // Purchase is a struct, so this screen gets its own COPY. Typing in the TextFields changes
    // only the copy. Nothing changes in Firestore until saveData() runs. That is why Cancel works.
    @State var purchase: Purchase
    @State private var selectedPhoto: PhotosPickerItem? // Part 5: the photo the user picked
    @State private var isUploading = false // Part 5: true while a photo is on its way to Cloud Storage
    @State private var amountWasFilledFromReceipt = false // Part 7: true right after Vision fills the amount
    @State private var noTotalFound = false // Part 7: true when Vision couldn't find a total to fill in
    @State private var noDateFoundOnReceipt = false // Part 7: true when Vision couldn't find a date on the receipt
    @State private var dateFoundOnReceipt = false // Part 7: true when Vision found a date (field still isn't auto-filled)
    @State private var addressWasFilledFromReceipt = false // Part 7: true right after Vision fills the address
    @State private var storeNameWasFilledFromReceipt = false // Part 7: true right after Vision fills the store name
    @State private var cameraPosition: MapCameraPosition = .automatic // Part 6: the part of the world the map shows
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView { // with a map and a photo, the screen can be taller than the phone
            VStack(alignment: .leading) {
                Text("Store:")
                    .bold()
                TextField("store name", text: $purchase.storeName)
                    .textFieldStyle(.roundedBorder)
                    .padding(.bottom)

                if storeNameWasFilledFromReceipt {
                    Text("Filled from receipt, please check it")
                        .font(.caption)
                }

                Text("Amount:")
                    .bold()
                // TextField(_:value:format:) binds straight to a Double using a format style,
                // instead of to a String. .decimalPad shows a number pad that also has a decimal point key,
                // so cents like 12.50 can be typed (.numberPad has no decimal point key).
                TextField("amount", value: $purchase.amount, format: .currency(code: "USD"))
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .padding(.bottom)

                if amountWasFilledFromReceipt {
                    Text("Filled from receipt, please check it")
                        .font(.caption)
                }

                if noTotalFound {
                    Text("No total found, please manually enter total")
                        .font(.caption)
                }

                // displayedComponents: .date hides the time picker, since a purchase only needs a date.
                DatePicker("Date", selection: $purchase.date, displayedComponents: .date)
                    .padding(.bottom)

                if dateFoundOnReceipt {
                    Text("Date found on receipt, please verify")
                        .font(.caption)
                }

                if noDateFoundOnReceipt {
                    Text("Please enter date of purchase manually")
                        .font(.caption)
                }

                // Part 6: the store location comes from a place search, not from typing
                Text("Location:")
                    .bold()
                HStack {
                    Text(purchase.storeAddress.isEmpty ? "none yet" : purchase.storeAddress)
                    Spacer()
                    PlaceSearchButton("Find") { place in
                        // This closure runs after the user picks a place. Copy what we need into the purchase.
                        purchase.storeName = place.name
                        purchase.storeAddress = place.address
                        purchase.latitude = place.latitude
                        purchase.longitude = place.longitude
                        showOnMap()
                    }
                    .buttonStyle(.glassProminent)
                }

                if addressWasFilledFromReceipt {
                    Text("Filled from receipt, please check it")
                        .font(.caption)
                }

                if purchase.latitude != 0.0 || purchase.longitude != 0.0 { // only show a map once we have a location
                    Map(position: $cameraPosition) {
                        Marker(purchase.storeName, coordinate: purchase.coordinate)
                    }
                    .frame(height: 200)
                    .clipShape(.rect(cornerRadius: 12))
                    .onAppear {
                        showOnMap()
                    }
                }

                // Part 5: the receipt photo
                PhotosPicker("Choose Receipt Photo", selection: $selectedPhoto, matching: .images)
                    .buttonStyle(.glassProminent)
                    .padding(.top)

                if isUploading {
                    ProgressView("Uploading photo…")
                } else if let url = URL(string: purchase.imageURL) { // URL(string:) is nil when imageURL is ""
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
                .disabled(purchase.storeName.isEmpty || isUploading)
            }
        }
        .onChange(of: selectedPhoto) { // runs each time the user picks a photo
            saveImage()
        }
    }

    func saveData() {
        Task {
            do {
                let purchases = Firestore.firestore().collection("purchases")
                var document = purchases.document() // a new document with a new, random id (used for a new purchase)
                if let id = purchase.id {
                    document = purchases.document(id) // this purchase was saved before, so use its existing document
                } else {
                    purchase.ownerUID = Auth.auth().currentUser?.uid // only set on a brand-new purchase
                }
                let data = try Firestore.Encoder().encode(purchase) // convert the Purchase struct into fields Firestore can store
                try await document.setData(data) // send it to Firestore and wait for the server to confirm
                dismiss()
            } catch {
                print("😡 ERROR: Could not save \(purchase.storeName). \(error.localizedDescription)")
            }
        }
    }

    // Part 5: upload the picked photo to Cloud Storage, then remember its web address in the purchase.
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
                // Part 7: read the receipt's text with Vision, then fill in the total if we found one
                let lines = await getText(from: data)
                // A new photo was picked: reset any field Vision filled in last time, so a photo
                // with nothing readable doesn't leave behind values read from a different receipt.
                if storeNameWasFilledFromReceipt {
                    purchase.storeName = ""
                    storeNameWasFilledFromReceipt = false
                }
                if amountWasFilledFromReceipt {
                    purchase.amount = 0
                    amountWasFilledFromReceipt = false
                }
                if addressWasFilledFromReceipt {
                    purchase.storeAddress = ""
                    purchase.latitude = 0
                    purchase.longitude = 0
                    addressWasFilledFromReceipt = false
                }
                if dateFoundOnReceipt {
                    purchase.date = Date()
                    dateFoundOnReceipt = false
                }
                if purchase.storeName.isEmpty {
                    if let storeName = findStoreName(in: lines) {
                        purchase.storeName = storeName
                        storeNameWasFilledFromReceipt = true
                    }
                }
                if purchase.amount == 0 {
                    if let total = findTotal(in: lines) {
                        purchase.amount = total
                        amountWasFilledFromReceipt = true
                        noTotalFound = false
                    } else {
                        noTotalFound = true
                    }
                }
                if Calendar.current.isDateInToday(purchase.date) {
                    if let foundDate = findDate(in: lines) {
                        purchase.date = foundDate
                        dateFoundOnReceipt = true
                        noDateFoundOnReceipt = false
                    } else {
                        dateFoundOnReceipt = false
                        noDateFoundOnReceipt = true
                    }
                }
                if purchase.storeAddress.isEmpty {
                    if let address = findAddress(in: lines) {
                        purchase.storeAddress = address
                        addressWasFilledFromReceipt = true
                        do {
                            let placemarks = try await CLGeocoder().geocodeAddressString(address)
                            if let location = placemarks.first?.location {
                                purchase.latitude = location.coordinate.latitude
                                purchase.longitude = location.coordinate.longitude
                                showOnMap()
                            } else {
                                print("😡 ERROR: Geocoding \(address) returned no usable location.")
                            }
                        } catch {
                            print("😡 ERROR: Could not find the map location for \(address). \(error.localizedDescription)")
                        }
                    }
                }
                // Each photo gets its own file name inside a "purchases" folder in Cloud Storage
                let photoReference = Storage.storage().reference().child("purchases/\(UUID().uuidString).jpg")
                let _ = try await photoReference.putDataAsync(data) // upload, and wait until it finishes
                let url = try await photoReference.downloadURL() // ask Storage for the photo's web address
                purchase.imageURL = url.absoluteString
            } catch {
                print("😡 ERROR: Could not upload the photo. \(error.localizedDescription)")
            }
            isUploading = false
        }
    }

    // Part 6: point the map at the purchase's store, showing about 750 meters around it
    func showOnMap() {
        cameraPosition = .region(MKCoordinateRegion(center: purchase.coordinate, latitudinalMeters: 750, longitudinalMeters: 750))
    }
}

#Preview {
    NavigationStack {
        DetailView(purchase: Purchase(storeName: "Trader Joe's", storeAddress: "140 Commonwealth Ave, Chestnut Hill, MA 02467", latitude: 42.3355488, longitude: -71.1684945, amount: 42.50))
    }
}
