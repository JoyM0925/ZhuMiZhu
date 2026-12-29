// A neighboring tail can intrude into a rectangular crop. Keep the central
// silhouette and a narrow antialiased fringe, without altering its colors.
function isolate(c){
 const g=c.getContext('2d'),w=c.width,h=c.height,im=g.getImageData(0,0,w,h)
 const a=im.data,queue=new Int32Array(w*h),seen=new Uint8Array(w*h)
 let count=0,largest=0,first=0
 for(let i=0;i<w*h;i++){
  if(seen[i]||a[i*4+3]<90)continue
  let j=count,from=j
  seen[i]=1;queue[count++]=i
  while(j<count){
   const pos=queue[j++]
   for(let k of [pos+1,pos-1,pos+w,pos-w]){
    if(k>=0&&k<w*h&&!seen[k]&&a[k*4+3]>=90){seen[k]=1;queue[count++]=k}
   }
  }
  if(count-from>largest){largest=count-from;first=from}
 }
 seen.fill(0)
 for(let i=first;i<first+largest;i++){
   const p=queue[i]
   seen[p]=seen[p+1]=seen[p-1]=seen[p+w]=seen[p-w]=1
 }
 for(let i=0;i<w*h;i++)if(!seen[i])a[i*4+3]=0
 g.putImageData(im,0,0)
 return c
}
// Each photographed turn shares its first, side-on exposure with the walking rig.
const rolls={},rollJobs={},rigs={}
function registerFlow(id,boxes,src,alpha){
 const load=async s=>{let i=new Image();i.src=s;await i.decode();return i}
 Promise.all([load(src),alpha?load(alpha):null]).then(([im,mask])=>{
  if(boxes.length!==12)throw Error('Bad roll '+id)
  rolls[id]=boxes.map(b=>isolate(clip(im,...b,mask)))
  rollJobs[id].ok()
 }).catch(rollJobs[id].bad)
}
function fetchFlow(id){
 if(!rollJobs[id]){
  const job=rollJobs[id]={}
  job.done=new Promise((ok,bad)=>Object.assign(job,{ok,bad}))
  const s=document.createElement('script')
  s.src='flow'+id+'.js';s.onerror=job.bad;document.head.append(s)
 }
 return rollJobs[id].done
}
// Hip, shoulder and lower trunk line in 360-unit crop coordinates.
const joints=[
 [114,256,250,1],[73,243,253],[56,233,256],[45,222,262],[60,232,277],[55,235,260],
 [59,219,261],[65,235,264],[54,218,256],[58,218,253],[57,218,258],[60,235,260],
 [70,211,260],[84,225,260],[45,237,260],[60,224,250],[75,237,260],[64,224,252]
]
function squareSprite(im){
 const c=make(360,360)
 c.getContext('2d').drawImage(im,0,0,360,360)
 return c
}
function prepRig(id){
 if(rigs[id])return rigs[id]
 const f=rolls[id][0],body=squareSprite(f),b=body.getContext('2d')
 const [hip,shoulder,belly,tail]=joints[id]||[63,240,252]
 // Remove only the resting legs. Preserve the tail and the hem of the clothing.
 b.save();b.globalCompositeOperation='destination-out'
 b.beginPath();b.moveTo(tail?hip-38:0,belly-3)
 b.quadraticCurveTo(hip,belly+18,hip+41,belly-1)
 b.lineTo(shoulder-36,belly-1);b.quadraticCurveTo(shoulder,belly+14,shoulder+61,belly-9)
 b.lineTo(360,belly-4);b.lineTo(360,360);b.lineTo(tail?hip-43:0,360);b.closePath();b.fill();b.restore()
 // Fur and toe pads come from the same cat's standing photo.
 const donor=squareSprite(rolls[0][0])
 const texture=(source,x,y,w,h)=>{
   let c=make(w,h);c.getContext('2d').drawImage(source,x,y,w,h,0,0,w,h);return c
 }
 const paw=texture(donor,239,328,40,28)
 const pad=paw.getContext('2d')
 pad.globalCompositeOperation='destination-in';pad.beginPath()
 pad.ellipse(18,14,18,13,0,0,Math.PI*2);pad.fill()
 const limb=texture(donor,241,253,23,77)
 const thigh=texture(squareSprite(f),hip-23,belly-35,45,56)
 const arm=texture(squareSprite(f),shoulder-14,belly-21,28,41)
 const sx=Math.min(.825/360,.815/f.height*f.width/360),sy=sx*f.height/f.width
 return rigs[id]={body,hip,shoulder,belly,paw,limb,thigh,arm,sx,sy}
}
// A lateral sequence: hind foot, then forefoot on the same side, then opposite pair.
// Ground contact is a stored desktop point, never an estimate from frame number.
const cycleLength=.423,support=.59
const phases=[.25,.045,.75,.545]
function legSample(distance,phase){
 const q=distance/cycleLength+phase,u=q-Math.floor(q)
 const v=Math.max(0,(u-support)/(1-support))
 const sweep=v*v*(3-2*v)
 return {q,u,v,swing:v>0,offset:cycleLength*(support*.5-u+sweep),lift:Math.sin(Math.PI*v)**2}
}
function newTrack(){return {x:0,y:0,dist:0,locks:[],d:1,samples:[]}}
let track=newTrack()
function sampleTrack(a,d,distance,x,y){
 const delta=distance-a.dist
 if(delta<=0||delta>.12||d!==a.d)a.locks=[]

 const ux=distance?x/distance:d,uy=distance?y/distance:0
 if(!a.dist)a.clearance=Math.abs(uy)*cycleLength*support/2
 a.samples=phases.map((p,i)=>{
  const s=legSample(distance,p)
  let dx=s.offset*ux,dy=s.offset*uy
  let lock=a.locks[i]
  if(s.swing)a.locks[i]=null
  else{
   if(!lock||lock.beat!==Math.floor(s.q)){
    lock={x:x+dx,y:y+dy,beat:Math.floor(s.q)};a.locks[i]=lock
   }
   dx=lock.x-x;dy=lock.y-y
  }
  return {...s,dx:dx*d,dy,lock:a.locks[i]}
 })
 a.x=x;a.y=y;a.d=d;a.dist=distance
 return a
}
function link(g,tex,a,b,w,z){
 const dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy)
 g.save();g.translate(...a);g.rotate(-Math.atan2(dx,dy))
 g.beginPath();g.moveTo(-w/2,0);g.bezierCurveTo(-w*.5,-w*.61,w*.5,-w*.61,w*.5,0)
 g.lineTo(z/2,l);g.bezierCurveTo(z*.5,l+z*.56,-z*.5,l+z*.56,-z*.5,l);g.closePath();g.clip()
 g.drawImage(tex,-w*.51,-w*.5,w*1.02,l+w*.5+z*.5)
 g.restore()
}
function leg(g,r,i,s,bob){
 const back=i%2===0,far=i<2
 const base=(back?r.hip:r.shoulder)+(far?9:-6)
 const root=[base,r.belly-21+bob]
 const high=s.lift*(back?22:24)
 const foot=[base+s.dx/r.sx,352-s.dy/r.sy-high-(far?3:0)]
 const ankle=[foot[0]-5,foot[1]-14]
 const stride=ankle[0]-root[0]
 const a=[root[0]+stride*.22+(back?8:-4),r.belly+10+bob-high*.25]
 const b=[root[0]+stride*.62+(back?-10:1)-s.lift*(back?6:9),root[1]*.42+ankle[1]*.58]
 const wide=back?63:46
 link(g,back?r.thigh:r.arm,root,a,wide,wide*.82)
 link(g,r.limb,a,b,wide*.8,30)
 link(g,r.limb,b,ankle,31,26)
 g.save();g.translate(...foot);g.rotate(s.lift*(.5-s.v)*1.7)
 g.drawImage(r.paw,-17,-24,42,27);g.restore()
}
function walkImage(c,id,a,offset=0,scale=1){
 const r=prepRig(id),g=c.getContext('2d')
 const w=c.height*scale,theta=a.dist/cycleLength*Math.PI*2
 const bob=1.4*Math.sin(theta*2-.48)
 g.clearRect(0,0,c.width,c.height)
 g.save();g.translate(c.width*(.5+offset),c.height*.986-w*(a.clearance||0))
 g.scale(a.d*w*r.sx,w*r.sy);g.translate(-180,-356)
 g.save();g.filter='brightness(89%)'
 leg(g,r,0,a.samples[0],bob);leg(g,r,1,a.samples[1],bob);g.restore()
 leg(g,r,2,a.samples[2],bob);leg(g,r,3,a.samples[3],bob)
 g.drawImage(r.body,0,bob);g.restore()
}
function drawFlow(c,id,n,dir,offset,scale){
 const im=rolls[id][n],base=prepRig(id)
 let height=base.sy*360
 const targetWidth=[.82,.82,.76,.68,.58,.84,.855,.89,.88,.844,.83,.81][n]
 if(n<5){
   height+=([0,.01,.028,.042,.046][n])
   height=Math.min(.829,height)
 }else{
   height=targetWidth*im.height/im.width
 }
 height=Math.min(height,targetWidth*im.height/im.width,.86)
 let h=c.height*height*scale,w=h*im.width/im.height
 const g=c.getContext('2d')
 g.clearRect(0,0,c.width,c.height)
 g.save();g.translate(c.width*(.5+offset),c.height*.986);g.scale(dir,1)
 g.drawImage(im,-w*.5,-h,w,h)
 g.restore()
}
const seq=(frames,times,d=1)=>frames.map((n,i)=>['f'+n,times[i],d])
function pivot(d){
 return [...seq([0,1,2,3,4],[75,95,100,96,100],-d),...seq([3,2,1,0],[98,95,98,80],d)]
}
function turn(d){
 const moving=state==='moving'
 const sequence=moving?pivot(d):seq([4,3,2,1,0],[125,112,125,132,132],d)
 facing=d;track=newTrack()
 play('turn',sequence,()=>{state='moving'})
}
function walk(d,distance,x=distance*d,y=0){
 if(state!=='moving'){cancel();state='moving'}
 facing=d
 sampleTrack(track,d,distance,x,y)
 paint('g'+distance,d)
}
// Finish the swinging pair first, then collect the two supporting paws.
function settle(a,u){
 const samples=a.samples.map((s,i)=>{
  const wait=s.swing ? 0 : (i%2?.29:.49)
  const v=Math.max(0,Math.min(1,(u-wait)/(1-wait)))
  const keep=1-v*v*(3-2*v)
  return {...s,dx:s.dx*keep,dy:s.dy*keep,lift:s.lift*keep+Math.sin(v*Math.PI)**2*(s.swing?.10:.46),v}
 })
 return {...a,samples,clearance:(a.clearance||0)*(1-u)}
}
function arrive(){
 const end=()=>play('arrive',seq([0,1,2,3,4],[90,120,117,110,140],facing))
 if(state!=='moving'||!track.samples.length){end();return}
 cancel();state='settling'
 const at=performance.now(),saved=track,generation=token
 function draw(now){
  if(generation!==token)return
  const u=Math.min(1,(now-at)/305)
  track=settle(saved,u);paint('gsettle'+now,facing)
  if(u<1)requestAnimationFrame(draw);else end()
 }
 requestAnimationFrame(draw)
}
function rise(){
 return seq([11,10,9,8,7,6,5,0],[125,256,470,185,350,170,150,245],facing)
}
function wakeUp(){
 if(state==='wake'||wakeFromNap())return
 play('wake',[...rise(),...seq([1,2,3,4],[140,115,120,140],facing)])
}
function lower(){
 return seq([0,5,6,7,8,9,10,11],[125,160,155,235,210,465,340,300],facing)
}
function lengthen(){
 return seq([4,3,2,1,0,5,6,7,8,7,6,5,0,1,2,3,4],[95,110,90,90,110,155,166,1080,194,240,146,144,190,110,112,110,160],facing)
}
