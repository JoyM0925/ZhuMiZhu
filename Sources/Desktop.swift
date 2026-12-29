import Cocoa
import WebKit

enum Item:Int,CaseIterable,Codable {
    case can,food,jug,water,brush,ball,mouse,wand,box,bed,tray,scoop,bin,tube,cover,scratch,grass
    var name:String {["鱼罐头","饭碗","水壶","水碗","梳子","毛线球","小老鼠","逗猫棒","纸箱","猫窝","猫砂盆","砂铲","垃圾桶","猫条","小毯子","猫抓板","猫草"][rawValue]}
    var span:CGFloat {[52,88,61,84,94,54,64,96,127,211,184,78,67,76,114,157,76][rawValue]}
    var toy:Bool {[Item.ball,.mouse,.wand,.box].contains(self)}
    var tool:Bool {[Item.can,.jug,.brush,.scoop,.bin].contains(self)}
}
struct CareSave:Codable {
    var food=0.0, water=0.38, hunger=74.0, thirst=35.0, tired=14.0, urge=19.0,mood=65.0
    var curious=Bool.random(),opened=false,dirty=true,held=false
    var sift=0.0
    var positions=[String:String](),hidden=Set<Item>()
    var tucked=false
    var singleShelf:Bool?
    var supplies:Supplies?
}
func sprites(_ name:String)->[NSImage]{
    func file(_ ext:String)->URL {Bundle.main.url(forResource:name,withExtension:ext)!}
    let boxes=try! JSONDecoder().decode([[Int]].self,from:Data(contentsOf:file("json")))
    let sheet=CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(file("png") as CFURL,nil)!,0,nil)!
    return boxes.map{b in
        let w=b[2],h=b[3]
        let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:4*w,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(sheet,in:CGRect(x:-b[0],y:h+b[1]-sheet.height,width:sheet.width,height:sheet.height))
        let p=c.data!.assumingMemoryBound(to:UInt8.self)
        for i in stride(from:0,to:w*h*4,by:4) where p[i+3]<248 {
            let a=Int(p[i+3]),v=max(0,(a-84)*255/171)
            for k in i...i+3 {p[k]=UInt8(Int(p[k])*v/max(1,a))}
        }
        return NSImage(cgImage:c.makeImage()!,size:NSSize(width:w,height:h))
    }
}
final class Piece:NSImageView {
    unowned let game:Desktop
    let id:Item
    let panel=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    var bitmap:NSBitmapImageRep?
    var first=NSPoint.zero,origin=NSPoint.zero,prev=NSPoint.zero,moved=false,asset = -1
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    init(_ id:Item,_ home:Desktop){
        game=home;self.id=id
        super.init(frame:.zero)
        imageScaling = .scaleProportionallyUpOrDown
        panel.contentView=self;panel.backgroundColor = .clear;panel.isOpaque=false;panel.hasShadow=false
        panel.hidesOnDeactivate=false;panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
        wantsLayer=true;layer?.shadowRadius=2;layer?.shadowOpacity=0.24;layer?.shadowOffset=CGSize(width:0,height:-2)
        stack()
    }
    required init?(coder:NSCoder){fatalError()}
    var center:NSPoint {NSPoint(x:panel.frame.midX,y:panel.frame.midY)}
    // Paw engraving on the brush back marks the centre of the hidden bristles.
    var brushContact:NSPoint {
        let r=panel.frame
        return NSPoint(x:r.minX+r.width*0.28,y:r.minY+r.height*0.675)
    }
    func stack(){
        let front=(game.using==id && [.box,.tube,.grass].contains(id)) || (id == .cover && game.handling.covered)
        let high=game.drag==id || game.pour==id ? 4:(front || (game.using==nil && game.goal==nil && ![Item.bed,.tray].contains(id)) ? 1 : -1)
        panel.level=NSWindow.Level(rawValue:NSWindow.Level.floating.rawValue+high)
    }
    func put(_ pt:NSPoint){
        let f=(NSScreen.screens.first{$0.frame.contains(pt)} ?? game.cat.screen).visibleFrame
        let w=panel.frame.width,h=panel.frame.height
        panel.setFrameOrigin(NSPoint(x:max(f.minX,min(f.maxX-w,pt.x-w/2)),y:max(f.minY,min(f.maxY-h,pt.y-h/2))))
    }
    func displayAsset(_ n:Int){
        if asset==n{return}
        let pt=center
        asset=n;image=game.pics[n]
        bitmap=NSBitmapImageRep(cgImage:image!.cgImage(forProposedRect:nil,context:nil,hints:nil)!)
        let s=image!.size
        let w=id == .grass ? game.cat.size*(n==35 ? 0.385:0.293):id == .tube ? game.cat.size*0.304*(0.72+0.28*Double(game.stock.portions)/6):id.span*game.scale
        panel.setContentSize(NSSize(width:w,height:w*s.height/s.width))
        put(pt)
    }
    func hit(_ point:NSPoint)->Bool{
        let r=panel.frame
        guard r.contains(point),let b=bitmap else{return false}
        let x=Int((point.x-r.minX)/r.width*CGFloat(b.pixelsWide)),y=Int((r.maxY-point.y)/r.height*CGFloat(b.pixelsHigh))
        for dx in [-10,0,10]{for dy in [-10,0,10]{
            if let c=b.colorAt(x:max(0,min(b.pixelsWide-1,x+dx)),y:max(0,min(b.pixelsHigh-1,y+dy))),c.alphaComponent>0.1{return true}
        }}
        return false
    }
    func grains(water:Bool=false){
        guard let layer else{return}
        for _ in 0..<5{
            let d=CALayer()
            d.backgroundColor=(water ? NSColor(calibratedRed:0.52,green:0.83,blue:1,alpha:0.85):NSColor(calibratedRed:0.81,green:0.65,blue:0.43,alpha:1)).cgColor
            d.bounds=CGRect(x:0,y:0,width:3,height:water ? 7:3);d.cornerRadius=1.5
            d.position=CGPoint(x:bounds.width*CGFloat.random(in:0.25...0.55),y:bounds.midY)
            layer.addSublayer(d)
            let fall=CABasicAnimation(keyPath:"position.y");fall.fromValue=bounds.height*0.61;fall.toValue=0;fall.duration=Double.random(in:0.19...0.42)
            fall.fillMode = .forwards;fall.isRemovedOnCompletion=false;d.add(fall,forKey:"drop")
            DispatchQueue.main.asyncAfter(deadline:.now()+fall.duration){d.removeFromSuperlayer()}
        }
    }
    override func mouseDown(with event:NSEvent){
        first=NSEvent.mouseLocation;prev=first;origin=center;moved=false
        game.begin(id);stack();panel.orderFrontRegardless()
    }
    override func mouseDragged(with event:NSEvent){
        let a=NSEvent.mouseLocation
        if !moved && hypot(a.x-first.x,a.y-first.y)<3{return}
        moved=true
        if id == .tube && game.tearMotion(self,a){return}
        put(NSPoint(x:origin.x+a.x-first.x,y:origin.y+a.y-first.y))
        game.move(id,a,prev);prev=a
    }
    override func mouseUp(with event:NSEvent){
        game.end(id,origin,moved);stack()
    }
    override func rightMouseDown(with event:NSEvent){NSMenu.popUpContextMenu(game.menu(),with:event,for:self)}
}
final class Desktop:NSObject {
    unowned let cat:Companion
    var saved=CareSave()
    var stock=Supplies()
    let handling=Handling()
    var pieces=[Item:Piece](),pics=[NSImage]()
    var scale:CGFloat=1
    var drag:Item?
    var goal:Item? {didSet{if goal != oldValue{restack()}}}
    var using:Item? {didSet{if using != oldValue{restack()}}}
    var pour:Item? {didSet{if pour != oldValue{restack()}}}
    func restack(){pieces.values.forEach{$0.stack()}}
    var start=0.0,next=0.0,last=0.0,brushTime=0.0,flush=0.0
    var facing=1,phase = -1
    var busy:Bool {goal != nil || using != nil || drag != nil || pour != nil}
    init(_ cat:Companion){self.cat=cat;super.init()}
    func startUp(){
        saved=(try? JSONDecoder().decode(CareSave.self,from:cat.storage.data(forKey:"desktop7") ?? Data())) ?? CareSave()
        if saved.singleShelf == nil {
            saved.singleShelf=true
            if !test {saved.tucked=true}
        }
        if let loaded=saved.supplies {stock=loaded}
        else if !test {saved.hidden.formUnion([.tube,.cover,.scratch,.grass])}
        pics=sprites("dishes")+sprites("tools")+sprites("comfort")
        pics[16]=sprites("brush")[0]
        if !saved.tucked{
            for k in Item.allCases where !saved.hidden.contains(k){saved.hidden.subtract(k.kit)}
        }
        for k in Item.allCases {pieces[k]=Piece(k,self)}
        layout();next=cat.now+12;last=cat.now
    }
    func save(){
        if drag != nil || pour != nil{return}
        saved.supplies=stock
        for (k,p) in pieces {saved.positions[k.name]=NSStringFromPoint(p.center)}
        cat.storage.set(try? JSONEncoder().encode(saved),forKey:"desktop7")
    }
    func layout(reset:Bool=false){
        let f=cat.screen.visibleFrame
        let total=Item.allCases.prefix(13).reduce(CGFloat(0)){$0+$1.span+10}
        scale=min(cat.size/235,(f.width-30)/total)

        for k in Item.allCases{
            let p=pieces[k]!
            p.asset = -1;refresh(k)
            if let position=saved.positions[k.name]{p.put(NSPointFromString(position))}
            else {p.put(cat.pet.frame.origin)}
        }
        if !saved.tucked{unpack(Set(Item.allCases).subtracting(saved.hidden))}
        if handling.covered {drape()}
        show();save()
    }
    func show(){
        for (k,p) in pieces {
            if cat.pet.isVisible && !saved.tucked && !saved.hidden.contains(k) && !(k == .cover && handling.covered && handling.nap==0){p.panel.orderFrontRegardless()}else{p.panel.orderOut(nil)}
        }
    }
    func refresh(_ k:Item){
        let a:Int
        switch k{
        case .tube,.cover,.scratch,.grass:a=supplyImage(k)
        case .food:a=saved.food>0.56 ? 2:saved.food>0 ? 1:0
        case .water:a=saved.water>0.56 ? 5:saved.water>0 ? 4:3
        case .can:a=saved.opened ? 7:6
        case .jug:a=8
        case .bed:a=9
        case .box:a=11
        case .scoop:a=saved.held ? (saved.sift>=1 ? 14:13):12
        case .bin:a=15
        case .brush:a=16
        case .ball:a=18
        case .mouse:a=19
        case .wand:a=20
        case .tray:a=saved.dirty ? 23:using == .tray ? 22:21
        }
        if k == .tube {pieces[k]?.panel.alphaValue=stock.portions==0 ? 0.68:1}
        if k==using && pieces[k]?.asset != a {phase = -1}
        pieces[k]?.displayAsset(a)
    }
    func menu()->NSMenu{
        let m=NSMenu()
        func add(_ s:String,_ n:Int){let a=m.addItem(withTitle:s,action:#selector(select(_:)),keyEquivalent:"");a.tag=n;a.target=self}
        add("全部收起",50)
        let flavor=NSMenuItem(title:"罐头口味 · "+Bond.foods[cat.bond.can],action:nil,keyEquivalent:"")
        let options=NSMenu()
        for (i,name) in Bond.foods.enumerated(){
            let a=options.addItem(withTitle:name+(cat.bond.flavors.favorite==i ? " · 偏爱":""),action:#selector(select(_:)),keyEquivalent:"")
            a.tag=80+i;a.target=self
            if cat.bond.can==i {a.state = .on}
        }
        flavor.submenu=options;m.addItem(flavor)
        m.addItem(.separator())
        for (k,title) in [(Item.food,"喂食 · 罐头和饭碗"),(.water,"喝水 · 水壶和水碗"),(.tray,"清砂 · 砂盆、铲子和桶"),(.tube,"猫条 · 撕开挤一口"),(.cover,"小毯子"),(.scratch,"猫抓板"),(.grass,"猫草 · 点盆浇水"),(.bed,"猫窝"),(.brush,"梳子"),(.ball,"毛线球"),(.mouse,"小老鼠"),(.wand,"逗猫棒"),(.box,"纸箱")]{
            add(title,k.rawValue)
            if !saved.tucked && !saved.hidden.contains(k){m.items.last?.state = .on}
        }
        m.addItem(.separator())
        add("全部取出",56)
        if !saved.tucked {add("挪到猪咪猪身边",51)}
        return m
    }
    @objc func select(_ sender:NSMenuItem){choose(sender.tag)}
    func choose(_ i:Int){
        guard drag==nil && pour==nil && pieces.count==Item.allCases.count else{return}
        cat.book.orderOut(nil)
        if !cat.pet.isVisible && i != 50 {
            cat.pet.orderFrontRegardless()
            cat.run("paused=false;lastFrame='';paint(currentKey,currentDir)")
        }
        var group:Set<Item>
        switch i{
        case 80...82:
            if saved.opened && cat.bond.can != i-80 {cat.run("say('先把打开的这罐倒完吧。')")}
            else {cat.bond.can=i-80;cat.saveBond()}
            group=Item.food.kit
        case 50:group=[]
        case 51:group=Set(Item.allCases).subtracting(saved.hidden)
        case 53:group=Item.food.kit
        case 54:group=Item.water.kit
        case 55:group=Item.tray.kit
        case 56:group=Set(Item.allCases)
        default:guard let k=Item(rawValue:i) else{return};group=k.kit
        }
        let keepBed=cat.sleeping && using == .bed && group.contains(.cover)
        if keepBed {group.insert(.bed)}
        if !group.contains(.cover){fold()}
        if !cat.sleeping || (using != nil && !keepBed) {cat.stop()}
        saved.tucked=group.isEmpty
        saved.hidden=Set(Item.allCases).subtracting(group)
        let bedCenter=pieces[.bed]?.center
        unpack(group)
        if keepBed,let bedCenter {pieces[.bed]?.put(bedCenter)}
        if handling.covered {drape()}
        show();save()
        if i==Item.tube.rawValue && !stock.torn {cat.run("say('横拉左上封口撕开，点袋身挤一口。')")}
        if i==Item.grass.rawValue && stock.grass<2 {cat.run("say('点盆浇水，长高就能吃啦。')")}
        next=cat.now+1.8
    }
    func near(_ k:Item,_ v:NSPoint)->Bool{guard let p=pieces[k],p.panel.isVisible else{return false};return p.panel.frame.insetBy(dx:-14,dy:-16).contains(v)}
    func begin(_ k:Item){
        cat.endEdge()
        cat.book.orderOut(nil)
        if goal==k || using==k || (k == .brush && goal != nil) || (k == .brush && !cat.sleeping) || (k.toy && !cat.sleeping && using==nil){cat.stop()}
        drag=k;beginSupply(k)
    }
    func move(_ k:Item,_ a:NSPoint,_ prev:NSPoint){
        let p=pieces[k]!
        let tip=p.brushContact
        if k == .brush && cat.pet.frame.contains(tip) && cat.now>=brushTime && using==nil && !cat.sleeping {
            let r=cat.pet.frame,dx=(tip.x-r.midX)/r.width,dy=(tip.y-r.minY)/r.width
            guard cat.canTouch(dx,dy),dy<0.82 else{return}
            brushTime=cat.now+0.85
            guard cat.comfortable(cat.now) else{return}
            if dx < -0.20 || dy>0.69 {cat.run("react('pig','这里有胡须，轻一点。')");saved.mood=max(0,saved.mood-2)}
            else {
                if cat.social.accepts("brush",cat.now,12){cat.rememberCoat();cat.connect("悠闲")}
                cat.run("react('happy','呼噜……再梳一下。','✧')");saved.reward(5)
            }
        }
        if k == .scoop{
            if !saved.held && saved.dirty && (near(.tray,a)||near(.tray,p.center)){
                saved.held=true;saved.dirty=false;saved.sift=0;refresh(.scoop);refresh(.tray)
                cat.run("say('提起来，左右晃晃砂铲')")
            }else if saved.held && saved.sift<1 && !near(.tray,a) && !near(.bin,a){
                if abs(a.x-prev.x)>4{p.grains()}
                saved.sift+=min(24,abs(a.x-prev.x))/155
                if saved.sift>=1{refresh(.scoop);cat.run("say('筛好啦，倒进桶里吧')")}
            }
        }
        if k.toy && using==nil && !cat.sleeping && saved.energy>8 {
            if goal != k{visit(k)}
            else {cat.destination=whereTo(k)}
        }
    }
    func end(_ k:Item,_ origin:NSPoint,_ moved:Bool){
        let p=pieces[k]!
        drag=nil
        if endSupply(k,origin,moved){return}
        if k == .can && !moved {
            saved.opened=true;refresh(k)
            if cat.bond.flavors.favorite==cat.bond.can && !cat.sleeping && using==nil && cat.destination==nil {cat.run("react('wave','闻到我喜欢的\(Bond.foods[cat.bond.can])啦。')")}
            else {cat.run("say('把\(Bond.foods[cat.bond.can])罐头拖到饭碗上')")}
        }else if k == .can || k == .jug {
            let bowl:Item=k == .can ? .food:.water
            if near(bowl,p.center) && pour==nil {
                if using==bowl {p.put(origin);cat.run("say('让我先吃喝完吧')")}
                else if (k == .can ? saved.food:saved.water)>=0.999 {p.put(origin);cat.run("say('碗里已经满啦。')")}
                else if k == .can && !saved.opened {p.put(origin);cat.run("say('先点一下拉环开罐哦')")}
                else{
                    if goal==bowl {cat.stop()}
                    pour=k
                    let b=pieces[bowl]!.center
                    p.put(NSPoint(x:b.x-20,y:b.y+46));p.panel.ignoresMouseEvents=true
                    pieces[bowl]?.panel.ignoresMouseEvents=true
                    pieces[bowl]?.grains(water:k == .jug)
                    p.layer?.setAffineTransform(CGAffineTransform(rotationAngle:-1.15))
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.62){
                        p.layer?.setAffineTransform(.identity);p.put(origin);p.panel.ignoresMouseEvents=false
                        if k == .can{self.saved.opened=false;self.saved.food=1;self.cat.bond.meal=self.cat.bond.can}
                        else{self.saved.water=1}
                        if self.cat.social.accepts("care",self.cat.now,15){self.cat.connect("悠闲")}else{self.cat.saveBond()}
                        self.refresh(k);self.refresh(bowl);self.pieces[bowl]?.panel.ignoresMouseEvents=false;self.pour=nil;self.save()
                        if self.using==nil && self.goal==nil && !self.cat.sleeping && self.cat.roam && self.cat.focus==nil && self.cat.pet.isVisible && self.drag==nil && (bowl == .food ? self.saved.hunger:self.saved.thirst)>(bowl == .food && self.cat.bond.flavors.favorite==self.cat.bond.meal ? 9:18) {self.visit(bowl)}
                    }
                }
            }else if !moved {cat.run("say('拖到蓝色碗上添水')")}
        }else if k == .scoop && saved.held && near(.bin,p.center){
            if saved.sift>=1{saved.held=false;saved.sift=0;saved.reward(5);cat.connect("悠闲");refresh(k);cat.run("say('干干净净！')")}
            else{cat.run("say('先左右晃一晃，筛掉浮砂')")}
            p.put(origin)
        }else if k == .brush && cat.pet.frame.intersects(p.panel.frame){p.put(origin)}
        else if k.toy && !cat.sleeping && using==nil {
            if saved.energy<=8 {cat.run("say('玩累了，想睡一会儿。')")}
            else {visit(k,invited:true)}
        }
        else if !moved && [.food,.water,.tray,.bed].contains(k) {
            if k == .food && saved.food<=0 {cat.run("say('点开罐头，再拖到饭碗里')")}
            else if k == .water && saved.water<=0 {cat.run("say('把水壶拖过来吧')")}
            else if k == .food && saved.hunger<5 {cat.run("say('我已经吃饱了。')")}
            else if k == .water && saved.thirst<5 {cat.run("say('刚喝过，等会儿再喝。')")}
            else if k == .tray && saved.dirty{cat.run("say('用砂铲铲起结块吧')")}
            else if k == .tray && saved.held {cat.run("say('先把铲子里的倒进桶里')")}
            else {visit(k,invited:true)}
        }
        save()
    }
    func whereTo(_ k:Item)->NSPoint{
        let p=pieces[k]!,b=p.center,s=cat.size
        let f=(NSScreen.screens.first{$0.frame.contains(b)} ?? cat.screen).visibleFrame
        var x=b.x-s/2,y=b.y
        facing=b.x>f.midX ? 1:-1
        if k == .food || k == .water {
            x-=CGFloat(facing)*s*0.33;y-=s*0.034
        }else if k == .scratch {
            x-=CGFloat(facing)*s*0.085;y-=s*0.10
        }else if k == .grass {
            x-=CGFloat(facing)*s*0.12;y+=p.panel.frame.height*0.425-s*0.42
        }else if k == .bed {y-=s*0.105}
        else if k == .tray {x-=CGFloat(facing)*p.panel.frame.width*0.055;y-=p.panel.frame.height*0.13}
        else if k == .box {y-=s*0.18}
        else {x-=CGFloat(facing)*s*0.265;y-=s*0.245}
        let margin:CGFloat=k == .tray ? 0.16*s:0
        return NSPoint(x:max(f.minX-margin,min(f.maxX-s+margin,x)),y:max(f.minY,min(f.maxY-0.49*s,y)))
    }
    func visit(_ k:Item,invited:Bool=false){
        guard pieces[k]!.panel.isVisible else{return}
        cat.stop();cat.sleeping=false;goal=k
        if invited {cat.social.playRequested=k}
        cat.walkTo(whereTo(k))
    }
    func arrive(){
        guard let k=goal else{return}
        if drag==k && k.toy{return}
        goal=nil;cat.destination=nil;cat.chase=0;using=k;start=cat.now;phase = -1
        let invited=cat.social.playRequested==k
        cat.social.playRequested=nil
        cat.run("cancel();state='care'")
        if k == .bed {
            handling.nap=0;cat.sleeping=true;if invited{cat.napStarted(nil)};cat.run("driftOff(true,\(cat.napPose()))")
        }else if k == .scratch {
            handling.shreds=0;cat.run("scratchPad(\(facing))")
        }else if k == .grass {
            if let p=pieces[k] {
                let f=cat.pet.frame
                p.put(NSPoint(x:f.midX+CGFloat(facing)*0.12*f.width,y:f.minY+3+0.42*f.width-0.425*p.panel.frame.height))
            }
            cat.run("nibble(\(facing))")
        }else if k.toy{
            cat.run(k == .box ? "signal('happy');say('刚好装下我。')":"signal('wave')")
            if invited && cat.social.accepts("play",cat.now,6){cat.played(k)}
            if cat.bond.favoriteToy==k {
                if k == .box {cat.run("doDaily('knead')")}
                else {cat.run("play('wave',[['s6',115],['s7',120],['s8',285],['s7',175],['s8',425],['s7',120],['s6',108]])")}
                cat.run("say('是我的\(k.name)！')");saved.reward(4)
            }
            saved.reward(6);saved.spend(k == .box ? 1:5)
        }
    }
    func cancel(){
        let old=using
        goal=nil;using=nil
        if old != nil {
            cat.sleeping=false
            if old == .tray{refresh(.tray)}
            if old == .bed {fold();handling.nap=0}
            cat.run(old == .bed ? "wakeUp()":"idle()")
        }
        next=cat.now+8
    }
    func finish(){
        cancel();save();cat.next=cat.now+18
        if !test{defaults.set(NSStringFromPoint(cat.pet.frame.origin),forKey:"origin")}
    }
    // The sprite canvas is square, inset three CSS points above the panel base.
    // Supply coordinates in units of the actual rendered width, including edge clamping.
    func frame(_ n:Int){
        guard let k=using,let p=pieces[k] else{return}
        if phase==n{return}
        phase=n
        let f=cat.pet.frame,r=p.panel.frame
        let x=(r.midX-f.midX)*CGFloat(facing)/f.width
        let y=(r.midY-f.minY-3)/f.width
        let w=r.width/f.width,h=r.height/f.width
        cat.run("careFrame(\(n),\(facing),[\(x),\(y),\(w),\(h),\(p.asset)])")
    }
    func stepFor(_ t:Double,_ sequence:[(Int,Double)])->Int {
        let total=sequence.reduce(0.0){$0+$1.1}
        var cursor=t.truncatingRemainder(dividingBy:total)
        for (pose,duration) in sequence {
            if cursor<duration{return pose}
            cursor-=duration
        }
        return sequence[0].0
    }
    func feedFrame(_ t:Double,_ food:Bool)->Int {
        if t<0.50 {return t<0.18 ? 0:t<0.35 ? 1:2}
        if food {
            return stepFor(t-0.5,[(2,0.18),(1,0.10),(6,0.12),(7,0.16),(6,0.12),(7,0.14),(8,0.22),(7,0.14),(6,0.11),(1,0.11),(2,0.26),(1,0.10),(6,0.13),(7,0.13),(6,0.12),(7,0.13),(8,0.29),(0,0.18),(1,0.13)])
        }
        return stepFor(t-0.5,[(2,0.10),(3,0.09),(4,0.10),(5,0.10),(3,0.08),(4,0.09),(5,0.09),(2,0.12),(3,0.08),(4,0.09),(5,0.10),(2,0.16),(1,0.26),(2,0.14),(3,0.08),(4,0.10),(5,0.11),(2,0.16)])
    }
    func sandFrame(_ t:Double)->Int {
        if t<0.22{return 0}
        if t>=1.94 && t<3.80{return 12}
        let forward=t<1.94
        return stepFor(t-(forward ? 0.22:3.80),forward ?
            [(9,0.14),(10,0.19),(11,0.17),(9,0.12),(10,0.17),(11,0.18),(9,0.14),(10,0.18),(11,0.43)] :
            [(9,0.20),(10,0.13),(11,0.20),(9,0.17),(10,0.15),(11,0.22),(9,0.14),(10,0.13),(11,0.21),(0,0.56)])
    }
    func tick(_ t:Double){
        let dt=max(0,min(0.12,t-last));last=t
        saved.advance(dt,sleep:cat.sleeping,active:cat.destination != nil || cat.chase>0)
        updateSupplies(dt)
        if t>flush {flush=t+15;save()}
        if saved.tucked{return}
        if drag==nil && NSEvent.pressedMouseButtons==0{
            let pt=NSEvent.mouseLocation
            for p in pieces.values where p.panel.isVisible && p.id != pour && !(pour == .can && p.id == .food) && !(pour == .jug && p.id == .water) {
                let ignore = !p.hit(pt)
                if p.panel.ignoresMouseEvents != ignore {p.panel.ignoresMouseEvents=ignore}
            }
        }
        if let k=using{
            let age=t-start
            switch k{
            case .scratch,.grass,.tube:useSupply(k,age)
            case .food,.water:
                let food=k == .food
                frame(feedFrame(age,food))
                let amount=age<0.5 ? 0:min(dt*0.176,food ? saved.food:saved.water,(food ? saved.hunger:saved.thirst)/89)
                if food{saved.food-=amount;saved.hunger=max(0,saved.hunger-amount*89)}
                else {saved.water-=amount;saved.thirst=max(0,saved.thirst-amount*89)}
                saved.urge=min(100,saved.urge+amount*55);saved.reward(amount*9)
                refresh(k)
                if (food ? saved.food:saved.water)<=0 || (age>1.65 && (food ? saved.hunger:saved.thirst)<=1){
                    if food && cat.social.accepts("meal",cat.now,12) {
                        let old=cat.bond.flavors.favorite
                        cat.bond.flavors.learn(cat.bond.meal)
                        if cat.bond.flavors.favorite==cat.bond.meal {
                            saved.reward(5)
                            if old != cat.bond.meal {cat.memory("我最馋你开的"+Bond.foods[cat.bond.meal]+"罐头。")}
                        }
                        cat.saveBond()
                    }
                    
                    finish();cat.run(food ? "doDaily('clean')":"doDaily('lick')")
                }
            case .tray:
                refresh(k)
                frame(sandFrame(age))
                if age>5.9{saved.dirty=true;saved.urge=0;saved.reward(3);finish();leave()}
            case .bed:
                if age>18 && saved.tired<=0{finish()}
            default:
                if age>(k == .box ? 4:(cat.bond.favoriteToy==k ? 1.47:1.05)){
                    if k != .box{
                        let p=pieces[k]!,a=p.center
                        NSAnimationContext.runAnimationGroup{ctx in ctx.duration=0.24
                            let f=p.panel.screen?.visibleFrame ?? cat.screen.visibleFrame
                            let x=min(f.maxX-p.panel.frame.width,max(f.minX,a.x-p.panel.frame.width/2+CGFloat(facing)*60))
                            p.panel.animator().setFrameOrigin(NSPoint(x:x,y:p.panel.frame.minY))
                        }
                    }
                    finish()
                }
            }
            return
        }
        if cat.ledge.active || busy || t<next || !cat.roam || cat.sleeping || cat.destination != nil || cat.focus != nil || cat.tracking || cat.glass.dragging || cat.book.isVisible || cat.chase>0{return}
        next=t+7
        var plan=[Item]()
        if saved.urge>=69 && !saved.dirty && !saved.held{plan.append(.tray)}
        let bowls:[Item]=saved.thirst>=saved.hunger ? [.water,.food]:[.food,.water]
        for bowl in bowls where (bowl == .water ? saved.thirst:saved.hunger)>=55 && (bowl == .water ? saved.water:saved.food)>0{plan.append(bowl)}
        if saved.tired>74{plan.append(.bed)}
        let craving=cat.bond.playHours.favorite==cat.period
        let chance=craving ? 5:(cat.temperament=="爱玩" ? 9:19)
        if saved.energy>28 && saved.satisfaction>35 && Int.random(in:0..<chance)==0,
           let toy=cat.bond.toy(Item.allCases.filter{pieces[$0]?.panel.isVisible==true},roll:Int.random(in:0..<100)){plan.append(toy)}
        if t>handling.readyAt && saved.energy>25 && plan.allSatisfy({!pieces[$0]!.panel.isVisible}){
            if stock.grass==2 && pieces[.grass]!.panel.isVisible && Int.random(in:0..<3)==0 {plan.append(.grass)}
            if stock.wear<6 && pieces[.scratch]!.panel.isVisible && Int.random(in:0..<5)==0 {plan.append(.scratch)}
        }
        if let k=plan.first(where:{pieces[$0]!.panel.isVisible}){visit(k)}
    }
    func leave(){
        let f=cat.screen.visibleFrame,r=cat.pet.frame
        let dx:CGFloat=r.midX<f.midX ? cat.size:-cat.size
        cat.walkTo(NSPoint(x:max(f.minX,min(f.maxX-cat.size,r.minX+dx)),y:r.minY))
        exiting=true
    }
    var exiting=false
}
