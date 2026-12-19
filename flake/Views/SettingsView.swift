//
//  SettingsView.swift
//  flake
//
//  Created by Squair on 2026-11-16.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State public var qf = PosterFuncs()
    @State public var wf = Blobswap()
    @StateObject private var mgr = Man.shared
    var body: some View {
        NavigationStack{
            Form{
                Section(header: Text("Logs")){
                    
                        LogView()
                            .buttonStyle(.plain)
                            .modifier(TerminalPlatter())
                }
                Section(header: Text("Cache Settings")){
                    TextField("PosterBoard Container Path", text: $mgr.pbpath, axis: .vertical).lineLimit(2)
                    
                    Button("Update Path"){
                        mgr.hapticTap()
                        wf.save("com.apple.PosterBoard", mgr.pbpath)
                    }.disabled(mgr.pbpath.isEmpty)
                    
                    Button("Fetch Path"){
                        mgr.hapticTap()
                        _=wf.findContainer(true)
                    }
                }
                Section(header: Text("PosterBoard Settings")){
                    
                    Button("Reset Collections",role: .destructive){
                        mgr.hapticTap()
                        let e = mgr.pbpath + mgr.pbextension
                        let dir = URL(fileURLWithPath: e, isDirectory: true)
                        do{
                            for folders in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil){
                                try FileManager.default.removeItem(at: folders)
                            }
                            print("[RM] reset collections")
                        }catch{
                            print("[RM] can't reset collections: \(error.localizedDescription)")
                        }
                    }.disabled(mgr.pbpath.isEmpty)
                    
                    Button("Reset MercuryPoster",role: .destructive){
                        mgr.hapticTap()
                        let e = mgr.pbpath + mgr.mpextension
                        let dir = URL(fileURLWithPath: e, isDirectory: true)
                        do{
                            for folders in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil){
                                try FileManager.default.removeItem(at: folders)
                            }
                            print("[RM] reset mercury")
                        }catch{
                            print("[RM] can't reset mercury: \(error.localizedDescription)")
                        }
                    }.disabled(mgr.pbpath.isEmpty)
                    
                    Button("Open PosterBoard"){
                        mgr.hapticTap()
                        if let cls = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type,
                           let workspace = cls.perform(NSSelectorFromString("defaultWorkspace"))?.takeUnretainedValue() as? NSObject{
                            _ = workspace.perform(NSSelectorFromString("openApplicationWithBundleID:"), with: "com.apple.PosterBoard")
                           }
                    }
                }
                
                Section(header: Text("Other")){
                    Button("Check for updates"){
                        mgr.hapticTap()
                        Task{await Updater.shared.checkUpdates()}
                    }
                    Button("Clear Imports",role: .destructive){
                        mgr.hapticTap()
                        guard let docsurl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {return}
                        let dir = docsurl.appendingPathComponent("Wallpapers", isDirectory: true)
                        do{
                            for folders in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil){
                                try FileManager.default.removeItem(at: folders)
                            }
                            print("[RM] cleared imports")
                        }catch{
                            print("[RM] can't clear imports: \(error.localizedDescription)")
                        }
                        WorseView().qf.refresh()
                    }
                }
                
                Section(header: Text("Credits")){
                    CreditsView(name: "Squair", url: "https://github.com/squairdev", desc: "Main developer")
                    CreditsView(name: "roooot", url: "https://github.com/rooootdev", desc: "Blobswap exploit, credits UI")
                    CreditsView(name: "jailbreakdotparty", url: "https://github.com/jailbreakdotparty", desc: "Logs, and some Blobswap functions")
                    CreditsView(name: "leminlimez", url: "https://github.com/leminlimez", desc: "A lot of the wallpaper explorer's backend and rendering")
                    CreditsView(name: "SerStars", url: "https://github.com/SerStars", desc: "Wallpaper repo")
                }
            }
                .listStyle(.insetGrouped)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(){
                            dismiss()
                        }label: {
                            Image(systemName: "xmark")
                        }
                    }
                }
                .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView().preferredColorScheme(.dark)
}
