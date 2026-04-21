import Foundation
import FirebaseFirestore

struct Block {
    var id: String
    var blockType: String
    var x: Double
    var y: Double
    var z: Double
    var userId: String
    var userName: String
    var latitude: Double
    var longitude: Double
    var createdAt: Timestamp

    init(
        id: String = UUID().uuidString,
        blockType: String,
        x: Double,
        y: Double,
        z: Double,
        userId: String,
        userName: String,
        latitude: Double,
        longitude: Double,
        createdAt: Timestamp = Timestamp(date: Date())
    ) {
        self.id = id
        self.blockType = blockType
        self.x = x
        self.y = y
        self.z = z
        self.userId = userId
        self.userName = userName
        self.latitude = latitude
        self.longitude = longitude
        self.createdAt = createdAt
    }

    func toDictionary() -> [String: Any] {
        return [
            "id": id,
            "blockType": blockType,
            "x": x,
            "y": y,
            "z": z,
            "userId": userId,
            "userName": userName,
            "latitude": latitude,
            "longitude": longitude,
            "createdAt": createdAt
        ]
    }

    static func fromDictionary(_ data: [String: Any]) -> Block? {
        guard
            let id = data["id"] as? String,
            let blockType = data["blockType"] as? String,
            let x = data["x"] as? Double,
            let y = data["y"] as? Double,
            let z = data["z"] as? Double,
            let userId = data["userId"] as? String,
            let userName = data["userName"] as? String,
            let latitude = data["latitude"] as? Double,
            let longitude = data["longitude"] as? Double,
            let createdAt = data["createdAt"] as? Timestamp
        else {
            return nil
        }

        return Block(
            id: id,
            blockType: blockType,
            x: x,
            y: y,
            z: z,
            userId: userId,
            userName: userName,
            latitude: latitude,
            longitude: longitude,
            createdAt: createdAt
        )
    }
}
