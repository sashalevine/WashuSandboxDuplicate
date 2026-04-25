//
//  HomeViewController.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/6/26.
//

import Foundation
import UIKit
import FirebaseAuth

class HomeViewController: UIViewController {
    
    @IBOutlet weak var nameLabel: UILabel!
    
    
    @IBOutlet weak var blockCountLabel: UILabel!
    
    @IBOutlet weak var sessionLabel: UILabel!
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = ""
        
        NotificationCenter.default.addObserver(self, selector: #selector(updateBlockCount), name: NSNotification.Name("blockCountUpdated"), object: nil
           )
        
        //get the user name and display on the home page
        nameLabel.text = "Welcome, " +  (Auth.auth().currentUser?.displayName ?? "there!")
        
        
        let counts = BlockStatsManager.shared.getCounts()
            let total = counts.values.reduce(0, +)
            
            blockCountLabel.text = "Blocks Today: \(total)"
        
        
        let helpButon = UIBarButtonItem(image: UIImage(systemName: "questionmark.circle"), style: .plain, target: self, action: #selector(helpTapped))
        
        navigationItem.rightBarButtonItem = helpButon
        
        let menuButton = UIBarButtonItem(image: UIImage(systemName: "person.circle.fill"), style: .plain, target: self, action: #selector(logoutTapped)
        )
        navigationItem.leftBarButtonItem = menuButton
        
    }
    
    @IBAction func startBuildingTapped(_ sender: UIButton){
        tabBarController?.selectedIndex = 1
    }
    
    
    @objc func helpTapped(_ sender: Any) {
        
        // Only reset onboarding
        UserDefaults.standard.set(false, forKey: "hasSeenOnboarding")
        
        // Get the active window scene
        guard
            let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let window = scene.windows.first
        else { return }
        
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let onboarding = storyboard.instantiateViewController(withIdentifier: "OnboardingViewController")
        
        window.rootViewController = onboarding
        UIView.transition(with: window, duration: 0.4, options: .transitionCrossDissolve, animations: nil)
    }
    
    //logout the user
    
    @objc func logoutTapped(_ sender: Any) {
        try? Auth.auth().signOut()
        
        guard
            let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let window = scene.windows.first
        else { return }
        
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let login = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
        
        window.rootViewController = login
        UIView.transition(with: window, duration: 0.4, options: .transitionCrossDissolve, animations: nil)
    }
    
    
    //update the block count every time you go back to the home page
    @objc func updateBlockCount() {
        let total = BlockStatsManager.shared.getTotalBlocks()
        blockCountLabel.text = "Blocks Today: \(total)"
    }
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    
    //update the session time whenever you go pack to the home page
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        let seconds = SessionManager.shared.getTodaySessionTime()
        
        sessionLabel.text = "Session Today: \(format(seconds))"
    }
    
    func format(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let seconds = Int(seconds) % 60
        return "\(minutes)m \(seconds)s"
    }
}


