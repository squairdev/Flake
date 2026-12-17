//
//  wq_funcs.swift
//  flake
//	
//  Created by Squair on 2026-11-11.
//  getRW and setCarrier are mostly from https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Exploits/BlobswapSwift.swift
//

import SwiftUI
import Foundation

let bs = Blobswap()

class Blobswap {
    @StateObject private var mgr = Man.shared
    func save(_ tostore: String, _ val: String){
        UserDefaults.standard.set(val, forKey: tostore)
        mgr.pbpath = val
        print("[SV] saved pb hash")
    }
    
    func findContainer(_ skipcheck: Bool = false)->Bool{
        let path = "/private/var/mobile/Containers/Data/Application"
        // check if saved :p
        if !skipcheck{
            let e = UserDefaults.standard.value(forKey: "com.apple.PosterBoard") as? String ?? "err"
            if e != "err"{
                return true
            }
        }
        // makes sure u can read it
        _=getRW()
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: path) else{
            print("[LP] can't list Applications, possibly no rw")
            return false
        }
        for name in names{
            // finds dir that has pb structure
            let full = "\(path)/\(name)"
            let wowie = "\(full)/Library/Application Support/PRBPosterExtensionDataStore"
            guard FileManager.default.fileExists(atPath: wowie) else{continue}

            // yay!!!
            print("[LP] found PosterBoard: \(full)")
            save("com.apple.PosterBoard", full)
            return true
        }
        
        print("[LP] PosterBoard container not found")
        return false
    }

    // uhm thanks lung lol,,,
    func getRW(_ path: String = "/private/var/mobile/Containers/Data/Application")->Bool{
        if path.withCString({bs_grant($0)}){
            print("[RW] getting token")
            
            if let res = "com.apple.app-sandbox.read-write".withCString({sandbox_extension_issue_file($0, path, 0)}){
                defer {free(res)}
                print("[RW] got rw")
                return true
            }else{
                print("[RW] got rw")
                return true
            }
        }else{
            print("[RW] can't access Applications. this is probably because of the way you installed Flake. try installing with SideStore or LiveContainer.")
            mgr.hapticSwitch(.error)
            Alertinator.shared.alert(title: "Couldn't setup Flake", body: "A crucial part of Flake failed. This is probably because of the way you installed it. Please use something like SideStore or LiveContainer.")
        }
        return false
    }
    
    func setCarrier(_ url: URL)->Bool{
        do{
            let c = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(c, forKey: "carrier")
            bs_set_carrier(c)
            print("[SC] set carrier")
            return true
        }catch{
            print("[SC] can't set carrier: \(error.localizedDescription)")
            return false
        }
    }
}

#Preview {
    WorseView().preferredColorScheme(.dark)
}
