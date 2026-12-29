import Cocoa

struct Supplies:Codable {
    var torn=false,dab=false,portions=6
    var wear=0
    var grass=0,watered=false,growth=0.0
}
final class Handling {
    var tear=false,tearDone=false,squeeze=false,pressed=false
    var covered=false,nap=0,dir=1
    var foldedAt=NSPoint.zero
    var lickDone=false,shreds=0,readyAt=0.0
}
extension Desktop {
    func supplyImage(_ k:Item)->Int {
        switch k {
        case .tube:return 24+(stock.dab ? 2:stock.torn ? 1:0)
        case .cover:return handling.covered ? (handling.nap<18 ? 28:29):27
        case .scratch:return 30+min(2,stock.wear/2)
        default:return 33+stock.grass
        }
    }
    func beginSupply(_ k:Item){
        if k == .tube {
            let p=pieces[k]!,r=p.panel.frame
            handling.tear = !stock.torn && p.first.y>r.minY+r.height*0.74 && p.first.x<r.midX
            handling.tearDone=false;handling.pressed=false
            handling.squeeze=stock.torn && !stock.dab && stock.portions>0 && p.first.y<r.minY+r.height*0.24 && p.first.x>r.midX
            if !cat.sleeping && using==nil && cat.destination != nil {cat.stop()}
        }
    }
    func tearMotion(_ p:Piece,_ pt:NSPoint)->Bool{
        if handling.squeeze {
            let d=pt.y-p.first.y+(p.first.x-pt.x)*0.45
            if !handling.pressed && d>p.panel.frame.height*0.22 {
                handling.pressed=true;stock.dab=true;refresh(.tube)
            }
            return true
        }
        guard handling.tear else{return false}
        if !handling.tearDone && abs(pt.x-p.first.x)>p.panel.frame.width*0.27{
            handling.tearDone=true;tearTube()
        }
        return true
    }
    func resizeTube(_ p:Piece){
        let r=p.panel.frame
        let w=cat.size*0.304*(0.72+0.28*Double(stock.portions)/6)
        let h=w*p.image!.size.height/p.image!.size.width
        p.panel.setContentSize(NSSize(width:w,height:h))
        p.put(NSPoint(x:r.minX+w*0.5,y:r.maxY-h*0.5))
    }
    func tearTube(){
        stock.torn=true;refresh(.tube)
        cat.run("say('从袋尾向上推，或点袋身挤一口。')")
    }
    func handleTube(_ origin:NSPoint,_ moved:Bool){
        let p=pieces[.tube]!
        if handling.tearDone {return}
        if !stock.torn {
            if !moved {tearTube()}
            else {cat.run("say('横拉封口，或者点一下撕开。')")}
            return
        }
        if stock.portions==0 {
            if !moved{stock=refilled();refresh(.tube);cat.run("say('新的一支，先撕开。')")}
            return
        }
        if !moved && !stock.dab {stock.dab=true;refresh(.tube)}
        if handling.squeeze && moved && !handling.pressed {return}
        let r=cat.pet.frame,b=p.panel.frame
        let tip=NSPoint(x:b.minX+b.width*0.06,y:b.maxY-b.height*0.06)
        let mouth=NSPoint(x:r.midX+r.width*0.118,y:r.minY+3+r.width*0.391)
        let close=hypot(tip.x-mouth.x,tip.y-mouth.y)<r.width*0.29
        guard stock.dab else{cat.run("say('点一下袋身，挤一点点。')");return}
        guard close else{cat.run("say('已经挤好啦，拖到我嘴边。')");return}
        guard !cat.sleeping,using==nil,goal==nil,cat.chase==0 else{
            p.put(origin);cat.run("say('等我一会儿。')");return
        }
        cat.stop()
        handling.lickDone=false
        using = .tube;start=cat.now
        p.put(NSPoint(x:mouth.x+0.44*b.width,y:mouth.y-0.44*b.height))
        cat.run("say('');tasteTube()")
    }
    func refilled()->Supplies {
        var updated=stock
        updated.portions=6;updated.dab=false;updated.torn=false
        return updated
    }
    func coverPose(_ pose:Int,_ dir:Int){
        handling.nap=pose;handling.dir=dir
        if handling.covered {drape()}
    }
    func drape(){
        guard let p=pieces[.cover] else{return}
        let r=cat.pet.frame,n=handling.nap
        if n==0 {p.panel.orderOut(nil);return}
        refresh(.cover)
        let wide=n>=18
        let width=r.width*(wide ? 0.625:0.57)
        let height=r.width*(wide ? (n==19 ? 0.394:0.35):0.454)
        p.imageScaling = .scaleAxesIndependently
        p.panel.setContentSize(NSSize(width:width,height:height))
        p.put(NSPoint(x:r.midX-CGFloat(handling.dir)*r.width*(wide ? 0.153:0.137),y:r.minY+height/2+1))
        p.stack()
        if cat.pet.isVisible && !saved.tucked && !saved.hidden.contains(.cover){p.panel.orderFrontRegardless()}
    }
    func fold(){
        guard handling.covered,let p=pieces[.cover] else{return}
        handling.covered=false;p.imageScaling = .scaleProportionallyUpOrDown
        refresh(.cover);p.put(handling.foldedAt);p.stack()
        if cat.pet.isVisible && !saved.tucked && !saved.hidden.contains(.cover){p.panel.orderFrontRegardless()}
    }
    func handleCover(_ origin:NSPoint,_ moved:Bool){
        let p=pieces[.cover]!
        if handling.covered {
            let pt=p.center;fold()
            if moved && !cat.pet.frame.contains(pt){p.put(pt)}
            return
        }
        let r=cat.pet.frame
        let over=r.insetBy(dx:r.width*0.09,dy:0).contains(p.center) && p.center.y<r.minY+r.width*0.65
        if cat.sleeping && over && moved {
            handling.foldedAt=origin;handling.covered=true
            drape();saved.reward(4)

            if cat.social.accepts("blanket",cat.now,60){cat.connect("亲人")}
        }else if !moved || over {
            if over {p.put(origin)}
            cat.run("say('睡着以后，把小毯子拖到我背上。')")
        }
    }
    func waterGrass(){
        if stock.grass==2{cat.run("say('猫草长好啦，点一下让我尝尝。')");return}
        pieces[.grass]?.grains(water:true)
        if !stock.watered {stock.watered=true;cat.run("say('浇好水啦，等它冒新叶。')")}
        else {cat.run("say('土还是湿的，等它长大吧。')")}
    }
    func endSupply(_ k:Item,_ origin:NSPoint,_ moved:Bool)->Bool{
        switch k{
        case .tube:handleTube(origin,moved)
        case .cover:handleCover(origin,moved)
        case .grass,.scratch:
            if !moved {
                if k == .grass && stock.grass<2 {waterGrass()}
                else if k == .scratch && stock.wear>=6 {stock.wear=0;refresh(k);cat.run("say('换了一块新抓板。')")}
                else if !cat.sleeping && using==nil {visit(k,invited:true)}
                else {cat.run("say('等我一会儿。')")}
            }
        case .jug:
            guard moved,near(.grass,pieces[k]!.center),!near(.water,pieces[k]!.center) else{return false}
            waterGrass();pieces[k]?.put(origin)
        default:return false
        }
        save();return true
    }
    func updateSupplies(_ dt:Double){
        if !cat.sleeping {fold();handling.nap=0}
        if stock.watered && stock.grass<2 && drag != .grass {
            stock.growth+=dt
            if stock.growth>=20{
                stock.grass+=1;stock.growth=0
                if stock.grass==2 {stock.watered=false}
                let p=pieces[.grass]!,bottom=p.panel.frame.minY
                refresh(.grass)
                p.put(NSPoint(x:p.center.x,y:bottom+p.panel.frame.height/2))
                save()
            }
        }
    }
    func useSupply(_ k:Item,_ age:Double){
        switch k{
        case .tube:
            if age>=0.53 && !handling.lickDone {
                handling.lickDone=true;stock.dab=false;stock.portions-=1
                saved.hunger=max(0,saved.hunger-4);saved.reward(3)
                refresh(k);resizeTube(pieces[.tube]!);save()
            }
            if age>=1.32 {
                let last=stock.portions==0
                finish()
                if last {
                    
                    cat.run("say('吃完啦，点空袋换一支。')")
                }else {
                    cat.run("say('还剩\(stock.portions)口，点一下再挤。')")
                }
            }
        case .grass:
            if age>2.45{
                let p=pieces[.grass]!,bottom=p.panel.frame.minY
                handling.readyAt=cat.now+75;stock.grass=1;stock.growth=0;stock.watered=false
                saved.reward(5);refresh(k);p.put(NSPoint(x:p.center.x,y:bottom+p.panel.frame.height/2));finish()
                
                cat.run("say('再浇点水，还会长出来。')")
            }
        case .scratch:
            if age>0.36 && handling.shreds<6 && age>Double(handling.shreds)*0.46+0.36 {
                pieces[k]?.grains();handling.shreds+=1
            }
            if age>3.38{
                handling.readyAt=cat.now+75;stock.wear+=1;saved.spend(2);saved.reward(6);refresh(k);finish()
                
                if stock.wear>=6 {cat.run("say('抓板磨旧了，点一下换新。')")}
            }
        default:break
        }
    }
}
