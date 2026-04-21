//
//  File.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/6/26.
//

import Foundation
import UIKit

class ArchiveViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Archive"
        
    }
    
    @IBAction func yearButtonTapped(_ sender: UIButton) {
        // Get year from button title
        guard let yearString = sender.titleLabel?.text,
              let year = Int(yearString) else { return }
        
        print("View controller: \(self)")
        print("Storyboard: \(String(describing: self.storyboard))")
        // Perform the manual segue
        performSegue(withIdentifier: "showArchiveAR", sender: year)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Verify it's the correct segue
        if segue.identifier == "showArchiveAR" {
            // Get the destination
            let destinationVC = segue.destination as! ArchiveARViewController
            
            // Pass the year
            if let year = sender as? Int {
                destinationVC.year = year
            }
        }
    }
}
