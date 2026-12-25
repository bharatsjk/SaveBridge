import Foundation
@main struct Tests {
 static func main() throws {
    let hero=try Hero(read(URL(fileURLWithPath:CommandLine.arguments[1])))
    print(hero.summary)
    for start in [0,0x20800] {
      for m in 0...3 {
        var data=Data(repeating:0xaa,count:start==0 ? 32768:296960)
        for (i,c) in Cartridge().magic.enumerated(){data[start+((i+3)^m)]=c}
        let cart=try Cartridge(data)
        for s in 0...2 {
          let result=cart.export(hero,slot:s)
          var rest=result
          for pos in [32+s*5200,15632+s*5200] {
            let p=start+pos
            let a=(0..<5200).map{result[p+($0^m)]}
            precondition(a==hero.bytes && String(decoding:a[28..<34],as:UTF8.self)=="ZELDAZ")
            var sum=0
            for i in 0..<2473 {sum += Int(a[2*i])*256+Int(a[2*i+1])}
            precondition(sum%65536==Int(a[4946])*256+Int(a[4947]))
            rest[p..<p+5200]=data[p..<p+5200]
          }
          precondition(rest==data)
        }
      }
    }
    precondition((try? Cartridge(Data(count:32768)))==nil)
    print("24 template tests passed")
 }
}
