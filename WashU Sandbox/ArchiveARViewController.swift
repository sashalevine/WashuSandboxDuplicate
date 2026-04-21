//
//  ArchiveARViewController.swift
//  WashU Sandbox
//
//  Created by Zix on 2026/4/20.
//


import UIKit
import ARKit
import SceneKit // Camera view 3D scene stuff
import CoreLocation // Manage location tracking...
import FirebaseFirestore  // Add this

class ArchiveARViewController: UIViewController, ARSCNViewDelegate, CLLocationManagerDelegate {

    @IBOutlet var sceneView: ARSCNView!
    
    @IBOutlet var yearLabel: UILabel!
    
    var year = 2026 // Default year is 2026
    
    let locationManager = CLLocationManager()
    var referenceLocation: CLLocation?  // "Zero point" for the AR world
    var currentHeading: CLLocationDirection = 0
    
    let gridSize: Float = 0.2
    
    lazy var db: Firestore = {
        return Firestore.firestore()
    }()
    
    let worldID = "washu_field"
    
    func loadArchivedBlocks() {
        // Query blocks where timestamp year matches selected year
        
        db.collection("worlds").document(worldID)
          .collection("blocks")
          .whereField("year", isEqualTo: year)  // If you store year
          .getDocuments { [weak self] snapshot, error in
              guard let self = self, let docs = snapshot?.documents else {
                  print("Error loading archive: \(error?.localizedDescription ?? "unknown")")
                  return
              }
              
              // Clear existing blocks firs
              self.clearAllBlocks()
              
              for doc in docs {
                  let data = doc.data()
                  guard let x = data["x"] as? Int,
                        let y = data["y"] as? Int,
                        let z = data["z"] as? Int,
                        let type = data["type"] as? String else { continue }
                  
                  let position = self.gridToAR(x: x, y: y, z: z)
                  self.placeBlock(at: position, blockType: type)
              }
              
              print("Loaded \(docs.count) blocks for year \(self.year)")
          }
    }

    // HELPER: grid to AR position
    func gridToAR(x: Int, y: Int, z: Int) -> SCNVector3 {
        return SCNVector3(
            Float(x) * gridSize,
            Float(y) * gridSize,
            Float(z) * gridSize
        )
    }

    func clearAllBlocks() {
        let blocksToRemove = sceneView.scene.rootNode.childNodes.filter { node in
            node.name?.hasPrefix("block_") == true
        }
        blocksToRemove.forEach { $0.removeFromParentNode() }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()

        yearLabel.text = String(year)
        
        sceneView.delegate = self
        sceneView.scene = SCNScene()
        
        // Setup GPS
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        locationManager.startUpdatingHeading()
        
        // Rendering stuff goes below
        setupLighting()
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
        
        // Place all blocks in archive here
        loadArchivedBlocks()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause() // Saving runtime resource once user exits view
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
    
    func snapToGrid(_ value: Float) -> Float { // Helper for rounding to the nearest grid point
        return round(value / gridSize) * gridSize
    }
    
    func placeBlock(at position: SCNVector3, blockType: String = "bricks") {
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
    }
    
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
