import Foundation
import SwiftData

@Model
final class Entry {
    var title: String
    var body: String
    var createdAt: Date
    var updatedAt: Date

    init(title: String = "", body: String = "") {
        self.title = title
        self.body = body
        self.createdAt = .now
        self.updatedAt = .now
    }

    var hashtags: [String] {
        let pattern = #/#([A-Za-z0-9_ÁÉÍÓÖŐÚÜŰáéíóöőúüű]+)/#
        let names = body.matches(of: pattern).map { String($0.1) }
        let uniqueNames = Set(names)
        let sortedNames = uniqueNames.sorted {
            $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
        }
        return sortedNames.map { "#\($0)" }
    }
}
