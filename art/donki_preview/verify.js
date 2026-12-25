const assert=require('node:assert/strict');
const html=process.argv.includes('--check')?require('./pack.js')():require('fs').readFileSync('docs/previews/donki/store.html','utf8');
const src=html.split('<script>')[1].split('</script>')[0];
new Function(src);
const test=async (support=true)=>{
 let num=0,draws=0,instances=0;
 function count(n,reps=1){assert(Number.isFinite(n)&&n>0&&Number.isInteger(reps)&&reps>0);num+=n*reps;draws++}
 const g=new Proxy({createProgram:()=>1,getShaderParameter:()=>1,getProgramParameter:()=>1,
 getError:()=>0,NO_ERROR:0,drawElements(a,n){count(n)},drawElementsInstanced(a,n,t,o,reps){count(n,reps);instances+=reps},
 uniform3fv(u,f){assert(f.every(Number.isFinite))},uniform2f(u,x,y){assert(Number.isFinite(x)&&Number.isFinite(y))}
 },{get(o,p){return p in o?o[p]:(()=>{})}});
 const make=()=>({showModal(){this.open=true},focus(){},close(){this.open=false},dataset:{},style:{setProperty(){}},classList:{toggle(){}},children:[],append(...nodes){this.children.push(...nodes)},replaceChildren(){this.children=[]},setAttribute(){},getContext(){return support?g:null},addEventListener(){},clientWidth:1024,clientHeight:818});
 const el={},document={querySelector:s=>el[s]??=make(),createElement:make,querySelectorAll(s){const node=this.querySelector(s.split(' ')[0]);if(s==='nav button'&&!node.children.length)node.append(make(),make(),make(),make());if(s==='footer button'&&!node.children.length)node.append(make(),make(),make());return node.children}};
 const requestAnimationFrame=f=>1, Image=class{decode(){return Promise.resolve()}},ResizeObserver=class{observe(){}},window={ResizeObserver},devicePixelRatio=1;
 const localConsole={...console,warn(...a){if(support)console.warn(...a)}};
 const run=Object.getPrototypeOf(async function(){}).constructor('document','requestAnimationFrame','Image','ResizeObserver','window','devicePixelRatio','check','console','assert',src.replace('init().catch(showFallback);','await init().catch(showFallback);')+`
 assert.equal(failed,${!support});
 assert.equal(stock.length,64);assert.equal(groups.length,8);
 assert.equal(all('#tabs button').length,8);
 if(ready)assert.equal(mesh.length,65);
 function render(id,dept){
  assert.equal(view,id);assert.equal(all('#list button').length,8);draw();
  if(failed)assert($('#fallback img').src.startsWith('data:image/png;base64,'));
  else check(id===STORE?66:id===SHELF?9:1,id>=0?0:stock.reduce((n,s)=>n+((id===STORE||s.section===dept)?s.poses.length:0),0))
 }
 render(STORE);
 $('#compare').onclick();
 assert($('#comparison').open);
 for(const [control,viewKey] of [['#top','store'],['#walk','aisle']]){
  $(control).onclick();
  assert.equal($('#before').src,thumbs[viewKey+'_before']);
  assert.equal($('#after').src,thumbs[viewKey]);
  assert($('#before').src.startsWith('data:image/png;base64,'));
  assert($('#after').src!==$('#before').src)
 }
 $('#slide').value=89;$('#slide').oninput();
 $('#close').onclick();assert(!$('#comparison').open);
 for(let i=0;i<8;i++){
  all('#tabs button')[i].onclick();render(SHELF,i);
  all('#list button').forEach((b,j)=>{b.onclick();render(i*8+j,i)});
  nav[2].onclick();render(SHELF,i)
 }
 nav[3].onclick();assert.equal(cat,0);nav[1].onclick();assert.equal(cat,7);
 nav[0].onclick();render(STORE);
 `);
 await run(document,requestAnimationFrame,Image,ResizeObserver,window,devicePixelRatio,(n,reps)=>{assert.equal(n,draws);assert.equal(reps,instances);draws=instances=0},localConsole,assert);
 console.log(support?'Instanced viewer OK, '+num+' indices':'Fallback OK')
};
test().then(()=>test(false)).catch(e=>{console.error(e.stack.slice(0,1200));process.exitCode=1});
