//
//  ReceiptReader.swift
//  ReceiptRally
//
//  Created by Kristina Ma on 12/3/26.
//

import Foundation
import Vision

// Reads the receipt photo's Data with Vision's on-device text recognition
// and hands back each recognized line of text as a String.
func getText(from data: Data) async -> [String] {
    do {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate // .fast missed text in the Simulator; .accurate read this receipt correctly
        let observations = try await request.perform(on: data)
        return observations.map { observation in
            return observation.transcript
        }
    } catch {
        print("😡 ERROR: Could not read text from the receipt photo. \(error.localizedDescription)")
        return []
    }
}

// Reads the dollar amount out of one line of text, starting at its first "$".
// Returns nil when the line has no "$" or the characters after it aren't a number.
func dollarAmount(in line: String) -> Double? {
    guard let dollarSignIndex = line.firstIndex(of: "$") else {
        return nil
    }
    var numberText = ""
    for character in line[line.index(after: dollarSignIndex)...] {
        if character.isNumber || character == "." {
            numberText += String(character)
        } else {
            break
        }
    }
    return Double(numberText)
}

// Looks through the receipt's lines for the total: a line that says "total" but not
// "subtotal" (checked first, since "subtotal" contains the letters "total" too).
// Falls back to the largest dollar amount on the receipt when no total line is found.
func findTotal(in lines: [String]) -> Double? {
    for line in lines {
        let lowercasedLine = line.lowercased()
        if lowercasedLine.contains("subtotal") {
            continue // not an error - we're skipping this line on purpose
        }
        if lowercasedLine.contains("total") {
            if let amount = dollarAmount(in: line) {
                return amount
            }
        }
    }
    var largestAmount: Double?
    for line in lines {
        if let amount = dollarAmount(in: line) {
            if let currentLargest = largestAmount {
                if amount > currentLargest {
                    largestAmount = amount
                }
            } else {
                largestAmount = amount
            }
        }
    }
    return largestAmount
}

// Turns a token like "12/03/2026" into a real Date using DateComponents and Calendar,
// never DateFormatter. Returns nil when the token isn't month/day/year numbers.
func date(fromSlashSeparated token: String) -> Date? {
    let parts = token.split(separator: "/")
    guard parts.count == 3 else {
        return nil
    }
    guard let month = Int(parts[0]), let day = Int(parts[1]), let year = Int(parts[2]) else {
        return nil
    }
    guard month >= 1 && month <= 12 && day >= 1 && day <= 31 else {
        return nil
    }
    var components = DateComponents()
    components.month = month
    components.day = day
    components.year = year < 100 ? year + 2000 : year // handles a 2-digit year like "26"
    return Calendar.current.date(from: components)
}

// Looks for a simple numeric date like 12/03/2026 anywhere in the receipt's lines.
// Only recognizes digits separated by "/" in MM/DD/YYYY order, so a spelled-out date
// like "December 3, 2026" won't be found - this is not a full date parser.
func findDate(in lines: [String]) -> Date? {
    for line in lines {
        var currentToken = ""
        var tokens: [String] = []
        for character in line {
            if character.isNumber || character == "/" {
                currentToken += String(character)
            } else {
                if !currentToken.isEmpty {
                    tokens.append(currentToken)
                }
                currentToken = ""
            }
        }
        if !currentToken.isEmpty {
            tokens.append(currentToken)
        }
        for token in tokens {
            if let foundDate = date(fromSlashSeparated: token) {
                return foundDate
            }
        }
    }
    return nil
}

// Looks for a postal address anywhere in the receipt's lines using NSDataDetector,
// an Apple class that already knows how addresses are usually formatted.
// Returns nil when no address is found - a normal case, not an error.
func findAddress(in lines: [String]) -> String? {
    let text = lines.joined(separator: "\n")
    do {
        let detector = try NSDataDetector(types: NSTextCheckingResult.CheckingType.address.rawValue)
        let fullRange = NSRange(text.startIndex..., in: text)
        guard let match = detector.firstMatch(in: text, options: [], range: fullRange) else {
            return nil
        }
        guard let range = Range(match.range, in: text) else {
            return nil
        }
        return String(text[range])
    } catch {
        print("😡 ERROR: Could not create the address detector. \(error.localizedDescription)")
        return nil
    }
}

// Receipts print the store name first, so the first non-blank line is used as a guess.
func findStoreName(in lines: [String]) -> String? {
    return lines.first { line in
        return !line.trimmingCharacters(in: .whitespaces).isEmpty
    }
}
