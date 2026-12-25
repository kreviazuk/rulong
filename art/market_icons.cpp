// Orthographic miniature renderer for the packed meshes written by mesh.Model.
// c++ -std=c++17 -O3 art/market_icons.cpp -lz -o /tmp/market_icons
// /tmp/market_icons assets/venues/market/products/*/*.glb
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
constexpr int N=256, AA=3, S=N*AA;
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
void big_endian(Bytes& b,uint32_t word){
    for(int i:{24,16,8,0}) b.push_back((word>>i)&255);
}
void chunk(Bytes& b,string name,const Bytes& data) {
    big_endian(b,data.size());
    size_t start=b.size();
    b.insert(b.end(),name.begin(),name.end());
    b.insert(b.end(),data.begin(),data.end());
    big_endian(b,crc32(0,b.data()+start,b.size()-start));
}
void png(const string& path,const Bytes& rows) {
    Bytes data={137,80,78,71,13,10,26,10},header;
    big_endian(header,N); big_endian(header,N);
    header.insert(header.end(),{8,6,0,0,0});
    chunk(data,"IHDR",header);
    uLongf size=compressBound(rows.size());
    Bytes deflate(size);
    if(compress2(deflate.data(),&size,rows.data(),rows.size(),8)!=Z_OK) throw runtime_error(path);
    deflate.resize(size);
    chunk(data,"IDAT",deflate); chunk(data,"IEND",{});
    ofstream out(path,ios::binary);
    out.exceptions(ios::badbit|ios::failbit);
    out.write(reinterpret_cast<const char*>(data.data()),data.size());
}

V illuminate(V normal,V eye,V paint) {
    const V key=norm({-.52f,.81f,.66f}), rim=norm({.7f,.63f,-.41f});
    float wrap=sat(.88f*dot(key,normal)+.12f);
    float shine=powf(sat(dot(normal,norm(key+eye))),20.f);
    float fill=sat(dot(normal,rim));
    float edge=powf(1-sat(dot(normal,eye)),3);
    auto light=V{.42f,.47f,.55f}*(1.f+.22f*normal.y)+V{.77f,.70f,.59f}*wrap+V{.26f,.26f,.29f}*fill;
    return paint*light+V{1.f,.95f,.89f}*(.062f*shine+.047f*edge+.025f*fill*fill);
}
uint8_t srgb(float a) {
    a=sat(a);
    return uint8_t(.5f+255.f*(a<.0031308f?12.92f*a:1.055f*powf(a,1.f/2.4f)-.055f));
}
void render(Mesh m,const string& path) {
    float h=0;
    for(auto& v:m.vertices) h=max(h,v.pos.y);
    auto eye=norm({.395f,.38f+max(0.f,.56f-h)*1.45f,1.f});
    auto right=norm(cross({0,1,0},eye)),down=cross(right,eye);
    float x0=100,x1=-100,y0=100,y1=-100;
    for(auto& v:m.vertices) {
        V p=v.pos;
        v.pos={dot(p,right),dot(p,down),dot(p,eye)};
        x0=min(x0,v.pos.x); y0=min(y0,v.pos.y);
        x1=max(x1,v.pos.x); y1=max(y1,v.pos.y);
    }
    float scale=S*.88f/max(x1-x0,y1-y0);
    for(auto& v:m.vertices)
        v.pos=(v.pos-V{(x1+x0)/2,(y1+y0)/2,0})*scale+V{S*.5f,S*.5f,0};
    vector<float> z(S*S,-10000);
    vector<V> colours(S*S);
    for(auto tri:m.tris) {
        auto& a=m.vertices.at(tri[0]);
        V A=a.pos,b=m.vertices.at(tri[1]).pos-A,c=m.vertices.at(tri[2]).pos-A;
        float det=b.x*c.y-c.x*b.y;
        if(det>=-1e-5f) continue;
        auto lit=illuminate(a.normal,eye,a.colour);
        int left=int(A.x+min({0.f,b.x,c.x})),top=int(A.y+min({0.f,b.y,c.y}));
        int right=int(A.x+max({0.f,b.x,c.x})),bottom=int(A.y+max({0.f,b.y,c.y}));
        for(int y=top;y<=bottom;y++) for(int x=left;x<=right;x++) {
            float px=x+.5f-A.x,py=y+.5f-A.y;
            float u=(px*c.y-py*c.x)/det,v=(py*b.x-px*b.y)/det;
            if(u<0||v<0||u+v>1) continue;
            int i=x+S*y;
            float depth=A.z+u*b.z+v*c.z;
            if(depth<=z[i]) continue;
            z[i]=depth;
            colours[i]=lit;
        }
    }
    // Small screen-space contact shadows give adjacent shapes some separation.
    struct Sample { int step; float radius; };
    vector<Sample> samples;
    for(int k=0;k<24;k++) {
        float r=AA*(1.f+12.f*((k%4)*(k%4))/9.f),a=(k*2.39996f);
        samples.push_back({int(roundf(r*cosf(a)))+S*int(roundf(r*sinf(a))),r});
    }
    Bytes rows;
    for(int y=0;y<N;y++) {
        rows.push_back(0);
        for(int x=0;x<N;x++) {
            V colour={}; int count=0;
            for(int j=0;j<AA;j++) for(int k=0;k<AA;k++) {
                int i=x*AA+k+S*(y*AA+j);
                if(z[i]<-9999) continue;
                float shade=0;
                for(auto s:samples) {
                    float d=z[i+s.step]-z[i];
                    if(d>0) shade+=sat(d/s.radius-0.44f)*sat(1-d/(S*.19f));
                }
                colour=colour+colours[i]*(1.f-.87f*shade/samples.size());
                count++;
            }
            colour=colour*(1.f/max(1,count));
            rows.insert(rows.end(),{srgb(colour.x),srgb(colour.y),srgb(colour.z),uint8_t(255*count/(AA*AA))});
        }
    }
    png(path,rows);
}
}
int main(int argc,char** argv) {
    for(int i=1;i<argc;i++) {
        string path=argv[i];
        if(path.substr(path.size()-4)!=".glb") throw runtime_error(path);
        render(Mesh(path),path.substr(0,path.size()-4)+".png");
    }
    cout<<argc-1<<" catalogue portraits rendered.\n";
}
