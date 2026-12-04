# Receipt Rally

**Spend less. Prove it.**

Receipt Rally is a social spending challenge for iOS. Friends log purchases with a photo of the receipt, and a live leaderboard ranks everyone by total spend, with a toggle for lowest or highest first. Apple's on-device Vision framework reads the receipt photo and pre-fills the total, so the amounts come from real receipts. Built as my final project for BZAN2165 at Boston College.

## Demo Video

Demo Video: https://youtube.com/shorts/bKtguLLKBiU?feature=share

## Screenshots

<img width="301.5" height="606.5" alt="Screenshot iPhone 18 Pro 12-03-2026 at 10 52 44 PM" src="https://github.com/user-attachments/assets/eb432d71-41a1-4216-a7a1-3947ca36dcd8" />
<img width="301.5" height="606.5" alt="Screenshot iPhone 18 Pro 12-03-2026 at 10 52 49 PM" src="https://github.com/user-attachments/assets/20890fe8-b4c0-49fe-b3ed-919986f10a57" />
<img width="301.5" height="606.5" alt="Screenshot iPhone 18 Pro 12-03-2026 at 10 53 06 PM" src="https://github.com/user-attachments/assets/b83a0fef-ccff-4a02-bd5a-8641888d5080" />
<img width="301.5" height="606.5" alt="Screenshot iPhone 18 Pro 12-03-2026 at 10 53 16 PM" src="https://github.com/user-attachments/assets/0c4889bd-feec-4ac6-90d5-b6dd48cf9cbe" />
<img width="301.5" height="606.5" alt="Screenshot iPhone 18 Pro 12-03-2026 at 10 53 30 PM" src="https://github.com/user-attachments/assets/69f1cd0c-f962-4108-a42a-91c42f9e296b" />

## Features

- **Accounts:** email and password sign-up and login, with a name textbox for display name
- **Live leaderboard:** ranks all players by total spend and receipt count, with a highest-first / lowest-first toggle and a time-period filter. Updates in real time as anyone adds a receipt.
- **Receipt capture:** attach a receipt photo, and Vision reads the text and fills in the total (still editable, so you can correct it if Vision is wrong)
- **Store lookup:** picks the store with Google Places search, which saves its name, address, and coordinates
- **My Receipts:** a live list of your purchases with add, edit, and swipe-to-delete
- **Spending map:** your purchases grouped by store, with the total spent at each location

## Technologies Used

- **SwiftUI** with a `TabView` (Leaderboard, My Receipts, Map)
- **Firebase Authentication** (email/password)
- **Cloud Firestore** (live data with `@FirestoreQuery`)
- **Firebase Cloud Storage** (receipt photos)
- **Vision framework** (on-device text recognition with `RecognizeTextRequest`) to read receipt totals
- **Google Places API (New)** with the GooglePlacesSwift package
- **Apple MapKit** (custom map markers and clustering by store)
- **PhotosPicker** (PhotosUI)
- **Swift concurrency** (`async` / `await`)

## How the Receipt Scanning Works

When a photo is picked, Vision recognizes every line of text on the receipt. The app looks for a line containing "total" (ignoring "subtotal") and reads the dollar amount. If none is found, it falls back to the largest dollar amount on the receipt. The result is only used when the amount field is still empty, and you can always edit it.

**Accuracy notes:** it was very reliable on screenshots and digital receipts. Photos of paper receipts mostly worked, but poor lighting or blurry images could affect how well Vision could read them.

## Built With AI

I built this app with Claude (Claude in Xcode and claude.ai), guided by an `AGENTS.md` file and plan mode so I could review each change before it was written. See my AI-use video: _insert finished video here_.

## Running It Yourself

This project needs its own Firebase project and Google Places key, which are not included in this repo.

1. Create a Firebase project, add an iOS app, and put its `GoogleService-Info.plist` in the app folder.
2. Turn on Email/Password sign-in, create a Firestore database and Cloud Storage, and publish rules that require sign-in.
3. Enable the Places API (New) in Google Cloud and create an API key.
4. Create `Secrets.swift` with `enum Secrets { static let googleMapsAPIKey = "YOUR_KEY" }`.

Both `GoogleService-Info.plist` and `Secrets.swift` are listed in `.gitignore`.

## Ideas for Next Steps

- Itemized line items from each receipt, with ability to add pictures of items from purchase
- Private friend groups and challenges, with QR code invites
- Spending charts over time

## Contact

**Kristina Ma**, Boston College
[LinkedIn](https://www.linkedin.com/in/kristina-c-ma/)
