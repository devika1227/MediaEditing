//
//  EditOptionViewController.swift
//  MediaEditing
//
//  Created by Devika on 21/11/2026.
//

import UIKit

class EditOptionViewController: UIViewController {

    var option: ImageEditOption?
    
    override func viewDidLoad() {
        super.viewDidLoad()

    }
    
    @IBAction func EditOptionsButtonAction(_ sender: UIButton) {
        switch sender.tag {
        case 0:
            option = .filter
        case 1:
            option = .crop
        case 2:
            option = .adjustColor
        default: break
        }
        performSegue(withIdentifier: "ToImageEdit", sender: self)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let option, let childVC = segue.destination as? EditViewController {
            childVC.editOption = option
        }
    }
}
