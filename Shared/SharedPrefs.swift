import Foundation

/// Équivalent des SharedPreferences Android « callisthenie ».
/// Stockées dans un App Group pour que le widget puisse lire la séance du jour.
enum SharedPrefs {
    static let groupID: String? = Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String

    static let defaults: UserDefaults = {
        if let id = groupID, let d = UserDefaults(suiteName: id) { return d }
        return .standard
    }()

    static func get(_ key: String) -> String? { defaults.string(forKey: key) }

    static func set(_ key: String, _ value: String?) {
        if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
    }
}
