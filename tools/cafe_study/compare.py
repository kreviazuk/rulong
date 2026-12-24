"""Pack actual Godot frames into a single offline comparison file."""
from pathlib import Path
from base64 import b64encode
from json import dumps

out=Path(__file__).resolve().parents[2]/'output'/'cafe_study'
titles={'front':'咖啡馆','walk':'街边','garden':'窗前小桌','town':'俯视街区','east':'树荫下','leaf':'花圃近景'}
def data(name):
    return 'data:image/webp;base64,'+b64encode((out/(name+'.webp')).read_bytes()).decode()
frames=[[title,data(stem+'_old'),data(stem+'_new')] for stem,title in titles.items()]
page='''<!doctype html>
<html lang="zh-Hans"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<link rel="icon" href="data:,"><title>枫叶湾 · 咖啡馆街景对比</title>
<style>
*{box-sizing:border-box}body{background:#f6f4ee;color:#23483e;font-family:-apple-system,"PingFang SC","Microsoft Yahei",sans-serif;margin:0}
main{width:min(95%,1500px,calc((100svh - 182px)*1.77778));margin:0 auto;min-width:min(95%,660px)}
header,nav,footer,.modes,button{display:flex;align-items:center}header,footer{justify-content:space-between;gap:8px}
header{padding:19px 0 15px}h1{font:650 clamp(18px,2.3vw,26px)/1.25 system-ui;margin:0;letter-spacing:.05em}
h1 i{color:#bb673e;font-style:normal;padding:0 7px}button{cursor:pointer;justify-content:center;font:inherit;color:inherit;background:none;border:0;border-radius:9px;min-height:36px;padding:0 13px;white-space:nowrap}
button:focus-visible{outline:3px solid #dd9b42}.modes{border:1px solid #d7d8cd;padding:3px;border-radius:11px;font-size:14px}
button[aria-pressed=true]{color:#fffaf1;background:#204b3b}
figure{position:relative;aspect-ratio:16/9;margin:0;border-radius:14px;overflow:hidden;background:#dad8ce;user-select:none;--edge:28%}
figure:focus-within{outline:2px solid #cb8c4f;outline-offset:3px}
img{display:block;width:100%;height:100%;object-fit:cover;pointer-events:none}figure img{position:absolute;inset:0}
#original{clip-path:inset(0 calc(100% - var(--edge)) 0 0)}
#rule{position:absolute;top:0;bottom:0;width:2px;left:var(--edge);background:#fff;transform:translateX(-1px);box-shadow:0 0 8px #0005}
#rule span{position:absolute;top:50%;transform:translate(-50%,-50%);left:1px;color:#204b3b;background:#fffdf5;width:42px;height:42px;text-align:center;line-height:38px;font-size:21px;border-radius:50%;box-shadow:0 2px 14px #0003}
.badge{position:absolute;top:14px;background:#162f29c9;color:white;border-radius:6px;padding:5px 11px;font-size:13px}
#before{left:14px}#after{right:14px}
input{position:absolute;inset:0;opacity:0;display:block;width:100%;height:100%;margin:0;cursor:ew-resize;touch-action:pan-y}
nav{display:grid;grid-template-columns:repeat(6,1fr);gap:8px;margin-top:12px}
nav button{font-size:14px;border:1px solid #d8d9cf;gap:9px;padding:4px 5px;min-height:42px}
nav img{border-radius:5px;width:42px;height:30px}footer{font-size:12px;color:#67776d;padding:12px 0 18px;line-height:1.6}
@media(max-width:770px){nav button{flex-direction:column;font-size:12px;gap:5px}nav img{width:100%;height:auto;aspect-ratio:16/9}nav{gap:4px}}
@media(max-width:630px){header{flex-wrap:wrap;padding:16px 0 11px;gap:14px}h1{font-size:21px}.modes{width:100%}.modes button{flex:1}figure{border-radius:8px}.badge{top:7px;padding:4px 7px;font-size:11px}#after{right:7px}#before{left:7px}
nav{grid-template-columns:repeat(3,1fr);gap:7px}footer{flex-direction:column;align-items:start;gap:2px}#rule span{width:34px;height:34px;line-height:30px;font-size:18px}}
@media(max-height:525px) and (orientation:landscape){main{width:min(97vw,calc((100svh - 48px)*1.77778));min-width:0}header{display:none}nav{margin-top:4px;gap:3px}nav button{min-height:35px;font-size:12px}nav img,footer{display:none}figure{border-radius:3px}}
</style>
<main>
<header><h1>枫叶湾<i>·</i>咖啡馆街景</h1><div class="modes" role="group" aria-label="查看模式">
<button data-edge="100">原版</button><button data-edge="38">滑动对比</button><button data-edge="0">样板</button></div></header>
<figure><img id="current" alt=""><img id="original" alt=""><div id="rule" aria-hidden="true"><span>‹ ›</span></div>
<span class="badge" id="before">原版</span><span class="badge" id="after">样板</span>
<input type="range" min="0" max="100" value="28" aria-label="原版画面占比"></figure>
<nav aria-label="切换机位"></nav>
<footer><span>拖动分界线对比同一机位，按空格整张切换。</span><span>Godot 4.5.1 实景截帧　·　1920 × 1080</span></footer>
</main>
<script>
const frames=FRAMES, $=s=>document.querySelector(s), slider=$('input'), nav=$('nav'), modes=[...document.querySelectorAll('.modes button')];
function slide(v){
 v=Number(v); slider.value=v; $('figure').style.setProperty('--edge',v+'%');
 $('#rule').hidden=v===0||v===100; $('#before').hidden=v<16||v===100;$('#after').hidden=v>84||v===0;
 modes.forEach((el,i)=>el.setAttribute('aria-pressed',String(i===(v===100?0:v===0?2:1))));
 slider.setAttribute('aria-valuetext','原版 '+v+'%，样板 '+(100-v)+'%');
}
function show(i){
 const [name,old,next]=frames[i];
 $('#current').src=next;$('#original').src=old;$('#current').alt=name+'样板';$('#original').alt=name+'原版';
 [...nav.children].forEach((el,j)=>el.setAttribute('aria-pressed',String(i===j)));
}
frames.forEach(([name,_,url],i)=>{const btn=document.createElement('button'),img=new Image();img.src=url;img.alt='';btn.append(img,document.createTextNode(name));btn.onclick=()=>show(i);nav.append(btn)});
slider.oninput=()=>slide(slider.value);modes.forEach(el=>el.onclick=()=>slide(el.dataset.edge));
window.onkeydown=e=>{if(e.code==='Space'&&!e.repeat){e.preventDefault();slide(slider.value==='0'?100:0)}if(e.key>='1'&&e.key<='6')show(Number(e.key)-1)};
show(0);slide(slider.value);
</script></html>'''
(out/'枫叶湾-咖啡馆街景对比.html').write_text(page.replace('FRAMES',dumps(frames,ensure_ascii=False)),encoding='utf8')
