import Foundation
import FirebaseFirestore

struct Archive {
    var id: String
    var title: String
    var savedByUserId: String
    var savedByUserName: String
    var latitude: Double
    var longitude: Double
    var savedAt: Timestamp
    var blocks: [[String: Any]]

    init(
        id: String = UUID().uuidString,
        title: String,
        savedByUserId: String,
        savedByUserName: String,
        latitude: Double,
        longitude: Double,
        savedAt: Timestamp = Timestamp(date: Date()),
        blocks: [[String: Any]]
    ) {
        
        self.id = id
        self.title = title
        self.savedByUserId = savedByUserId
        self.savedByUserName = savedByUserName
        self.latitude = latitude
        self.longitude = longitude
        self.savedAt = savedAt
        self.blocks = blocks
    }

    func toDictionary() -> [String: Any] {
        return [
            "id": id,
            "title": title,
            "savedByUserId": savedByUserId,
            "savedByUserName": savedByUserName,
            "latitude": latitude,
            "longitude": longitude,
            "savedAt": savedAt,
            "blocks": blocks
        ]
    }
}
