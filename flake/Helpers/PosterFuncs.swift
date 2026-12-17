//
//  pb_funcs.swift
//  flake
//
//  Created by Squair on 2026-11-15.
//

import SwiftUI
import Foundation
import ZIPFoundation
import Combine

public class PosterFuncs: ObservableObject {
    static let shared = PosterFuncs()
    let wf = Blobswap()
    let mgr = Man.shared
    @Published var imports: [imported] = []
    
    // MARK: IW/importwall
    func importwall(_ source: Result<URL, Error>){
        guard let docsurl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {return}
        let url = docsurl.appendingPathComponent("Wallpapers", isDirectory: true)
        
        // prepare for some bullllllshitttt!
        switch source{
        case .success(let file):
            // boo hoo, do u have access
            let access = file.startAccessingSecurityScopedResource()
            defer { if access{file.stopAccessingSecurityScopedResource()}}
            do{
                
                let name = file.deletingPathExtension().lastPathComponent
                // makes temp dir to extract to
                let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
                try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
                defer{ try? FileManager.default.removeItem(at: temp)}
                
                try FileManager.default.unzipItem(at: file, to: temp)
                
                // finds root folder
                let top = try FileManager.default.contentsOfDirectory(at: temp, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
                    .filter {$0.lastPathComponent != "__MACOSX"}
                    .filter {$0.lastPathComponent != ".DS_Store"}
                
                // checks if is mercury (SUPER EVIL HELL) or normal
                if let descdir = top.first(where: {
                    let n = $0.lastPathComponent.lowercased()
                    return n == "descriptors" || n == "descriptor"
                }) {
                    descriptorhelper(url, name, descdir)
                }
                // checks for old apple structure
                else if let cpdir = FileManager.default.enumerator(at: temp, includingPropertiesForKeys: nil)?
                    .compactMap({$0 as? URL})
                    .first(where:{$0.lastPathComponent.lowercased() == "com.apple.wallpaperkit.collectionsposter" && $0.hasDirectoryPath && !$0.pathComponents.contains("__MACOSX")}){
                        let cpcontents = try FileManager.default.contentsOfDirectory(at: cpdir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
                        if let cpdesc = cpcontents.first(where:{
                            let n = $0.lastPathComponent.lowercased()
                            return n == "descriptors" || n == "descriptor"
                        }){descriptorhelper(url, name, cpdesc)}else{
                            print("[IW] can't import wallpaper, no descriptors folder in CollectionsPoster.")
                        }
                    }
                // checks for mp structure
                else if let mpdir = FileManager.default.enumerator(at: temp, includingPropertiesForKeys: nil)?
                    .compactMap({$0 as? URL})
                    .first(where:{$0.lastPathComponent.lowercased() == "com.apple.mercuryposter" && $0.hasDirectoryPath && !$0.pathComponents.contains("__MACOSX")})
                {mercuryhelper(url, name, mpdir)}
                
                else{
                    print("[IW] can't import wallpaper, your wallpaper is most likely misconfigured.")
                }

            } catch{
                print("[IW] can't import wallpaper: \(error.localizedDescription)")
            }
            
        case .failure(let error):
            print("[IW] can't import wallpaper: \(error.localizedDescription)")
        }
        
    }
    
    
    // MARK: MP/mercuryhelper
    func mercuryhelper(_ url: URL, _ name: String, _ containerDir: URL){
        do {
            // find actual MP wallpaper inside all the extra folders
            let enums = FileManager.default.enumerator(at: containerDir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
            var descdir: URL?
            while let fileURL = enums?.nextObject() as? URL {
                if fileURL.lastPathComponent.lowercased() == "descriptors",
                   fileURL.path.contains("com.apple.MercuryPoster") {
                    descdir = fileURL
                    break
                }
            }
            
            guard let descdir = descdir else {
                print("[MP] can't find mercury descriptors directory.")
                return
            }

            // ignores macos slop
            let walldirs = try FileManager.default.contentsOfDirectory(at: descdir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
                .filter {(try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true}
                .filter {$0.lastPathComponent != "__MACOSX"}
                .filter {$0.lastPathComponent != ".DS_Store"}

            // copies over descriptors under new uuid with _MP suffix
            for folder in walldirs {
                // makes parent
                let fold = url.appendingPathComponent("\(name)__\(UUID().uuidString)_MP", isDirectory: true)
                try FileManager.default.createDirectory(at: fold, withIntermediateDirectories: true)
                 
                // moves content into parent with random UUID wrapper
                let final = fold.appendingPathComponent(UUID().uuidString, isDirectory: true)
                try FileManager.default.moveItem(at: folder, to: final)
                refresh()
                print("[MP] imported \(name)")
            }
        } catch {
            print("[MP] can't import mercury descriptor: \(error.localizedDescription)")
        }
    }
    
    
    // MARK: DE/descriptorhelper
    func descriptorhelper(_ url: URL, _ name: String, _ descdir: URL){
        do{
            // ignores macos slop
            let walldirs = try FileManager.default.contentsOfDirectory(at: descdir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
                .filter {(try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true}
                .filter {$0.lastPathComponent != "__MACOSX"}
                .filter {$0.lastPathComponent != ".DS_Store"}

            // copies over descriptors under new uuid
            for folder in walldirs {
                // makes parent
                let fold = url.appendingPathComponent("\(name)__\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: fold, withIntermediateDirectories: true)
                
                // moves content into parent
                let final = fold.appendingPathComponent(UUID().uuidString, isDirectory: true)
                try FileManager.default.moveItem(at: folder, to: final)
                if #available(iOS 27, *){ClownfishFor27(final, name)}
                randomizeWPIds(final)
                refresh()
                print("[DE] imported \(name)")
            }
        }catch{
            print("[DE] can't import descriptor: \(error.localizedDescription)")
        }
    }
    
    
    // MARK: LC/list
    func list() -> [URL]{
        guard let docsurl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {return []}
        let url = docsurl.appendingPathComponent("Wallpapers", isDirectory: true)
        do{
            // finds multiple walls
            let contents = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
            return contents.filter {$0.hasDirectoryPath}
        } catch{
            print("[LC] can't list wallpapers dir: \(error.localizedDescription)")
            return []
        }
    }
    
    
    // MARK: LC/checkimports
    func checkimports() -> Bool{
        var donen = true
        var donem = true
        for wrapper in list() {
            let inner: [URL]
            do{
                let e = wf.findContainer()
                if e == false{
                    print("[LC] can't check imports, failed to find container")
                    return false
                }
                // gets content of wrapper
                inner = try FileManager.default.contentsOfDirectory(
                    at: wrapper,
                    includingPropertiesForKeys: [.isDirectoryKey],
                    options: [.skipsHiddenFiles]
                ).filter {(try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true}
                .filter {$0.lastPathComponent != "__MACOSX"}
                .filter {$0.lastPathComponent != ".DS_Store"}
                if wrapper.lastPathComponent.hasSuffix("_MP"){
                    // its mercuryposter. FileManager.defaultl
                    donen = mercurycopy(inner)
                } else{
                    donem = normalcopy(inner)
                }
            } catch {
                print("[LC] can't list \(wrapper.lastPathComponent): \(error.localizedDescription)")
                return false
            }
        }
        // make sure both succeed
        if donem && donen == true{
            return true
        } else{return false}
    }
    
    
    // MARK: MP/mercurycopy
    func mercurycopy(_ inner: [URL]) -> Bool{
        let full = mgr.pbpath + mgr.mpextension
        let e = wf.getRW(full)
        if e == false{
            print("[MP] can't copy mercury, failed to get rw")
            return false
        }
        let root = URL(fileURLWithPath: full, isDirectory: true)
        
        for folder in inner {
            let target = root.appendingPathComponent(folder.lastPathComponent, isDirectory: true)
            do{
                // delete if exists
                if FileManager.default.fileExists(atPath: target.path) {
                    try FileManager.default.removeItem(at: target)
                }
                // copy
                try FileManager.default.copyItem(at: folder, to: target)
                print("[MP] copied mercury \(folder.lastPathComponent) over")
            } catch{
                print("[MP] can't copy mercury: \(error.localizedDescription)")
                return false
            }
        }
        return true
    }
    
    
    // MARK: DE/normalcopy
    func normalcopy(_ inner: [URL]) -> Bool{
        let full = mgr.pbpath + mgr.pbextension
        let e = wf.getRW(full)
        if e == false{
            print("[DE] can't copy descriptors, failed to get rw")
            return false
        }
        let root = URL(fileURLWithPath: full, isDirectory: true)
        for folder in inner {
            let target = root.appendingPathComponent(folder.lastPathComponent, isDirectory: true)
            do{
                // delete if exists
                if FileManager.default.fileExists(atPath: target.path) {
                    try FileManager.default.removeItem(at: target)
                }
                // copy
                try FileManager.default.copyItem(at: folder, to: target)
                print("[DE] copied \(folder.lastPathComponent) over")
            } catch {
                print("[DE] can't copy descriptor: \(error.localizedDescription)")
                return false
            }
        }
        return true
    }
    
    // MARK: CF/ClownfishFor27
    func ClownfishFor27(_ descrURL: URL, _ name: String){
        let versdir = descrURL.appendingPathComponent("versions", isDirectory: true)
        do{
            let versdirs = try FileManager.default.contentsOfDirectory(at: versdir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
                .filter{$0.hasDirectoryPath}

            for versdir in versdirs{
                let contents = versdir.appendingPathComponent("contents", isDirectory: true)
                guard FileManager.default.fileExists(atPath: contents.path) else{continue}
                let target = contents.appendingPathComponent("7420.Clownfish-393w-852h@3x~iphone.wallpaper")
                
                let items = try FileManager.default.contentsOfDirectory(at: contents, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
                for item in items{
                    let ext = item.pathExtension
                    guard ["wallpaper", "iphone"].contains(ext.lowercased()) else{continue}
                    // rename .wallpaper folder to clownfish so depth is fixed
                    if item.lastPathComponent == target.lastPathComponent{continue}
                    // incase already clownfish
                    if FileManager.default.fileExists(atPath: target.path){
                        print("[CF] \(name) is already clownfish")
                        continue
                    }
                    try FileManager.default.moveItem(at: item, to: target)
                    print("[CF] converted \(name)")
                }
                // need to replace plist value or else no loady :(
                guard FileManager.default.fileExists(atPath: target.path) else{continue}
                let userinfo = contents.appendingPathComponent("com.apple.posterkit.provider.contents.userInfo")
                setPlistValAndWrite(userinfo, key: "wallpaperRepresentingFileName", value: "7420.Clownfish-393w-852h@3x~iphone.wallpaper")
            }
            
        }catch{
            print("[CF] can't convert \(name) to clownfish: \(error.localizedDescription)")
        }
    }
    
    //the following is stolen from lung. thanks!!!
    // MARK: DE/randomizeWPIds
    private func randomizeWPIds(_ descrURL: URL) {
        let id = Int.random(in: 9999...99999)
        var descrFiles: [URL] = []
        if let enumerator = FileManager.default.enumerator(at: descrURL, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
            for case let fileURL as URL in enumerator {
                let fileAtts = try? fileURL.resourceValues(forKeys: [.isRegularFileKey])
                if fileAtts?.isRegularFile ?? false {
                    descrFiles.append(fileURL)
                }
            }
        }
        
        for url in descrFiles {
            switch url.lastPathComponent {
            case "com.apple.posterkit.provider.descriptor.identifier":
                try? String(id).data(using: .utf8)?.write(to: url)
            case "com.apple.posterkit.provider.contents.userInfo":
                setPlistValAndWrite(url, key: "wallpaperRepresentingIdentifier", value: id)
            case "Wallpaper.plist":
                setPlistValAndWrite(url, key: "identifier", value: id)
            default: continue
            }
        }
    }
    
    // MARK: PV/setPlistValAndWrite
    private func setPlistValAndWrite(_ url: URL, key: String, value: Any) {
        do {
            guard let data = FileManager.default.contents(atPath: url.path),
                  var dict = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String : Any] else {
                return
            }
            dict[key] = value
            guard let newData = try? PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0) else {
                return
            }
            try newData.write(to: url)
        } catch {
            print("[PV] failed to update plist: \(error.localizedDescription)")
        }
    }
    // end of stealing from lung
    
    func listimported() -> [imported] {
        guard let docsurl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return [] }
        let url = docsurl.appendingPathComponent("Wallpapers", isDirectory: true)
        do {
            // lists walls
            let urls = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil,options: [.skipsHiddenFiles])
            return urls.map {imported(url: $0)}
        } catch {
            print("[LW] can't list imported wallpapers: \(error.localizedDescription)")
            return []
        }
    }

    func deleteimported(_ item: imported) {
        do {
            // guess...
            try FileManager.default.removeItem(at: item.url)
        } catch {
            print("[LW] can't delete \(item.url.lastPathComponent): \(error.localizedDescription)")
        }
        refresh()
    }

    func refresh() {
        let list = listimported()
        if Thread.isMainThread {
            imports = list
        } else {
            DispatchQueue.main.async { self.imports = list }
        }
    }
}
// annoying
struct imported: Identifiable {
    let url: URL
    var id: URL{url}
    var names: String {
        let name = url.lastPathComponent
        if let e = name.range(of: "__") {
            return String(name[..<e.lowerBound])
        }
        return name
    }
}
