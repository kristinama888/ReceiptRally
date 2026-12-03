//
//  LoginView.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 11/29/26.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

// A plop-in login screen for email / password sign-in with Firebase Authentication.
// It does not open the next screen itself. ContentView is listening to Firebase and
// switches screens as soon as a sign up or log in succeeds.
struct LoginView: View {
    @State private var name = "" // only used for Sign Up, saved to the "users" collection
    @State private var email = ""
    @State private var password = ""
    @State private var alertMessage = ""
    @State private var alertIsPresented = false

    var body: some View {
        VStack {
            Image("logo") // add an image named "logo" to the Assets catalog
                .resizable()
                .scaledToFit()

            TextField("name", text: $name)
                .autocorrectionDisabled()

            TextField("email", text: $email)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never) // do not capitalize the first letter of an email
                .autocorrectionDisabled()

            SecureField("password (6 or more characters)", text: $password) // a TextField that hides what is typed

            HStack {
                Button("Sign Up") {
                    signUp()
                }
                .disabled(name.isEmpty || email.isEmpty || password.count < 6) // Sign Up also needs a name

                Button("Log In") {
                    logIn()
                }
                .disabled(email.isEmpty || password.count < 6) // Firebase requires at least 6 characters
            }
            .buttonStyle(.glassProminent)
            .padding(.top)
        }
        .textFieldStyle(.roundedBorder)
        .font(.title2)
        .padding()
        .alert(alertMessage, isPresented: $alertIsPresented) { // a pop-up message, shown when alertIsPresented is true
            Button("OK") { }
        }
    }

    func signUp() {
        Task {
            do {
                let result = try await Auth.auth().createUser(withEmail: email, password: password) // creates the account AND signs in
                let player = Player(id: result.user.uid, name: name)
                let data = try Firestore.Encoder().encode(player) // convert the Player struct into fields Firestore can store
                try await Firestore.firestore().collection("users").document(result.user.uid).setData(data)
            } catch {
                print("😡 ERROR: Sign up failed for \(email). \(error.localizedDescription)")
                alertMessage = "Sign up failed. \(error.localizedDescription)"
                alertIsPresented = true
            }
        }
    }

    func logIn() {
        Task {
            do {
                try await Auth.auth().signIn(withEmail: email, password: password)
            } catch {
                print("😡 ERROR: Log in failed for \(email). \(error.localizedDescription)")
                alertMessage = "Log in failed. \(error.localizedDescription)"
                alertIsPresented = true
            }
        }
    }
}

#Preview {
    LoginView()
}
