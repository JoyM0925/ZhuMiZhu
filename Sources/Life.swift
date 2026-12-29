import Cocoa
import WebKit

struct Life:Codable {
    var finds=[String:Int]()
    var diary=[String:[String]]()
    var anniversary=0, tricks=true, linked=true
}
struct Snapshot:Encodable {
    let linked:Bool, actual:Int, trial:Int, manual:Int
}
func weatherSuit(_ code:Int,_ temp:Double)->Int {
    if (71...77).contains(code) || [85,86].contains(code){return 16}
    if code>=51{return temp<=5 ? 16:0}
    if temp<=5{return 16}
    return temp>=25 ? 17:0
}
extension Companion {
    var actual:Int { trial>0 ? trial : life.linked && suit>0 ? suit:outfit }
    func syncLife(){
        push("living",Snapshot(linked:life.linked,actual:actual,trial:trial,manual:outfit))
    }
    func persist(){
        storage.set(try? JSONEncoder().encode(life),forKey:"life6")
        syncLife()
    }
    func applySuit(){
        if visibleSuit != actual {visibleSuit=actual;run("wear(\(actual))")}
        syncLife()
    }
    func climate(_ sky:Sky){
        let c=sky.current
        suit=weatherSuit(c.weather_code,c.temperature_2m)
        applySuit()
    }
    func previewSuit(_ n:Int){
        trial=n; trialUntil=now+15;applySuit()
    }
}
