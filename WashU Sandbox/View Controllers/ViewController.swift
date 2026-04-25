//
//  ViewController.swift
//  WashU Sandbox
//
//  Created by Zix on 2026/3/22.
//

import UIKit
import Metal
import MetalKit
import ARKit

extension MTKView : RenderDestinationProvider {
}



class ViewController: UIViewController, MTKViewDelegate, ARSessionDelegate {
    
    var session: ARSession!
    var renderer: Renderer!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupTestUser()
        LocationManager.shared.requestLocationAccess()
        listenForSharedBlocks()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
              
                   self.saveTestBlock()
           }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            self.loadAllBlocks()
        }
        
        // Set the view's delegate
        session = ARSession()
        session.delegate = self
        
        // Set the view to use the default device
        if let view = self.view as? MTKView {
            view.device = MTLCreateSystemDefaultDevice()
            view.backgroundColor = UIColor.clear
            view.delegate = self
            
            guard view.device != nil else {
                print("Metal is not supported on this device")
                return
            }
            
            // Configure the renderer to draw to the view
            renderer = Renderer(session: session, metalDevice: view.device!, renderDestination: view)
            
            renderer.drawRectResized(size: view.bounds.size)
        }
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(ViewController.handleTap(gestureRecognize:)))
        view.addGestureRecognizer(tapGesture)
        
   
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Create a session configuration
        let configuration = ARWorldTrackingConfiguration()

        // Run the view's session
        session.run(configuration)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // Pause the view's session
        session.pause()
    }
    
    @objc
    func handleTap(gestureRecognize: UITapGestureRecognizer) {
        // Create anchor using the camera's current position
        if let currentFrame = session.currentFrame {
            
            // Create a transform with a translation of 0.2 meters in front of the camera
            var translation = matrix_identity_float4x4
            translation.columns.3.z = -0.2
            let transform = simd_mul(currentFrame.camera.transform, translation)
            
            // Add a new anchor to the session
            let anchor = ARAnchor(transform: transform)
            session.add(anchor: anchor)
        }
    }
    
    // Called whenever view changes orientation or layout is changed
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        renderer.drawRectResized(size: size)
    }
    
    // Called whenever the view needs to render
    func draw(in view: MTKView) {
        renderer.update()
    }
    
    func session(_ session: ARSession, didFailWithError error: Error) {
        // Present an error message to the user
        
    }
    
    func sessionWasInterrupted(_ session: ARSession) {
        // Inform the user that the session has been interrupted, for example, by presenting an overlay
        
    }
    
    func sessionInterruptionEnded(_ session: ARSession) {
        // Reset tracking and/or remove existing anchors if consistent tracking is required
        
    }
    
    func setupTestUser() {
        if UserDefaults.standard.string(forKey: "testUserId") == nil {
            UserDefaults.standard.set(UUID().uuidString, forKey: "testUserId")
        }

        if UserDefaults.standard.string(forKey: "testUserName") == nil {
            UserDefaults.standard.set("Daniel", forKey: "testUserName")
        }
    }
    
    func saveTestBlock() {
        let userId = UserDefaults.standard.string(forKey: "testUserId") ?? "unknown-user"
        let userName = UserDefaults.standard.string(forKey: "testUserName") ?? "Unknown"

        let latitude = LocationManager.shared.currentLocation?.coordinate.latitude ?? 0.0
        let longitude = LocationManager.shared.currentLocation?.coordinate.longitude ?? 0.0

        let block = Block(
            blockType: "grass",
            x: 1.0,
            y: 0.0,
            z: 2.0,
            userId: userId,
            userName: userName,
            latitude: latitude,
            longitude: longitude
        )

        FirestoreManager.shared.saveBlock(block) { error in
            if let error = error {
                print("Failed to save block: \(error.localizedDescription)")
            } else {
                print("Saved block successfully")
            }
        }
    }
    
    func loadAllBlocks() {
        FirestoreManager.shared.fetchBlocks { blocks in
            print("Fetched \(blocks.count) blocks")

            for block in blocks {
                print("Block type: \(block.blockType)")
                print("Placed by: \(block.userName)")
                print("Position: \(block.x), \(block.y), \(block.z)")
                print("Location: \(block.latitude), \(block.longitude)")
            }
        }
    }
    
    func listenForSharedBlocks() {
        FirestoreManager.shared.listenForBlocks { blocks in
            print("Realtime blocks count: \(blocks.count)")
        }
    }
    
    func saveCurrentBlocksToArchive() {
        FirestoreManager.shared.fetchBlocks { blocks in
            let userId = UserDefaults.standard.string(forKey: "testUserId") ?? "unknown-user"
            let userName = UserDefaults.standard.string(forKey: "testUserName") ?? "Unknown"

            let latitude = LocationManager.shared.currentLocation?.coordinate.latitude ?? 0.0
            let longitude = LocationManager.shared.currentLocation?.coordinate.longitude ?? 0.0

            let blockArray = blocks.map { $0.toDictionary() }

            let archive = Archive(
                title: "Saved Build",
                savedByUserId: userId,
                savedByUserName: userName,
                latitude: latitude,
                longitude: longitude,
                blocks: blockArray
            )

            FirestoreManager.shared.saveArchive(archive) { error in
                if let error = error {
                    print("Failed to save archive: \(error.localizedDescription)")
                } else {
                    print("Archive saved successfully")
                }
            }
        }
    }
    
    func loadArchives() {
        FirestoreManager.shared.fetchArchives { archives in
            print("Fetched \(archives.count) archives")

            for archive in archives {
                let title = archive["title"] as? String ?? "Untitled"
                let userName = archive["savedByUserName"] as? String ?? "Unknown"
                print("Archive: \(title), saved by \(userName)")
            }
        }
    }
}

