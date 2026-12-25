// Orthographic miniature renderer for the packed meshes written by mesh.Model.
// Run from the project root via art/donki_preview/render.sh.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
#include <zlib.h>
using namespace std;

namespace {
int W,H,SS=2;
constexpr float PI=3.14159265f;
struct V {
    float x,y,z;
    V operator+(V a) const { return {x+a.x,y+a.y,z+a.z}; }
    V operator-(V a) const { return {x-a.x,y-a.y,z-a.z}; }
    V operator*(V a) const { return {x*a.x,y*a.y,z*a.z}; }
    V operator*(float a) const { return {x*a,y*a,z*a}; }
};
float dot(V a,V b) { return a.x*b.x+a.y*b.y+a.z*b.z; }
V cross(V a,V b) { return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x}; }
V norm(V a) { return a*(1.f/sqrtf(dot(a,a))); }
float sat(float a) { return clamp(a,0.f,1.f); }
struct Vertex { V pos,normal,colour; };
using Tri=array<uint32_t,3>;
struct Mesh {
    vector<Vertex> vertices;
    vector<Tri> tris;
    explicit Mesh(const string& path) {
        ifstream file(path,ios::binary);
        file.exceptions(ios::badbit|ios::failbit);
        uint32_t header[5];
        file.read(reinterpret_cast<char*>(header),sizeof(header));
        if(header[0]!=0x46546c67 || header[3]>65536) throw runtime_error(path);
        string json(header[3],0);
        file.read(json.data(),json.size());
        auto next=[&](size_t& i,const string& key) {
            auto field="\""+key+"\":";
            i=json.find(field,i);
            if(i==string::npos) throw runtime_error("Unsupported layout in "+path);
            i+=field.size();
            return stoul(json.substr(i));
        };
        size_t i=json.find("\"bufferViews\"");
        auto v=next(i,"byteLength"),t=next(i,"byteLength");
        if(v%sizeof(Vertex) || t%sizeof(Tri) || v+t!=header[2]-header[3]-28)
            throw runtime_error("Expected mesh.Model in "+path);
        vertices.resize(v/sizeof(Vertex));
        tris.resize(t/sizeof(Tri));
        file.seekg(8,ios::cur);
        file.read(reinterpret_cast<char*>(vertices.data()),v);
        file.read(reinterpret_cast<char*>(tris.data()),t);
    }
};
using Bytes=vector<unsigned char>;
void mount(Mesh& scene,const Mesh& item,V pos,float scale=1.f,float yaw=0.f){
    unsigned base=scene.vertices.size();
    auto turn=[&](V v){return V{cosf(yaw)*v.x+sinf(yaw)*v.z,v.y,-sinf(yaw)*v.x+cosf(yaw)*v.z};};
    for(auto v:item.vertices)scene.vertices.push_back({pos+turn(v.pos)*scale,turn(v.normal),v.colour});
    for(auto f:item.tris)scene.tris.push_back({f[0]+base,f[1]+base,f[2]+base});
}
}
#include <png.h>
#include <thread>
#include <atomic>
using namespace std;
struct Tex {
 png_image img{};
 Bytes data;
 Tex(const char* name){
   if(!name)return;
   img.version=PNG_IMAGE_VERSION;
   if(!png_image_begin_read_from_file(&img,name)) throw runtime_error(name);
   img.format=PNG_FORMAT_RGB;
   data.resize(PNG_IMAGE_SIZE(img));
   if(!png_image_finish_read(&img,nullptr,data.data(),0,nullptr))throw runtime_error("texture");
 }
 V get(float u,float v) const {
   float x=u*(img.width-1),y=v*(img.height-1);
   int j=min((int)img.width-2,max(0,int(x))),k=min((int)img.height-2,max(0,int(y)));
   auto pix=[&](int p,int q){
      int a=(q*img.width+p)*3;
      return V{data[a]/255.f,data[a+1]/255.f,data[a+2]/255.f};
   };
   float a=x-j,b=y-k;
   return (pix(j,k)*(1-a)+pix(j+1,k)*a)*(1-b)+(pix(j,k+1)*(1-a)+pix(j+1,k+1)*a)*b;
 }
};
void sign(Mesh& m,V o,V dx,V dy,float u,float v,float w,float h) {
 unsigned base=m.vertices.size();
 V normal=norm(cross(dy,dx));
 for(int i=0;i<4;i++)m.vertices.push_back({o+dx*(i%2)+dy*(i/2),normal,{u+w*(i%2),v+h*(i/2),-2.f}});
 m.tris.push_back({base,base+2,base+1});m.tris.push_back({base+1,base+2,base+3});
}
struct Cam {
 V center,eye,right,down;
 float scale,dist;
 int w,h;
 Cam(V c,V e,float width,int x,int y,float d=0):center(c),eye(norm(e)),scale(x/width),dist(d),w(x),h(y){
  right=norm(cross({0,1,0},eye));down=cross(right,eye);
 }
 V project(V p)const {
  p=p-center;
  float z=dot(p,eye);
  float k=dist>0?dist/(dist-z):1;
  return {w*.5f+dot(p,right)*scale*k,h*.5f+dot(p,down)*scale*k,z};
 }
 V undo(float x,float y,float z)const{
  float k=dist>0?(dist-z)/dist:1;
  return center+right*((x-w*.5f)*k/scale)+down*((y-h*.5f)*k/scale)+eye*z;
 }
};
V ambient(V n,V eye,V c,float directional){
 V key=norm({-.56f,1.f,.66f}), fill=norm({.59f,.49f,-.9f});
 float wrap=sat(.87f*dot(key,n)+.13f),shine=powf(sat(dot(n,norm(key+eye))),26.f);
 float rim=sat(dot(n,fill)),edge=powf(1-sat(dot(n,eye)),4);
 V light=V{.49f,.495f,.535f}*(1+.1f*n.y)+V{.605f,.568f,.515f}*(wrap*directional)+V{.165f,.18f,.21f}*rim;
 return c*light+V{1.f,.96f,.96f}*(.041f*shine+.018f*edge+.018f*rim*rim);
}
struct Draw {
 Cam cam;
 vector<float> z;
 vector<int> face;
 const Mesh &m;
 Draw(Cam c,const Mesh& a):cam(c),z(c.w*c.h,-1e5),face(z.size(),-1),m(a) {}
 void run(float cut=1e6f){
  vector<V> points;points.reserve(m.vertices.size());
  for(auto&v:m.vertices)points.push_back(cam.project(v.pos));
  for(int t=0;t<m.tris.size();t++){
   auto f=m.tris[t];V A=points[f[0]],B=points[f[1]],C=points[f[2]];
   float za=m.vertices[f[0]].pos.z,zb=m.vertices[f[1]].pos.z,zc=m.vertices[f[2]].pos.z;
   bool crossing=max({za,zb,zc})>cut && max({m.vertices[f[0]].pos.y,m.vertices[f[1]].pos.y,m.vertices[f[2]].pos.y})>.067f;
   if(crossing && min({za,zb,zc})>cut)continue;
   if(cam.dist && max({A.z,B.z,C.z})>cam.dist-.15f)continue;
   V b=B-A,c=C-A;
   float det=b.x*c.y-b.y*c.x;
   if(det>=-0.0001f)continue;
   int l=max(0,int(min({A.x,B.x,C.x}))),r=min(cam.w-1,int(max({A.x,B.x,C.x})));
   int top=max(0,int(min({A.y,B.y,C.y}))),bot=min(cam.h-1,int(max({A.y,B.y,C.y})));
   if(l>r||top>bot)continue;
   float iz0=cam.dist?1/(cam.dist-A.z):0,iz1=cam.dist?1/(cam.dist-B.z):0,iz2=cam.dist?1/(cam.dist-C.z):0;
   for(int y=top;y<=bot;y++) for(int x=l;x<=r;x++) {
    float px=x+.5f-A.x,py=y+.5f-A.y;
    float u=(px*c.y-py*c.x)/det,v=(py*b.x-px*b.y)/det;
    if(u<0||v<0||u+v>1)continue;
    int i=x+cam.w*y;
    float d=cam.dist?cam.dist-1/(iz0*(1-u-v)+iz1*u+iz2*v):A.z+u*b.z+v*c.z;
    if(crossing && cam.undo(x+.5f,y+.5f,d).z>cut)continue;
    if(d>z[i]){face[i]=t;z[i]=d;}
   }
  }
 }
};
float display(float a){return a<=.0031308f?a*12.92f:1.055f*powf(a,1/2.4f)-.055f;}
V encode(V col){return {display(col.x),display(col.y),display(col.z)};}
int main(int argc,char **argv) {
 if(argc<13)return 1;
 // Standalone room models carry their own colours and need no extra decals.
 const bool room=argc>14 && string(argv[13])=="room";
 Mesh m(room?argv[14]:"assets/venues/donki/interior/hall.glb");
 Tex poster(room?nullptr:"assets/venues/donki/posters/mural.png");
 if(!room){
 sign(m,{-4.8f,5.23f,-9.85f},{9.6f,0,0},{0,-3.2f,0},0,0,1,1);
 sign(m,{-.966f,5.795f,-9.668f},{1.932f,0,0},{0,-.378f,0},.27f,.5f,.46f,.27f);
 sign(m,{-1.38f,.087f,8.207f},{2.76f,0,0},{0,0,.54f},.27f,.5f,.46f,.27f);

 string file; int count=0, n=0;
 m.vertices.reserve(1500000);
 m.tris.reserve(800000);
 while(cin>>file>>n){
   Mesh product(file);
   for(int j=0;j<n;++j){
     V pos;float scale,yaw;
     if(!(cin>>pos.x>>pos.y>>pos.z>>scale>>yaw))return 2;
     mount(m,product,pos,scale,yaw);
   }
   ++count;
 }
 if(count!=64)return 1;
 }
 W=atoi(argv[2]);H=atoi(argv[3]);SS=atoi(argv[4]);
 V center={float(atof(argv[5])),float(atof(argv[6])),float(atof(argv[7]))};
 V eye={float(atof(argv[8])),float(atof(argv[9])),float(atof(argv[10]))};
 Cam cam(center,eye,atof(argv[11]),W*SS,H*SS,atof(argv[12]));
 Cam sun({0,2,0},{-.56f,1.f,.66f},34,2900,2900);
 Draw light(sun,m),draw(cam,m);
 float cut=argc>13 && string(argv[13])=="cut" ? center.z+.90f : 1e6f;
 light.run(cut);draw.run(cut);
 Bytes rgb(W*H*3);
 struct Pair{int dx,dy;float r;};vector<Pair> samples;
 for(int k=0;k<28;k++){
    float r=SS*(1.4f+min(29.f,.15f*cam.scale/SS)*powf((k%7)/6.f,2)),a=k*2.39996f;
    samples.push_back({int(roundf(r*cosf(a))),int(roundf(r*sinf(a))),r});
 }
 auto shade=[&](int x,int y)->V{
  int idx=x+y*cam.w,t=draw.face[idx];
  if(t<0){
    float dy=1.f*y/cam.h,dx=1.f*x/cam.w-.5f;
    return V{.124f,.151f,.214f}*(1.06f+.38f*dy-.52f*abs(dx));
  }
  auto f=m.tris[t];auto &a=m.vertices[f[0]];V n=a.normal;
  float d=draw.z[idx]; V p=cam.undo(x+.5f,y+.5f,d);
  if(a.colour.z<0){
   V st=a.colour,uv=a.colour;
   for(int j:{1,2}){
    auto& b=m.vertices[f[j]];
    V diff=b.pos-a.pos;
    st=st+(b.colour-uv)*(dot(p-a.pos,diff)/dot(diff,diff));
   }
   if(a.colour.x>.6f){
    auto v=m.vertices[f[1]],b=m.vertices[f[2]];
    V diff=b.pos-v.pos, e=a.pos-b.pos;
    st=b.colour+(b.colour-v.colour)*(dot(p-b.pos,diff)/dot(diff,diff))+(a.colour-b.colour)*(dot(p-b.pos,e)/dot(e,e));
   }
   return poster.get(sat(st.x),sat(st.y));
  }
  V L=sun.project(p+n*.007f);
  float sh=0;
  if(dot(n,sun.eye)>0){
   for(int k=0;k<13;k++){
    float r=1.f+k*.59f,theta=k*2.39996f;
    int sx=int(L.x+r*cosf(theta)),sy=int(L.y+r*sinf(theta));
    if(sx<0||sx>=sun.w||sy<0||sy>=sun.h)continue;
    float dist=light.z[sx+sy*sun.w]-L.z;
    sh+=sat((dist-.028f-.009f*r)*9.f);
   }
  }
  float occ=0;

  for(auto s:samples) {
    int u=x+s.dx,v=y+s.dy;
    if(u<0||u>=cam.w||v<0||v>=cam.h)continue;
    float delta=draw.z[u+v*cam.w]-d;
    if(abs(delta)>1.85f)continue;
    V diff=cam.undo(u+.5f,v+.5f,d+delta)-p;
    float dist=sqrtf(dot(diff,diff));
    occ+=sat((dot(diff,n)-.001f)/dist-.055f)*sat(1-dist/.88f);
  }
  V lit=ambient(n,cam.eye,a.colour,1-.64f*sh/13.f);
  return encode(lit*(max(.36f, 1.f-1.6f*occ/samples.size())));
 };
 atomic<int> next{0};auto rows=[&](){
   int y;while((y=next++)<H){
    for(int x=0;x<W;x++){
     V c={};for(int j=0;j<SS;j++)for(int i=0;i<SS;i++)c=c+shade(x*SS+i,y*SS+j);
     int k=(x+y*W)*3;
     for(float channel:{c.x,c.y,c.z})rgb[k++]=roundf(255*sat(channel/(SS*SS)));
    }
   }
 };
 vector<thread> threads;for(int i=0;i<5;i++)threads.emplace_back(rows);
 rows();for(auto&t:threads)t.join();
 png_image out{};out.version=PNG_IMAGE_VERSION;out.width=W;out.height=H;out.format=PNG_FORMAT_RGB;
 if(!png_image_write_to_file(&out,argv[1],0,rgb.data(),0,0))return 3;
}
