//
//  ARSceneViewController.swift
//  Created by Zix

import UIKit
import ARKit
import SceneKit // Camera view 3D scene stuff
import CoreLocation // Manage location tracking...
import FirebaseFirestore // Database

class ARSceneViewController: UIViewController, ARSCNViewDelegate, CLLocationManagerDelegate {

    @IBOutlet var sceneView: ARSCNView!
    
    @IBOutlet var blockSelection: UISegmentedControl!
        
    @IBAction func placeTestBlock(_ sender: Any) {
        
        let randomPosition = SCNVector3(
               Float.random(in: -0.2...0.2),
               0,
               Float.random(in: -0.5 ... -0.3)
           )
        placeBlock(at: randomPosition, blockType: currentBlockType)
           
    }
    
    let locationManager = CLLocationManager()
    var referenceLocation: CLLocation?  // "Zero point" for the AR world
    var currentHeading: CLLocationDirection = 0
    
    let gridSize: Float = 0.2 // Tweak to change the size of the individual grid units
    
    lazy var db: Firestore = {
        return Firestore.firestore()
    }()
    
    // MARK: - MUDD FIELD Fixed World Origin (shared by all users)
    let worldOriginGPS = CLLocationCoordinate2D(latitude: 38.6488, longitude: -90.3108) // Accurate?
    let worldOriginAltitude: CLLocationDistance = 0

    let worldID = "washu_field"
    
    private let blockTypes = [
            "dirt",
            "concrete",
            "bricks",
            "planks",
            "sandstone",
            "metal",
            "bush",
            "column_base",
            "column_section",
            "column_capital"
        ]
    
    var currentBlockType: String = "column_base"  // Default block type
    
    override func viewDidLoad() {
        super.viewDidLoad()
        

        sceneView.delegate = self
        sceneView.scene = SCNScene()

        // Setup GPS
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        locationManager.startUpdatingHeading()
        
        setupGestureRecognizers()
    
        // Rendering stuff goes below
        setupLighting()
        
        // Block type selection segment setup
        if let initialIndex = blockTypes.firstIndex(of: currentBlockType) {
            blockSelection.selectedSegmentIndex = initialIndex
        }
        
//        preloadBlocks()
        
        loadBlocksFromFirebase()
        

        print("Counts:", BlockStatsManager.shared.getCounts())
        
    }
    
    func clearAllBlocks() {
        let blocksToRemove = sceneView.scene.rootNode.childNodes.filter { isBlockNode($0) }
        blocksToRemove.forEach { $0.removeFromParentNode() }
    }
    
    // MARK: - Firebase Operations
        
    func saveBlockToFirebase(_ node: SCNNode, blockType: String) {
        let grid = arToGrid(node.position)
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: Date())
        
        let data: [String: Any] = [
            "x": grid.x,
            "y": grid.y,
            "z": grid.z,
            "type": blockType,
            "year": currentYear,
            "timestamp": Timestamp(date: Date())
        ]
        
        let docID = "\(grid.x)_\(grid.y)_\(grid.z)"
        
        db.collection("worlds").document(worldID)
          .collection("blocks").document(docID)
          .setData(data) { error in
              if let error = error {
                  print("Error saving: \(error)")
              } else {
                  print("Block saved at grid [\(grid.x), \(grid.y), \(grid.z)]")
              }
          }
    }
    
    func loadBlocksFromFirebase() {
        db.collection("worlds").document(worldID)
          .collection("blocks")
          .addSnapshotListener { [weak self] snapshot, error in
              // This fires automatically when:
              // - First connected
              // - Any block is added/deleted/modified by ANY user
              guard let self = self, let docs = snapshot?.documents else { return }
              
            // Clear existing blocks
            self.clearAllBlocks()
            
            for doc in docs {
                let data = doc.data()
                guard let x = data["x"] as? Int,
                      let y = data["y"] as? Int,
                      let z = data["z"] as? Int,
                      let type = data["type"] as? String else { continue }
                
                let position = self.gridToAR(x: x, y: y, z: z)
                self.placeBlock(at: position, blockType: type, fromFirebase: true)
            }
        }
    }
    
    func deleteBlockFromFirebase(_ node: SCNNode) {
        let grid = arToGrid(node.position)
        let docID = "\(grid.x)_\(grid.y)_\(grid.z)"
        
        db.collection("worlds").document(worldID)
          .collection("blocks").document(docID)
          .delete { error in
              if (error != nil) {
                  print("Error deleting: \(error)")
              }
          }
    }
        
    // MARK: - Coordinate Conversion (Client Side Only)
        
    // Convert AR position to grid coordinates
    func arToGrid(_ position: SCNVector3) -> (x: Int, y: Int, z: Int) {
        return (
            Int(round(position.x / gridSize)),
            Int(round(position.y / gridSize)),
            Int(round(position.z / gridSize))
        )
    }
    
    // Convert grid coordinates to AR world position (meters from field origin)
    func gridToAR(x: Int, y: Int, z: Int) -> SCNVector3 {
        return SCNVector3(
            Float(x) * gridSize,
            Float(y) * gridSize,
            Float(z) * gridSize
        )
    }
    
    // Convert grid to GPS (for display/debug)
    func gridToGPS(x: Int, z: Int) -> CLLocationCoordinate2D {
        let metersPerLat = 111320.0
        let metersPerLon = 111320.0 * cos(worldOriginGPS.latitude * .pi / 180.0)
        
        let latOffset = Double(z) * Double(gridSize) / metersPerLat
        let lonOffset = Double(x) * Double(gridSize) / metersPerLon
        
        return CLLocationCoordinate2D(
            latitude: worldOriginGPS.latitude + latOffset,
            longitude: worldOriginGPS.longitude + lonOffset
        )
    }
    
    // Convert GPS to grid (for placing at known real-world locations)
    func gpsToGrid(latitude: CLLocationDegrees, longitude: CLLocationDegrees) -> (x: Int, z: Int) {
        let metersPerLat = 111320.0
        let metersPerLon = 111320.0 * cos(worldOriginGPS.latitude * .pi / 180.0)
        
        let latDiff = latitude - worldOriginGPS.latitude
        let lonDiff = longitude - worldOriginGPS.longitude
        
        let z = Int(round((latDiff * metersPerLat) / Double(gridSize)))
        let x = Int(round((lonDiff * metersPerLon) / Double(gridSize)))
        
        return (x, z)
    }

    
    // MARK: - Interactions
    @IBAction func blockTypeChanged(_ sender: UISegmentedControl) {
        let selectedIndex = sender.selectedSegmentIndex
                
        // Bounds check
        guard selectedIndex >= 0 && selectedIndex < blockTypes.count else { return }
        
        // Update currentBlockType
        currentBlockType = blockTypes[selectedIndex]
        
        print("Selected block type: \(currentBlockType)") // For debugging
    }
    
    func setupGestureRecognizers(){

        // Tap gesture (to place blocks)
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        sceneView.addGestureRecognizer(tapGesture)
        
        // Long press gesture (to delete blocks)
        let longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress))
        longPressGesture.minimumPressDuration = 0.5 // Duration required for effect
        sceneView.addGestureRecognizer(longPressGesture)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal]
        
        // Aligns AR Z-axis with True North, X-axis with East
        // This is to make sure AR world is aligned with geographic longitude and latitude.
        config.worldAlignment = .gravityAndHeading

        // Launch the AR scene
        sceneView.session.run(config)
        SessionManager.shared.startSession()

        
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause() // Saving runtime resource once user exits view
        
        SessionManager.shared.endSession()
    }
    
    // CLLocationManagerDelegate methods
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Set reference point on first lock
        if referenceLocation == nil {
            referenceLocation = locations.first
            print("GPS Reference set at: \(locations.first!.coordinate)")
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        currentHeading = newHeading.trueHeading
    }
    
    

    // MARK: - Handling interactions specifics
    // Tap to place blocks handler
    @objc func handleTap(sender: UITapGestureRecognizer) {
        let location = sender.location(in: sceneView)
        
        // Try to hit an existing block first
        let hitResults = sceneView.hitTest(location, options: [
            .rootNode: sceneView.scene.rootNode,
            .ignoreHiddenNodes: true,
            .backFaceCulling: false
        ])
        
        // Look for block containers
        if let blockHit = hitResults.first(where: { isBlockNode($0.node) }) {
            let containerNode = getBlockContainer(blockHit.node)
            let basePosition = containerNode.position
            let normal = blockHit.worldNormal
            
            // Round the normal
            let nx = round(normal.x)
            let ny = round(normal.y)
            let nz = round(normal.z)
            
            // Place new block adjacent to the hit face
            let newPosition = SCNVector3(
                basePosition.x + Float(nx) * gridSize,
                basePosition.y + Float(ny) * gridSize,
                basePosition.z + Float(nz) * gridSize
            )
            
            placeBlock(at: newPosition, blockType: currentBlockType)
            
        } else { // Didn't hit a block - just place on ground
            if let query = sceneView.raycastQuery(from: location,
                                                 allowing: .estimatedPlane,
                                                 alignment: .horizontal) {
                let results = sceneView.session.raycast(query)
                
                if let result = results.first {
                    let x = snapToGrid(result.worldTransform.columns.3.x)
                    let y = snapToGrid(result.worldTransform.columns.3.y) + (gridSize / 2)
                    let z = snapToGrid(result.worldTransform.columns.3.z)
                    
                    placeBlock(at: SCNVector3(x, y, z), blockType: currentBlockType)
                }
            }
        }
    }
    
    // Long press to delete blocks handler
    @objc func handleLongPress(sender: UILongPressGestureRecognizer) {
        guard sender.state == .began else { return }
        
        let location = sender.location(in: sceneView)
        
        let hitResults = sceneView.hitTest(location, options: [
            .rootNode: sceneView.scene.rootNode,
            .ignoreHiddenNodes: true
        ])
        
        if let blockHit = hitResults.first(where: { isBlockNode($0.node) }) {
            let containerNode = getBlockContainer(blockHit.node)
            
            let feedback = UIImpactFeedbackGenerator(style: .heavy)
            feedback.impactOccurred()
            
            let scaleAction = SCNAction.scale(to: 0.1, duration: 0.1)
            let fadeAction = SCNAction.fadeOut(duration: 0.1)
            let group = SCNAction.group([scaleAction, fadeAction])
            
            deleteBlockFromFirebase(containerNode)
            
            containerNode.runAction(group) {
                containerNode.removeFromParentNode()
            }
        }
    }
    
    func snapToGrid(_ value: Float) -> Float { // Helper for rounding to the nearest grid point
        return round(value / gridSize) * gridSize
    }
    
    func placeBlock(at position: SCNVector3, blockType: String = "bricks", fromFirebase: Bool = false) {
        // Create container node that will hold both the invisible box and the visual model
        let containerNode = SCNNode()
        containerNode.position = position
        containerNode.name = "block_\(blockType)_\(UUID().uuidString)"
        
        // 1. Create invisible box for hit detection and logic
        let hitBox = SCNBox(width: CGFloat(gridSize), height: CGFloat(gridSize), length: CGFloat(gridSize), chamferRadius: 0)
        let hitNode = SCNNode(geometry: hitBox)
        
        // Make it invisible but still detectable by hit tests
        hitNode.geometry?.firstMaterial?.transparency = 0
        hitNode.geometry?.firstMaterial?.isDoubleSided = false
        hitNode.geometry?.firstMaterial?.diffuse.contents = UIColor.clear
        hitNode.geometry?.firstMaterial?.lightingModel = .constant  // No shadows
        
        containerNode.addChildNode(hitNode)
        
        // 2. Load and add the visual .scn model
        if let scenePath = Bundle.main.path(forResource: blockType, ofType: "scn") {
            let referenceURL = URL(fileURLWithPath: scenePath)
            if let visualNode = try? SCNReferenceNode(url: referenceURL) {
                visualNode.load()
                
                // Scale the visual model to fit the box
                let scale = gridSize / 1.0  // Adjust 1.0 to your model's native size
                visualNode.scale = SCNVector3(scale, scale, scale)
                
                // Center the visual model within the box
                // You might need to adjust this based on your model's pivot point
                visualNode.position = SCNVector3(0, 0, 0)
                
                containerNode.addChildNode(visualNode)
            } else {
                print("Failed to load \(blockType).scn")
                // Fallback: make the box visible
                hitNode.geometry?.firstMaterial?.transparency = 1.0
                hitNode.geometry?.firstMaterial?.diffuse.contents = UIColor.brown
            }
        } else {
            print("Couldn't find \(blockType).scn in bundle")
            // Fallback: make the box visible
            hitNode.geometry?.firstMaterial?.transparency = 1.0
            hitNode.geometry?.firstMaterial?.diffuse.contents = UIColor.brown
        }
        
        sceneView.scene.rootNode.addChildNode(containerNode)
        
        // Save to firebase
        if !fromFirebase {
            saveBlockToFirebase(containerNode, blockType: blockType)
            BlockStatsManager.shared.incrementBlock(type: blockType)
               
            NotificationCenter.default.post(
                    name: NSNotification.Name("blockCountUpdated"),
                    object: nil
                )
        }
    }
    
    // Helper method to check if a node is a block container
    func isBlockNode(_ node: SCNNode) -> Bool {
        // Check if the node itself is a container
        if node.name?.hasPrefix("block_") == true {
            return true
        }
        // Check if parent is a container (for when we hit the visual model)
        if let parent = node.parent, parent.name?.hasPrefix("block_") == true {
            return true
        }
        return false
    }

    // Helper to get the container node of a block
    func getBlockContainer(_ node: SCNNode) -> SCNNode {
        if node.name?.hasPrefix("block_") == true {
            return node
        }
        if let parent = node.parent, parent.name?.hasPrefix("block_") == true {
            return parent
        }
        return node
    }
    
    
    // May be useful for further implementation
//    func placeBlockAtGPSCoordinate(latitude: CLLocationDegrees,
//                                   longitude: CLLocationDegrees,
//                                   altitude: CLLocationDistance = 0) {
//        guard let ref = referenceLocation else {
//            print("Waiting for GPS lock...")
//            return
//        }
//
//        // Convert lat/lon differences to meters
//        let latDiff = latitude - ref.coordinate.latitude
//        let lonDiff = longitude - ref.coordinate.longitude
//
//        // Approximate conversion (1° lat ≈ 111km, 1° lon varies by latitude)
//        let metersPerLat = 111320.0
//        let metersPerLon = 111320.0 * cos(ref.coordinate.latitude * .pi / 180.0)
//
//        // ARKit coords: +X = East, +Z = North (with .gravityAndHeading)
//        let x = lonDiff * metersPerLon  // East-West offset
//        let z = latDiff * metersPerLat  // North-South offset
//        let y = altitude - ref.altitude // Height offset
//
//        let position = SCNVector3(Float(x), Float(y), Float(z))
//
//        // Snap to your grid (now aligned with cardinal directions!)
//        let snappedX = snapToGrid(Float(x))
//        let snappedZ = snapToGrid(Float(z))
//        let snappedY = snapToGrid(Float(y))
//
//        placeBlock(at: SCNVector3(snappedX, snappedY, snappedZ))
//    }
    
    // MARK: Rendering stuff (put last because not critical functions but to ensure user friendliness and aesthetical work)
    func setupLighting() {
        // Ambient light (fills shadows so they're not pitch black)
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.intensity = 800  // 0-1000 scale, soft fill
        ambientLight.color = UIColor.white
        
        let ambientNode = SCNNode()
        ambientNode.light = ambientLight
        sceneView.scene.rootNode.addChildNode(ambientNode)
        
        // Directional light (the "sun" - creates the shading on faces)
        let directionalLight = SCNLight()
        directionalLight.type = .directional
        directionalLight.intensity = 1000
        directionalLight.color = UIColor.white
        directionalLight.castsShadow = true  // Blocks cast shadows on each other
        
        // Position the light coming from corner (creates nice face contrast)
        let sunNode = SCNNode()
        sunNode.light = directionalLight
        sunNode.position = SCNVector3(5, 10, 5)
        sunNode.look(at: SCNVector3(0, 0, 0))  // Point at center
        
        sceneView.scene.rootNode.addChildNode(sunNode)
        
        // SceneKit setting: enable default lighting camera (optional backup)
        sceneView.autoenablesDefaultLighting = false  // Since we already created our lighting, we don't need this for now
    }
    
}
