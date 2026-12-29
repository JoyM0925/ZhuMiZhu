// Each outfit has its own twenty exposures. Ground the lower edge, while
// preserving the drop in shoulder height during a press or a lick.
const dailyPoses={},dayJobs={}
function dayCells(img,boxes){
 const shots=boxes.map(b=>isolate(clip(img,...b)))
 return shots.map((im,n)=>{
  const c=make(256,256),g=c.getContext('2d',{willReadFrequently:true})
  const row=n>>2
  const set=shots.slice(row*4,row*4+4)
  const tallest=Math.max(...set.map(im=>im.height))
  const height=[.74,.697,.744,.804,.755,.76,.77,.81,.627,.607,.623,.54][n]
  const width=[.83,.797,.79,.85,.70,.696,.86,.852][n-12]
  let s=n<12 ? .66*height/im.height+.34*[.81,.81,.625][row]/tallest : width/im.width
  s=Math.min(s,.91/im.width,.85/im.height,n<12?1:.64/im.height)
  const w=im.width*s*256,h=im.height*s*256
  g.drawImage(im,128-w/2,252-h,w,h)
  return c
 })
}
function registerDay(id,boxes,source,fields){
 const img=new Image();img.src=source
 img.decode().then(()=>{
   if(boxes.length!==20)throw Error('Missing daily pose '+id)
   const cells=dayCells(img,boxes)
   dailyPoses[id]={cells,fields,decoded:{},pixels:[],cache:new Map()}
   dayJobs[id].ok()
 }).catch(dayJobs[id].bad)
}
function fetchDay(id){
 if(!dayJobs[id]){
  const job=dayJobs[id]={}
  job.done=new Promise((ok,bad)=>Object.assign(job,{ok,bad}))
  const s=document.createElement('script')
  s.src='day'+id+'.js';s.onerror=job.bad;document.head.append(s)
 }
 return dayJobs[id].done
}
// Bidirectional movement fields are measured offline on grounded exposures.
// Sample from both directions so the leading paw can reveal fur behind it.
function vectors(d,a,b){
 const key=a+'-'+b
 if(d.decoded[key])return d.decoded[key]
 const raw=atob(d.fields[key]),v=new Float32Array(raw.length)
 for(let i=0;i<v.length;i++)v[i]=(raw.charCodeAt(i)-128)/3
 return d.decoded[key]=v
}
function fieldAt(v,x,y,k){
 const X=Math.max(0,Math.min(41.999,(x-2)/6)),Y=Math.max(0,Math.min(41.999,(y-2)/6))
 const i=X|0,j=Y|0,u=X-i,w=Y-j,n=(j*43+i)*2+k
 return (v[n]*(1-u)+v[n+2]*u)*(1-w)+(v[n+86]*(1-u)+v[n+88]*u)*w
}
function originAt(v,x,y,t){
 let u=x,w=y
 for(let i=0;i<2;i++){
  const dx=fieldAt(v,u,w,0),dy=fieldAt(v,u,w,1)
  u=x-dx*t;w=y-dy*t
 }
 return (Math.max(0,Math.min(255,Math.round(w)))*256+Math.max(0,Math.min(255,Math.round(u))))*4
}
function inbetween(d,a,b,t){
 if(a===b||t<=0)return d.cells[a]
 if(t>=1)return d.cells[b]
 const key=a+':'+b+':'+t
 if(d.cache.has(key))return d.cache.get(key)
 const px=n=>d.pixels[n]||(d.pixels[n]=d.cells[n].getContext('2d').getImageData(0,0,256,256).data)
 const A=px(a),B=px(b),v=vectors(d,a,b),r=vectors(d,b,a)
 const tile=make(256,256),g=tile.getContext('2d'),data=g.createImageData(256,256),out=data.data
 for(let y=0;y<256;y++)for(let x=0;x<256;x++){
  const dst=(y*256+x)*4
  const i=originAt(v,x,y,t),j=originAt(r,x,y,1-t)
  if(!A[i+3]&&!B[j+3])continue
  const err=Math.abs(A[i]-B[j])+Math.abs(A[i+1]-B[j+1])+Math.abs(A[i+2]-B[j+2])+Math.abs(A[i+3]-B[j+3])
  const w=err>140?t*t/(t*t+(1-t)*(1-t)):t
  const l=A[i+3]*(1-w),h=B[j+3]*w
  for(let k=0;k<3;k++)out[dst+k]=(l*A[i+k]+h*B[j+k])/(l+h)
  out[dst+3]=l+h
 }
 g.putImageData(data,0,0)
 if(d.cache.size>=42)d.cache.delete(d.cache.keys().next().value)
 d.cache.set(key,tile)
 return tile
}
function drawDay(c,id,key,dir,offset,scale){
 const d=dailyPoses[id]
 if(!d)return
 const [a,b,t]=key.slice(1).split(':').map(Number)
 const im=b==null?d.cells[a]:inbetween(d,a,b,t)
 const g=c.getContext('2d'),s=c.height*scale
 g.clearRect(0,0,c.width,c.height)
 g.save();g.translate(c.width*(.5+offset),c.height);g.scale(dir,1)
 g.drawImage(im,-s/2,-s,s,s);g.restore()
}
// [exposure, time at rest, travel time from previous exposure]
function rhythm(list,dir=1){
 let result=[],last
 for(const [n,hold,travel=150] of list){
  if(last!=null&&n!==last){
   const steps=Math.max(2,Math.round(travel/44))
   for(let i=1;i<steps;i++){
    const t=i/steps
    result.push(['d'+last+':'+n+':'+(t*t*(3-2*t)).toFixed(3),travel/steps,dir])
   }
  }
  result.push(['d'+n,hold,dir]);last=n
 }
 return result
}
function routine(name,dir=1){
 const lick=[[0,105],[1,50,160],[2,90,118],[0,86,156],[1,54,141],[2,86,120],[0,143,158]]
 const wash=[[4,255],[5,70,164],[6,94,130],[7,120,192],[6,55,162],[5,102,134],[4,275,185],[5,70],[6,61],[7,109,177],[6,69],[5,76],[4,162]]
 const press=[[9,80],[8,145,242],[9,46,174],[10,148,236],[9,64,195]]
 const knead=[...press,...press.slice(1),...press.slice(1),[11,245,238]]
 const roll=[[12,240],[13,100,226],[14,288,245],[15,391,239],[14,556,295],[13,118,232],[12,233,260]]
 switch(name){
 case 'lick':return rhythm([...lick,[3,318,240]],dir)
 case 'wash':return rhythm([[0,136],...wash,[0,183],[3,195,210]],dir)
 case 'knead':return rhythm(knead,dir)
 case 'roll':return rhythm([[9,128],[11,135,190],...roll,[11,203,211],[9,119,203]],dir)
 case 'clean':return rhythm([...lick,...wash,[0,140],[3,234,223]],dir)
 }
}
function napPath(n){
 switch(n){
 case 16:return [11,16]
 case 17:return [11,16,17]
 case 18:return [11,12,18]
 case 19:return [11,12,13,14,19]
 default:throw Error('unknown nap')
 }
}
let previousNap=-1
function driftOff(bed=false,chosen){
 if(!dailyPoses[index]){play('down',lower(),()=>{state='asleep'});return}
 const choices=[16,17,18,19].filter(n=>n!==previousNap)
 const n=chosen??choices[Math.floor(Math.random()*choices.length)]
 previousNap=n
 const dir=facing
 const start=bed?routine('knead',dir):rhythm([[9,162],[11,259,205]],dir)
 const path=napPath(n)
 const close=rhythm(path.map((k,j)=>[k,j===path.length-1?470:110,225]),dir)
 play('down',[...start,...close],()=>{state='asleep';send('sleepPose',n*dir)})
}
function wakeFromNap(){
 if(currentKey[0]!=='d')return false
 const dir=currentDir,from=+currentKey.slice(1).split(':')[0]
 const path=from>=16?napPath(from).reverse():from>=12?[from,...[14,13,12].filter(n=>n<from),11]:[from]
 if(path.at(-1)===11)path.push(9)
 const steps=rhythm(path.map(n=>[n,118,218]),dir)
 play('wake',[...steps,...seq([8,7,6,5,0,1,2,3,4],[155,490,182,123,180,108,117,129,167],dir)])
 return true
}
function doDaily(name){
 if(!dailyPoses[index])return
 play('daily',routine(name,facing))
}

// Body hit testing follows the frame on screen, including a wardrobe swap.
let exposingBelly=false
function reportBelly(key){
 const n=key[0]==='d'?Number(key.slice(1).split(':')[0]):-1
 const visible=(state==='daily'||state==='offer') && (n===13||n===14||n===15)
 if(visible!==exposingBelly){
  exposingBelly=visible
  send('rolling',visible?1:0)
 }
}
function offerChin(familiar){
 if(!dailyPoses[index])return
 play('offer',rhythm([[0,95],[3,familiar?1650:860,265],[0,115,270]],facing))
 say(familiar?'下巴这里，再来一下。':'呼噜……')
}
function offerBelly(){
 if(!dailyPoses[index])return
 play('offer',rhythm([[9,115],[11,135,190],[12,126,220],[13,150,221],[14,397,189],[15,2370,220],[14,637,205],[13,140,201],[12,140],[11,135,210]],facing))
}
function foldBelly(trusted){
 if(!dailyPoses[index])return
 const n=Number(currentKey.slice(1).split(':')[0])
 const from=[13,14,15].includes(n)?n:14
 const poses=[[from,72]]
 if(from!==14)poses.push([14,140,156])
 if(trusted)poses.push([15,646,260],[14,325,222])
 poses.push([13,102,172],[12,162,180],[11,153,208])
 play('tummy',rhythm(poses,currentDir))
 say(trusted?'让你摸一小会儿。':'肚皮先藏起来。')
}
function tasteTube(){
 play('taste',rhythm([[0,85],[1,84,138],[2,185,156],[0,102,174],[3,232,220]],1))
}
function scratchPad(dir){
 const stroke=[[8,90,164],[9,54,142],[10,85,173],[9,60,143]]
 play('scratch',rhythm([[9,120],...stroke,...stroke,...stroke,[11,169,186]],dir))
}
function nibble(dir){
 const bite=[[1,83,151],[2,107,126],[0,105,146]]
 play('nibble',rhythm([[0,142],...bite,...bite,...bite,[3,158,221]],dir))
}
