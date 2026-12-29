const chapters=['衣柜','设置','相册','天气','','','照顾']
function cover(n){
 return `<div id="panel" class="p${n}"><header><button class="brand" onclick="send('panel',6)" title="照顾猪咪猪"><svg viewBox="0 0 44 36" width="42" height="36"><path d="M8 24Q24 17 24 3Q25 15 31 21M24 4Q13 0 9 8Q18 12 24 4" fill="none" stroke="#b6dc86" stroke-width="2"/><g fill="#fa594b" stroke="#fff" stroke-width="1.4"><circle cx="9" cy="26" r="8"/><circle cx="32" cy="25" r="9"/></g><path d="M4 26l3-4m20 2 3-4" stroke="#fff" stroke-width="2"/></svg>猪咪猪</button><span>V 1.0<br><i>PARIS · 张家港</i></span><button class="close" onclick="send('close')" aria-label="关闭">×</button></header><nav>${[6,0,2,3,1].map(j=>`<button class="${j===n?'active':''}" onclick="send('panel',${j})">${chapters[j]}</button>`).join('')}</nav><main></main></div>`
}
let shelfArt={}
function shelfImages(data){shelfArt=data}
const items=[[1,'喂饭'],[3,'添水'],[10,'铲猫砂'],[4,'梳毛'],[9,'猫窝'],[13,'猫条'],[16,'猫草'],[15,'猫抓板'],[14,'小毯子'],[8,'纸箱'],[5,'毛线球'],[7,'逗猫棒'],[6,'小老鼠']]
function portrait(hint,stats){
 if(page!==6)return
 const labels=['体力','饥饿','口渴','如厕','满意'],tools=['猫窝','饭碗','水碗','砂盆','梳子']
 document.querySelector('main').innerHTML=`<section class="profile"><div class="stripe"></div><button class="figure" title="去衣柜" onclick="send('panel',0)"><img id="portrait" src="style${index<15?index:0}.png"><span>${dress[index]}</span></button><div class="vitals"><button class="name" onclick="send('quick',2)">猪咪猪 <i> / ${hint}</i></button>${stats.map((v,k)=>`<button title="拿出${tools[k]}" onclick="send('quick',${10+k})">${labels[k]}<meter max="100" value="${v}"></meter><b>${v}</b></button>`).join('')}</div></section>
 <div class="shelfTitle"><strong>陪猪咪猪玩</strong><button onclick="send('supply',50)">全部收起</button></div>
 <div class="shelf">${items.map(([id,name])=>`<button data-item="${id}" onclick="send('supply',${id})"><img src="${shelfArt[id]}" alt="">${name}</button>`).join('')}
 <button onclick="send('quick',4)"><svg viewBox="0 0 40 40"><rect x="4" y="6" width="32" height="28" rx="3"/><path d="M4 13h32M9 10h1m4 0h1M14 24l6-6 6 6m-6-6v12"/></svg>跳上窗</button>
 <button onclick="send('quick',7)"><svg viewBox="0 0 40 40"><path d="M3 33q10-7 17-1t17-1M11 29V8l20-3v15l-20 3"/><path d="M17 15h9m-4-4 4 4-4 4"/></svg>散步</button></div>
 <div class="links"><button onclick="send('quick',2)">她记得的事</button><button onclick="send('quick',1)">窗口与 Dock</button><button onclick="send('quick',3)">更多 ···</button></div>`
 const i=index,img=document.getElementById('portrait')
 if(i)fetchSet(i).then(()=>{if(img.isConnected){let c=make(360,360);costumed(c,'s0',1,0,1,i);img.src=c.toDataURL()}})
}
