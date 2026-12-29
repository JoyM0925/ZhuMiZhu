// All anchors are relative to the 256-square foot plane. Hand and head
// positions come from the current outfit, even during a change of clothes.
const ledges={},ledgeJobs={}
function edgeCells(id,src,boxes){
 const exposures=boxes.slice((id%3)*4,(id%3)*4+4).map(b=>isolate(clip(src,...b)))
 const frames=[...exposures,...[0,8,9,4].map(i=>rolls[id][i])]
 return frames.map((im,n)=>{
   const c=make(256,256),g=c.getContext('2d',{willReadFrequently:true})
   const factor=Math.min([.72,.92,.69,.79,.81,.865,.84,.55][n]/im.width,[.63,.835,.77,.76,.78,.64,.53,.79][n]/im.height)
   const w=im.width*factor*256,h=im.height*factor*256
   g.drawImage(im,128-w/2,252-h,w,h)
   return c
 })
}
function registerEdge(id,boxes,src,fields){
 const im=new Image();im.src=src
 Promise.all([im.decode(),fetchFlow(id)]).then(()=>{
  const cells=edgeCells(id,im,boxes)
  ledges[id]={cells,fields,decoded:{},pixels:[],cache:new Map()}
  ledgeJobs[id].ok()
 }).catch(ledgeJobs[id].bad)
}
function fetchEdge(id){
 if(!ledgeJobs[id]){
  const job=ledgeJobs[id]={}
  job.done=new Promise((ok,bad)=>Object.assign(job,{ok,bad}))
  const s=document.createElement('script')
  s.src='edge'+id+'.js';s.onerror=job.bad;document.head.append(s)
 }
 return ledgeJobs[id].done
}
function edgeDraw(c,id,key,dir,offset,scale){
 const d=ledges[id]
 if(!d)return
 const [a,b,t,s,angle,edge]=key.slice(1).split(':').map(Number)
 const im=a===b?d.cells[a]:inbetween(d,a,b,t)
 const g=c.getContext('2d'),w=c.height*scale*s
 g.clearRect(0,0,c.width,c.height)
 g.save()
 g.translate(c.width*(.5+offset),c.height)
 g.scale(dir,1)
 // A vertical reveal leaves the hindquarters occluded by the window.
 if(edge>=0){
    g.beginPath();g.rect((edge-.5)*w,-w,w,w);g.clip()
 }
 g.translate(0,-w*.43);g.rotate(angle)
 g.drawImage(im,-w/2,-w*.57,w,w)
 g.restore()
}
function edgeFrame(a,b,t,dir,s=1,angle=0,cut=-1){
 if(state!=='ledge'){cancel();state='ledge';say('')}
 facing=dir
 const q=Math.max(0,Math.min(1,Math.round(t*12)/12))
 paint('e'+[a,b,q,s.toFixed(3),angle.toFixed(3),cut.toFixed(4)].join(':'),dir)
}
function dockStep(d,dist,x){
 if(state!=='dock'||track.d!==d||track.dist>dist){
  cancel();state='dock';track=newTrack();say('')
 }
 facing=d
 sampleTrack(track,d,dist,x,0)
 paint('gDock'+dist,d)
}
