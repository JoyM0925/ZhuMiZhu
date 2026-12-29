let selected=0,sky=null,failed=false
function choose(i){selected=i;sky=null;failed=false;drawExtra()}
function forecast(value){sky=value;failed=false;drawExtra()}
function unavailable(){failed=true;drawExtra()}
function describe(code){
 if(code===0)return ['☼','晴']
 if(code<3)return ['◒','多云']
 if(code===3)return ['≋','阴']
 if(code<50)return ['≡','雾']
 if(code>=95)return ['ϟ','雷雨']
 if((code>=71&&code<=77)||code>=85)return ['＊','有雪']
 if(code<60)return ['┊','毛毛雨']
 return ['╱',code>=80?'阵雨':'有雨']
}
function weatherHtml(){
 let names=['巴黎','苏州 · 张家港']
 let a='<div class="switch">'+names.map((s,i)=>'<button class="'+(i===selected?'on':'')+'" onclick="send(\'city\','+i+')">'+s+'</button>').join('')+'</div>'
 let clock=new Intl.DateTimeFormat('zh-CN',{timeZone:selected?'Asia/Shanghai':'Europe/Paris',hour:'2-digit',minute:'2-digit',hourCycle:'h23'}).format(new Date())
 a+=conditions();a+='<div class="zone">'+names[selected]+' 当地时间　'+clock+'</div>'
 if(sky){
  const c=sky.current,d=sky.daily,[icon,text]=describe(c.weather_code)
  let rain=d.precipitation_probability_max[0],tip=rain>=50?'我怕爪子沾水，你记得带伞呀。':c.temperature_2m<=7?'我有毛外套，你也要穿暖点。':c.temperature_2m>=29?'我躲到阴凉处了，你喝水了吗？':c.weather_code<3?'窗边有块好位置，一起晒会儿太阳？':'今天适合挨着你打个盹。'
  a+='<div class="sky"><div>'+icon+'　'+text+'</div><strong>'+Math.round(c.temperature_2m)+'°</strong><div>'+tip+'</div></div>'
  for(let i=0;i<3;i++){
   let [sym,desc]=describe(d.weather_code[i]),p=d.precipitation_probability_max[i]
   a+='<div class="day"><b>'+d.time[i].slice(5).replace('-','/')+'</b><span>'+sym+' '+desc+'</span><small>'+(p==null?'—':p+'%')+'</small><span>'+Math.round(d.temperature_2m_min[i])+'° / '+Math.round(d.temperature_2m_max[i])+'°</span></div>'
  }
  a+='<div class="zone">'+(failed?'离线缓存 · ':'')+c.time.replace('T',' ')+'　% 为降水概率</div>'
 }else a+='<div class="sky">'+(failed?'暂时没连上气象站，请稍后再试。':'猪咪猪正去窗边看看…')+'</div>'
 return a+'<div class="by">天气数据 · Open-Meteo　<button onclick="failed=false;drawExtra();send(\'refresh\')">刷新 ↻</button></div>'
}
function drawExtra(){
 const el=document.querySelector('main')
 if(el && page===3)el.innerHTML='<section>'+weatherHtml()+'</section>'
}
setInterval(()=>{if(page===3)drawExtra()},30000)
