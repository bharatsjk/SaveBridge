import SwiftUI
typealias LocalState<T> = SwiftUI.State<T>
@main struct Launcher {
    @MainActor static func main() throws {
        let args=CommandLine.arguments
        if args.count >= 2 && args[1]=="--convert" {
            guard (4...5).contains(args.count) else {throw Problem("--convert input.sav output.sav [template.sav]")}
            let hero=try Hero(read(URL(fileURLWithPath:args[2])))
            let cart=args.count==5 ? try Cartridge(read(URL(fileURLWithPath:args[4]))) : Cartridge()
            try cart.export(hero,slot:0).write(to:URL(fileURLWithPath:args[3]),options:.withoutOverwriting)
            print(hero.summary)
        } else {Bridge.main()}
    }
}
struct Bridge:App {
    var body:some Scene {
        Window("SaveBridge",id:"main"){Panel().onAppear{NSApp.activate(ignoringOtherApps:true)}}
            .windowResizability(.contentSize)
    }
}
struct Panel:View {
    @LocalState var source:URL?
    @LocalState var template:URL?
    @LocalState var hero:Hero?
    @LocalState var slot=0
    @LocalState var message=""
    @LocalState var result:URL?
    let folder=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/com.shipofharkinian.soh/Save")
    func load(_ url:URL,_ isSource:Bool){
        result=nil
        do {
            if isSource {hero=try Hero(read(url)); source=url}
            else {_ = try Cartridge(read(url)); template=url}
            message=""
        }catch{message=error.localizedDescription}
    }
    func choose(_ first:Bool){
        let p=NSOpenPanel()
        if first {p.directoryURL=folder}
        if p.runModal() == .OK, let url=p.url {load(url,first)}
    }
    func save(){
        guard let source else{return}
        do {
            let updated=try Hero(read(source))
            hero=updated
            let cart=try template.map{try Cartridge(read($0))} ?? Cartridge()
            let panel=NSSavePanel()
            panel.nameFieldStringValue="Ocarina-Slot-\(slot+1)."+(template?.pathExtension ?? "sav")
            panel.directoryURL=FileManager.default.urls(for:.downloadsDirectory,in:.userDomainMask).first
            guard panel.runModal() == .OK,let url=panel.url else{return}
            let output=cart.export(updated,slot:slot)
            try output.write(to:url,options:.withoutOverwriting)
            guard try read(url)==output else {throw Problem("Could not verify the exported copy.")}
            result=url
            message=""
        }catch{message=error.localizedDescription}
    }
    func row(_ first:Bool)->some View{
        let url=first ? source : template
        return HStack(spacing:14){
            Image(systemName:first ? "sailboat.fill":"gamecontroller.fill").font(.title2).foregroundStyle(.teal).frame(width:32)
            VStack(alignment:.leading,spacing:5){
                Text(url?.lastPathComponent ?? (first ? "Ship of Harkinian":"New N64 save")).font(.headline).lineLimit(1).truncationMode(.middle)
                Text(first ? hero?.summary ?? "Drop a standard .sav here" : template == nil ? "32 KB • Mupen64Plus byte order" : "Delta template • keeps the other slots").foregroundStyle(.secondary)
            }
            Spacer()
            if !first && template != nil {Button("Clear"){template=nil;result=nil;message=""}}
            Button(first ? "Choose…" : "Use template…"){choose(first)}
        }.padding(16).background(.quaternary.opacity(0.55),in:RoundedRectangle(cornerRadius:14))
        .dropDestination(for:URL.self){urls,_ in guard let u=urls.first else{return false};load(u,first);return true}
    }
    var body:some View {
        VStack(alignment:.leading,spacing:16){
            Text("OCARINA OF TIME    /    N64").font(.caption.bold()).tracking(1.8).foregroundStyle(.teal)
            Text("SaveBridge").font(.system(size:34,weight:.bold,design:.rounded))
            Text("Convert a Ship of Harkinian save for Delta.").foregroundStyle(.secondary)
            row(true)
            row(false)
            Picker("Destination",selection:$slot){ForEach(0..<3){i in Text("Slot \(i+1)").tag(i)}}.pickerStyle(.segmented).onChange(of:slot){_,_ in result=nil}
            Text("For best compatibility, use an in-game save exported from Delta as the template. Only the selected slot and its backup change in the new copy.").foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            Divider()
            HStack{
                if !message.isEmpty {Text(message).foregroundStyle(.red).fixedSize(horizontal:false,vertical:true)}
                else if let result {Button("Show in Finder"){NSWorkspace.shared.activateFileViewerSelecting([result])}}
                else {Text("Original files stay untouched.").font(.callout)}
                Spacer()
                Button("Export copy…",action:save).buttonStyle(.borderedProminent).tint(.teal).controlSize(.large).disabled(hero==nil)
            }
        }.padding(28).frame(width:530).onAppear{
            let url=folder.appendingPathComponent("file1.sav")
            if FileManager.default.fileExists(atPath:url.path){load(url,true)}
        }
    }
}
