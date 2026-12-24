"""Build the offline comparison page and zip from Godot viewport PNGs."""
from argparse import ArgumentParser
from pathlib import Path
from json import dumps
from zipfile import ZipFile

cli=ArgumentParser(description=__doc__)
cli.add_argument('--actors',action='store_true',help='compare the two shipped sets of coastal actors')
actors=cli.parse_args().actors
out=Path(__file__).resolve().parents[2]/'output'/('coast_cast' if actors else 'coast_study')
if actors:
    title='人物建模'
    left,right='0.17.0','0.17.1'
    info='Mac 兼容模式 · 近景检查镜头 · 1920 × 1079'
    titles={'portrait':'合影','glance':'回望','alex':'Alex','ruby':'Ruby','grip':'牵手','back':'背影','walk':'散步','sunset':'落日'}
    prefixes=['before/','after/']
else:
    title='海岸大道'
    left,right='兼容模式','Forward+'
    info='Mac 桌面截帧 · 1920 × 1080'
    titles={'cafe':'亲子散步','drive':'落日大道','hotel':'雨夜酒店','coast':'海岸跑车','blue':'夜间咖啡馆','marina':'帆船码头'}
    prefixes=['compat-','plus-']
frames=[[label]+[prefix+stem+'.png' for prefix in prefixes] for stem,label in titles.items()]
page='''<!doctype html>
<html lang="zh-Hans"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<link rel="icon" href="data:,"><title>枫叶湾 · TITLE对比</title>
<style>
*{box-sizing:border-box}body{background:#10151f;color:#f3eee9;font-family:-apple-system,"PingFang SC","Microsoft Yahei",sans-serif;margin:0}
main{width:min(95%,1500px,calc((100svh - 182px)*1.77778));margin:0 auto;min-width:min(95%,660px)}
header,nav,footer,.modes,button{display:flex;align-items:center}header,footer{justify-content:space-between;gap:8px}
header{padding:19px 0 15px}h1{font:650 clamp(18px,2.3vw,26px)/1.25 system-ui;margin:0;letter-spacing:.05em}
h1 i{color:#ff9770;font-style:normal;padding:0 7px}button{cursor:pointer;justify-content:center;font:inherit;color:inherit;background:none;border:0;border-radius:9px;min-height:36px;padding:0 13px;white-space:nowrap}
button:focus-visible{outline:3px solid #dd9b42}.modes{border:1px solid #363e50;padding:3px;border-radius:11px;font-size:14px}
button[aria-pressed=true]{color:#fffaf1;background:#a64237}
figure{position:relative;aspect-ratio:16/9;margin:0;border-radius:14px;overflow:hidden;background:#232b3c;user-select:none;--edge:50%}
figure:focus-within{outline:2px solid #cb8c4f;outline-offset:3px}
img{display:block;width:100%;height:100%;object-fit:cover;pointer-events:none}figure img{position:absolute;inset:0}
#original{clip-path:inset(0 calc(100% - var(--edge)) 0 0)}
#rule{position:absolute;top:0;bottom:0;width:2px;left:var(--edge);background:#fff;transform:translateX(-1px);box-shadow:0 0 8px #0005}
#rule span{position:absolute;top:50%;transform:translate(-50%,-50%);left:1px;color:#a64237;background:#fffdf5;width:42px;height:42px;text-align:center;line-height:38px;font-size:21px;border-radius:50%;box-shadow:0 2px 14px #0003}
.badge{position:absolute;top:14px;background:#10151fcd;color:white;border-radius:6px;padding:5px 11px;font-size:13px}
#before{left:14px}#after{right:14px}
input{position:absolute;inset:0;opacity:0;display:block;width:100%;height:100%;margin:0;cursor:ew-resize;touch-action:pan-y}
nav{display:grid;grid-template-columns:repeat(COUNT,1fr);gap:8px;margin-top:12px}
nav button{font-size:14px;border:1px solid #3d4556;gap:9px;padding:4px 5px;min-height:42px}
nav img{border-radius:5px;width:38px;height:27px}footer{font-size:12px;color:#b6bccb;padding:12px 0 18px;line-height:1.6}
@media(max-width:890px){nav button{flex-direction:column;font-size:12px;gap:5px}nav img{width:100%;height:auto;aspect-ratio:16/9}nav{gap:4px}}
@media(max-width:630px){header{flex-wrap:wrap;padding:16px 0 11px;gap:14px}h1{font-size:21px}.modes{width:100%}.modes button{flex:1}figure{border-radius:8px}.badge{top:7px;padding:4px 7px;font-size:11px}#after{right:7px}#before{left:7px}
nav{grid-template-columns:repeat(SMALL_COUNT,1fr);gap:7px}footer{flex-direction:column;align-items:start;gap:2px}#rule span{width:34px;height:34px;line-height:30px;font-size:18px}}
@media(max-height:525px) and (orientation:landscape){main{width:min(97vw,calc((100svh - 48px)*1.77778));min-width:0}header{display:none}nav{margin-top:4px;gap:3px}nav button{min-height:35px;font-size:12px}nav img,footer{display:none}figure{border-radius:3px}}
</style>
<main>
<header><h1>枫叶湾<i>·</i>TITLE</h1><div class="modes" role="group" aria-label="查看模式">
<button data-edge="100">LEFT_LABEL</button><button data-edge="50">滑动对比</button><button data-edge="0">RIGHT_LABEL</button></div></header>
<figure><img id="current" alt=""><img id="original" alt=""><div id="rule" aria-hidden="true"><span>‹ ›</span></div>
<span class="badge" id="before">LEFT_LABEL</span><span class="badge" id="after">RIGHT_LABEL</span>
<input type="range" min="0" max="100" value="50" aria-label="LEFT_LABEL画面占比"></figure>
<nav aria-label="切换机位"></nav>
<footer><span>拖动分界线对比同一机位，按空格整张切换。</span><span>Godot 4.5.1 · DETAILS</span></footer>
</main>
<script>
const frames=FRAMES, $=s=>document.querySelector(s), slider=$('input'), nav=$('nav'), modes=[...document.querySelectorAll('.modes button')];
function slide(v){
 v=Number(v); slider.value=v; $('figure').style.setProperty('--edge',v+'%');
 $('#rule').hidden=v===0||v===100; $('#before').hidden=v<16||v===100;$('#after').hidden=v>84||v===0;
 modes.forEach((el,i)=>el.setAttribute('aria-pressed',String(i===(v===100?0:v===0?2:1))));
 slider.setAttribute('aria-valuetext','LEFT_LABEL '+v+'%，RIGHT_LABEL '+(100-v)+'%');
}
function show(i){
 const [name,old,next]=frames[i];
 $('#current').src=next;$('#original').src=old;$('#current').alt=name+'RIGHT_LABEL';$('#original').alt=name+'LEFT_LABEL';
 [...nav.children].forEach((el,j)=>el.setAttribute('aria-pressed',String(i===j)));
}
frames.forEach(([name,_,url],i)=>{const btn=document.createElement('button'),img=new Image();img.src=url;img.alt='';btn.append(img,document.createTextNode(name));btn.onclick=()=>show(i);nav.append(btn)});
slider.oninput=()=>slide(slider.value);modes.forEach(el=>el.onclick=()=>slide(el.dataset.edge));
window.onkeydown=e=>{if(e.code==='Space'&&!e.repeat&&e.target.tagName!=='BUTTON'){e.preventDefault();slide(slider.value==='0'?100:0)}if(e.key>='1'&&e.key<='COUNT')show(Number(e.key)-1)};
show(INITIAL);slide(slider.value);
</script></html>'''

for key,value in [('TITLE',title),('LEFT_LABEL',left),('RIGHT_LABEL',right),('DETAILS',info),
                  ('SMALL_COUNT',str((len(frames)+1)//2)),('COUNT',str(len(frames))),
                  ('INITIAL',str(0 if actors else 1)),('FRAMES',dumps(frames,ensure_ascii=False))]:
    page=page.replace(key,value)
html=out/f'枫叶湾-{title}对比.html'
files=[out/name for _,a,b in frames for name in (a,b)]
for file in files:
    if not file.is_file():
        raise FileNotFoundError(file)
html.write_text(page,encoding='utf8')
with ZipFile(out/f'枫叶湾-{title}-Godot原图.zip','w') as z:
    for file in [html,*files]:
        z.write(file,file.relative_to(out))
