import Cocoa
import WebKit
let defaults = UserDefaults.standard
let app = NSApplication.shared
let test = CommandLine.arguments.contains("--test")
class Glass:NSView {
    weak var owner:Companion!
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool {true}
    var first = NSPoint.zero, start = NSPoint.zero, dragging = false
    override func mouseDown(with event:NSEvent){
        first = NSEvent.mouseLocation
        start = window!.frame.origin
        dragging = false
        if !owner.sleeping {owner.stop()}
    }
    override func mouseDragged(with event:NSEvent){
        let pt = NSEvent.mouseLocation
        let x = pt.x-first.x, y = pt.y-first.y
        if !dragging && hypot(x,y)>4 {owner.stop();owner.sleeping=false;dragging=true;owner.run("act(11)");owner.book.orderOut(nil)}
        if dragging {owner.pet.setFrameOrigin(NSPoint(x:start.x+x,y:start.y+y));owner.guide(pt)}
    }
    override func mouseUp(with event:NSEvent){
        if dragging {
            dragging=false
            owner.ledge.previewTime=0;owner.guide(NSEvent.mouseLocation)
            let target=owner.ledge.previewTarget
            owner.clearGuide()
            if let target,owner.beginEdge(.perch,false,target:target) {
                owner.ledge.home=start;return
            }
            owner.place(window!.frame.origin);owner.run("act(15)");return
        }
        if event.clickCount==2 {owner.show(6);return}
        if owner.sleeping {owner.wake();return}
        if owner.acceptInvite(){return}
        let a=event.locationInWindow
        let x=a.x/bounds.width-0.5,y=a.y/bounds.width
        if x>0.29 && !owner.social.rolling {owner.action(10)}
        else {owner.petAt(.zone(x,y,rolling:owner.social.rolling))}
    }
    override func rightMouseDown(with event:NSEvent){if event.modifierFlags.contains(.option){NSMenu.popUpContextMenu(owner.menu(),with:event,for:self)}else{owner.show(6)}}
}
class Window:NSPanel {override var canBecomeKey:Bool {true}}
// The transparent margin above the cat may extend beyond the work area.
// AppKit otherwise clamps the whole canvas, pushing the paws below the rim.
final class PetPanel:NSPanel {
    var onLedge=false
    override func constrainFrameRect(_ frameRect:NSRect,to screen:NSScreen?)->NSRect {
        onLedge ? frameRect : super.constrainFrameRect(frameRect,to:screen)
    }
}
class Companion:NSObject, NSApplicationDelegate,WKScriptMessageHandler,WKNavigationDelegate,NSMenuDelegate {
    let pet=PetPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let book=Window(contentRect:NSRect(x:0,y:0,width:352,height:614),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    var web:WKWebView!, wardrobe:WKWebView!
    let glass=Glass()
    lazy var desk=Desktop(self)
    var bond=Bond()
    let social=Social()
    let ledge=Ledge()
    var shelfCache=[String:String]()

    var status:NSStatusItem!
    var size:CGFloat=245
    var outfit=(defaults.object(forKey:"huahuaFrames") as? Int) ?? 0, quiet=defaults.bool(forKey:"quiet")
    var sleeping=false, tracking=false, chase=0.0, next=0.0, focus:Date?
    var loaded=0,cityIndex=0,fetching=Set<Int>()
    var nextCheck=0.0,trialUntil=0.0
    var life=Life(),suit=0,trial=0,visibleSuit = -1
    var monitor:Any?,local:Any?
    func dismissOutside(){
        if book.isVisible && !book.frame.contains(NSEvent.mouseLocation){book.orderOut(nil)}
    }

    var roam = !defaults.bool(forKey:"stay")
    var destination:NSPoint?
    var direction=1
    var startStep=0.0, previousStep=0.0, walked=0.0, restEnd=0.0
    var resting=false
    var stepTimer:Timer?,stepSpeed=0.0
    var routeStart=NSPoint.zero
    func startStepping(){
        guard !test,stepTimer==nil else{return}
        let timer=Timer(timeInterval:1.0/60,repeats:true){[weak self] timer in
            guard let s=self else{timer.invalidate();return}
            if s.destination==nil && s.chase==0{timer.invalidate();s.stepTimer=nil;return}
            if s.pet.isVisible && !s.glass.dragging && !s.tracking {s.advance(s.now,NSEvent.mouseLocation)}
        }
        RunLoop.main.add(timer,forMode:.common);stepTimer=timer
    }
    func walkTo(_ dest:NSPoint){
        let t=now
        let reversing=destination != nil
        destination=dest
        let f=pet.frame
        routeStart=f.origin;stepSpeed=0;remainder = .zero
        direction=dest.x<f.minX ? -1:1
        startStep=t+(reversing ? 0.84:0.65);previousStep=startStep;walked=0;startStepping()
        run("turn(\(direction))")
    }
    func stroll(){
        stop();sleeping=false

        let f=screen.visibleFrame,r=pet.frame
        let sign:CGFloat=r.midX<f.midX ? 1:-1
        let x=r.minX+sign*min(size*CGFloat.random(in:1.55...3.6),f.width*0.45)
        let y=r.minY+CGFloat.random(in:-0.55...0.55)*size
        walkTo(NSPoint(x:max(f.minX,min(f.maxX-size,x)),y:max(f.minY,min(f.maxY-r.height,y))))
    }
    func advance(_ t:Double,_ pt:NSPoint){
        if chase>0 {
            if t>=chase {stop();run("say('下次一定抓到')");return}
            let f=screen.visibleFrame
            if f.contains(pt){
                let a=NSPoint(x:max(f.minX,min(f.maxX-size,pt.x-size*0.5)),y:max(f.minY,min(f.maxY-pet.frame.height,pt.y-size*0.31)))
                if destination==nil {walkTo(a)} else {destination=a}
            }
        }
        guard let a=destination,t>=startStep else{return}
        let r=pet.frame,dx=a.x-r.minX,dy=a.y-r.minY,d=hypot(dx,dy)
        if d<(chase>0 ? size*0.16:1.6) {
            if desk.goal != nil {desk.arrive();return}
            if desk.exiting {stop();return}
            if let trip=social.trip {
                stop()
                if trip == .nap {doze()}else{hello(trip == .reunion)}
                return
            }
            let caught=chase>0
            stop();if caught {action(12)}
            return
        }
        if dx*CGFloat(direction) < -size*0.18 {walkTo(a);return}
        let dt=max(0,min(0.043,t-previousStep));previousStep=t
        let cruise:CGFloat=chase>0 || desk.goal != nil ? 0.89:0.54
        let brake=sqrt(2*2.5*d/size)
        stepSpeed=min(cruise,brake,stepSpeed+dt*2.4)
        let step=min(d,dt*size*stepSpeed)
        // Keep subpixel residuals instead of losing slow steps to window rounding.
        remainder.x+=step*dx/d;remainder.y+=step*dy/d
        let scale=pet.backingScaleFactor
        let sx=(remainder.x*scale).rounded()/scale,sy=(remainder.y*scale).rounded()/scale
        if sx==0 && sy==0{return}
        pet.setFrameOrigin(NSPoint(x:r.minX+sx,y:r.minY+sy))
        let actual=pet.frame.origin
        let mx=actual.x-r.minX,my=actual.y-r.minY
        remainder.x-=mx;remainder.y-=my
        walked+=hypot(mx,my)/size
        run("walk(\(direction),\(walked),\((actual.x-routeStart.x)/size),\((actual.y-routeStart.y)/size))")
    }
    var remainder=NSPoint.zero
    var now:Double { ProcessInfo.processInfo.systemUptime }
    var screen:NSScreen {NSScreen.screens.first{$0.frame.contains(NSPoint(x:pet.frame.midX,y:pet.frame.midY))} ?? NSScreen.main!}
    func attach(_ panel:NSPanel)->WKWebView{
        panel.backgroundColor = .clear; panel.isOpaque=false;panel.hasShadow=panel===book
        panel.hidesOnDeactivate=false;panel.level = panel===book ? NSWindow.Level(rawValue:NSWindow.Level.floating.rawValue+6) : .floating
        panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
        let config=WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback=[]
        config.userContentController.add(self,name:"pet")
        let w=WKWebView(frame:panel.contentView!.bounds,configuration:config)
        w.setValue(false,forKey:"drawsBackground")
        w.autoresizingMask=[.width,.height]
        w.navigationDelegate=self
        panel.contentView!.addSubview(w)
        let url=Bundle.main.url(forResource:"index",withExtension:"html")!
        w.loadFileURL(url,allowingReadAccessTo:url.deletingLastPathComponent())
        return w
    }
    func applicationWillTerminate(_ note:Notification){if loaded==2 {desk.save();saveBond()}}
    func applicationDidFinishLaunching(_ note:Notification){
        if defaults.integer(forKey:"size")>0 {size=CGFloat(defaults.integer(forKey:"size"))}
        let frame=NSScreen.main!.visibleFrame
        let origin=defaults.string(forKey:"origin").map(NSPointFromString) ?? NSPoint(x:frame.maxX-size-48,y:frame.minY+18)
        place(origin)
        web=attach(pet);wardrobe=attach(book)
        glass.frame=web.bounds;glass.autoresizingMask=[.width,.height];glass.owner=self;pet.contentView!.addSubview(glass)
        status=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        status.button?.image=NSImage(systemSymbolName:"pawprint.fill",accessibilityDescription:"猪咪猪")
        status.button?.toolTip="猪咪猪"
        ledge.enabled = !storage.bool(forKey:"noEdges")
        ledge.swats = !storage.bool(forKey:"noSwats")
        ledge.again=now+75;ledge.nextPaw=now+10
        status.menu=menu()
        monitor=NSEvent.addGlobalMonitorForEvents(matching:[.leftMouseDown,.rightMouseDown]){[weak self] _ in self?.dismissOutside()}
        local=NSEvent.addLocalMonitorForEvents(matching:[.leftMouseDown,.rightMouseDown]){[weak self] e in self?.dismissOutside();return e}
        NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main){[weak self] _ in if let s=self{s.endEdge();s.place(s.pet.frame.origin);if s.loaded==2{s.desk.layout()}}}
    }
    func webView(_ w:WKWebView,didFinish navigation:WKNavigation!){
        loaded+=1
        if loaded != 2 {return}
        if test {roam=true;outfit=0;storage.removePersistentDomain(forName:"local.joym.huahua.tests")}
        life=(try? JSONDecoder().decode(Life.self,from:storage.data(forKey:"life6") ?? Data())) ?? Life()
        if storage.data(forKey:"life6")==nil && outfit != 0 {life.linked=false}
        if !availableCoats.contains(outfit) {outfit=0;storage.set(0,forKey:"huahuaFrames")}
        visibleSuit=outfit
        run("wear(\(outfit));quiet=\(quiet);act(14)")
        pet.orderFrontRegardless()
        desk.startUp();restoreBond();social.initiative=now+4
        next=now+10
        cityIndex=storage.integer(forKey:"city")
        push("choose",cityIndex)
        syncLife();if life.linked {weather()};nextCheck=now+90
        if test {
            precondition(weatherSuit(63,9)==0 && weatherSuit(73,1)==16 && weatherSuit(0,27)==17 && weatherSuit(3,15)==0)
            change(2);life.linked=true;suit=16;applySuit();precondition(actual==16 && outfit==2)
            suit=0;applySuit();precondition(actual==2)
            change(0);life.linked=true;persist()
            updateCity(1);updateCity(0)
        }
        Timer.scheduledTimer(withTimeInterval:0.05,repeats:true){[weak self] _ in self?.tick()}
        if test {
            if CommandLine.arguments.contains("--book17"){
                DispatchQueue.main.asyncAfter(deadline:.now()+1){self.checkBook()};return
            }
            if CommandLine.arguments.contains("--ledge"){DispatchQueue.main.asyncAfter(deadline:.now()+1.5){self.checkLedge()};return}
            if CommandLine.arguments.contains("--comfort"){DispatchQueue.main.asyncAfter(deadline:.now()+1.5){self.checkComfort()};return}
            if CommandLine.arguments.contains("--bond"){DispatchQueue.main.asyncAfter(deadline:.now()+1.8){self.checkBond()};return}
            if CommandLine.arguments.contains("--desktop"){DispatchQueue.main.asyncAfter(deadline:.now()+1){self.checkDesktop()};return}
            show(0)
            DispatchQueue.main.asyncAfter(deadline:.now()+1.6){self.check()}
        }
    }
    func checkBook(_ step:Int=0) {
        let order=[6,0,1,3,2]
        if step==order.count {checkShelf(0);return}
        let n=order[step]
        show(n)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.85) {
            let js="""
            (()=>{
              const el=document.querySelector('main')
              if(page!==\(n)||el.scrollWidth>el.clientWidth||/邮局|拍立得|旅行|雨衣/.test(document.body.innerText))return false
              if(page===6)return el.querySelectorAll('[data-item]').length===13 && [...el.querySelectorAll('img')].every(i=>i.naturalWidth>0)
              if(page===2)return el.querySelectorAll('.filmstrip img').length===8
              if(page===0)return coats.length===17 && !coats.includes(15)
              return el.innerText.length>5
            })()
            """
            self.wardrobe.evaluateJavaScript(js){v,e in
                precondition(v as? Bool==true,"page \(n)")
                self.wardrobe.takeSnapshot(with:nil){im,_ in
                    let png=NSBitmapImageRep(data:im!.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try! png.write(to:URL(fileURLWithPath:".work/book17-\(n).png"))
                    self.checkBook(step+1)
                }
            }
        }
    }
    func checkShelf(_ step:Int){
        let ids=[1,3,10,4,9,13,16,15,14,8,5,7,6,50]
        if step==ids.count {
            print("BOOK PASS 5 pages, 13 kits, clear")
            app.terminate(nil);return
        }
        let id=ids[step]
        show(6)
        let selector=id==50 ? ".shelfTitle button":"[data-item='\(id)']"
        wardrobe.evaluateJavaScript("document.querySelector(\"\(selector)\").click()"){_,e in
            precondition(e==nil)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.20){
                let actual=Set(Item.allCases.filter{self.desk.pieces[$0]?.panel.isVisible==true})
                precondition(actual==(Item(rawValue:id)?.kit ?? []) && !self.book.isVisible,"supply \(id)")
                self.checkShelf(step+1)
            }
        }
    }
    func check(){
        web.evaluateJavaScript("JSON.stringify([ready,problem])"){v,e in print(v as Any,e as Any)}
        let group=DispatchGroup()
        for (name,w) in [("pet",web!),("book",wardrobe!)]{
            group.enter()
            w.takeSnapshot(with:nil){im,err in
                if let d=im?.tiffRepresentation, let png=NSBitmapImageRep(data:d)?.representation(using:.png,properties:[:]) {try? png.write(to:URL(fileURLWithPath:".work/"+name+".png"))}
                group.leave()
            }
        }
        group.notify(queue:.main){
            self.web.callAsyncJavaScript("return await verifySets()",arguments:[:],in:nil,in:.page){result in
                switch result {
                case .success(let value):
                    if let url=value as? String,let data=Data(base64Encoded:String(url.dropFirst(22))){try? data.write(to:URL(fileURLWithPath:".work/all.png"))}
                    self.preview(0)
                case .failure(let error):print(error);app.terminate(nil)
                }
            }
        }
    }
    func preview(_ n:Int){
        if n>107 {
            self.book.orderOut(nil);self.stroll()
            DispatchQueue.main.asyncAfter(deadline:.now()+1.35){
                print("Walk distance",self.walked)
                self.previewSuit(16);self.action(3)
                self.show(3)
                self.saveTest("weather")
                DispatchQueue.main.asyncAfter(deadline:.now()+0.9){
                    self.show(6);self.saveTest("profile")
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.6){
                        self.show(2)
                        self.saveTest("open")
                    }
                }
                DispatchQueue.main.asyncAfter(deadline:.now()+2.5){
                    self.web.evaluateJavaScript("JSON.stringify([state,lastFrame,index])"){v,e in print(v as Any,e as Any);app.terminate(nil)}
                }
            }
            return
        }
        let js="preview(\(n))"
        web.evaluateJavaScript(js){v,e in
            if let url=v as? String,let data=Data(base64Encoded:String(url.dropFirst(22))){try? data.write(to:URL(fileURLWithPath:".work/frame\(n).png"))}
            self.preview(n+1)
        }
    }
    func saveTest(_ key:String){
        DispatchQueue.main.asyncAfter(deadline:.now()+0.5){
            self.wardrobe.takeSnapshot(with:nil){im,_ in
                if let d=im?.tiffRepresentation,let png=NSBitmapImageRep(data:d)?.representation(using:.png,properties:[:]){try? png.write(to:URL(fileURLWithPath:".work/"+key+".png"))}
            }
        }
    }
    func run(_ script:String){web.evaluateJavaScript(script){_,error in if let e=error {print(e)}}}
    func place(_ point:NSPoint){
        let f=(NSScreen.screens.first{$0.frame.contains(NSPoint(x:point.x+size/2,y:point.y+size/2))} ?? NSScreen.main!).visibleFrame
        let o=NSPoint(x:max(f.minX,min(f.maxX-size,point.x)),y:max(f.minY,min(f.maxY-size*1.19,point.y)))
        pet.setFrame(NSRect(origin:o,size:NSSize(width:size,height:round(size*1.19))),display:true)
        if !test {defaults.set(NSStringFromPoint(o),forKey:"origin")}
    }
    func show(_ n:Int){
        if !sleeping && desk.using==nil && !ledge.active {stop()}
        let heights:[Int:CGFloat]=[0:306,1:380,2:530,3:520,6:588]
        guard let height=heights[n] else{return}
        let f=screen.visibleFrame
        book.setContentSize(NSSize(width:362,height:min(f.height,height)))
        let r=pet.frame
        let x=r.minX-f.minX>372 ? r.minX-10-book.frame.width : r.maxX+10
        let y=max(f.minY,min(f.maxY-book.frame.height,r.minY+max(0,(r.height-book.frame.height)/2)))
        book.setFrameOrigin(NSPoint(x:max(f.minX,min(f.maxX-book.frame.width,x)),y:y))
        wardrobe.evaluateJavaScript("panel(\(actual),\(n),\(quiet),\(focus != nil))")
        if n==6 {
            let d=desk.saved
            let stats=[d.energy,d.hunger,d.thirst,d.urge,d.satisfaction].map{Int($0.rounded())}
            if shelfCache.isEmpty {push("shelfImages",shelfPictures)}
            wardrobe.evaluateJavaScript("portrait('\(desk.hint)',\(stats))")
        }
        if n==3 {weather()}
        book.alphaValue=book.isVisible ? 1:0
        book.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in context.duration=0.18;book.animator().alphaValue=1 }
    }
    func userContentController(_ userContentController:WKUserContentController,didReceive message:WKScriptMessage){
        guard let a=message.body as? [Any],a.count==2,let key=a[0] as? String,let n=a[1] as? Int else{return}
        switch key {
        case "sleepPose":
            if message.webView===web && sleeping && (16...19).contains(abs(n)) {
                desk.coverPose(abs(n),n<0 ? -1:1)
            }
        case "rolling":if message.webView===web {social.rolling=n==1}
        case "link":
            life.linked.toggle();trial=0;persist();applySuit();if life.linked {weather()}
        case "try":if (16...17).contains(n)||n==0 {previewSuit(n)}
        case "city":updateCity(n)
        case "refresh":weather(force:true)
        case "close":book.orderOut(nil)
        case "supply" where message.webView===wardrobe:
            if shelf.contains(where:{$0.0.rawValue==n}) || n==50 {desk.choose(n)}
        case "quick" where message.webView===wardrobe:
            book.orderOut(nil)
            switch n {
            case 0,1,2,3:
                let menus=[desk.menu(),edgeMenu(),bondMenu(),menu()]
                menus[n].popUp(positioning:nil,at:NSEvent.mouseLocation,in:nil)
            case 4:_=beginEdge(.perch,false)
            case 7:action(17)
            case 10...14:desk.choose([Item.bed,.food,.water,.tray,.brush][n-10].rawValue)
            default:break
            }
        case "panel":show(n)
        case "wear":change(n);book.orderOut(nil)
        case "act":book.orderOut(nil);action(n)
        default:break
        }
    }
    func change(_ n:Int){
        guard availableCoats.contains(n) else{return}
        life.linked=false;trial=0;outfit=n;storage.set(n,forKey:"huahuaFrames")
        persist();applySuit()
        if !sleeping && !ledge.active {run("say(dress[\(n)])")}
        
    }
    func stop(){
        endEdge()
        social.trip=nil;social.playRequested=nil;social.lastSpot=nil;social.pendingNap=nil
        desk.cancel();desk.exiting=false
        if destination != nil {
            destination=nil
            run("arrive()")
            if !test {defaults.set(NSStringFromPoint(pet.frame.origin),forKey:"origin")}
        }
        chase=0;next=now+Double.random(in:22...46)
        if resting {resting=false;sleeping=false;run("wakeUp()")}
    }
    func wake(){desk.fold();desk.handling.nap=0;stop();sleeping=false;run("wakeUp()")}
    func dailyAction(_ i:Int,invited:Bool=false){
        guard (0..<8).contains(i),desk.drag==nil,desk.pour==nil else{return}
        let choices=["lick","wash","knead","roll"]
        stop()
        sleeping=i>=4
        if sleeping {
            desk.handling.nap=0
            if invited {napStarted(i+12)}
            run("driftOff(false,\(i+12))")
        }else{
            desk.next=now+7
            run("doDaily('\(choices[i])')")
        }
    }
    func action(_ n:Int){
        if n==19 {stop();roam.toggle();defaults.set(!roam,forKey:"stay");next=now+6;return}
        stop();sleeping=n==3
        switch n {
        case 3:desk.handling.nap=0;run("driftOff(false,\(napPose()));say('醒了再陪你')")
        case 9,16:desk.saved.reward(desk.saved.curious ? 3:5);desk.save();run("act(\(n))")
        case 1:if desk.saved.energy<9 {run("say('先睡一会儿再追吧。')");return};chase=now+20;startStepping();run("act(1)")
        case 17:stroll()
        case 18:run("act(18)")

        case 6:
            status.button?.toolTip="猪咪猪"
            focus=focus==nil ? Date().addingTimeInterval(1500) : nil
            run(focus==nil ? "act(15);say('收工啦')" : "act(15);say('我陪你专心 25 分钟')")
        case 7:
            if let i=bond.clothes.favorite,availableCoats.contains(i),i != outfit,Int.random(in:0..<100)<60 {change(i)}
            else if let i=availableCoats.filter({$0 != outfit}).randomElement(){change(i)}
        case 8:quiet.toggle();defaults.set(quiet,forKey:"quiet");run("act(15);quiet=\(quiet);say('我又能说话了')")
        default:run("act(\(n))")
        }
    }
    var lastPoint=NSPoint.zero
    var previousY=0.0
    var strokeZone:TouchZone?
    var  lastTouch=0.0, touches=0.0, cooldown=0.0, previousX=0.0
    func canTouch(_ x:Double,_ y:Double)->Bool {
        if social.rolling {return y>0.015 && y<0.48 && abs(x)<0.41}
        if sleeping {return y>0.012 && y<0.52 && abs(x)<0.46}
        if destination != nil {return y>0.015 && y<0.68 && abs(x)<0.46}
        if y<0.025 || y>0.98 {return false}
        if y>0.53 {return abs(x+0.04)<0.235}
        return (x > -0.3 && x < 0.2) || (x>=0.2 && x<0.46 && y<0.44)
    }
    func tick(){
        let t=now
        if trial>0 && t>=trialUntil {previewSuit(0)}
        if t>=nextCheck {
            nextCheck=t+90;if life.linked {weather()}
            if book.isVisible {wardrobe.evaluateJavaScript("page===3"){v,_ in if v as? Bool==true {self.weather()}}}
        }
        if let end=focus {
            status.button?.toolTip="猪咪猪陪你专注 · 剩余 \(Int(ceil(end.timeIntervalSinceNow/60))) 分钟"
            if Date()>=end {focus=nil;status.button?.toolTip="猪咪猪";action(13)}
        }
        guard pet.isVisible else{return}
        if !test {desk.tick(t)}
        if ledge.active {return}
        if !test {socialTick(t)}
        let pt=NSEvent.mouseLocation,r=pet.frame
        let dx=pt.x-r.midX
        let x=dx/size,y=(pt.y-r.minY)/size
        let hit = canTouch(x,y)
        if !test && ledge.swats && t>ledge.nextPaw && t<next && !ledge.active && !social.rolling && !hit && t-lastTouch>2 && t>social.spaceUntil {
            let movement=hypot(pt.x-ledge.previousMouse.x,pt.y-ledge.previousMouse.y)
            if abs(x)>0.30 && abs(x)<0.43 && y>0.31 && y<0.64 && movement>1 && movement<28 && CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:.keyDown)>2 {
                ledge.nextPaw=t+20
                if beginEdge(.paw,true){return}
            }
        }
        ledge.previousMouse=pt
        if t-lastTouch>0.65 {touches=0}
        if chase>0 || abs(pt.x-lastPoint.x)>1 || abs(pt.y-lastPoint.y)>1 {
            lastPoint=pt
            let vy=r.minY+size*0.73-pt.y
            let d=max(110,hypot(dx,vy))
            run("look(\(dx/d),\(vy/d))")
        }
        if !desk.busy && destination==nil && hit && y<0.88 && !tracking && !book.isVisible && !test && !sleeping && !glass.dragging && chase==0 && t>cooldown && focus==nil {
            let zone=TouchZone.zone(x,y,rolling:social.rolling)
            if strokeZone != zone {touches=0;strokeZone=zone}
            let delta=hypot(previousX-x,previousY-y)
            if delta>0.01 && delta<0.29 {touches+=delta;lastTouch=t}
            if touches>0.43 {touches=0;cooldown=t+2.1;petAt(zone)}
        }
        previousX=x;previousY=y
        if !glass.dragging && !tracking && NSEvent.pressedMouseButtons==0 {pet.ignoresMouseEvents = !hit || t<ledge.grace}
        if test && !glass.dragging && !tracking {advance(t,pt)}
        if resting && t>=restEnd {wake()}
        if !desk.busy && t>next && destination==nil && !sleeping && !glass.dragging && !tracking && focus==nil && !book.isVisible && !test {
            next=t+Double.random(in:22...46)
            let pick=Int.random(in:0..<10)
            if roam && desk.saved.energy<22 {
                findRest()
            }
            else if roam && !quiet && ledge.enabled && t>ledge.again && NSEvent.pressedMouseButtons==0 && CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:.keyDown)>5 {
                ledge.again=t+45
                _=beginEdge([Excursion.perch,.peek,.dock].randomElement()!,true)
            }
            else if initiative(t) {return}
            else if pick>=6 {dailyAction(pick-6)}
            else if roam && pick<4 {stroll()}
            else if pick==4 {action(Bool.random() ? 18:20)}
            else if roam {findRest()}
        }
    }
    func menu()->NSMenu {
        let m=NSMenu();m.delegate=self;fill(m);return m
    }
    func menuNeedsUpdate(_ menu:NSMenu){fill(menu)}
    func menuWillOpen(_ menu:NSMenu){tracking=true;if !sleeping && desk.using==nil && !ledge.active {stop()}}
    func menuDidClose(_ menu:NSMenu){tracking=false}
    func fill(_ m:NSMenu){
        m.removeAllItems()
        func item(_ name:String,_ id:Int){let a=m.addItem(withTitle:name,action:#selector(selectItem(_:)),keyEquivalent:"");a.target=self;a.tag=id}
        item("照顾猪咪猪",26)
        let state=NSMenuItem(title:"猪咪猪的状态 · "+desk.hint,action:nil,keyEquivalent:"")
        state.submenu=desk.conditionMenu();m.addItem(state)
        let memories=NSMenuItem(title:"猪咪猪记得的事",action:nil,keyEquivalent:"")
        memories.submenu=bondMenu();m.addItem(memories)
        let outside=NSMenuItem(title:"窗口和 Dock",action:nil,keyEquivalent:"")
        outside.submenu=edgeMenu();m.addItem(outside)
        let objects=NSMenuItem(title:"桌面用品",action:nil,keyEquivalent:"")
        objects.submenu=desk.menu();m.addItem(objects)
        let daily=NSMenuItem(title:"猪咪猪的小动作",action:nil,keyEquivalent:"")
        let options=NSMenu()
        for (i,label) in ["舔毛","洗脸","踩奶","翻肚皮","蜷成一团睡","捂着脸睡","侧躺伸腿睡","露肚皮睡"].enumerated(){
            if i==4 {options.addItem(.separator())}
            let button=options.addItem(withTitle:label,action:#selector(selectItem(_:)),keyEquivalent:"")
            button.target=self;button.tag=60+i
        }
        daily.submenu=options;m.addItem(daily)
        item("天气 · "+city.name,23);item(life.linked ? "关闭天气换装":"开启天气换装",33)
        m.addItem(.separator())
        item("去散散步",17);item(roam ? "留在原地":"自由走动",19)
        m.addItem(.separator())
        item("衣柜",20);item("陪伴设置",21);item("相册",22)
        m.addItem(.separator());item((sleeping) ? "轻轻叫醒":"睡个好觉",3)
        
        
        m.addItem(.separator())
        for (s,label) in [(150,"小小只"),(214,"刚刚好"),(294,"大抱抱")] {item(label,s);if Int(size)==s {m.items.last!.state = .on}}
        item(pet.isVisible ? "暂时藏起来":"叫猪咪猪回来",30);item("退出花花",31)
    }
    @objc func selectItem(_ sender:NSMenuItem){
        let id=sender.tag
        if id==33 {life.linked.toggle();trial=0;persist();applySuit();if life.linked {weather()};return}
        if id==31 {desk.save();app.terminate(nil);return}
        if id==30 && pet.isVisible {cancelInvite();stop();run("paused=true");pet.orderOut(nil);desk.show();book.orderOut(nil);return}
        pet.orderFrontRegardless();desk.show()
        run("paused=false;lastFrame='';if(state==='idle')idle()")
        if ledge.active && id != 20 {endEdge()}
        if id>=100 {stop();size=CGFloat(id);defaults.set(id,forKey:"size");place(pet.frame.origin);desk.layout();book.orderOut(nil)}
        else if id==30 {run("paused=false;lastFrame='';if(state==='idle')idle()");place(pet.frame.origin)}
        
        else if (60...67).contains(id) {book.orderOut(nil);dailyAction(id-60,invited:true)}
        else if id>=20 {show(id-20)}
        else if id==3 && (sleeping) {wake()}
        else if id==3 && desk.pieces[.bed]?.panel.isVisible==true {desk.visit(.bed,invited:true)}
        else if id==3 {action(3);napStarted(nil)}
        else {action(id)}
    }
}
let companion=Companion()
app.setActivationPolicy(.accessory)
app.delegate=companion
app.run()
