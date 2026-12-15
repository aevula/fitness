import Foundation

struct ExpectedValues {
    let weight: Decimal?
    let repetitions: Int?

    static func weightForEditing(_ weight: Decimal?, locale: Locale = .current) -> String {
        let separator = locale.decimalSeparator == "," ? "," : "."
        return weight?.description.replacingOccurrences(of: ".", with: separator) ?? ""
    }

    init(weight: String, repetitions: String) throws {
        let weight = weight.trimmingCharacters(in: .whitespacesAndNewlines)
        if weight.isEmpty {
            self.weight = nil
        } else {
            guard weight.range(of: #"^(?:[0-9]+(?:[.,][0-9]*)?|[.,][0-9]+)$"#, options: .regularExpression) != nil,
                  let number = Decimal(
                      string: weight.replacingOccurrences(of: ",", with: "."),
                      locale: Locale(identifier: "en_US_POSIX")
                  ), !number.isNaN else {
                throw ExpectedValuesError.invalidWeight
            }
            self.weight = number
        }

        let repetitions = repetitions.trimmingCharacters(in: .whitespacesAndNewlines)
        if repetitions.isEmpty {
            self.repetitions = nil
        } else {
            guard repetitions.range(of: #"^[0-9]+$"#, options: .regularExpression) != nil,
                  let number = Int(repetitions) else {
                throw ExpectedValuesError.invalidRepetitions
            }
            self.repetitions = number
        }
    }
}

enum ExpectedValuesError: Error {
    case invalidWeight
    case invalidRepetitions
}
