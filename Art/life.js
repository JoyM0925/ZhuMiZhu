let snap=null,strip=0
const coats=Array.from({length:18},(_,i)=>i).filter(i=>i!==15)
function living(s){
 snap=s
 if(page===0&&document.querySelector('main')){index=s.actual;closet()}
 if(page===3)drawExtra()
}
function closet(){
 const el=document.querySelector('main')
 el.innerHTML='<section><div class="rail"><button onclick="shiftRack(-3)">‹</button>'+coats.slice(strip,strip+3).map(i=>{
 return '<button class="piece '+(i===index?'chosen':'')+'" onclick="send(\'wear\','+i+')"><img id="coat'+i+'" src="style'+(i<15?i:0)+'.png">'+'<span>'+dress[i]+'</span></button>'
 }).join('')+'<button onclick="shiftRack(3)">›</button></div><div class="by">'+(snap?.linked?'随天气换装':'手动穿搭')+' · '+dress[index]+'　'+(strip/3+1)+' / 6</div><div class="hint">选一套就会一直穿着。天气页可以重新开启联动。</div></section>'
 for(const i of coats.slice(strip,strip+3))if(i)fetchSet(i).then(()=>{
  let img=document.getElementById('coat'+i)
  if(img){let c=make(180,180);costumed(c,'s0',1,0,1,i);img.src=c.toDataURL()}
 })
}
function shiftRack(d){strip=(strip+d+18)%18;closet()}
function conditions(){
 if(!snap)return ''
 return '<div class="line"><button onclick="send(\'link\')">天气换装　'+(snap.linked?'已开启':'已关闭')+'</button><small>'+(snap.trial?'试穿中 · ': '当前 · ')+dress[snap.actual]+'</small></div><div class="line">'+['围巾','草帽'].map((a,i)=>'<button onclick="send(\'try\','+(16+i)+')">'+a+'</button>').join('')+'<button onclick="send(\'try\',0)">'+(snap.trial?'结束试穿':'还原')+'</button></div><small>试穿 15 秒　·　平时穿'+dress[snap.manual]+'</small>'
}
