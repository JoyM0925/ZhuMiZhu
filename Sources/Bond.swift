import Cocoa

enum TouchZone:Int,CaseIterable {
    case crown,chin,back,paw,belly
    var label:String {["头顶","下巴","后背","爪爪","肚皮"][rawValue]}
    static func zone(_ x:Double,_ y:Double,rolling:Bool)->TouchZone {
        if rolling && abs(x)<0.26 && y<0.42 {return .belly}
        if y<0.18{return .paw}
        if y>0.60{return .crown}
        if y>0.44 && abs(x)<0.16{return .chin}
        return .back
    }
}

struct Preference:Codable {
    var scores=[Int:Double]()
    var favorite:Int? {
        guard let best=scores.max(by:{$0.value<$1.value}),best.value>=1.65 else{return nil}
        return best.key
    }
    mutating func learn(_ choice:Int){
        scores=scores.mapValues{$0*0.85}
        scores[choice,default:0]+=1
    }
}
struct Bond:Codable {
    var trust=0
    var touch=Preference(),toys=Preference(),naps=Preference(),places=Preference(),clothes=Preference(),flavors=Preference()
    var playHours=Preference(),napHours=Preference()
    var traits=[String:Double]()
    var recent=[String]()
    var lastSeen=Date()
    var can=0,meal=0
    static let foods=["金枪鱼","鸡肉","三文鱼"]
    static let poses=["蜷着睡","捂脸睡","侧着睡","仰着睡"]
    static let spots=["左下角","下方","右下角","左边","中间","右边","左上角","上方","右上角"]
    var stage:Int {trust>=18 ? 3:trust>=9 ? 2:trust>=4 ? 1:0}
    var relationship:String {["还在试探你的手","会主动靠近你","愿意把爪子交给你","放心把肚皮露给你"][stage]}
    var favoriteTouch:TouchZone? {touch.favorite.flatMap(TouchZone.init)}
    var favoriteToy:Item? {toys.favorite.flatMap(Item.init)}
    func nature(_ curious:Bool)->String {
        let ranks=["爱玩","亲人","悠闲"].map{($0,(traits[$0] ?? 0)+($0==(curious ? "爱玩":"悠闲") ? 2:0))}
        return ranks.max(by:{$0.1<$1.1})!.0
    }
    mutating func connect(_ kind:String){
        trust=min(200,trust+1)
        traits=traits.mapValues{$0*0.93}
        traits[kind,default:0]+=1
    }
    mutating func remember(_ text:String){
        recent.removeAll{$0==text}
        recent.insert(text,at:0)
        recent=Array(recent.prefix(5))
    }
    func toy(_ available:[Item],roll:Int)->Item? {
        let toys=available.filter{$0.toy}
        if let favoriteToy,toys.contains(favoriteToy),roll<78{return favoriteToy}
        return toys.randomElement()
    }
    static func spot(_ r:NSRect,_ f:NSRect)->Int {
        func third(_ v:CGFloat)->Int{min(2,max(0,Int(v*3)))}
        return third((r.midX-f.minX)/f.width)+3*third((r.midY-f.minY)/f.height)
    }
    func napPoint(_ r:NSRect,_ f:NSRect)->NSPoint? {
        guard let p=places.favorite else{return nil}
        let x=f.minX+CGFloat(p%3)*max(0,f.width-r.width)/2
        let y=f.minY+CGFloat(p/3)*max(0,f.height-r.height)/2
        return NSPoint(x:x,y:y)
    }
    func nap(_ curious:Bool,roll:Int)->Int {
        if let n=naps.favorite,roll<65{return n}
        if roll<78 {return stage>=3 ? 19:(curious ? 18:16)}
        return Int.random(in:16...(stage>=2 ? 19:18))
    }
    var memories:[String] {
        var list=[String]()
        if let z=favoriteTouch {list.append("最喜欢你摸"+z.label)}
        if let k=favoriteToy {list.append("一起玩时偏爱"+k.name)}
        if let i=flavors.favorite {list.append("最馋"+Self.foods[i]+"罐头")}
        if let n=naps.favorite {list.append("睡觉时喜欢"+Self.poses[n-16])}
        if let p=places.favorite {list.append("常在屏幕"+Self.spots[p]+"打盹")}
        if let i=clothes.favorite,availableCoats.contains(i) {list.append(i==14 ? "不穿衣服最自在":"最喜欢的装扮是"+coatNames[i])}
        if let i=playHours.favorite {list.append("常在"+Self.period(i)+"等你陪玩")}
        if let i=napHours.favorite {list.append("常在"+Self.period(i)+"犯困")}
        return list
    }
    static func period(_ i:Int)->String {["凌晨","清晨","上午","午后","傍晚","晚上"][i]}
}
let availableCoats=Array(0...14)+[16,17]
let coatNames=["樱桃","方巾","针织衫","香菇","蓝裙","法老","珍珠","圣诞装","巫师","唐装","侦探","圣诞树","驯鹿","人鱼","原貌","","围巾","草帽"]

// Transient intentions never survive an interruption or restart.
final class Social {
    enum Trip {case nap,visit,reunion}
    var trip:Trip?
    var rolling=false,reunion=false
    var credit=[String:Double]()
    var strokes=0,lastStroke=0.0,spaceUntil=0.0,initiative=0.0,heartbeat=0.0
    var pendingNap:Int?,napAt=0.0
    var playRequested:Item?
    var lastSpot:Int?
    var lastAsk=0.0,inviteUntil=0.0
    var invitation:Item?
    func accepts(_ key:String,_ t:Double,_ interval:Double)->Bool {
        if let prev=credit[key],t-prev<interval{return false}
        credit[key]=t;return true
    }
}
extension Companion {
    var period:Int {Calendar.current.component(.hour,from:Date())/4}
    var temperament:String {bond.nature(desk.saved.curious)}
    func restoreBond(){
        bond=(try? JSONDecoder().decode(Bond.self,from:storage.data(forKey:"bond12") ?? Data())) ?? Bond()
        // Rename only previously generated outfit lines. Preference scores use stable IDs.
        let previous=["樱桃小围领","奶牛小方巾","奶油针织衫","香菇宝宝","皇家小公主","尼罗河女王","珍珠耳环","圣诞老人","魔法学徒","新年如意","小侦探","圣诞松松","小鹿同学","粉贝人鱼","白手套","","莓果围巾","夏日草帽"]
        bond.recent=bond.recent.map { line in
            guard let id=availableCoats.first(where:{line=="穿着"+previous[$0]+"和你待着，真舒服。"}) else{return line}
            return coatMemory(id)
        }
        social.reunion=Date().timeIntervalSince(bond.lastSeen)>6*3600
        saveBond()
    }
    func saveBond(){
        bond.lastSeen=Date()
        storage.set(try? JSONEncoder().encode(bond),forKey:"bond12")
    }
    func memory(_ line:String){
        if bond.recent.first != line {bond.remember(line)}
    }
    func connect(_ kind:String){
        let old=bond.stage
        bond.connect(kind)
        if old != bond.stage {memory(["","今天我想主动去找你了。","下次伸手，我就把爪爪搭上去。","在你旁边，连肚皮都可以放心露出来。"][bond.stage])}
        saveBond()
    }
    func bondMenu()->NSMenu{
        let m=NSMenu()
        func line(_ s:String){m.addItem(withTitle:s,action:nil,keyEquivalent:"")}
        line("最近有点"+temperament+" · "+bond.relationship)
        m.addItem(.separator())
        if bond.memories.isEmpty {line("陪我玩几次，我就记得了。")}
        for s in bond.memories {line(s)}
        if !bond.recent.isEmpty {m.addItem(.separator());for s in bond.recent.prefix(3){line(s)}}
        m.addItem(.separator())
        let a=m.addItem(withTitle:"叫猪咪猪来身边",action:#selector(callOver),keyEquivalent:"");a.target=self
        if let k=bond.favoriteToy {
            let b=m.addItem(withTitle:"拿出"+k.name,action:#selector(Desktop.select(_:)),keyEquivalent:"")
            b.target=desk;b.tag=k.rawValue
        }
        if let i=bond.clothes.favorite,availableCoats.contains(i) {
            let b=m.addItem(withTitle:(i==14 ? "恢复原貌":"换成"+coatNames[i])+" · 手动换装",action:#selector(wearFavorite),keyEquivalent:"");b.target=self
        }
        return m
    }
    @objc func wearFavorite(){if let i=bond.clothes.favorite,availableCoats.contains(i) {change(i)}}
    func petAt(_ z:TouchZone){
        let t=now
        guard t>=social.spaceUntil,!sleeping,desk.using==nil,social.invitation==nil else{return}
        if z == .paw && bond.stage<2 || z == .belly && bond.stage<3 {
            social.rolling=false
            run(z == .paw ? "react('pig','先摸摸头吧。')":"foldBelly(false)")
            social.spaceUntil=t+2
            return
        }
        guard social.accepts("pet",t,1.3) else{return}
        if !comfortable(t){return}
        let old=bond.favoriteTouch
        if social.accepts("touch",t,5){
            bond.touch.learn(z.rawValue)
            if bond.favoriteTouch != old && bond.favoriteTouch==z {memory("你摸"+z.label+"的手法，我认得了。")}
            rememberCoat();connect("亲人")
        }
        desk.saved.reward(bond.favoriteTouch==z ? 6:3);desk.save()
        social.rolling=false
        if z == .belly {run("foldBelly(true)")}
        else if z == .paw {run("react('wave','爪爪给你。')")}
        else if z == .chin {run("offerChin(\(bond.favoriteTouch==z))")}
        else if bond.favoriteTouch==z {run("doDaily('knead');say('嗯，就是这里。')")}
        else if z == .back {run("react('rest','再顺一下背……')")}
        else {run("act(16)")}
        
    }
    func comfortable(_ t:Double)->Bool{
        if t<social.spaceUntil{return false}
        if t-social.lastStroke>7 {social.strokes=0}
        social.lastStroke=t;social.strokes+=1
        let limit=(temperament=="亲人" ? 5:3)+bond.stage
        if social.strokes>limit{
            social.spaceUntil=t+12;social.strokes=0
            run("doDaily('wash');say('等一下，我自己洗洗脸。')")
            return false
        }
        return true
    }
    func coatMemory(_ id:Int)->String{
        id==14 ? "不穿衣服，趴在你身边最舒服。":"我喜欢"+coatNames[id]+"这套。"
    }
    func rememberCoat(){
        guard trial==0,actual==outfit,social.accepts("coat",now,12) else{return}
        let old=bond.clothes.favorite
        bond.clothes.learn(actual)
        if old != bond.clothes.favorite && bond.clothes.favorite==actual {memory(coatMemory(actual))}
    }
    func played(_ k:Item){
        let old=bond.favoriteToy
        bond.toys.learn(k.rawValue);bond.playHours.learn(period)
        if bond.favoriteToy != old && bond.favoriteToy==k {memory("下次还想和你玩"+k.name+"。")}
        rememberCoat();connect("爱玩")
    }
    func napStarted(_ n:Int?){
        social.pendingNap=n;social.napAt=now+8
        social.lastSpot=Bond.spot(pet.frame,screen.visibleFrame)
    }
    func learnNap(){
        guard let place=social.lastSpot else{return}
        let old=bond.places.favorite
        bond.places.learn(place);bond.napHours.learn(period)
        if let n=social.pendingNap {bond.naps.learn(n)}
        social.lastSpot=nil;social.pendingNap=nil
        if old != bond.places.favorite && bond.places.favorite==place {memory("你留给我的屏幕"+Bond.spots[place]+"，睡起来刚好。")}
        rememberCoat();connect("悠闲")
    }
    func napPose()->Int {bond.nap(desk.saved.curious,roll:Int.random(in:0..<100))}
    func doze(){
        action(3);resting=true;restEnd=now+Double.random(in:32...60)
    }
    func findRest(){
        if desk.pieces[.bed]?.panel.isVisible==true {desk.visit(.bed);return}
        if let p=bond.napPoint(pet.frame,screen.visibleFrame),hypot(p.x-pet.frame.minX,p.y-pet.frame.minY)>size*0.3 {
            stop();social.trip = .nap;walkTo(p)
        }else{doze()}
    }
    func hello(_ returning:Bool){
        if returning {memory("隔了好久又见到你，先来蹭一下。");saveBond()}
        let line=returning ? "你回来啦，我还记得你。":(bond.favoriteTouch.map{"想让你摸摸"+$0.label+"。"} ?? "在这儿陪你一下。")
        if bond.stage>=3 && bond.favoriteTouch == .belly {run("offerBelly()")}
        else if bond.favoriteTouch == .chin {run("offerChin(true)")}
        else if bond.stage>=2 {run("doDaily('knead')")}
        else {run("signal('wave')")}
        run("say('\(line)')")
        desk.next=now+6
    }
    func approach(_ returning:Bool){
        let pt=NSEvent.mouseLocation,f=screen.visibleFrame,r=pet.frame
        stop();social.initiative=now+110
        guard roam,f.contains(pt),hypot(pt.x-r.midX,pt.y-r.midY)>size*0.85 else{hello(returning);return}
        let x=pt.x+(pt.x>f.midX ? -1.14:0.14)*r.width
        let target=NSPoint(x:max(f.minX,min(f.maxX-r.width,x)),y:max(f.minY,min(f.maxY-r.height,pt.y-size*0.37)))
        social.trip=returning ? .reunion:.visit
        walkTo(target)
    }
    @objc func callOver(){
        guard pet.isVisible else{return}
        if sleeping || desk.busy || focus != nil || now<social.spaceUntil {run("say('等我一会儿。')");return}
        if bond.stage==0 {run("react('near','听见啦。')");return}
        approach(false)
    }
    func socialTick(_ t:Double){
        if t>=social.heartbeat {
            social.heartbeat=t+60
            if Date().timeIntervalSince(bond.lastSeen)>6*3600 {social.reunion=true}
            saveBond()
        }
        if social.invitation != nil && (t>social.inviteUntil || sleeping || quiet || focus != nil || desk.busy || destination != nil || book.isVisible || glass.dragging || tracking) {cancelInvite()}
        if sleeping && social.lastSpot != nil && t>=social.napAt {learnNap()}
        if social.reunion && t>social.initiative && !quiet && !sleeping && !tracking && !desk.busy && destination==nil && !book.isVisible && !glass.dragging && focus==nil && chase==0 && t>social.spaceUntil {
            social.reunion=false;approach(true)
        }
    }
    func cancelInvite(){
        social.invitation=nil;social.inviteUntil=0
    }
    func acceptInvite()->Bool{
        guard let k=social.invitation else{return false}
        let valid=now<social.inviteUntil && !quiet && !sleeping && focus==nil && !desk.busy && desk.saved.energy>8
        cancelInvite()
        guard valid else{return false}
        desk.choose(k.rawValue)
        desk.visit(k,invited:true)
        run("say('来啦！')")
        return true
    }
    func initiative(_ t:Double)->Bool{
        guard t>social.initiative,t>social.spaceUntil,!quiet,desk.saved.energy>28 else{return false}
        if roam && bond.napHours.favorite==period && desk.saved.energy<57 {
            social.initiative=t+240;findRest();return true
        }
        if roam && desk.saved.tucked,let toy=bond.favoriteToy,
           bond.playHours.favorite==period,t>social.lastAsk,desk.saved.satisfaction>35 {
            social.lastAsk=t+1200;social.initiative=t+90
            social.invitation=toy;social.inviteUntil=t+5
            run("signal('wave');say('点我一起玩\(toy.name)吧？')")
            desk.next=t+6
            return true
        }
        if temperament=="悠闲" && roam && desk.saved.energy<74 && Int.random(in:0..<4)==0 {
            social.initiative=t+180;findRest();return true
        }
        if bond.stage>0 && Int.random(in:0..<100)<(temperament=="亲人" ? 42:16)+bond.stage*6 {
            if bond.stage==3 && Bool.random(){social.initiative=t+100;run("offerBelly()");desk.next=t+8}
            else {approach(false)}
            return true
        }
        return false
    }
}
