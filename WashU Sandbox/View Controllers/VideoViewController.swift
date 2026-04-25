//
//  VideoViewController.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/21/26.
//

import Foundation
import UIKit

import AVFoundation

class VideoViewController: UIViewController {
    
    @IBOutlet weak var videoView: UIView!
    
    var player: AVPlayer?
    var playerLayer: AVPlayerLayer?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        
        guard let url = Bundle.main.url(forResource: "demo", withExtension: "mov") else {
            print("Video not found")
            return
        }
        
        let item = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: item)
        
        
        // Play the video on a loop
        NotificationCenter.default.addObserver(
                    self,
                    selector: #selector(loopVideo),
                    name: .AVPlayerItemDidPlayToEndTime,
                    object: item
                )
        
        
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.frame = videoView.bounds
        playerLayer?.videoGravity = .resizeAspectFill
        
        videoView.layer.addSublayer(playerLayer!)
        
        player?.play()
    }
    
    @objc func loopVideo() {
            player?.seek(to: .zero)
            player?.play()
        }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        playerLayer?.frame = videoView.bounds
    }
        
        
}
