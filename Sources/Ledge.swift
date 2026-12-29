import Cocoa

enum Excursion:Int,CaseIterable {
    case perch=70,peek,dock,paw
    var label:String {switch self{
    case .perch:return "跳上窗口趴一会儿"
    case .peek:return "藏到窗口后探头"
    case .dock:return "沿 Dock 散步"
    case .paw:return "伸爪扑光标"
    }}
}
struct Rim {
    let id:CGWindowID
    let pid:pid_t
    let frame:NSRect
    let layer:Int
    // WindowServer may report a display-sized transparent menu-bar surface.
    var occludes:Bool {layer>=0 && layer<NSWindow.Level.mainMenu.rawValue}
    static func visible()->[Rim]{
        // WindowServer geometry only. No titles, contents, accessibility or input events.
        guard let list=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]],
              let top=NSScreen.screens.first?.frame.maxY else{return []}
        return list.compactMap{entry in
            guard let id=entry[kCGWindowNumber as String] as? UInt32,
                  let pid=entry[kCGWindowOwnerPID as String] as? Int32,
                  pid != getpid(),
                  let z=entry[kCGWindowLayer as String] as? Int,
                  let bounds=entry[kCGWindowBounds as String] as? NSDictionary,
                  let r=CGRect(dictionaryRepresentation:bounds),
                  (entry[kCGWindowAlpha as String] as? Double ?? 1)>0.1 else{return nil}
            return Rim(id:id,pid:pid,frame:NSRect(x:r.minX,y:top-r.maxY,width:r.width,height:r.height),layer:z)
        }
    }
}
final class Ledge {
    var mode:Excursion?
    var home=NSPoint.zero,goal=NSPoint.zero,from=NSPoint.zero
    var window:Rim?,display:NSScreen?
    var start=0.0,flight=0.0,poll=0.0,again=0.0,nextPaw=0.0
    var returning=false,automatic=false,enabled=true,swats=true
    var sign=1,side=1,scale=1.0,offset=0.5
    var edge=NSRect.zero
    var timer:Timer?
    var lastKey="",previousMouse=NSPoint.zero
    var grace=0.0
    var dockPID:pid_t = -1
    var active:Bool {mode != nil}
    var testWindows:[Rim]?
    var testCursor:NSPoint?
    var preview:NSPanel?
    var previewTarget:Rim?
    var previewTime=0.0
    // Only land where both the ledge and the silhouette above it are visible.
    static func landing(_ w:Rim, in list:[Rim], safe:NSRect, size:CGFloat, near x:CGFloat)->(x:CGFloat,scale:CGFloat)?{
        let r=w.frame, area=r.intersection(safe), gap=safe.maxY-r.maxY
        guard w.layer==0,area.width>145,area.height>70,gap>=size*0.285,
              let i=list.firstIndex(where:{$0.id==w.id && $0.pid==w.pid}) else{return nil}
        let scale=min(1,(gap-2)/(size*0.66), (area.width-24)/(size*0.9))
        guard scale>=0.40 else{return nil}
        let minimum=size*0.45*0.4
        let zone=NSRect(x:area.minX,y:r.maxY-8,width:area.width,height:8+size*scale*0.66)
        var spans=[(area.minX+10,area.maxX-10)]
        for front in list.prefix(i) where front.occludes && front.frame.intersects(zone) {
            let b=front.frame.insetBy(dx:-5,dy:0)
            var rest=[(CGFloat,CGFloat)]()
            for (a,c) in spans {
                if b.minX-a>=2*minimum {rest.append((a,min(c,b.minX)))}
                if c-b.maxX>=2*minimum {rest.append((max(a,b.maxX),c))}
            }
            spans=rest
        }
        var best:(x:CGFloat,scale:CGFloat)?
        var cost=CGFloat.infinity
        for (a,b) in spans where b-a>=2*minimum {
            let ratio=min(scale,(b-a)/(size*0.90))
            let half=size*ratio*0.45
            let center=min(b-half,max(a+half,x))
            let distance=abs(center-x)+(scale-ratio)*size*0.4
            if distance<cost {best=(center,ratio);cost=distance}
        }
        return best
    }
    static func dockLine(_ f:NSRect,_ safe:NSRect,_ list:[Rim],_ pid:pid_t)->NSRect{
        // If auto-hidden, use the lower work-area edge. Never summon the Dock.
        if let dock=list.first(where:{$0.pid==pid && $0.layer>0 && $0.frame.intersects(f) && $0.frame.width>240 && $0.frame.height>20 && $0.frame.height<200 && abs($0.frame.minY-f.minY)<14}){
            return NSRect(x:max(safe.minX,dock.frame.minX),y:max(safe.minY,dock.frame.maxY),width:min(dock.frame.width,safe.width),height:1)
        }
        return NSRect(x:safe.minX,y:safe.minY,width:safe.width,height:1)
    }
    static func sideFor(_ r:NSRect,_ f:NSRect,_ s:CGFloat)->Int?{
        let left=r.minX-f.minX,right=f.maxX-r.maxX
        guard max(left,right)>s*0.215 else{return nil}
        return left>=right ? -1:1
    }
    static func smooth(_ x:Double)->Double{
        let u=max(0,min(1,x));return u*u*(3-2*u)
    }
    static func arc(_ a:NSPoint,_ b:NSPoint,_ t:Double,_ size:CGFloat)->NSPoint{
        let u=max(0,min(1,t)),h=max(size*0.41,abs(b.y-a.y)*0.42+size*0.16)
        return NSPoint(x:a.x+(b.x-a.x)*u,y:a.y+(b.y-a.y)*u+4*h*u*(1-u))
    }
}

extension Companion {
    func edgeMenu()->NSMenu{
        let m=NSMenu()
        func add(_ title:String,_ id:Int)->NSMenuItem{
            let a=m.addItem(withTitle:title,action:#selector(edgeCommand(_:)),keyEquivalent:"")
            a.target=self;a.tag=id;return a
        }
        if ledge.active {_=add("回到原来的位置",74);m.addItem(.separator())}
        for k in Excursion.allCases {_=add(k.label,k.rawValue)}
        m.addItem(.separator())
        add("偶尔自己去窗口和 Dock 玩",75).state=ledge.enabled ? .on:.off
        add("光标经过时偶尔伸爪",76).state=ledge.swats ? .on:.off
        return m
    }
    @objc func edgeCommand(_ sender:NSMenuItem){
        let l=ledge
        switch sender.tag{
        case 74:endEdge()
        case 75:l.enabled.toggle();storage.set(!l.enabled,forKey:"noEdges");if !l.enabled && l.mode != .paw {endEdge()}
        case 76:l.swats.toggle();storage.set(!l.swats,forKey:"noSwats");if !l.swats && l.mode == .paw {endEdge()}
        default:
            if let k=Excursion(rawValue:sender.tag){
                endEdge()
                if !pet.isVisible {pet.orderFrontRegardless();desk.show();run("paused=false;idle()")}
                _=beginEdge(k,false)
            }
        }
    }
    func edgeWindows()->[Rim]{if test,let w=ledge.testWindows{return w};return Rim.visible()}
    func edgePoint()->NSPoint{if test,let p=ledge.testCursor{return p};return NSEvent.mouseLocation}
    func aimWindow(_ w:Rim,_ safe:NSRect,_ list:[Rim])->Bool{
        let l=ledge,r=w.frame,area=r.intersection(safe)
        if l.mode == .perch {
            guard let spot=Ledge.landing(w,in:list,safe:safe,size:size,near:r.minX+l.offset*r.width) else{return false}
            l.scale=spot.scale
            l.goal=NSPoint(x:spot.x-size/2,y:r.maxY-3-size*4/256*l.scale)
        }else{
            guard area.width>size*0.8,area.height>100,let i=list.firstIndex(where:{$0.id==w.id}) else{return false}
            let side=l.side
            let room=side<0 ? r.minX-safe.minX:safe.maxX-r.maxX
            guard room>size*0.19 else{return false}
            l.scale=min(1,room/(size*0.32),area.height/(size*0.75))
            let x=side<0 ? r.minX:r.maxX
            let strip=NSRect(x:x+(side<0 ? -size*l.scale*0.33:0)-5,y:area.midY-size*l.scale*0.3,width:size*l.scale*0.33+10,height:size*l.scale*0.67)
            guard !list.prefix(i).contains(where:{$0.occludes && $0.frame.intersects(strip)}) else{return false}
            l.goal=NSPoint(x:x,y:area.midY-size*l.scale*0.28)
        }
        return true
    }
    func clearGuide(){
        ledge.preview?.orderOut(nil);ledge.previewTarget=nil
    }
    func guide(_ point:NSPoint){
        let l=ledge
        guard now>=l.previewTime else{return}
        l.previewTime=now+0.04
        guard !sleeping,!desk.busy,focus==nil,let f=NSScreen.screens.first(where:{$0.visibleFrame.contains(point)})?.visibleFrame else{clearGuide();return}
        let list=edgeWindows()
        for w in list where abs(w.frame.maxY-point.y)<24 && w.frame.minX<=point.x && point.x<=w.frame.maxX {
            guard let spot=Ledge.landing(w,in:list,safe:f,size:size,near:point.x),abs(spot.x-point.x)<size*spot.scale*0.5 else{continue}
            if l.preview==nil {
                let bar=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
                bar.isOpaque=false;bar.backgroundColor = .clear;bar.ignoresMouseEvents=true
                bar.level=NSWindow.Level(rawValue:NSWindow.Level.floating.rawValue+1)
                let v=bar.contentView!;v.wantsLayer=true;v.layer?.cornerRadius=3
                v.layer?.backgroundColor=NSColor(calibratedRed:0.12,green:0.41,blue:0.88,alpha:1).cgColor
                v.layer?.borderWidth=1;v.layer?.borderColor=NSColor.white.cgColor
                l.preview=bar
            }
            let half=size*spot.scale*0.45
            l.preview?.setFrame(NSRect(x:spot.x-half,y:w.frame.maxY-3,width:2*half,height:6),display:true)
            l.preview?.orderFrontRegardless();l.previewTarget=w;return
        }
        clearGuide()
    }
    func beginEdge(_ requested:Excursion,_ auto:Bool,target:Rim?=nil)->Bool{
        let l=ledge,screen=self.screen,f=screen.visibleFrame,r=pet.frame,pt=edgePoint()
        guard !l.active,!desk.busy,!sleeping,!glass.dragging,!book.isVisible,focus==nil,pet.isVisible,loaded==2 else{
            if !auto {run("say('等我忙完或睡醒再玩吧。')")}
            return false
        }
        if auto && (!roam || quiet || destination != nil || chase>0 || social.invitation != nil || desk.saved.energy<28 || tracking || NSEvent.pressedMouseButtons != 0){return false}
        l.mode=requested;l.scale=1;l.automatic=auto;l.display=screen;l.home=r.origin;l.from=r.origin
        l.window=nil;l.returning=false;l.lastKey="";l.poll=0
        func fail(_ s:String)->Bool{l.mode=nil;if !auto{run("say('\(s)')")};return false}
        if requested == .perch || requested == .peek {
            let list=edgeWindows()
            for w in list where w.layer==0 && w.frame.width>145 && w.frame.height>70 {
                if let target, (target.id != w.id || target.pid != w.pid || abs(pt.y-w.frame.maxY)>30){continue}
                l.offset=target == nil ? min(0.82,max(0.18,(r.midX-w.frame.minX)/w.frame.width)) : (pt.x-w.frame.minX)/w.frame.width
                if requested == .peek {
                    guard let side=Ledge.sideFor(w.frame,f,size) else{continue}
                    l.side=side
                    if !aimWindow(w,f,list){l.side = -side}
                }
                if aimWindow(w,f,list){
                    l.window=w
                    if requested == .perch {l.offset=(l.goal.x+size/2-w.frame.minX)/w.frame.width}
                    break
                }
            }
            if l.window==nil {return fail(requested == .perch ? "把窗口往下挪一点，露出上沿吧。":"窗口两侧要留点空哦。")}
        }else if requested == .dock{
            l.dockPID=NSRunningApplication.runningApplications(withBundleIdentifier:"com.apple.dock").first?.processIdentifier ?? -1
            l.edge=Ledge.dockLine(screen.frame,f,edgeWindows(),l.dockPID)
            guard l.edge.width>size*1.15 else{return fail("这里太窄啦。")}
            l.side=r.midX<l.edge.midX ? 1:-1
            l.goal=NSPoint(x:l.edge.midX-size/2-CGFloat(l.side)*min(size*1.14,(l.edge.width-size)*0.48),y:l.edge.minY-3-size*0.016)
        }else{
            guard f.contains(pt) else{return fail("把鼠标移到我这块屏幕上吧。")}
            let d=pt.x>f.midX ? 1:-1
            l.side=auto ? (pt.x>r.midX ? 1:-1):d
            l.goal=auto ? r.origin:NSPoint(x:max(f.minX,min(f.maxX-size,pt.x-size*(0.5+0.37*CGFloat(d)))),y:max(f.minY,min(f.maxY-size*0.8,pt.y-size*0.47)))
        }
        // Clear the old intent before entering the click-through sequence.
        let chosen=l.mode;l.mode=nil;stop();l.mode=chosen;pet.onLedge=true
        l.sign=l.goal.x<r.minX ? -1:1
        l.start=now;l.again=now+150;l.nextPaw=now+75
        l.flight=min(1.20,0.55+hypot(l.goal.x-r.minX,l.goal.y-r.minY)/size*0.115)
        pet.ignoresMouseEvents=true
        run("cancel();say('');state='ledge'")
        if !test{
            let timer=Timer(timeInterval:1.0/60,repeats:true){[weak self] _ in
                guard let self else{return};self.edgeStep(self.now)
            }
            l.timer=timer;RunLoop.main.add(timer,forMode:.common)
        }
        return true
    }
    func endEdge(){
        let l=ledge
        guard l.active else{return}
        l.timer?.invalidate();l.timer=nil;l.mode=nil;l.window=nil
        pet.alphaValue=1;pet.ignoresMouseEvents=true
        pet.onLedge=false;place(l.home);run("idle()")
        next=now+28;desk.next=now+5;l.grace=now+0.85
        l.again=now+125;l.nextPaw=now+70
    }
    func edgePose(_ a:Int,_ b:Int,_ u:Double,_ dir:Int,_ scale:Double=1,_ angle:Double=0,_ cut:Double = -1){
        let l=ledge
        let key="edgeFrame(\(a),\(b),\(u),\(dir),\(scale),\(angle),\(cut))"
        if l.lastKey != key {l.lastKey=key;run(key)}
    }
    func goHome(_ t:Double){
        let l=ledge
        l.returning=true;l.window=nil;l.start=t;l.from=pet.frame.origin;l.goal=l.home
        l.sign=l.goal.x<l.from.x ? -1:1
        l.flight=min(1.15,0.51+hypot(l.goal.x-l.from.x,l.goal.y-l.from.y)/size*0.11)
    }
    func edgeStep(_ t:Double){
        let l=ledge
        guard let mode=l.mode,let screen=l.display else{return}
        let f=screen.visibleFrame,pt=edgePoint(),age=max(0,t-l.start)
        if !pet.isVisible || focus != nil || age>45 || (l.automatic && (quiet || !roam)) {endEdge();return}
        if !l.returning && t>=l.poll && mode != .paw{
            l.poll=t+(mode == .dock ? 0.12:0.04)
            let list=edgeWindows()
            if let w=l.window{
                guard let fresh=list.first(where:{$0.id==w.id && $0.pid==w.pid && $0.layer==0}) else{endEdge();return}
                let expected=fresh.frame.minX+l.offset*fresh.frame.width
                guard aimWindow(fresh,f,list),mode != .perch || abs(l.goal.x+size/2-expected)<size*0.32 else{endEdge();return}
                l.window=fresh
            }else if mode == .dock{
                l.edge=Ledge.dockLine(screen.frame,f,list,l.dockPID)
                l.goal.y=l.edge.minY-3-size*0.016
            }
        }
        let near=pet.frame.contains(pt)
        let faded=near && mode != .paw && !tracking
        let alpha:CGFloat=faded ? 0.34:1
        if abs(pet.alphaValue-alpha)>0.02 {pet.alphaValue+=(alpha-pet.alphaValue)*0.27}
        if mode == .peek {
            let s=CGFloat(l.side)
            let show=Ledge.smooth((age-0.25)/0.63)-Ledge.smooth((age-2.15)/0.48)+Ledge.smooth((age-3.05)/0.55)-Ledge.smooth((age-5.5)/0.6)
            if age>6.14 {endEdge();return}
            let reveal=0.32*show
            let cut=0.96-reveal
            let x=l.goal.x-s*size*l.scale*(cut-0.5)
            pet.setFrameOrigin(NSPoint(x:x-size/2,y:l.goal.y+size*0.03*sin(age*2)))
            edgePose(5,6,Ledge.smooth((age-1.15)/0.6),l.side,l.scale,0,cut)
            return
        }
        let quick=mode == .paw && l.automatic
        if mode == .paw && !quick && !l.returning && age<0.28 && f.contains(pt) {
            // Take aim after the pointer leaves the menu. Never chase it across the screen.
            let dir=pt.x>f.midX ? 1:-1
            l.side=dir
            l.goal=NSPoint(x:max(f.minX,min(f.maxX-size,pt.x-size*(0.5+0.37*CGFloat(dir)))),y:max(f.minY,min(f.maxY-size*0.8,pt.y-size*0.52)))
            l.sign=l.goal.x<l.home.x ? -1:1
        }
        let d=l.sign
        let u=(age-0.29)/l.flight
        if !quick && u<1{
            if u<0{
                let a=l.returning && mode == .perch ? 5:7
                edgePose(a,0,Ledge.smooth(age/0.26),d,l.returning ? l.scale:1)
            }else{
                var p=Ledge.arc(l.from,l.goal,u,size)
                let blend=Ledge.smooth(u)
                let s=l.returning ? l.scale+(1-l.scale)*blend:1+(l.scale-1)*blend
                let angle=(-0.12+0.56*u)*sin(.pi*u)
                // Taper the arc where the menu bar limits clearance. Keep both
                // endpoints exact, including takeoff from a high window.
                let baseline=l.from.y+(l.goal.y-l.from.y)*u
                let silhouette=0.63+0.23*Ledge.smooth(u/0.17)*Ledge.smooth((1-u)/0.16)
                let available=max(0,f.maxY-baseline-size*silhouette*s-3)
                p.y=baseline+available*tanh((p.y-baseline)/max(0.01,available))
                pet.setFrameOrigin(p)
                if u<0.16 {edgePose(0,1,Ledge.smooth(u/0.16),d,s,angle)}
                else if u<0.66 {edgePose(1,1,0,d,s,angle)}
                else if u<0.84 {edgePose(1,2,Ledge.smooth((u-0.66)/0.18),d,s)}
                else {edgePose(2,0,Ledge.smooth((u-0.84)/0.16),d,s)}
            }
            return
        }
        let v=quick ? age:age-0.29-l.flight
        if l.returning {
            pet.setFrameOrigin(l.home)
            edgePose(0,7,Ledge.smooth(v/0.36),d)
            if v>0.38{endEdge()};return
        }
        switch mode{
        case .perch:
            pet.setFrameOrigin(l.goal)
            if v<0.34{edgePose(0,5,Ledge.smooth(v/0.34),d,l.scale)}
            else{edgePose(5,6,Ledge.smooth((v-0.34)/0.5),d,l.scale*(1+0.009*sin(v*2)))}
            if v>18 && NSEvent.pressedMouseButtons==0 {goHome(t)}
        case .dock:
            dockPatrol(v,t)
        case .paw:
            pet.setFrameOrigin(l.goal)
            let side=l.side
            let aim=atan2(pet.frame.minY+0.52*size-pt.y,max(0.12*size,abs(pt.x-pet.frame.midX)))
            let a=min(0.34,max(-0.32,aim))
            let reach=Ledge.smooth((v-0.16)/0.215)-Ledge.smooth((v-0.49)/0.27)+0.91*(Ledge.smooth((v-0.90)/0.18)-Ledge.smooth((v-1.22)/0.29))
            if v<0.16 && !quick {edgePose(0,7,Ledge.smooth(v/0.16),side)}
            else {edgePose(7,3,reach,side,1,a*reach)}
            if v>1.69 {if quick{endEdge()}else{goHome(t)}}
        case .peek:break
        }
    }
    func dockPatrol(_ v:Double,_ t:Double){
        let l=ledge
        let span=min(2.28*size,max(0,(l.edge.width-size)*0.96))
        let duration=span/(size*0.65)+0.45
        let cycle=duration+0.84
        let k=Int(v/cycle)
        if k>=2 {goHome(t);return}
        let dir=k==0 ? l.side:-l.side
        let local=v-Double(k)*cycle
        let u=min(1,local/duration)
        let distance=span*(u-sin(2*Double.pi*u)/(2*Double.pi))
        let x=l.edge.midX-size/2+CGFloat(dir)*(distance-span/2)
        pet.setFrameOrigin(NSPoint(x:x,y:l.goal.y))
        if k==0 && local<0.23 {
            edgePose(0,4,Ledge.smooth(local/0.23),dir)
        }else if local<duration {
            let actual=(pet.frame.minX-(l.edge.midX-size/2-CGFloat(dir)*span/2))/size
            l.lastKey=""
            run("dockStep(\(dir),\(abs(actual)),\(actual))")
        }else{
            let i=min(8,Int((local-duration)/0.093))
            let key="paint('f\(4-abs(i-4))',\(i<4 ? dir:-dir))"
            if l.lastKey != key {l.lastKey=key;run(key)}
        }
    }
}

extension Companion {
    func checkLedge(){
        precondition(test)
        let f=screen.visibleFrame,l=ledge,s=size
        let pos=pet.frame.origin
        if CommandLine.arguments.contains("--live16"){
            let path=".work/fixture16-"
            func fixture()->Rim?{
                guard let n=try? String(contentsOfFile:path+"id",encoding:.utf8),let id=UInt32(n) else{return nil}
                return Rim.visible().first{$0.id==id}
            }
            guard let w=fixture() else{print("No fixture");app.terminate(nil);return}
            let point=NSPoint(x:w.frame.midX,y:w.frame.maxY)
            l.testCursor=point
            guide(point)
            precondition(l.previewTarget?.id==w.id)
            clearGuide()
            precondition(beginEdge(.perch,false,target:w))
            let time=l.start+l.flight+1.5
            edgeStep(time)
            let start=pet.frame
            print("FIRST",w.frame,start)
            precondition(abs(start.midX-point.x)<2 && abs(start.minY+3+size*l.scale/64-point.y)<2)
            FileManager.default.createFile(atPath:path+"move",contents:nil)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.55){
                self.edgeStep(time+0.7)
                let moved=self.pet.frame
                print("MOVED",moved)
                precondition(abs(moved.midX-start.midX-75)<2 && abs(moved.minY-start.minY-45)<2)
                FileManager.default.createFile(atPath:path+"close",contents:nil)
                DispatchQueue.main.asyncAfter(deadline:.now()+0.55){
                    self.edgeStep(time+1.5)
                    precondition(!l.active && self.pet.frame.origin==pos)
                    print("REAL WINDOW PASS");app.terminate(nil)
                }
            }
            return
        }
        let win=Rim(id:121,pid:31,frame:NSRect(x:f.midX-220,y:f.midY-200,width:440,height:300),layer:0)
        let cover=Rim(id:122,pid:32,frame:f,layer:0)
        let blocker=Rim(id:123,pid:33,frame:NSRect(x:win.frame.midX,y:f.minY,width:f.width/2,height:f.height),layer:0)
        precondition(Ledge.landing(win,in:[cover,win],safe:f,size:s,near:f.midX)==nil)
        l.testWindows=[cover,win]
        precondition(!beginEdge(.perch,false) && !l.active)
        l.testWindows=[Rim(id:888,pid:44,frame:f,layer:24),blocker,win]
        precondition(beginEdge(.perch,false) && l.window?.id==win.id && l.goal.x+s/2<s*0.01+win.frame.midX)
        endEdge()
        l.testWindows=[win];l.testCursor=NSPoint(x:f.midX+100,y:f.midY)
        let hidden=Ledge.dockLine(screen.frame,f,[],555)
        precondition(hidden.minY==f.minY)
        let fakeDock=Rim(id:42,pid:555,frame:NSRect(x:f.midX-360,y:screen.frame.minY,width:720,height:105),layer:20)
        precondition(Ledge.dockLine(screen.frame,f,[fakeDock],555).minY==max(f.minY,fakeDock.frame.maxY))
        precondition(beginEdge(.perch,false))
        l.testWindows=[Rim(id:133,pid:40,frame:NSRect(x:f.minX,y:f.minY,width:320,height:155),layer:0),win]
        let t=l.start+l.flight+1.55
        edgeStep(t)
        precondition(pet.ignoresMouseEvents && abs(pet.frame.minY+3+0.015*s-win.frame.maxY)<2)
        let old=pet.frame
        l.testWindows=[Rim(id:121,pid:31,frame:win.frame.offsetBy(dx:52,dy:40),layer:0)]
        edgeStep(t+0.08)
        precondition(abs(pet.frame.minX-old.minX-52)<2 && abs(pet.frame.minY-old.minY-40)<2)
        l.testWindows=[];edgeStep(t+0.18)
        precondition(!l.active && pet.frame.origin==pos)
        l.testWindows=[win]
        precondition(beginEdge(.peek,false))
        edgeStep(l.start+1.4)
        precondition(l.mode == .peek && pet.ignoresMouseEvents)
        endEdge()
        precondition(beginEdge(.dock,false))
        let base=l.start+l.flight+0.29
        edgeStep(base+0.4);let x=pet.frame.midX
        edgeStep(base+1.4)
        precondition(abs(pet.frame.midX-x)>10 && abs(pet.frame.minY+3+s*0.016-f.minY)<2)
        endEdge()
        precondition(beginEdge(.paw,false))
        edgeStep(l.start+l.flight+0.75)
        precondition(l.mode == .paw && pet.ignoresMouseEvents)
        change(6)
        DispatchQueue.main.asyncAfter(deadline:.now()+1.35){
            self.web.evaluateJavaScript("JSON.stringify([state,currentKey,index,!!ledges[index]])"){val,err in
                print("swat",val as Any)
                precondition((val as? String)?.contains(",6,true]")==true)
                self.endEdge()
                self.focus=Date().addingTimeInterval(10)
                precondition(!self.beginEdge(.perch,true))
                self.focus=nil;self.quiet=true
                precondition(!self.beginEdge(.dock,true))
                self.quiet=false;self.roam=false
                precondition(!self.beginEdge(.paw,true))
                self.roam=true;l.testWindows=nil
                let rows=self.edgeWindows()
                print("WINDOW METADATA",rows.filter{$0.layer==0}.count)
                if self.beginEdge(.perch,false) {
                    self.edgeStep(l.start+l.flight+1.6)
                    print("LIVE",l.mode as Any)
                    self.endEdge()
                }
                print("LEDGE PASS")
                app.terminate(nil)
            }
        }
    }
}
