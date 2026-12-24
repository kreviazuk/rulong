"""Rebuild the four rigged actors from walkers.py. No dependency on an editor."""
from pathlib import Path
import json
import struct
import walkers as w
import faces, wardrobe, hands
import math
from collections import defaultdict
from mesh import cross, dot, length, mul, unit, rgb, add
from mesh import Model, sub

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'coast' / 'actors'
SRC = {name:getattr(w,name) for name in
       ('torso', 'head', 'pack', 'loft', 'limb', 'shoe', 'hand')}


def surface(part):
    """Blend the normals on curved surfaces but retain hard seams and bevels."""
    skin={rgb(c) for c in (w.skin,w.tan,w.peach)}
    def style(v):
        if len(v)>9:return v[9]
        return faces.SKIN if v[6:9] in skin else faces.CLOTH
    def key(v):return tuple(round(n,6) for n in v[:3])+(style(v),)
    fans=defaultdict(list)
    tris=[]
    for i in range(0,len(part.indices),3):
        tri=[part.verts[j] for j in part.indices[i:i+3]]
        a,b,c=[v[:3] for v in tri]
        cross_vec=cross(sub(b,a),sub(c,a))
        if length(cross_vec)<1e-11:continue
        normal=unit(cross_vec)
        for j,v in enumerate(tri):
            e1=sub(tri[(j+1)%3][:3],v[:3])
            e2=sub(tri[j-1][:3],v[:3])
            angle=math.atan2(length(cross(e1,e2)),dot(e1,e2))
            fans[key(v)].append((normal,angle))
        tris.append((tri,normal))
    for tri,normal in tris:
        for v in tri:
            smooth=(0.,0.,0.)
            tag=style(v)
            threshold=.22 if tag in (faces.SKIN,faces.HAIR) else .41
            for n,weight in fans[key(v)]:
                if dot(n,normal)>threshold:smooth=add(smooth,mul(n,weight))
            smooth=unit(smooth)
            if length(smooth)<.95:smooth=normal
            yield v[:3],tuple(round(v,6) for v in smooth),v[6:9],tag,v[10] if len(v)>10 else 0.


class Rig:
    """Keep the original character drawing code. Straighten strides at source
    ring centres, retaining individual shoe and clothing cross-sections."""
    def __init__(self, name, at_home=False):
        self.at_home = at_home
        self.name = name
        self.bones = {'Root':(None,(0,0,0))}
        self.parts = {'Root': Model()}
        self.legs = {}
        self.held = {'alex':'R','ruby':'L'}.get(name)
        self.knee = {'ruby':.311,'walker_b':.489}.get(name,.497)
        self.ankle = {'ruby':.053,'walker_b':.072}.get(name,.087)
        self.neck = {'ruby':.928,'walker_b':1.422}.get(name,1.532)
        self.bone('Head','Root',(0,self.neck,-.032))

    def bone(self,name,parent,p):
        self.bones[name] = parent,p

    def leg(self,label,rows):
        hip,knee,ankle = (rows[0][0],min(rows,key=lambda r:abs(r[0][1]-self.knee))[0],rows[-1][0])
        self.legs[label]=(knee,ankle)
        self.bone(label+'Leg','Root',(hip[0],hip[1],0))
        self.bone(label+'Knee',label+'Leg',(knee[0],self.knee,0))
        self.bone(label+'Foot',label+'Knee',(ankle[0],self.ankle,0))
        return [(self.straight(p,label),a,b) for p,a,b in rows]

    def straight(self,p,label):
        k,a = self.legs[label]
        weight = max(0,(k[1]-p[1])/(k[1]-a[1]))
        return p[0],p[1]+(self.ankle-a[1])*weight,0.

    def draw(self,func,*args,**kwargs):
        # Nested primitives (ears, eyes, cuffs, straps) inherit their parent.
        if w.m is not self.parts['Root']:
            return SRC[func](*args,**kwargs)
        if func=='torso':
            return self.into('Shell',func,args,kwargs)
        if func=='head':
            return self.into('Head',func,args,kwargs)
        if func=='pack':
            if self.at_home:return
            return self.into('Shell',func,args,kwargs)
        p = args[0][0][0] if func=='loft' else args[0]
        label = 'L' if (p if func=='shoe' else p[0]) < 0 else 'R'
        if func=='shoe':
            return self.into(label+'Foot',func,(p,0.,args[2],0.,*args[4:]),kwargs)
        if func=='loft':
            if p[1]<.95 and abs(p[0])<.104:
                rows=self.leg(label,args[0])
                return self.into(label+'Leg',func,(rows,*args[1:]),kwargs)
            elbow=min((row[0] for row in args[0]),key=lambda q:abs(q[1]-{
                'ruby':.781 if label=='L' else .69,'walker_b':1.064}.get(
                    self.name,1.092 if self.held==label else 1.115)))
            self.bone(label+'Arm','Root',p)
            self.bone(label+'Elbow',label+'Arm',elbow)
        if func=='limb' and p[1]<.55:
            return self.into(label+'Knee',func,(self.straight(p,label),
                    self.straight(args[1],label),*args[2:]),kwargs)
        if func=='hand' or (func=='limb' and self.name!='ruby' and p[1]<1.2):
            return self.into(label+'Elbow',func,args,kwargs)
        return self.into(label+'Arm',func,args,kwargs)

    def into(self,key,func,args,kwargs):
        w.m=self.parts.setdefault(key,Model())
        try:
            if key=='Shell' and self.name=='walker_b' and func=='torso':
                # Give the skirt and its white piping the same forward flare.
                rows=[]
                for y,rx,rz,z in args[0]:
                    drape=faces.factor((.92-y)/.40)
                    rows.append((y,rx+.008*drape,rz+.034*drape,z-.039*drape))
                args=(rows,*args[1:])
            replacement={'head':faces.draw}
            if self.held:
                replacement.update(pack=wardrobe.pack,shoe=wardrobe.shoe,hand=hands.draw)
            replacement.get(func,SRC[func])(*args,**kwargs)
        finally:
            w.m=self.parts['Root']

    def build(self,draw):
        w.m=self.parts['Root']
        for attr in SRC:
            setattr(w,attr,lambda *args,_key=attr,**kw:self.draw(_key,*args,**kw))
        try:
            draw()
        finally:
            for attr,f in SRC.items():setattr(w,attr,f)
        assert len(self.bones)==12, self.bones.keys()

    def influence(self,key,p):
        if self.name=='walker_b' and key=='Root' and p[1]>1.58:
            return 'Head','Head',0.  # straw hat
        if key=='Shell':
            key='Root'
        if key.endswith('Leg'):
            weight=max(0,min(1,.5+(self.knee-p[1])/.139))
            return key,key[0]+'Knee',weight
        if key.endswith('Arm'):
            joint=key[0]+'Elbow'
            a=self.bones[key][1]
            b=self.bones[joint][1]
            v=sub(b,a)
            ratio=w.dot(sub(p,a),v)/w.dot(v,v)
            return key,joint,max(0,min(1,.5+3*(ratio-1)))
        return key,key,0.

    def weights(self,key,p,palette):
        # Blend the front of each skirt between both thighs. Compute the same
        # blend for the trim, pockets and embroidery so they follow the cloth.
        x,y,z=p
        if key in ('Root','Shell') and self.name in ('ruby','walker_b'):
            adult=self.name=='walker_b'
            length=faces.factor((.928-y)/.405 if adult else (.625-y)/.25)
            front=faces.factor(-z/(.148 if adult else .138))
            if length>0. and front>0.:
                right=faces.factor(.5+x/(.18 if adult else .158))
                amount=round(255*(.66 if adult else .385)*length*front)
                r=round(amount*right)
                return (0,palette.index('LLeg'),palette.index('RLeg'),0,255-amount,amount-r,r,0)
        a,b,f=self.influence(key,p)
        weight=round(f*255)
        return (palette.index(a),palette.index(b),0,0,255-weight,weight,0,0)

    def write(self,destination=None):
        nodes=[]
        palette=list(self.bones)
        inv=bytearray()
        for i,(name,(parent,p)) in enumerate(self.bones.items()):
            local=sub(p,self.bones[parent][1]) if parent else p
            nodes.append(dict(name=name,translation=local))
            if parent:
                nodes[palette.index(parent)].setdefault('children',[]).append(i)
            inv+=struct.pack('<16f',1,0,0,0,0,1,0,0,0,0,1,0,-p[0],-p[1],-p[2],1)
        nodes.append(dict(name='Body',mesh=0,skin=0))
        verts=bytearray()
        tri=[]
        lo,hi=[99]*3,[-99]*3
        unique={}
        for key,part in self.parts.items():
            for p,n,tint,tag,lid in surface(part):
                for i in range(3):
                    lo[i]=min(lo[i],p[i])
                    hi[i]=max(hi[i],p[i])
                bones=self.weights(key,p,palette)
                rgba=[round(min(1.,max(0.,c))*255) for c in tint]+[255]
                # UV carries material class, eyelid distance or ponytail weight.
                uv=round((tag+.5)*4096),round((.5+lid*20)*65535)
                vertex=struct.pack('<6f12B2H',*p,*n,*rgba,*bones,*uv)
                if vertex not in unique:
                    unique[vertex]=len(unique)
                    verts+=vertex
                tri.append(unique[vertex])
        count=len(verts)//40
        assert max(tri)<count<65536 and abs(lo[1])<1e-6
        index=struct.pack('<%dH'%len(tri),*tri)
        buf=inv+verts+index
        buf+=b'\0'*(-len(buf)%4)
        views=[dict(buffer=0,byteLength=len(inv)),
               dict(buffer=0,byteOffset=len(inv),byteLength=len(verts),byteStride=40,target=34962),
               dict(buffer=0,byteOffset=len(inv)+len(verts),byteLength=len(index),target=34963)]
        access=[dict(bufferView=0,type='MAT4',componentType=5126,count=len(palette))]
        attrs={}
        for key,t,offset,typ in [('POSITION','VEC3',0,5126),('NORMAL','VEC3',12,5126),
                                 ('COLOR_0','VEC4',24,5121),('JOINTS_0','VEC4',28,5121),
                                 ('WEIGHTS_0','VEC4',32,5121),('TEXCOORD_0','VEC2',36,5123)]:
            attrs[key]=len(access)
            access.append(dict(bufferView=1,byteOffset=offset,type=t,componentType=typ,count=count))
            if key in ('WEIGHTS_0','COLOR_0','TEXCOORD_0'):access[-1]['normalized']=True
        access[1].update(min=lo,max=hi)
        access.append(dict(bufferView=2,type='SCALAR',componentType=5123,count=len(tri)))
        doc=dict(asset=dict(version='2.0',generator='Maple Bay actors'),scene=0,
                 scenes=[dict(nodes=[0,len(palette)])],nodes=nodes,
                 skins=[dict(name='Walk',skeleton=0,inverseBindMatrices=0,joints=list(range(len(palette))))],
                 meshes=[dict(name=self.name,primitives=[dict(attributes=attrs,indices=len(access)-1)])],
                 accessors=access,bufferViews=views,buffers=[dict(byteLength=len(buf))])
        src=json.dumps(doc,separators=(',',':')).encode()
        src+=b' '*(-len(src)%4)
        header=struct.pack('<4sIII4s',b'glTF',2,28+len(src)+len(buf),len(src),b'JSON')
        (destination or (OUT/(self.name+'.glb'))).write_bytes(header+src+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
        print(self.name,count,'vertices',len(tri)//3,'triangles')


if __name__=='__main__':
    OUT.mkdir(exist_ok=True,parents=True)
    for name,draw in [('alex',wardrobe.father),('ruby',wardrobe.ruby),('walker_a',lambda:w.father(False)),('walker_b',w.visitor)]:
        rig=Rig(name)
        rig.build(draw)
        rig.write()
