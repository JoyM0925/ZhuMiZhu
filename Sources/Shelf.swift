import Cocoa

// Use the same cutouts as the draggable desktop objects.
let shelf:[(Item,Int)] = [
    (.food,2),(.water,5),(.tray,21),(.brush,16),(.bed,9),
    (.tube,24),(.grass,35),(.scratch,30),(.cover,27),(.box,11),
    (.ball,18),(.wand,20),(.mouse,19)
]
extension Companion {
    var shelfPictures:[String:String] {
        if !shelfCache.isEmpty {return shelfCache}
        for (item,id) in shelf {
            let im=desk.pics[id],r=im.size
            let ratio=108/max(r.width,r.height)
            let thumb=NSImage(size:NSSize(width:108,height:108))
            thumb.lockFocus()
            NSGraphicsContext.current?.imageInterpolation = .high
            im.draw(in:NSRect(x:(108-r.width*ratio)/2,y:(108-r.height*ratio)/2,width:r.width*ratio,height:r.height*ratio))
            thumb.unlockFocus()
            if let data=thumb.tiffRepresentation,let png=NSBitmapImageRep(data:data)?.representation(using:.png,properties:[:]){
                shelfCache[String(item.rawValue)]="data:image/png;base64,"+png.base64EncodedString()
            }
        }
        return shelfCache
    }
}
