import AppKit
import WebKit

struct City {
    let name:String, zone:String, lat:String, lon:String
    var tz:TimeZone {TimeZone(identifier:zone)!}
    func stamp(_ d:Date, _ fmt:String="yyyy-MM-dd")->String{
        let f=DateFormatter()
        f.locale=Locale(identifier:"en_US_POSIX")
        f.timeZone=tz; f.dateFormat=fmt
        return f.string(from:d)
    }
}
let cities=[City(name:"巴黎",zone:"Europe/Paris",lat:"48.8566",lon:"2.3522"),City(name:"苏州 · 张家港",zone:"Asia/Shanghai",lat:"31.865",lon:"120.53889")]

struct Sky:Codable {
    struct Current:Codable {let time:String,temperature_2m:Double,weather_code:Int}
    struct Daily:Codable {let time:[String],weather_code:[Int],temperature_2m_max:[Double],temperature_2m_min:[Double],precipitation_probability_max:[Int?]}
    let current:Current,daily:Daily
}
extension Companion {
    var city:City {cities[cityIndex]}
    var storage:UserDefaults {test ? UserDefaults(suiteName:"local.joym.huahua.tests")! : defaults}
    func push<T:Encodable>(_ name:String,_ value:T){
        guard let data=try? JSONEncoder().encode(value),let js=String(data:data,encoding:.utf8) else{return}
        wardrobe.evaluateJavaScript("\(name)(\(js))")
    }
    func updateCity(_ i:Int){
        guard cities.indices.contains(i) else{return}
        suit=0;trial=0;cityIndex=i;applySuit();storage.set(i,forKey:"city")
        push("choose",i);weather()
    }
    func weather(force:Bool=false){
        let id=cityIndex,key="sky\(id)",stamp="date\(id)"
        let old=storage.object(forKey:stamp) as? Date
        if let data=storage.data(forKey:key),let w=try? JSONDecoder().decode(Sky.self,from:data){
            let fresh=old.map{Date().timeIntervalSince($0)<1800} ?? false
            push("forecast",w)
            if fresh {climate(w);if !force{return}}
        }
        if fetching.contains(id){return}
        fetching.insert(id)
        let url="https://api.open-meteo.com/v1/forecast?latitude=\(city.lat)&longitude=\(city.lon)&current=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=\(city.zone.replacingOccurrences(of:"/",with:"%2F"))&forecast_days=3"
        var req=URLRequest(url:URL(string:url)!)
        req.timeoutInterval=12
        URLSession.shared.dataTask(with:req){[weak self] data,reply,_ in
            DispatchQueue.main.async{
                guard let s=self else{return}
                s.fetching.remove(id)
                guard let data,let sky=try? JSONDecoder().decode(Sky.self,from:data),sky.daily.time.count==3 else {
                    if id==s.cityIndex{s.push("unavailable",true);s.suit=0;s.applySuit()}
                    return
                }
                s.storage.set(data,forKey:key);s.storage.set(Date(),forKey:stamp)
                if id==s.cityIndex{s.push("forecast",sky);s.climate(sky)}
                if test{print("Forecast",cities[id].name,sky.current.time,sky.current.temperature_2m)}
            }
        }.resume()
    }
}
