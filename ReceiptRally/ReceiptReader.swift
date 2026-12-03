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
            if largestAmount == nil || amount > largestAmount! {
                largestAmount = amount
            }
        }
    }
    return largestAmount
}
