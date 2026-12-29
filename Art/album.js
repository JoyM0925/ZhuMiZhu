function drawAlbum(){
 if(page!==2)return
 document.querySelector('main').innerHTML=`<div class="originals">
 <button class="print" onclick="album(1)" title="下一张"><img src="${pic}.jpg" alt="${memories[pic]}"></button>
 <div class="caption"><button onclick="album(7)" aria-label="上一张">‹</button><span>${memories[pic]}　<small>${pic+1} / 8</small></span><button onclick="album(1)" aria-label="下一张">›</button></div>
 <div class="filmstrip">${memories.map((m,i)=>`<button title="${m}" class="${i===pic?'selected':''}" onclick="pic=${i};drawAlbum()"><img src="${i}.jpg" alt="${m}"></button>`).join('')}</div></div>`
}
