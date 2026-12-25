const fs=require('fs'), zlib=require('zlib'), r=fs.readFileSync;
const dir='assets/venues/donki/',root=(process.env.DONKI_THUMBS||'docs/previews/donki')+'/',file='docs/previews/donki/store.html';
const catalog=JSON.parse(r('data/donki.json')),layout=JSON.parse(r('data/donki_display.json'));
const departments=catalog.map(({id,en,zh})=>({id,en,zh})),stock=[],files=[],thumbs={};
const photo=path=>'data:image/png;base64,'+r(path+'.png').toString('base64');
function model(path){
 const glb=r(path+'.glb'), info=JSON.parse(glb.subarray(20,20+glb.readUInt32LE(12)));
 const [v,i]=info.bufferViews, offset=28+glb.readUInt32LE(12);
 if(v.byteStride!==36||i.byteOffset!==v.byteLength||info.accessors[3].componentType!==5125) throw Error('Unexpected layout '+path);
 files.push([v.byteLength,zlib.gzipSync(glb.subarray(offset,offset+i.byteOffset+i.byteLength),{level:9}).toString('base64')]);
 const {min,max}=info.accessors[0];
 return {center:min.map((v,k)=>(v+max[k])/2),extent:max.map((v,k)=>v-min[k])}
}
model(dir+'interior/hall');
for(const [section,group] of catalog.entries())for(const item of group.items){
 const path=dir+'products/'+group.id+'/'+item.id, poses=layout[item.id];
 if(!poses?.length||poses.some(p=>p.length!==5||!p.every(Number.isFinite)))throw Error(item.id);
 stock.push({...item,...model(path),photo:photo(path),poses,section})
}
function build(){
 for(const key of ['store','aisle','store_before','aisle_before',...departments.map(a=>a.id)])thumbs[key]=photo(root+key);
 const data={LOGO:photo('art/donki_logo'),MURAL:photo(dir+'posters/mural'),DEPTS:departments,STOCK:stock,FILES:files,THUMBS:thumbs};
 const html=r(__dirname+'/preview.html','utf8').replace(/@([A-Z]+)@/g,(_,key)=>key==='LOGO'?data[key]:JSON.stringify(data[key]).replaceAll('<','\\u003c'));
 new Function(html.split('<script>')[1].split('</script>')[0]);
 console.log(departments.length,'shelves',stock.length,'products',stock.reduce((s,a)=>s+a.poses.length,0),'instances',Buffer.byteLength(html),'bytes');
 return html
}
module.exports=build;
if(require.main===module){
 const html=build();
 if(!process.argv.includes('--check')){
  fs.mkdirSync('docs/previews/donki',{recursive:true});
  fs.writeFileSync(file,html)
 }
}
