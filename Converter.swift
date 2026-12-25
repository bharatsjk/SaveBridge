import Foundation
typealias Object = [String:Any]
struct Problem: LocalizedError {
    let message:String
    init(_ text:String){message=text}
    var errorDescription:String? {message}
}
func read(_ url:URL)throws -> Data {
    guard let size = try url.resourceValues(forKeys:[.fileSizeKey]).fileSize, size <= 4000000 else {throw Problem("Choose a small in-game save. ROMs and save states aren't supported.")}
    return try Data(contentsOf:url)
}
struct Hero {
    var bytes = [UInt8](repeating:0,count:0x1450)
    var summary = ""
    init(_ data:Data)throws {
        guard let root = try JSONSerialization.jsonObject(with:data) as? Object,
              let sections = root["sections"] as? Object, let base = sections["base"] as? Object,
              let b = base["data"] as? Object, let inv = b["inventory"] as? Object,
              let version = base["version"] as? Int, [3,4].contains(version) else {throw Problem("Choose a Ship of Harkinian v3 or v4 JSON save.")}
        guard (root["fileType"] as? Int ?? 0)==0, b["isMasterQuest"] as? Bool == false, sections["randomizer"] == nil else {throw Problem("Only standard Ocarina of Time saves are supported.")}
        func put(_ o:Int,_ n:Int,_ v:Int) throws {
            guard v >= -(1 << (8*n-1)), v < (1 << (8*n)) else {throw Problem("Value outside N64 range at offset \(o).")}
            for i in 0..<n {bytes[o+n-i-1] = UInt8(truncatingIfNeeded:v >> (8*i))}
        }
        func fields(_ d:Object?,_ o:Int,_ n:Int,_ keys:String)throws {
            for (i,k) in keys.split(separator:" ").enumerated(){
                guard let v=d?[String(k)] as? Int else {throw Problem("Missing number in save • \(k)")}
                try put(o+i*n,n,v)
            }
        }
        func array(_ d:Object,_ key:String,_ offset:Int,_ count:Int,_ width:Int=1)throws{
            guard let a=d[key] as? [Int],a.count>=count else {throw Problem("Incomplete array • \(key)")}
            for i in 0..<count {try put(offset+i*width,width,a[i])}
        }
        try fields(b,0,4,"entranceIndex linkAge cutsceneIndex")
        try fields(b,12,2,"dayTime")
        try fields(b,16,4,"nightFlag totalDays bgsDayCount")
        bytes.replaceSubrange(28..<34,with:"ZELDAZ".utf8)
        try fields(b,34,2,"deaths")
        try array(b,"playerName",36,8)
        if version==3 {
            for i in 36..<44 {
                let c=bytes[i]
                if (10...61).contains(c){bytes[i]=c+161}
                else if c>=62 && c<=64 {bytes[i]=[223,228,234][Int(c)-62]}
            }
        }
        try fields(b,46,2,"healthCapacity health")
        try fields(b,50,1,"magicLevel magic")
        try fields(b,52,2,"rupees swordHealth naviTimer")
        try fields(b,58,1,"isMagicAcquired")
        try fields(b,60,1,"isDoubleMagicAcquired isDoubleDefenseAcquired bgsFlag ocarinaGameRoundNum")
        for (key,o) in [("childEquips",64),("adultEquips",74),("equips",104)]{
            guard let e=b[key] as? Object else {throw Problem("Missing equipment.")}
            try array(e,"buttonItems",o,4)
            try array(e,"cButtonSlots",o+4,3)
            try fields(e,o+8,2,"equipment")
        }
        try fields(b,84,4,"unk_54")
        try fields(b,102,2,"savedSceneNum")
        try array(inv,"items",116,24)
        try array(inv,"ammo",140,16)
        try fields(inv,156,2,"equipment")
        try fields(inv,160,4,"upgrades questItems")
        try array(inv,"dungeonItems",168,20)
        try array(inv,"dungeonKeys",188,19)
        try fields(inv,207,1,"defenseHearts")
        try fields(inv,208,2,"gsTokens")
        guard let scenes=b["sceneFlags"] as? [Object],scenes.count>=124 else {throw Problem("Incomplete scene data.")}
        for i in 0..<124 {try fields(scenes[i],212+i*28,4,"chest swch clear collect unk rooms floors")}
        let fw=b["fw"] as? Object
        try fields(fw?["pos"] as? Object,0xe64,4,"x y z")
        try fields(fw,0xe70,4,"yaw playerParams entranceIndex roomIndex set tempSwchFlags tempCollectFlags")
        try array(b,"gsFlags",0xe9c,6,4)
        try array(b,"highScores",0xeb8,7,4)
        try array(b,"eventChkInf",0xed4,14,2)
        try array(b,"itemGetInf",0xef0,4,2)
        try array(b,"infTable",0xef8,30,2)
        try fields(b,0xf38,4,"worldMapAreaData")
        for (key,o,count) in [("scarecrowLongSong",0xf40,108),("scarecrowSpawnSong",0x12c5,16)] {
            try fields(b,o,1,key+"Set")
            guard let notes=b[key] as? [Object],notes.count==count else {throw Problem("Incomplete song data.")}
            for (i,note) in notes.enumerated(){
                let p=o+1+i*8
                try fields(note,p,1,"noteIdx unk_01")
                try fields(note,p+2,2,"unk_02")
                try fields(note,p+4,1,"volume vibrato tone semitone")
            }
        }
        let horse=b["horseData"] as? Object
        try fields(horse,0x1348,2,"scene")
        try fields(horse?["pos"] as? Object,0x134a,2,"x y z")
        try fields(horse,0x1350,2,"angle")
        guard let hp=b["healthCapacity"] as? Int,(16...320).contains(hp),let age=b["linkAge"] as? Int,[0,1].contains(age) else {throw Problem("Invalid health or age.")}
        summary="\(age==1 ? "Child" : "Adult") Link   •   \(hp/16) hearts   •   \(Int(bytes[52])*256+Int(bytes[53])) rupees"
        var sum=0
        for i in stride(from:0,to:0x1352,by:2){sum+=Int(bytes[i])*256+Int(bytes[i+1])}
        try put(0x1352,2,sum & 65535)
    }
}
struct Cartridge {
    var raw=[UInt8](repeating:0,count:32768)
    var start=0, mask=3
    let magic:[UInt8]=[0x98,9,16,33]+Array("ZELDA".utf8)
    init(){for i in magic.indices {raw[(3+i)^mask]=magic[i]}}
    init(_ data:Data)throws{
        raw=Array(data)
        if raw.count==296960 {start=0x20800}
        else if raw.count != 32768 {throw Problem("Expected a 32 KB SRAM or 296,960-byte combined save. Export an in-game save from Delta.")}
        for m in 0...3 where magic.indices.allSatisfy({raw[start+((3+$0)^m)]==magic[$0]}) {
            mask=m
            return
        }
        throw Problem("Couldn't recognize the Ocarina of Time header. Try a fresh Delta export.")
    }
    func export(_ hero:Hero,slot:Int)->Data{
        var output=raw
        for index in [slot,slot+3] {
            let offset=start+32+index*0x1450
            for i in hero.bytes.indices {output[offset+(i^mask)]=hero.bytes[i]}
        }
        return Data(output)
    }
}
