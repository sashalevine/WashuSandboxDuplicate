import Foundation
import FirebaseFirestore

class FirestoreManager {
    static let shared = FirestoreManager()
    private let db = Firestore.firestore()

    private init() {}

    func saveBlock(_ block: Block, completion: @escaping (Error?) -> Void) {
        db.collection("blocks").document(block.id).setData(block.toDictionary()) { error in
            completion(error)
        }
    }

    func fetchBlocks(completion: @escaping ([Block]) -> Void) {
        db.collection("blocks").order(by: "createdAt", descending: false).getDocuments { snapshot, error in
            if let error = error {
                print("Error fetching blocks: \(error.localizedDescription)")
                completion([])
                return
            }

            let blocks = snapshot?.documents.compactMap { document in
                Block.fromDictionary(document.data())
            } ?? []

            completion(blocks)
        }
    }

    func listenForBlocks(completion: @escaping ([Block]) -> Void) {
        db.collection("blocks").order(by: "createdAt", descending: false).addSnapshotListener { snapshot, error in
            if let error = error {
                print("Error listening for blocks: \(error.localizedDescription)")
                completion([])
                return
            }

            let blocks = snapshot?.documents.compactMap { document in
                Block.fromDictionary(document.data())
            } ?? []

            completion(blocks)
        }
    }

    func deleteBlock(blockId: String, completion: @escaping (Error?) -> Void) {
        db.collection("blocks").document(blockId).delete { error in
            completion(error)
        }
    }
    
    func saveArchive(_ archive: Archive, completion: @escaping (Error?) -> Void) {
        db.collection("archives").document(archive.id).setData(archive.toDictionary()) { error in
            completion(error)
        }
    }

    func fetchArchives(completion: @escaping ([[String: Any]]) -> Void) {
        db.collection("archives").order(by: "savedAt", descending: true).getDocuments { snapshot, error in
            if let error = error {
                print("Error fetching archives: \(error.localizedDescription)")
                completion([])
                return
            }

            let archives = snapshot?.documents.map { $0.data() } ?? []
            completion(archives)
        }
    }
}
