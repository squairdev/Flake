//
//  flakeApp.swift
//  flake
//
//  Created by Squair on 2026-11-16.
//

import SwiftUI
import UniformTypeIdentifiers

@main
struct flakeApp: App {
    init(){
        print("iOS \(UIDevice.current.systemVersion), Flake v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown")")
        // thanks rooootdev
        let fixMethod = class_getInstanceMethod(UIDocumentPickerViewController.self, #selector(UIDocumentPickerViewController.fix_init(forOpeningContentTypes:asCopy:)))!
        let origMethod = class_getInstanceMethod(UIDocumentPickerViewController.self, #selector(UIDocumentPickerViewController.init(forOpeningContentTypes:asCopy:)))!
        method_exchangeImplementations(origMethod, fixMethod)
        // sees if pb path is stored
        let e = UserDefaults.standard.value(forKey: "com.apple.PosterBoard") as? String ?? "err"
        if (e != "err"){
            Man.shared.pbpath = e
        }else{UserDefaults.standard.removeObject(forKey: "com.apple.PosterBoard")}
        
        guard let docsurl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {return}
        let url = docsurl.appendingPathComponent("Wallpapers", isDirectory: true)
        // makes dir :shrug:
        do{
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        } catch{
            print("[SD] can't make wallpaper dir: \(error.localizedDescription)")
        }
        
        // sees if carrier exists
        Man.shared.isStatus = true
        Man.shared.status = "Loading..."
        Task{
            if let c = UserDefaults.standard.value(forKey: "carrier") as? Data{
                // re sets it bc it regens
                bs_set_carrier(c)
            }else{
                // makes helper
                let curl = docsurl.appendingPathComponent(".Helper-Do-Not-Delete")
                try? FileManager.default.createDirectory(at: curl, withIntermediateDirectories: true)
                
                // sets carrier and makes sure it works
                let res = Blobswap().setCarrier(curl)
                if !res{
                    print("[SC] can't set carrier, this is probably because of the way you installed Flake. try installing with SideStore or LiveContainer.")
                }
            }
        }
        Man.shared.status = "Apply"
        Man.shared.isStatus = false
        Task{
            await Updater.shared.checkUpdates()
        }
    }
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL{url in
                    guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: true),
                          comps.host == "download",
                          let str = comps.queryItems?.first(where:{$0.name == "url"})?.value,
                          let durl = URL(string: str)else{
                        return
                    }

                    let name = durl.deletingPathExtension().lastPathComponent
                    Man.shared.isStatus = true
                    Man.shared.status = "Importing..."
                    Task{
                        let fw = FetchWallpapers()
                        print("[DW] downloading \(name)")
                        _ = await fw.DownloadWallpaper(str, name)
                    }
                    Man.shared.isStatus = false
                    Man.shared.status = "Apply"
                }
        }
    }
}

extension UIDocumentPickerViewController {
    @objc func fix_init(forOpeningContentTypes contentTypes: [UTType], asCopy: Bool) -> UIDocumentPickerViewController {
        return fix_init(forOpeningContentTypes: contentTypes, asCopy: true)
    }
}
