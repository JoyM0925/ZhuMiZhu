import Cocoa
import WebKit
extension Companion{
    func checkDesktop(){
        let bounds=screen.visibleFrame
        place(NSPoint(x:bounds.midX-size/2,y:bounds.midY-size/2))
        let d=desk
        func present(_ k:Item){d.visit(k);pet.setFrameOrigin(destination!);d.arrive();precondition(d.using==k)}
        func cycle(_ sec:Double){
            let base=now;d.last=base
            for i in 1...Int(sec*20) {d.start=base;d.tick(base+Double(i)/20)}
        }
        func snap(_ name:String,_ k:Item,_ done:@escaping ()->Void){
            self.run("say('')")
            DispatchQueue.main.asyncAfter(deadline:.now()+0.55){
                self.web.takeSnapshot(with:nil){im,_ in
                    guard let im else{fatalError("snapshot")}
                    let image=NSImage(size:NSSize(width:520,height:350))
                    image.lockFocus()
                    NSColor(calibratedRed:0.42,green:0.38,blue:0.35,alpha:1).setFill()
                    NSRect(x:0,y:0,width:520,height:350).fill()
                    let obj=d.pieces[k]!
                    let p=self.pet.frame,b=obj.panel.frame
                    let base=NSPoint(x:260-p.width/2,y:45)
                    let draw={obj.image?.draw(in:NSRect(x:base.x+b.minX-p.minX,y:base.y+b.minY-p.minY,width:b.width,height:b.height))}
                    draw()
                    im.draw(in:NSRect(origin:base,size:p.size))
                    
                    image.unlockFocus()
                    let png=NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try! png.write(to:URL(fileURLWithPath:".work/"+name+".png"))
                    done()
                }
            }
        }
        func shown()->Set<Item>{Set(d.pieces.compactMap{$0.value.panel.isVisible ? $0.key:nil})}
        d.choose(Item.bed.rawValue);precondition(shown()==[.bed])
        d.choose(Item.tray.rawValue);precondition(shown()==[.tray,.scoop,.bin])
        for k in Item.allCases {
            d.choose(k.rawValue)
            precondition(shown()==k.kit)
        }
        let sizes=d.pieces.mapValues{$0.panel.frame.size}
        let brush=d.pieces[.brush]!
        let preview=NSImage(size:NSSize(width:340,height:290))
        preview.lockFocus()
        NSColor(calibratedRed:0.42,green:0.38,blue:0.35,alpha:1).setFill()
        NSRect(x:0,y:0,width:340,height:290).fill()
        let portrait=NSImage(contentsOf:Bundle.main.url(forResource:"style0",withExtension:"png")!)!
        portrait.draw(in:NSRect(x:18,y:20,width:220,height:245))
        let bf=brush.panel.frame
        precondition(brush.hit(brush.brushContact) && bf.height>0.65*bf.width)
        brush.image!.draw(in:bf.offsetBy(dx:183-brush.brushContact.x,dy:121-brush.brushContact.y))
        preview.unlockFocus()
        try! NSBitmapImageRep(data:preview.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:".work/groom.png"))
        var checks=0
        for width in [1024,1280,1728] {
            let f=NSRect(x:-width,y:27,width:width,height:720)
            for x in [f.minX,f.midX-122,f.maxX-245] {for y in [f.minY,f.midY-145,f.maxY-291]{
                let cat=NSRect(x:x,y:y,width:245,height:291)
                for group in [Item.food.kit,Item.tray.kit,Item.water.kit,Set(Item.allCases)]{
                    let layout=Desktop.pack(sizes.filter{group.contains($0.key)},cat:cat,screen:f)
                    var used=[cat.insetBy(dx:10,dy:0)]
                    for (key,pt) in layout{
                        let z=sizes[key]!
                        let r=NSRect(x:pt.x-z.width/2,y:pt.y-z.height/2,width:z.width,height:z.height)
                        precondition(f.contains(r) && !used.contains(where:{$0.intersects(r)}))
                        used.append(r)
                    }
                    checks+=1
                }
            }}
        }
        print("Layout checks",checks)
        precondition(d.conditionMenu().items.count>=5)
        d.choose(50);precondition(shown().isEmpty)
        let start=d.saved
        d.last=now-0.1;d.tick(now)
        precondition(d.saved.hunger>start.hunger && d.saved.energy<start.energy)
        self.sleeping=true;d.last=now-0.1;d.tick(now);self.sleeping=false
        precondition(d.saved.energy>start.energy)
        d.saved=start
        d.choose(53);precondition(shown()==[.can,.food])
        d.choose(54);precondition(shown()==[.jug,.water])
        d.choose(55);precondition(shown()==[.tray,.scoop,.bin])
        d.choose(56);precondition(shown().count==Item.allCases.count)
        let timeline=(0..<120).map{Double($0)*0.05}
        let sequences=[timeline.map{d.feedFrame($0,false)},timeline.map{d.feedFrame($0,true)},timeline.map{d.sandFrame($0)}]
        precondition(sequences.allSatisfy{Set($0).count>=5})
        try! JSONEncoder().encode(sequences).write(to:URL(fileURLWithPath:".work/times8.json"))
        let sample=NSImage(size:NSSize(width:1180,height:370))
        sample.lockFocus()
        NSColor(calibratedRed:0.42,green:0.38,blue:0.35,alpha:1).setFill()
        NSRect(x:0,y:0,width:1180,height:370).fill()
        for (j,k) in [Item.can,.food,.jug,.water,.brush,.ball,.mouse,.wand,.box,.bed,.tray,.scoop,.bin].enumerated(){
            let a=d.pieces[k]!
            precondition(a.panel.isVisible)
            let h=min(137,a.panel.frame.height*1.4),w=h*a.panel.frame.width/a.panel.frame.height
            let center:CGFloat=j<8 ? 75+CGFloat(j)*146:[110,370,670,905,1070][j-8]
            a.image!.draw(in:NSRect(x:center-w/2,y:(j<8 ? 252:76)-h/2,width:w,height:h))
            precondition(!a.hit(NSPoint(x:a.panel.frame.minX-1,y:a.panel.frame.minY)))
        }
        sample.unlockFocus()
        try! NSBitmapImageRep(data:sample.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:".work/items7.png"))
        d.saved.thirst=78;d.next=0;d.tick(now)
        precondition(d.goal == .water)
        for _ in 0..<300 where d.goal != nil {
           let t=now+1;previousStep=t-0.08;advance(t,.zero)
        }
        precondition(d.using == .water)
        stop()
        let pt=d.pieces[.can]!.center
        d.begin(.can);d.end(.can,pt,false);precondition(d.saved.opened)
        change(2)
        d.begin(.can);d.pieces[.can]!.put(d.pieces[.food]!.center);d.end(.can,pt,true)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.9){
            precondition(d.saved.food==1 && !d.saved.opened)
            d.begin(.can);d.end(.can,pt,false)
            d.begin(.can);d.pieces[.can]!.put(d.pieces[.food]!.center);d.end(.can,pt,true)
            precondition(d.saved.opened && d.pour==nil && d.saved.food==1)
            present(.food);d.frame(2)
            snap("meal",.food){
                d.begin(.food);precondition(d.using==nil);d.end(.food,d.pieces[.food]!.center,true)
                present(.food);cycle(6);precondition(d.saved.food<0.3 && d.using==nil)
                d.saved.thirst=80;present(.water);d.frame(4);self.change(16)
                snap("drink",.water){
                    cycle(4);precondition(d.saved.water<0.01)
                    let a=d.pieces[.tray]!.center,b=d.pieces[.scoop]!.center
                    d.begin(.scoop);d.move(.scoop,a,b)
                    precondition(d.saved.held && !d.saved.dirty)
                    d.end(.scoop,b,true);d.choose(50);d.choose(Item.scoop.rawValue)
                    precondition(d.saved.held && shown()==Item.tray.kit)
                    d.begin(.scoop)
                    let f=self.screen.visibleFrame
                    let clear=[f.minY+70,f.midY,f.maxY-70].map{NSPoint(x:f.midX,y:$0)}.first{!d.near(.tray,$0) && !d.near(.bin,$0)}!
                    var before=clear
                    for j in 0...10{
                        let pt=NSPoint(x:clear.x+(j%2==0 ? 14:-14),y:clear.y)
                        d.pieces[.scoop]!.put(pt);d.move(.scoop,pt,before);before=pt
                    }
                    precondition(d.saved.sift>=1)
                    d.pieces[.scoop]!.put(d.pieces[.bin]!.center);d.end(.scoop,b,true)
                    precondition(!d.saved.held)
                    d.choose(56);present(.tray);d.refresh(.tray);d.frame(10)
                    snap("litter",.tray){
                        cycle(7);precondition(d.saved.dirty && d.using==nil)
                        self.stop();self.change(3);present(.bed)
                        self.run("cancel();state='asleep';paint('d17')")
                        snap("nap",.bed){
                            self.wake();present(.ball);cycle(2);precondition(d.using==nil)
                            let a=NSPoint(x:self.pet.frame.midX,y:self.pet.frame.minY+0.44*self.size)
                            d.begin(.brush);d.pieces[.brush]!.put(a);d.move(.brush,a,a);precondition(d.brushTime>0);d.end(.brush,b,true)
                            d.save()
                            let saved=try! JSONDecoder().decode(CareSave.self,from:self.storage.data(forKey:"desktop7")!)
                            precondition(saved.positions.count==Item.allCases.count)
                            self.web.callAsyncJavaScript("return await verifySets()",arguments:[:],in:nil,in:.page){result in
                                switch result{
                                case .success(let value):
                                    let bytes=Data(base64Encoded:String((value as! String).dropFirst(22)))!
                                    try! bytes.write(to:URL(fileURLWithPath:".work/wardrobe7.png"))
                                    print("DESKTOP PASS",saved.positions.count,saved.food,saved.water,saved.dirty)
                                case .failure(let e):print("FAIL",e)
                                }
                                app.terminate(nil)
                            }
                        }
                    }
                }
            }
        }
    }
}

extension Companion {
    func checkBond(){
        precondition(test)
        var model=Bond()
        for _ in 0..<4 {model.connect("爱玩")}
        precondition(model.stage==1 && model.nature(false)=="爱玩")
        for _ in 0..<6 {model.connect("亲人")}
        precondition(model.stage==2 && model.nature(true)=="亲人")
        for _ in 0..<9 {model.connect("悠闲")}
        precondition(model.stage==3 && model.nature(true)=="悠闲")
        for _ in 0..<3 {model.toys.learn(Item.ball.rawValue)}
        for _ in 0..<4 {model.toys.learn(Item.mouse.rawValue)}
        precondition(model.toy([.ball,.mouse],roll:42) == .mouse && model.toy([.ball],roll:5) == .ball)
        precondition(model.toy([.bed],roll:3)==nil)
        let f=NSRect(x:-1280,y:30,width:1280,height:740)
        let r=NSRect(x:-1280,y:30,width:215,height:255)
        for _ in 0..<2 {model.places.learn(Bond.spot(r,f));model.naps.learn(17)}
        precondition(model.napPoint(r,f)==r.origin && model.nap(false,roll:40)==17)
        precondition(TouchZone.zone(0,0.22,rolling:true) == .belly && TouchZone.zone(0,0.22,rolling:false) == .back)
        petAt(.paw);precondition(bond.trust==0 && social.spaceUntil>now)
        social.spaceUntil=0
        petAt(.chin);petAt(.chin);precondition(bond.trust==1)
        social.credit.removeAll();petAt(.chin)
        precondition(bond.favoriteTouch == .chin && bond.trust==2)
        for _ in 0..<10 {_=comfortable(now)}
        precondition(social.spaceUntil>now && bond.trust==2)
        social.spaceUntil=0
        let d=desk
        d.choose(82);precondition(bond.can==2)
        d.saved.opened=true;d.choose(80);precondition(bond.can==2);d.saved.opened=false
        d.choose(Item.ball.rawValue)
        d.visit(.ball);d.arrive();stop()
        precondition(bond.toys.scores.isEmpty)
        for _ in 0..<2 {
            social.credit.removeAll()
            d.visit(.ball,invited:true);d.arrive();stop()
        }
        precondition(bond.favoriteToy == .ball && bond.playHours.favorite==period)
        for _ in 0..<2 {napStarted(18);learnNap()}
        precondition(bond.naps.favorite==18 && bond.places.favorite != nil)
        d.choose(50)
        let points=bond.trust
        bond.lastSeen=Date().addingTimeInterval(-86400*20)
        storage.set(try! JSONEncoder().encode(bond),forKey:"bond12")
        bond=Bond();restoreBond()
        precondition(social.reunion && bond.trust==points && bond.favoriteTouch == .chin && bond.favoriteToy == .ball)
        focus=Date().addingTimeInterval(60);social.initiative=0;socialTick(now)
        precondition(social.reunion && destination==nil)
        focus=nil;roam=false;socialTick(now)
        precondition(!social.reunion && destination==nil)
        roam=true;quiet=false
        social.initiative=0
        d.saved.tired=10;d.saved.mood=98
        precondition(initiative(now) && social.invitation == .ball)
        precondition(acceptInvite() && d.goal == .ball && d.pieces[.ball]!.panel.isVisible)
        stop();d.choose(50)
        social.invitation = .mouse;social.inviteUntil=now-1
        precondition(!acceptInvite() && d.saved.tucked)
        print("BOND PASS",bond.memories)
        bond.trust=19
        run("offerBelly()")
        DispatchQueue.main.asyncAfter(deadline:.now()+2.1){
            precondition(self.social.rolling)
            self.petAt(.belly)
            self.web.evaluateJavaScript("state"){v,e in
                precondition(v as? String=="tummy")
                print("BELLY PASS")
                self.run("offerChin(true)")
                self.web.evaluateJavaScript("state"){v,e in
                    precondition(v as? String=="offer")
                    print("CHIN PASS")
                    app.terminate(nil)
                }
            }
        }
    }
}

extension Companion {
    func checkComfort(){
        precondition(test)
        let d=desk,tube=d.pieces[.tube]!,cover=d.pieces[.cover]!
        let f=screen.visibleFrame
        place(NSPoint(x:f.midX-size/2,y:f.midY-size/2))
        func take(_ k:Item,_ name:String,_ delay:Double,_ done:@escaping ()->Void){
            self.run("say('')")
            DispatchQueue.main.asyncAfter(deadline:.now()+delay){
                self.web.takeSnapshot(with:nil){im,error in
                    guard let im else{fatalError("snapshot")}
                    let c=NSImage(size:NSSize(width:360,height:320))
                    c.lockFocus()
                    NSColor(calibratedRed:0.38,green:0.34,blue:0.31,alpha:1).setFill()
                    NSRect(x:0,y:0,width:360,height:320).fill()
                    let base=NSPoint(x:180-self.size/2,y:30)
                    func object(_ item:Item){
                        let p=d.pieces[item]!,r=p.panel.frame
                        p.image!.draw(in:r.offsetBy(dx:base.x-self.pet.frame.minX,dy:base.y-self.pet.frame.minY))
                    }
                    if k == .scratch {object(k)}
                    if k == .cover {object(.bed)}
                    im.draw(in:NSRect(origin:base,size:self.pet.frame.size))
                    if k != .scratch {object(k)}
                    c.unlockFocus()
                    let png=NSBitmapImageRep(data:c.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try! png.write(to:URL(fileURLWithPath:".work/"+name+".png"))
                    done()
                }
            }
        }
        func approach(_ k:Item){
            d.choose(k.rawValue);d.visit(k,invited:true)
            pet.setFrameOrigin(destination!);d.arrive()
            precondition(d.using==k)
        }
        func feed(){
            let p=tube.center,r=pet.frame
            tube.first=p;d.begin(.tube)
            tube.put(NSPoint(x:r.midX+size*0.21,y:r.minY+size*0.28))
            d.end(.tube,p,true);precondition(d.using == .tube)
        }
        d.choose(Item.tube.rawValue)
        var r=tube.panel.frame
        tube.first=NSPoint(x:r.minX+10,y:r.maxY-8)
        d.begin(.tube);precondition(d.tearMotion(tube,NSPoint(x:r.midX,y:r.maxY)))
        d.end(.tube,tube.center,true);precondition(d.stock.torn && !d.stock.dab)
        r=tube.panel.frame;tube.first=NSPoint(x:r.maxX-10,y:r.minY+7)
        d.begin(.tube);precondition(d.tearMotion(tube,tube.center));d.end(.tube,tube.center,true)
        precondition(d.stock.dab && d.stock.portions==6)
        feed();d.begin(.tube);d.end(.tube,tube.center,true)
        precondition(d.stock.portions==6 && d.stock.dab)
        stop();change(7);feed()
        take(.tube,"tube13",0.43){
            d.useSupply(.tube,0.61);d.useSupply(.tube,0.74);d.useSupply(.tube,1.45)
            precondition(tube.panel.frame.width<self.size*0.304)
            precondition(!d.stock.dab && d.stock.portions==5 && d.using==nil)
            for _ in 0..<5 {
                tube.first=tube.center;d.begin(.tube);d.end(.tube,tube.center,false)
                precondition(d.using == .tube);d.useSupply(.tube,1.4)
            }
            precondition(d.stock.portions==0)
            d.begin(.tube);d.end(.tube,tube.center,false);precondition(!d.stock.torn && d.stock.portions==6)
            self.change(2);approach(.scratch)
            take(.scratch,"scratch13",0.79){
                d.useSupply(.scratch,3.6);precondition(d.stock.wear==1)
                d.choose(Item.grass.rawValue);d.waterGrass();d.updateSupplies(20);d.updateSupplies(20)
                precondition(d.stock.grass==2)
                self.change(16)
                d.pieces[.grass]!.put(NSPoint(x:f.midX,y:f.minY))
                d.visit(.grass);self.pet.setFrameOrigin(self.destination!);d.arrive()
                let pot=d.pieces[.grass]!.panel.frame
                precondition(abs(pot.midY+pot.height*0.425-self.pet.frame.minY-3-0.42*self.size)<3)
                take(.grass,"grass13",0.55){
                    d.useSupply(.grass,2.6);precondition(d.stock.grass==1)
                    self.change(3);approach(.bed)
                    let bed=d.pieces[.bed]!.center
                    d.choose(Item.cover.rawValue)
                    precondition(self.sleeping && d.using == .bed && d.pieces[.bed]!.center==bed)
                    let o=cover.center
                    d.begin(.cover);cover.put(NSPoint(x:self.pet.frame.midX,y:self.pet.frame.minY+55));d.end(.cover,o,true)
                    precondition(d.handling.covered)
                    self.run("driftOff(false,17)")
                    take(.cover,"cover13",2.65){
                        precondition(d.handling.nap==17 && cover.asset==28 && cover.panel.isVisible)
                        self.change(4)
                        take(.cover,"coverChange13",0.68){
                            precondition(self.sleeping && d.handling.covered)
                            self.wake();precondition(!d.handling.covered && cover.asset==27)
                            d.save()
                            let copy=try! JSONDecoder().decode(CareSave.self,from:self.storage.data(forKey:"desktop7")!)
                            precondition(copy.supplies?.grass==1 && copy.supplies?.wear==1)
                            print("COMFORT PASS",copy.positions.count)
                            app.terminate(nil)
                        }
                    }
                }
            }
        }
    }
}
