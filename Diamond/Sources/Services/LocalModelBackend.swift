import Foundation

// MARK: - Local Model Backend

enum LocalModelBackend: String, CaseIterable, Sendable {
    case appleNaturalLanguage = "apple-natural-language"
    case coreMLPreferred = "coreml-preferred"
    case gemma4Preferred = "gemma4-preferred"

    static let preferenceKey = "diamond.local-model-backend"

    static var storedPreference: LocalModelBackend {
        get {
            guard
                let value = UserDefaults.standard.string(forKey: preferenceKey),
                let backend = LocalModelBackend(rawValue: value)
            else {
                return .coreMLPreferred
            }

            return backend
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: preferenceKey)
        }
    }

    var displayName: String {
        switch self {
        case .appleNaturalLanguage:
            return "Apple Natural Language"
        case .coreMLPreferred:
            return "Core ML Preferred"
        case .gemma4Preferred:
            return "Gemma 4 Preferred"
        }
    }
}
