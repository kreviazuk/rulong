"""Rig the café film cast for the coast. Run python3 tools/coast_study/make_mini_actors.py."""
from math import cos, sin

from make_actors import Rig
from make_residents import bouquet, parcel, sketchbook
from mesh import Model, transform, rgb, mul
import people
import mini_detail as detail
from mini_detail import SKIN, CLOTH, HAIR

CAST = {'alex': 0, 'ruby': 16, 'mia': 1, 'zoe': 11, 'theo': 13, 'finn': 20,
        'walker_a': 19, 'walker_b': 18}


class MiniRig(Rig):
    def __init__(self, name, index):
        super().__init__('mini_'+name)
        self.scale = .8 if name=='ruby' else 1.
        self.skin = rgb(people.CAST[index][0])
        self.neck = 1.077
        self.bone('Head','Root',(0,self.neck*self.scale,0))
        self.parts['Head']=Model()
        self.draw('Root',people.torso,index)
        self.draw('Root',detail.coat,index)
        self.draw('Head',detail.face,index)
        self.draw('Head',people.locks,index)
        self.draw('Head',people.headwear,index)
        for s,label in [(-1,'L'),(1,'R')]:
            self.bone(label+'Leg','Root',mul((s*.1,.507,0),self.scale))
            self.bone(label+'Knee',label+'Leg',mul((s*.1,.292,0),self.scale))
            self.bone(label+'Foot',label+'Knee',mul((s*.1,.119,0),self.scale))
            self.draw(label+'Leg',people.leg,index,-s)
            self.draw(label+'Foot',detail.shoes,index,-s)
            self.bone(label+'Arm','Root',mul((s*.218,.953,0),self.scale))
            self.bone(label+'Elbow',label+'Arm',mul((s*.252,.773,0),self.scale))
            self.draw(label+'Arm',people.arm,index,-s)
        if name=='zoe':self.carry(bouquet,(-.016,.002,-.044),(0,0,-9))
        if name=='theo':self.carry(parcel,(-.105,.109,-.023),(0,0,0))
        if name=='finn':self.carry(sketchbook,(-.109,.066,-.063),(13,-8,-9))

    def draw(self, bone, func, index, *args):
        m=detail.Traveller() if index==0 and func in (people.torso,people.locks,people.arm) else Model()
        func(m,index,*args)
        if func==people.locks and not self.name.startswith('mini_walker'):
            m=detail.puff(m)
            if index==0:detail.fringe(m)
        part=self.parts.setdefault(bone,Model())
        part.indices.extend(len(part.verts)+i for i in m.indices)
        for vertex in m.verts:
            x,y,z,nx,ny,nz=vertex[:6]
            tint=vertex[6:9]
            tag=vertex[9] if len(vertex)>9 else (SKIN if tint==self.skin else CLOTH)
            seam=(y-detail.EYELINE)/3. if 7.5<tag<10.5 else 0.
            if func==people.locks:tag=HAIR
            # Town and film puppets face +Z. Turn 180° for the coast rig.
            part.verts.append(mul((-x,y,-z),self.scale)+(-nx,ny,-nz)+tint+(tag,seam))

    def carry(self,draw,offset,rotation):
        # Invert the fixed forearm cradle in coast_motion.resident so the prop
        # stays upright in the animated hand and shares its one skinned draw.
        m=Model()
        draw(m)
        place=transform(offset,rotation)
        for i,v in enumerate(m.verts):
            x,y,z=place(v[:3])
            y,z=cos(1.65)*y+sin(1.65)*z,cos(1.65)*z-sin(1.65)*y
            m.verts[i]=(.268+x,.594+y,-.009+z)+v[3:9]+(CLOTH,0.)
        self.parts['RElbow']=m

    def influence(self,key,p):
        y=p[1]/self.scale
        if key.endswith('Leg'):
            if y<=.147:return key[0]+'Foot',key[0]+'Foot',0.
            return key,key[0]+'Knee',min(1.,max(0.,(.36-y)/.135))
        if key.endswith('Arm'):
            return key,key[0]+'Elbow',min(1.,max(0.,(.831-y)/.116))
        return key,key,0.


if __name__=='__main__':
    for name,index in CAST.items():
        MiniRig(name,index).write()
