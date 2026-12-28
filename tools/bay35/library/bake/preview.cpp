// Offline macOS geometry audit for machines where AppKit cannot launch Godot.
// The inputs are snapshot.gd's own local files. Rasterization, light and font
// filtering here are approximations, not OpenGL captures or device metrics.
#include <CoreGraphics/CoreGraphics.h>
#include <CoreText/CoreText.h>
#include <ImageIO/ImageIO.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>

namespace {
using V = float __attribute__((ext_vector_type(3)));
struct Vertex { V p, n, rgb, tex; };
struct Triangle { Vertex a,b,c; bool casts; };
static constexpr int samples=2, side=2048;
int w,h;
float focal, near_clip;
V cam,right,up,back,hero,cart;
std::vector<Triangle> scene;
std::vector<V> frame;
std::vector<float> depth,shadow;
FILE *input;

float dot(V a,V b) { V v=a*b; return v.x+v.y+v.z; }
V norm(V v) { return v/std::sqrt(std::max(.0000001f,dot(v,v))); }
V cross(V a,V b) { return a.yzx*b.zxy - a.zxy*b.yzx; }
float clamp(float x) { return std::clamp(x,0.f,1.f); }
float frac(float x) { return x-floorf(x); }
float cubic(float edge,float end,float x) {
 float t=clamp((x-edge)/(end-edge)); return t*t*(3-2*t);
}
float hash(float x,float y) {
 V p={frac(x*.1031f),frac(y*.103f),frac(x*.0973f)};
 p+=dot(p,p.yzx+33.33f);
 return frac((p.x+p.y)*p.z);
}
float pool(V d) { return 1.f/(1+dot(d,d)); }
V mix(V a,V b,float t) { return a+t*(b-a); }
Vertex mix(Vertex a,Vertex b,float t) {
 return {mix(a.p,b.p,t),mix(a.n,b.n,t),mix(a.rgb,b.rgb,t),mix(a.tex,b.tex,t)};
}
void read_bytes(void *p,size_t n) {
 if(fread(p,1,n,input)!=n){fprintf(stderr,"Incomplete snapshot\n");exit(2);}
}
int number() { int n; read_bytes(&n,4); if(n<0||n>5000000)exit(2); return n; }
float scalar() { float t; read_bytes(&t,4); return t; }
V vector() { return V{scalar(),scalar(),scalar()}; }

void load_scene(){
 w=int(scalar())*samples; h=int(scalar())*samples;
 focal=scalar()*samples; near_clip=scalar();
 cam=vector(); right=vector(); up=vector(); back=vector();
 hero=V{scalar(),0,scalar()}; cart=V{scalar(),0,scalar()};
 depth.assign(w*h,1e6f); frame.assign(w*h,V{.106f,.172f,.31f});
 shadow.assign(side*side,1e6f);
 while(int count=number()){
  int indices=number(), actor=number(), casts=number();
  std::vector<Vertex> v(count);
  for(auto &p:v)p.p=vector();
  for(auto &p:v)p.n=vector();
  for(auto &p:v){
   p.rgb=vector(); p.tex.z=roundf(scalar()*10);
   if(actor)p.rgb=V{sqrtf(p.rgb.x),sqrtf(p.rgb.y),sqrtf(p.rgb.z)};
  }
  if(actor)for(auto &p:v){
   float u=scalar(),y=scalar();
   p.tex=V{(frac(u*16)-.5f)*3.224f,(y-.5f)*2.7273f,20+floorf(u*16)};
  }
  for(int i=0;i<indices;i+=3){
   int a=number(),b=number(),c=number();
   scene.push_back({v.at(a),v.at(b),v.at(c),bool(casts)});
  }
 }
}

const V sun=norm(V{-.336f,.719f,.61f});
const V across=norm(cross(V{0,1,0},sun)), above=cross(sun,across);
V light_plane(V p){
 return V{side*.5f+dot(p,across)*111,side*.5f-dot(p,above)*111,12-dot(p,sun)};
}
float shade(V p){
 V q=light_plane(p);
 int x=int(q.x),y=int(q.y);
 if(x<3||x>=side-3||y<3||y>=side-3)return 1;
 float s=1;
 for(int j=-2;j<=2;j++)for(int i=-2;i<=2;i++)
  if(shadow[(y+j)*side+x+i]<q.z-.031f)s-=.0212f;
 return s;
}
V glass(V p,V n,V eye){
 float u=fabsf(n.x)>.65f?p.z:p.x, y=p.y;
 float sx=u+eye.x*.14f,sy=y+eye.y*.14f;
 V sky=mix(V{.25f,.47f,.7f},V{.065f,.098f,.244f},clamp((sy-1)*.28f));
 for(int j=0;j<2;j++){
  float x=sx*(1.38f-j*.38f)+j*4;
  if(sy<1.56f+hash(floorf(x),j)*1.94f-j*.7f){
   float cell=fmaxf(fabsf(frac(x*4)-.5f),fabsf(frac(sy*5.6f)-.5f));
   bool lit=hash(floorf(x*4),floorf(sy*5.6f))>.8f;
   sky=mix(V{.10f,.19f,.35f},V{.064f,.105f,.197f},j);
   sky+=(1-cubic(.19f,.32f,cell))*(lit?V{.91f,.56f,.25f}:V{.04f,.093f,.154f});
  }
 }
 float dy=y*2.4f+.55f,dx=u*31+.52f*dy;
 if(hash(floorf(dx),floorf(dy))>.86f)
  sky+=.27f*(1-cubic(.03f,.12f,fabsf(frac(dx)-.5f)))*(1-cubic(.05f,.30f,fabsf(frac(dy)-.5f)));
 return sky;
}

V shade_pixel(V p,V n,V c,V uv){
 const V amber={1,.615f,.274f},warm={1,.781f,.564f};
 V eye=norm(cam-p);
 n=norm(n);
 int k=int(roundf(uv.z));
 if(k==3)return c;
 if(k==4)return glass(p,n,eye);
 float x=p.x,y=p.y,z=p.z;
 float row=std::clamp(roundf((z+5)*.25f),0.f,2.f)*4-5;
 float under=pool(V{fmaxf(0.f,fabsf(x)-1.45f),y-1.95f,z-row-.46f}*1.92f);
 float desk=pool((p-V{6.55f,1.39f,2.78f})*1.49f);
 float reader=pool((p-V{4.92f,2.35f,2.13f})*.91f);
 float table=pool(V{fabsf(x-5.75f)-.992f,y-1.2f,z+6}*1.38f);
 float sconces=pool(V{fabsf(x)-1.71f,y-2.63f,z-row}*3.46f);
 V beam=warm*(.462f*under+.329f*reader)+amber*(.622f*desk+.77f*sconces+.62f*table);
 float edge=powf(1-clamp(dot(n,eye)),3);
 V glow=.024f*edge*warm;
 float spec=.035f;
 if(k==5||k==1){
  float r=z+y+.008f*sinf(x*2)+.0016f*sinf(x*9);
  c*=.985f+.021f*sinf(r*163)+.019f*sinf(r*82);
  if(k==5){
   float a=z/.38f,b=x/1.88f+floorf(a)*.43f;
   c*=.89f+.135f*hash(floorf(a),floorf(b));
   c*=1-.23f*cubic(.479f,.5f,fmaxf(fabsf(frac(a)-.5f),fabsf(frac(b)-.5f)));
   beam+=amber*(.34f*pool(V{fmaxf(0,fabsf(x)-1.4f)*1.8f,0,(z-row-.66f)*1.54f})+
                .37f*pool(V{(x-5.62f)*1.4f,0,z-3.7f}));
  }
 }
 if(k==5||k==8){
  float s=.73f*pool((p-hero)*V{4.7f,0,6.4f})+.62f*pool((p-cart)*V{2.89f,0,4.46f});
  s+=.69f*pool(V{fmaxf(0,fabsf(x)-1.92f)*7,0,(z-row)*3});
  s+=.69f*pool(V{fmaxf(0,fabsf(x-5.55f)-1.15f)*5,0,(z-3)*2.9f});
  c*=1-fminf(s,.81f);
 }
 if(k==2){spec=.32f;glow+=.18f*warm*(edge+.3f);}
 if(k==6)beam+=.245f;
 if(k==7)glow+=.447f*c;
 if(k>=20){
  if(dot(n,eye)<0)n=-n;
  if(k>=28&&k<=30){
   float r=sqrtf(uv.x*uv.x+uv.y*uv.y);
   if(r<1)c=V{.13f,.09f,.08f};
   if(r<.84f)c=V{.24f,.43f,.49f};
   if(r<.69f)c=V{.12f,.08f,.07f};
   if(hypotf(uv.x+.21f,uv.y-.37f)<.22f||hypotf(uv.x-.24f,uv.y+.337f)<.10f)
    return V{1,.99f,.95f};
  }
  beam=warm*.22f+amber*.23f*desk;
  if(k==34){glow+=.09f*edge*warm;spec=.136f;}
 }
 float sunlit=clamp(.23f+.77f*dot(n,sun))*shade(p);
 float rim=clamp(.18f+.82f*dot(n,V{.61f,.49f,-.62f}));
 V lighting=V{.226f,.23f,.282f}+.447f*sunlit*V{1,.855f,.646f}+.354f*rim*V{.608f,.808f,1};
 glow+=spec*powf(clamp(dot(n,norm(sun+eye))),29)*warm;
 return c*(lighting+beam)+glow;
}

V project(V pos){
 V p=pos-cam;
 float z=-dot(p,back);
 return V{w*.5f+dot(p,right)*focal/z,h*.5f-dot(p,up)*focal/z,z};
}
template<bool shadow_pass>
void triangle(Vertex a,Vertex b,Vertex c){
 V p=shadow_pass?light_plane(a.p):project(a.p);
 V q=shadow_pass?light_plane(b.p):project(b.p);
 V r=shadow_pass?light_plane(c.p):project(c.p);
 V u=q-p,v=r-p;
 float d=u.x*v.y-u.y*v.x;
 if(fabsf(d)<.000001f)return;
 int width=shadow_pass?side:w,height=shadow_pass?side:h;
 int x0=std::max(0,int(std::min({p.x,q.x,r.x})));
 int y0=std::max(0,int(std::min({p.y,q.y,r.y})));
 int x1=std::min(width-1,int(std::max({p.x,q.x,r.x})));
 int y1=std::min(height-1,int(std::max({p.y,q.y,r.y})));
 for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
  float s=x+.5f-p.x,t=y+.5f-p.y;
  float j=(s*v.y-t*v.x)/d,k=(t*u.x-s*u.y)/d,i=1-j-k;
  if(i<0||j<0||k<0)continue;
  int index=y*width+x;
  if(shadow_pass){
   float z=i*p.z+j*q.z+k*r.z;
   shadow[index]=fminf(z,shadow[index]);
   continue;
  }
  i/=p.z;j/=q.z;k/=r.z;
  float z=1/(i+j+k);
  if(depth[index]<=z)continue;
  depth[index]=z;
  i*=z;j*=z;k*=z;
  frame[index]=shade_pixel(i*a.p+j*b.p+k*c.p,i*a.n+j*b.n+k*c.n,
   i*a.rgb+j*b.rgb+k*c.rgb,i*a.tex+j*b.tex+k*c.tex);
 }
}
void raster(){
 for(auto &t:scene)if(t.casts)triangle<true>(t.a,t.b,t.c);
 for(auto &t:scene){
  Vertex src[]={t.a,t.b,t.c},out[5];
  int count=0;
  for(int i=0;i<3;i++){
   auto a=src[i],b=src[(i+1)%3];
   float z=dot(cam-a.p,back)-near_clip,d=dot(cam-b.p,back)-near_clip;
   if(z>=0)out[count++]=a;
   if((z>=0)!=(d>=0))out[count++]=mix(a,b,z/(z-d));
  }
  for(int i=2;i<count;i++)triangle<false>(out[0],out[i-1],out[i]);
 }
}

// Draw each 3D label against the depth buffer. The 2D type mask is sampled
// through its in-world plane, so the glyphs disappear behind other books.
void lettering(){
 constexpr int scale=96;
 CTFontRef font=CTFontCreateWithName(CFSTR("HelveticaNeue-Medium"),scale,nullptr);
 const void *keys[]={kCTFontAttributeName,kCTForegroundColorFromContextAttributeName};
 const void *vals[]={font,kCFBooleanTrue};
 auto attrs=CFDictionaryCreate(nullptr,keys,vals,2,nullptr,nullptr);
 auto gray=CGColorSpaceCreateDeviceGray();
 while(int size=number()){
  std::string text(size,' ');
  read_bytes(text.data(),size);
  V p=vector(),u=vector(),v=vector(),color=vector();
  V n=norm(cross(u,v));
  if(dot(n,cam-p)<0||dot(cam-p,back)<near_clip)continue;
  std::vector<CTLineRef> lines;
  int width=0;
  size_t start=0;
  while(start<text.size()){
   size_t end=std::min(text.size(),text.find('\n',start));
   auto line=CFStringCreateWithBytes(nullptr,(const UInt8*)text.data()+start,end-start,kCFStringEncodingUTF8,false);
   auto styled=CFAttributedStringCreate(nullptr,line,attrs);
   auto run=CTLineCreateWithAttributedString(styled);
   lines.push_back(run);
   width=std::max(width,int(CTLineGetTypographicBounds(run,nullptr,nullptr,nullptr))+8);
   CFRelease(line);CFRelease(styled);
   start=end+1;
  }
  int height=int(lines.size())*scale+12;
  std::vector<unsigned char> mask(width*height);
  auto ctx=CGBitmapContextCreate(mask.data(),width,height,8,width,gray,kCGImageAlphaNone);
  CGContextSetGrayFillColor(ctx,1,1);
  for(int j=0;j<int(lines.size());j++){
   double span=CTLineGetTypographicBounds(lines[j],nullptr,nullptr,nullptr);
   CGContextSetTextPosition(ctx,(width-span)*.5,height-(j+.86)*scale-6);
   CTLineDraw(lines[j],ctx);
   CFRelease(lines[j]);
  }
  CGContextRelease(ctx);
  float radius=(sqrtf(dot(u,u))*width+sqrtf(dot(v,v))*height)*focal/(scale*dot(cam-p,back));
  V q=project(p);
  for(int y=std::max(0,int(q.y-radius));y<std::min(h,int(q.y+radius+1));y++){
   for(int x=std::max(0,int(q.x-radius));x<std::min(w,int(q.x+radius+1));x++){
    V dir=right*((x+.5f-w*.5f)/focal)-up*((y+.5f-h*.5f)/focal)-back;
    float z=dot(p-cam,n)/dot(dir,n);
    if(z<near_clip||z>depth[y*w+x]+.0005f)continue;
    V pos=cam+dir*z-p;
    int a=int(width*.5f+scale*dot(pos,u)/dot(u,u)),b=int(height*.5f-scale*dot(pos,v)/dot(v,v));
    if(a<0||a>=width||b<0||b>=height)continue;
    frame[y*w+x]=mix(frame[y*w+x],color,mask[b*width+a]/255.f);
   }
  }
 }
 CGColorSpaceRelease(gray);
 CFRelease(attrs);
 CFRelease(font);
}

void save_png(const char *filename){
 int width=w/samples,height=h/samples;
 std::vector<unsigned char> rgba(width*height*4,255);
 for(int j=0;j<height;j++)for(int i=0;i<width;i++){
  V c={0,0,0};
  for(int y=0;y<samples;y++)for(int x=0;x<samples;x++)
   c+=frame[(j*samples+y)*w+i*samples+x];
  for(int k=0;k<3;k++)rgba[(j*width+i)*4+k]=lroundf(255*clamp(c[k]/(samples*samples)));
 }
 auto color=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
 auto ctx=CGBitmapContextCreate(rgba.data(),width,height,8,width*4,color,kCGImageAlphaNoneSkipLast);
 auto image=CGBitmapContextCreateImage(ctx);
 auto url=CFURLCreateFromFileSystemRepresentation(nullptr,(const UInt8*)filename,strlen(filename),false);
 auto dst=CGImageDestinationCreateWithURL(url,CFSTR("public.png"),1,nullptr);
 CGImageDestinationAddImage(dst,image,nullptr);
 if(!CGImageDestinationFinalize(dst))exit(2);
 CFRelease(dst);CFRelease(url);CGImageRelease(image);CGContextRelease(ctx);CGColorSpaceRelease(color);
}
}

int main(int argc,char **argv){
 if(argc!=3 || !(input=fopen(argv[1],"rb")))return 2;
 load_scene(); raster(); lettering(); fclose(input);
 save_png(argv[2]);
 printf("CPU preview %s %zu triangles\n",argv[2],scene.size());
 return 0;
}
