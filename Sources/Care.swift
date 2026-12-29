import Cocoa

extension Item {
    var kit:Set<Item>{
        switch self {
        case .can,.food:return [.can,.food]
        case .water,.jug:return [.jug,.water]
        case .tray,.bin,.scoop:return [.tray,.scoop,.bin]
        default:return [self]
        }
    }
}

extension CareSave {
    var energy:Double {100-tired}
    var satisfaction:Double {
        let discomfort=[hunger,thirst,urge,tired].reduce(0.0){$0+max(0,$1-60)}
        return max(0,min(100,mood-discomfort*0.20-(dirty && urge>65 ? 5:0)))
    }
    mutating func reward(_ amount:Double){mood=max(0,min(100,mood+amount))}
    mutating func spend(_ amount:Double){tired=min(100,tired+amount)}
    mutating func advance(_ dt:Double,sleep:Bool,active:Bool){
        let rate=dt*(sleep ? 0.25:1)/6
        hunger=min(100,hunger+rate*(active ? 0.155:0.072))
        thirst=min(100,thirst+rate*(active ? 0.20:0.112))
        urge=min(100,urge+rate*0.085)
        if sleep {tired=max(0,tired-2*dt)}
        else {spend(dt*(active ? 0.20:0.035))}
        mood+=(65-mood)*dt/1200
    }
}

extension Desktop {
    var hint:String{
        if cat.sleeping{return "正在睡觉"}
        if let k=using{return "正在使用"+k.name}
        if saved.held{return saved.sift<1 ? "砂铲还要晃一晃":"把结块倒进桶里吧"}
        if saved.urge>=69 && saved.dirty{return "想用干净的砂盆"}
        if saved.urge>=69{return "想去砂盆"}
        if saved.thirst>=55 && saved.thirst>=saved.hunger{return "想喝水"}
        if saved.hunger>=55{return "肚子饿了"}
        if saved.energy<26{return "有点困了"}
        if saved.satisfaction<55{return "想让你摸摸"}
        return saved.satisfaction>82 ? "心情很好":"悠闲自在"
    }
    func conditionMenu()->NSMenu{
        let m=NSMenu()
        let values:[(String,Double,Item)]=[("体力",saved.energy,.bed),("饥饿",saved.hunger,.food),("口渴",saved.thirst,.water),("如厕",saved.urge,.tray),("满意",saved.satisfaction,.brush)]
        for (name,value,k) in values {
            let n=Int(value.rounded())
            let title=String(format:"%@　%3d / 100　　%@",name,n,k.name)
            let a=m.addItem(withTitle:title,action:#selector(select(_:)),keyEquivalent:"")
            a.attributedTitle=NSAttributedString(string:title,attributes:[.font:NSFont.monospacedDigitSystemFont(ofSize:13,weight:.medium)])
            a.image=NSImage(size:NSSize(width:54,height:14),flipped:false){_ in
                let track=NSRect(x:1,y:4,width:52,height:6)
                NSColor.secondaryLabelColor.withAlphaComponent(0.19).setFill()
                NSBezierPath(roundedRect:track,xRadius:3,yRadius:3).fill()
                let available=k == .bed || k == .brush
                let warn=available ? n<25:n>=70
                (warn ? NSColor.systemOrange:NSColor.systemTeal).setFill()
                let fill=NSRect(x:1,y:4,width:52*CGFloat(n)/100,height:6)
                if n>0 {NSBezierPath(roundedRect:fill,xRadius:3,yRadius:3).fill()}
                return true
            }
            a.target=self;a.tag=k.rawValue
        }
        m.addItem(.separator())
        m.addItem(withTitle:"饥饿、口渴、如厕越高越需要照顾",action:nil,keyEquivalent:"")
        return m
    }

    // Prefer the two spaces beside the cat's paws. Expand toward clear areas
    // on the same display when a screen edge or another object blocks them.
    static func pack(_ sizes:[Item:NSSize],cat:NSRect,screen:NSRect)->[Item:NSPoint]{
        let limit=screen.insetBy(dx:7,dy:7)
        let home=NSPoint(x:cat.midX,y:cat.minY+cat.width*0.22)
        var used=[cat.insetBy(dx:cat.width*0.035,dy:0)]
        var out=[Item:NSPoint]()
        let order:[Item]=[.bed,.tray,.scratch,.food,.water,.box,.wand,.scoop,.bin,.can,.jug,.brush,.cover,.tube,.grass,.ball,.mouse]
        for k in order{
            guard let z=sizes[k] else{continue}
            let w=z.width,h=z.height
            var best=Double.infinity,slot=NSRect.zero
            let companion:[Item:Item]=[.scoop:.tray,.bin:.scoop,.can:.food,.jug:.water]
            let anchor=companion[k].flatMap{out[$0]} ?? home
            var xs=[home.x-w/2,limit.minX,limit.maxX-w],ys=[home.y-h/2,cat.minY+6,limit.minY,limit.maxY-h]
            for r in used{
                xs += [r.minX-w-14,r.maxX+14,r.midX-w/2]
                ys += [r.minY-h-14,r.maxY+14,r.midY-h/2]
            }
            for x in xs where x>=limit.minX && x+w<=limit.maxX {
                for y in ys where y>=limit.minY && y+h<=limit.maxY {
                    let rect=NSRect(x:x,y:y,width:w,height:h)
                    let score=hypot(rect.midX-home.x,(rect.midY-home.y)*1.35)+hypot(rect.midX-anchor.x,rect.midY-anchor.y)*0.72
                    if score>=best{continue}
                    if used.contains(where:{$0.insetBy(dx:-9,dy:-9).intersects(rect)}){continue}
                    slot=rect;best=score
                }
            }
            if best.isInfinite {slot=NSRect(origin:limit.origin,size:z)}
            out[k]=NSPoint(x:slot.midX,y:slot.midY);used.append(slot)
        }
        return out
    }
    func unpack(_ group:Set<Item>){
        var sizes=[Item:NSSize]()
        for k in group{
            guard let p=pieces[k] else{continue}
            var z=p.panel.frame.size
            if k == .can{z.height=max(z.height,z.width*1.23)}
            sizes[k]=z
        }
        for (k,pt) in Self.pack(sizes,cat:cat.pet.frame,screen:cat.screen.visibleFrame){
            pieces[k]?.put(pt)
        }
    }
}
