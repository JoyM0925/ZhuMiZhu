const dress=["樱桃","方巾","针织衫","香菇","蓝裙","法老","珍珠","圣诞装","巫师","唐装","侦探","圣诞树","驯鹿","人鱼","原貌","","围巾","草帽"]
const frames={}
let state='idle',ready=false,problem='',lastFrame='',paused=false,token=0,deadline=0,delayId,facing=1,lookAt=0
const make=(w,h)=>Object.assign(document.createElement('canvas'),{width:w,height:h})
function clip(source,x,y,w,h,mask){
 const out=make(w,h),g=out.getContext('2d')
 g.drawImage(source,x,y,w,h,0,0,w,h)
 if(mask){
  g.drawImage(source,x,y,w,h,0,0,w,h)
  g.drawImage(source,x,y,w,h,0,0,w,h)
  g.globalCompositeOperation='destination-in'
  g.drawImage(mask,x,y,w,h,0,0,w,h)
 }
 if(!mask){
  const bmp=g.getImageData(0,0,w,h)
  for(let k=3;k<bmp.data.length;k+=4)bmp.data[k]=Math.max(0,(bmp.data[k]-88)*1.53)
  g.putImageData(bmp,0,0)
 }
 return out
}
async function start(){
 try{
 const imgs=await Promise.all(maps.map(async src=>{let i=new Image();i.src=src;await i.decode();return i}))
 const sitBase=[407,407,407,823,823,824,1245,1245,1245]
 const sitCenter=[207,599,995,212,604,998,211,606,1002]
 const foot=[315,316,316,655,650,650,1000,1000,1002]
 const axis=[249,762,1273,253,764,1276,255,770,1283]
 const rest=[362,359,365,690,679,679,998,998,998]
 for(let i=0;i<9;i++){
  let x=i%3*512,y=Math.floor(i/3)
  frames['s'+i]=[clip(imgs[0],sitCenter[i]-190,sitBase[i]-407,380,414),.81]
  frames['w'+i]=[clip(imgs[1],axis[i]-245,foot[i]-321,490,330,imgs[2]),.666]
  const top=[0,380,745][y],height=rest[i]-top+7
  frames["a"+i]=[clip(imgs[6],512*(i%3),[0,341,683][y],512,340,imgs[7]),.666]
  frames['l'+i]=[clip(imgs[3],x,top,512,height),height/540]
 }
 loadTurns(imgs[4],imgs[5])

 ready=true
 paint(currentKey,currentDir)
 scheduleIdle()
 }catch(e){problem=String(e);say('加载失败')}
}
function renderFrame(c,key,dir=1,offset=0,scale=1,id=index){
 if(key[0]==='e')return edgeDraw(c,id,key,dir,offset,scale)
 if(key[0]==='d')return drawDay(c,id,key,dir,offset,scale)
 if((key[0]==='g'||key[0]==='f')&&(!rolls[id]||!rolls[0]))return
 if(key[0]==='g'&&rolls[id])return walkImage(c,id,track,offset,scale)
 if(key[0]==='f'&&rolls[id])return drawFlow(c,id,+key.slice(1),dir,offset,scale)
 if(key[0]==='p')return drawCare(c,id,+key[1],dir,offset,scale)
 if(id)return costumed(c,key,dir,offset,scale,id)
 const g=c.getContext('2d'),[im,r]=frames[key]
 const h=c.height*r*scale,w=im.width*h/im.height
 g.clearRect(0,0,c.width,c.height)
 g.save()
 g.translate(c.width*(.5+offset),c.height*.99)
 g.scale(dir,1)
 g.drawImage(im,-w*.5,-h,w,h)
 g.restore()
}
function paint(key,dir=1){
 currentKey=key;currentDir=dir
 reportBelly(key)
 if(!ready||paused)return
 if(lastFrame===key+':'+dir)return
 renderFrame(document.querySelector('canvas'),key,dir)
 lastFrame=key+':'+dir

}
function cancel(){clearTimeout(delayId);token++}
function home(){return 's0'}
function idle(){
 cancel();state='idle';paint(home());scheduleIdle()
}
function scheduleIdle(){
 clearTimeout(delayId)
 delayId=setTimeout(()=>{
  if(!paused&&state==='idle'){
   if(Math.random()<.68)play('blink',[['s1',82],['s2',155],['s1',88]])
   else play('look',[[Math.random()<.5?'s3':'s5',780]])
  }else if(state==='idle')scheduleIdle()
 },2700+Math.random()*4800)
}
function play(key,list,end=idle){
 cancel();state=key
 let generation=token,step=0
 function advance(){
  if(token!==generation)return
  if(step===list.length){end();return}
  let [f,ms,d=1]=list[step++];paint(f,d)
  delayId=setTimeout(advance,ms)
 }
 advance()
}
const stride=[0,1,2,3,4,5,6,7]
function look(x,y){
 if(!ready||paused||state!=='idle'||index||performance.now()<lookAt||Math.abs(x)<.52)return
 lookAt=performance.now()+2200
 play('look',[[x<0?'s3':'s5',760]])
}
function signal(mode,ms){
 switch(mode){
 case 'sleep':driftOff();break
 case 'stretch':play('stretch',lengthen());break
 case 'happy lick':doDaily('lick');break
 case 'wave':play('wave',[['s6',105],['s7',134],['s8',720],['s7',148],['s6',108]]);break
 case 'near':case 'pig':play('name',[[mode==='near'?'s3':'s5',450],['s0',710],['s1',99]]);break
 case 'happy':case 'rest':play('purr',[['s1',170],['s2',mode==='rest'?1670:860],['s1',195]]);break
 case 'walk':play('glance',[['s3',390],['s0',240],['s5',690]]);break
 default:idle()
 }
}
function preview(n){
 let c=make(n?640:520,n?360:520),f='s0',d=1
 if(n===0){renderFrame(c,'s0');return c.toDataURL()}
 const i=n-1
 if(i<9)f='s'+[0,0,0,1,2,2,1,0,5][i]
 else if(i<14)f='t'+(13-i)
 else if(i<30)f='w'+stride[(i-14)%8]
 else if(i<39)f='t'+(i-30)
 else if(i<47){f='a'+[0,1,2,3,4,7,8,6][(i-39)%8]}
 else if(i<52)f='t'+(55-i)
 else if(i<92)f='l'+[0,0,0,1,1,2,2,2,2,2,2,2,2,2,3,3,4,4,4,5,5,6,6,7,7,8,8,8,8,8,8,8,8,8,7,6,4,3,1,0][i-52]
 else f='s'+[0,6,7,8,8,8,8,8,8,7,6,0,0,0,0][i-92]
 let offset=(Math.min(Math.max(i-14,0),16)-Math.min(Math.max(i-38,0),8)*2-8)*.025
 renderFrame(c,f,d,offset,1,16)
 return c.toDataURL()
}
function loadTurns(source,mask){
 const base=[321,319,323,668,668,668,1018,1016,1011]
 for(let i=0;i<9;i++){
  let top=[0,337,677][Math.floor(i/3)],h=base[i]-top+5
  frames['t'+i]=[clip(source,512*(i%3),top,512,h,mask),h/507]
 }
}

const sets={},requests={}
let currentKey='s0',currentDir=1,wanted=0
function registerSet(id,boxes,src,maskSrc){
 const image=new Image()
 image.src=src
 const mask=maskSrc?new Image():null;if(mask)mask.src=maskSrc
 Promise.all([image.decode(),mask?.decode()]).then(()=>{
  sets[id]=boxes.map(b=>clip(image,...b,mask))
  requests[id].resolve()
 }).catch(requests[id].reject)
}
function fetchSet(id){
 if(!id||sets[id])return Promise.resolve()
 if(!requests[id]){
  const script=document.createElement('script')
  const job={}
  job.done=new Promise((resolve,reject)=>Object.assign(job,{resolve,reject}))
  requests[id]=job
  script.src='set'+id+'.js'
  script.onerror=job.reject
  document.head.append(script)
 }
 return requests[id].done
}
async function changeSet(id){
 wanted=id
 try{await Promise.all([fetchSet(id),loadCare(id),loadMotion(id),fetchFlow(0),fetchFlow(id),fetchDay(id),fetchEdge(id)])}catch{say('衣服还没准备好');delete requests[id];return}
 if(wanted!==id)return
 index=id;lastFrame='';paint(currentKey,currentDir)
}
function costumed(c,key,dir,offset,scale,id){
 const g=c.getContext('2d'),n=Number(key.slice(1)),k=key[0]
 let j=6
 if(k==='s')j=n>=6?8:n===1||n===2?7:6
 if(k==='w'||k==='a'){j=Math.floor(n%8/2);dir=k==='a'?-1:1}
 if(k==='t'){j=[0,4,4,5,5,5,4,4,0][n];dir=n>4?-1:1}
 if(k==='l')j=[4,9,9,9,10,10,10,11,11][n]
 const im=sets[id][j]

 let h=[.65,.65,.65,.65,.69,.72,.79,.79,.79,.66,.51,.42][j]
 let w=Math.min(h*im.width/im.height,j<4?.87:.94)
 if(j>=10)w=Math.min(.82,.64*im.width/im.height)
 if(j<4)w=Math.min(.88,sets[id].slice(0,4).reduce((s,f)=>s+f.width/f.height,0)*.1625)
 const width=c.height*scale*w,height=width*im.height/im.width
 g.clearRect(0,0,c.width,c.height);g.save()
 g.translate(c.width*(.5+offset),c.height*.99);g.scale(dir,1)
 g.drawImage(im,-width/2,-height,width,height)
 g.restore()
}
async function verifySets(){
 const sheet=make(1200,1440),g=sheet.getContext('2d'),c=make(160,160)
 g.fillStyle='#60554e';g.fillRect(0,0,1200,1440)
 for(const i of coats){
  await Promise.all([fetchSet(i),loadCare(i),loadMotion(i),fetchFlow(0),fetchFlow(i)])
  if(i&&sets[i].length!==12)throw Error('missing '+i)
  let row=Math.floor(i/2)*160,left=i%2*600
  ;['p2','p4','p7','p10','p12'].forEach((key,j)=>{
    renderFrame(c,key,1,0,1,i)
    g.drawImage(c,left+j*118,row,118,118)
  })
  g.fillStyle='white';g.font='18px sans-serif';g.fillText(dress[i],left+20,row+144)
 }
 return sheet.toDataURL()
}

const careSheets={},careJobs={}
function registerCare(group,boxes,src,alpha){
 const load=async s=>{let im=new Image();im.src=s;await im.decode();return im}
 Promise.all([load(src),alpha?load(alpha):null]).then(([im,mask])=>{
   careSheets[group]=boxes.map(b=>clip(im,...b,mask))
   careJobs[group].ok()
 }).catch(careJobs[group].bad)
}
function loadCare(id){
 const group=Math.floor(id/3)
 if(!careJobs[group]){
   const job=careJobs[group]={}
   job.done=new Promise((ok,bad)=>Object.assign(job,{ok,bad}))
   const script=document.createElement('script')
   script.src='pose'+group+'.js'
   script.onerror=job.bad
   document.head.append(script)
 }
 return careJobs[group].done
}
const motions={}, motionTasks={}
function registerMotion(id,boxes,src,alpha){
 const load=async s=>{const im=new Image();im.src=s;await im.decode();return im}
 Promise.all([load(src),alpha?load(alpha):null]).then(([sheet,mask])=>{
  if(boxes.length!==12)throw Error('Incomplete motion '+id)
  const shots=boxes.map(b=>clip(sheet,...b,mask))
  motions[id]=registerBody(shots)
  motionTasks[id].ok()
 }).catch(motionTasks[id].bad)
}
function loadMotion(id){
 if(!motionTasks[id]){
  let job=motionTasks[id]={}
  job.done=new Promise((ok,bad)=>Object.assign(job,{ok,bad}))
  const script=document.createElement('script')
  script.src='move'+id+'.js';script.onerror=job.bad;document.head.append(script)
 }
 return motionTasks[id].done
}
function registerBody(shots){
 // Register on planted feet and the trunk. The tongue and the moving paw
 // are deliberately excluded from the estimate of body size.
 const median=values=>values.sort((a,b)=>a-b)[Math.floor(values.length/2)]
 const info=shots.map(im=>{
  const {width:w,height:h}=im,p=im.getContext('2d').getImageData(0,0,w,h).data
  const solid=(x,y)=>p[4*(x+y*w)+3]>132
  function bottom(lo,hi){
   for(let y=h-1;y>0;y--){
    const xs=[]
    for(let x=Math.floor(w*lo);x<w*hi;x++)if(solid(x,y))xs.push(x)
    if(xs.length>=3)return [median(xs),y]
   }
   return [w*hi,h]
  }
  const foot=bottom(.04,.68),mouth=bottom(.806,1),paw=bottom(.72,1)
  let top=[]
  for(let x=Math.floor(.24*w);x<.45*w;x+=3){
   for(let y=1;y<h;y++)if(solid(x,y)){top.push(y);break}
  }
  return {im,foot,mouth,paw,trunk:foot[1]-(median(top)||h*.35)}
 })
 const width=median(info.slice(0,9).map(f=>f.im.width))
 const k=Math.min(.847/width,...info.slice(0,9).map(f=>Math.min(.927/f.im.width,.866/f.im.height)))
 // Keep the hind paw planted through the entire lap, even if the tongue
 // extends below the feet and changes the crop height.
 const rear=info.map(f=>{
   const {width:w,height:h}=f.im,p=f.im.getContext('2d').getImageData(0,0,w,h).data
   const xs=[]
   for(let y=Math.max(0,f.foot[1]-11);y<=f.foot[1];y++)for(let x=0;x<w*.32;x++)if(p[(y*w+x)*4+3]>160)xs.push(x)
   return xs.length?median(xs):.16*w
 })
 const nominal=median(rear.slice(0,9))
 for(let i=0;i<12;i++){
   const f=info[i];f.k=k
   const drift=Math.min(7,Math.max(-7,rear[i]-nominal))
   f.water=(info[4].mouth[0]+drift)*k
   f.bite=(info[2].mouth[0]+drift)*k
   f.lapDepth=(info[4].foot[1]-info[4].mouth[1])*k
   f.biteDepth=(info[2].foot[1]-info[2].mouth[1])*k
 }
 return info
}
let contact=null
function careFrame(n,dir,anchor){
 cancel();state='care';contact=anchor;lastFrame=''
 paint('p'+n,dir)
}
function drawCare(c,id,n,dir,offset,scale,anchor=contact){
 const f=motions[id]?.[n]
 const squat=n===12
 const im=squat?careSheets[Math.floor(id/3)]?.[9+id%3]:f?.im
 if(!im)return renderFrame(c,squat?'s0':'l2',dir,offset,scale,id)
 const g=c.getContext('2d')
 let [cx,cy,bw,bh,asset]=anchor||(n>=9?[.055,.08,.76,.56,22]:[.33,.024,.36,.23,4])
 const tray=asset>=21
 let k,left,base
 if(tray){
  k=Math.min(bw*(squat?.84:.87)/im.width,.9/im.height)
  left=cx-im.width*k*.51
  base=cy-bh*.103-(im.height-(f?.foot[1]||im.height))*k
  if(n===10)base=cy-bh*.12-(im.height-f.paw[1])*k
 }else{
  k=f.k
  const drinking=asset>=3
  left=cx-bw*.156-(drinking?f.water:f.bite)
  base=cy+bh*(drinking?.095:.155)-(drinking?f.lapDepth:f.biteDepth)-(im.height-f.foot[1])*k
 }
 if(!anchor&&n<9)base=.018
 left=Math.min(.499-im.width*k,Math.max(-.499,left))
 base=Math.max(.004,Math.min(.997-im.height*k,base))
 g.clearRect(0,0,c.width,c.height)
 g.save();g.translate(c.width*(.5+offset),c.height);g.scale(dir*c.height*scale,c.height*scale)
 if(asset>=3&&asset<=5&&n>=4&&n<=5){
  // Short rings originate at the tongue, on the liquid rather than the bowl rim.
  const u=left+f.water,v=-cy-bh*.095
  g.strokeStyle=n===4?'rgba(250,255,255,.60)':'rgba(250,255,255,.30)'
  g.lineWidth=.003;g.beginPath()
  const radius=bw*(n===4?.066:.138)
  g.ellipse(u,v,radius,radius*.46,0,0,Math.PI*2);g.stroke()
 }
 g.drawImage(im,left,-base-im.height*k,im.width*k,im.height*k)
 if(tray && n===11){
   g.fillStyle='rgba(219,187,145,.91)'
   for(let j=0;j<9;j++)g.fillRect(cx+bw*(.06+.019*j),-cy+bh*(.07-.1*Math.sin(j*2.3)),.006,.007)
 }
 g.restore()
}
setInterval(()=>{
 const c=document.querySelector('#kitty canvas')
 if(c)c.classList.toggle('breathing',state==='asleep')
},500)
