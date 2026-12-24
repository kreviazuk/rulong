"""Maple Bay / light studies. All meshes are local to the project.
Blender 4.5 background script. Options after -- are shot id, width, samples, suffix.
"""
import sys, json, struct, random
from pathlib import Path
from math import sin,cos,pi
import numpy as np
import bpy as B
from mathutils import Vector, Matrix
ROOT=Path(__file__).resolve().parents[2]
FILM=ROOT/'tools/cafe_film'
BASE=ROOT/'tools/cafe_study'
MODELS=ROOT/'assets/models'
OUT=ROOT/'output/cafe_film'
OUT.mkdir(exist_ok=True,parents=True)
args=sys.argv[sys.argv.index('--')+1:]
shot=args[0]
size=int(args[1])
samples=int(args[2])
suffix=args[3] if len(args)>3 else ''
night=shot in ('lanterns','shower')
dew=shot=='dew'
macro=shot=='brunch'
portrait=shot=='ruby'
rng=random.Random(158)
R=rng.uniform
B.ops.wm.read_factory_settings(use_empty=True)
S=B.context.scene
S.render.engine='CYCLES'
S.cycles.samples=samples
S.cycles.use_denoising=True
S.cycles.use_adaptive_sampling=True
S.cycles.adaptive_threshold=.077 if samples<20 else .046
S.cycles.max_bounces=5
S.cycles.diffuse_bounces=2
S.cycles.glossy_bounces=2
S.cycles.transmission_bounces=3
S.cycles.transparent_max_bounces=5
S.cycles.caustics_reflective=False
S.cycles.caustics_refractive=False
S.cycles.sample_clamp_indirect=3.
S.cycles.seed=811
S.render.resolution_x=size
S.render.resolution_y=round(size*(.675 if macro or portrait else .5625))
S.render.resolution_percentage=100
S.render.image_settings.file_format='PNG'
S.render.image_settings.color_mode='RGB'
S.render.image_settings.color_depth='8'
S.render.image_settings.compression=20
S.view_settings.view_transform='AgX'
S.view_settings.look='AgX - Medium High Contrast'
S.view_settings.exposure=.5 if night else (-.174 if macro else .05)
S.render.filepath=str(OUT/(shot+suffix+'.png'))
def P(x,y,z): return Vector((x,-z,y))
def rgb(h):
    return tuple((a/255./12.92 if a<11 else ((a/255.+.055)/1.055)**2.4) for a in bytes.fromhex(h))
def new_obj(name,data):
    o=B.data.objects.new(name,data); S.collection.objects.link(o)
    return o
def orient(o,target): o.rotation_euler=(P(*target)-o.location).to_track_quat('-Z','Y').to_euler()
def light(name,kind,at,power,color,radius=.1,target=None):
    obj=new_obj(name,B.data.lights.new(name,kind))
    obj.location=P(*at); obj.data.energy=power; obj.data.color=rgb(color)
    if kind=='AREA':obj.data.shape='DISK';obj.data.size=radius
    elif kind=='SUN':obj.data.angle=radius
    else:obj.data.shadow_soft_size=radius
    if target:orient(obj,target)
    return obj
def node(t,kind,x=0,y=0):
    n=t.nodes.new('ShaderNode'+kind)
    n.location=(x,y)
    return n
def link(t,src,dst):t.links.new(src,dst)
def param(n,key,value):n.inputs[key].default_value=value
matcache={}
def surface(kind):
    if kind in matcache:return matcache[kind]
    mat=B.data.materials.new(kind); mat.use_nodes=True
    matcache[kind]=mat
    t=mat.node_tree
    b=t.nodes.get('Principled BSDF'); b.location=(110,80)
    out=t.nodes.get('Material Output'); out.location=(610,90)
    attr=node(t,'VertexColor',-1000,300); attr.layer_name='Pigment'
    color=attr.outputs[0]
    # Fine relief and colour response on true 3D surfaces, in metres.
    scale,amp,dist,rough,metal={
      'Stone':(14,.36,.009,.68,0.),'Street':(49,.32,.003,.84,0.),
      'Ochre':(12,.42,.006,.73,0.),'Plaster':(28,.24,.0035,.8,0.),
      'Timber':(6,.53,.0021,.41,0.),'Enamel':(22,.11,.0012,.36,.06),
      'Brass':(28,.11,.00065,.26,.72),'Slate':(49,.3,.0014,.49,.16),
      'Glassware':(0.,0,0,.18,0.),'Ink':(0.,0,0,.49,0.),
      'Foliage':(0.,0,0,.49,0.),'Flower':(0.,0,0,.46,0.),
      'Porcelain':(0.,0.,0.,.19,0.),'Metal':(0,0,0,.23,.75),
      'Coat':(110,.13,.0008,.63,0.),'Silk':(92,.12,.0008,.55,0.),
      'Skin':(0,0,0,.53,0.),'Hair':(54,.055,.00061,.46,0.),'Bark':(9,.51,.011,.79,0.),
      'Linen':(84,.28,.002,.64,0.),'Tart':(160,.43,.0023,.51,0.),
      'Berries':(94,.25,.00055,.19,0.),
    }.get(kind,(0,0,0,.5,0.))
    if scale:
        uv=node(t,'TexCoord',-1320,-90).outputs['Object']
        if kind in ('Timber','Bark'):
            v=node(t,'VectorMath',-1100,-90); v.operation='MULTIPLY'
            param(v,1,(.87,14.,11.) if kind=='Timber' else (5.,5.,.76))
            link(t,uv,v.inputs[0]);uv=v.outputs[0]
        gr=node(t,'TexNoise',-875,-140)
        link(t,uv,gr.inputs[0])
        param(gr,'Scale',scale);param(gr,'Roughness',.71);param(gr,'Detail',3.4)
        if kind=='Bark':param(gr,'Distortion',.37)
        if kind=='Timber':param(gr,'Distortion',.66)
        remap=node(t,'MapRange',-643,100)
        for key,value in [('From Min',.24),('From Max',.76),('To Min',1.-amp),('To Max',1.+amp)]:param(remap,key,value)
        link(t,gr.outputs[0],remap.inputs[0])
        mul=node(t,'MixRGB',-305,205);mul.blend_type='MULTIPLY';param(mul,0,1.)
        link(t,color,mul.inputs[1]);link(t,remap.outputs[0],mul.inputs[2]);color=mul.outputs[0]
        bump=node(t,'Bump',-160,-170);param(bump,'Strength',.35);param(bump,'Distance',dist)
        link(t,gr.outputs[0],bump.inputs['Height']);link(t,bump.outputs[0],b.inputs['Normal'])
        if night and kind in ('Street','Stone'):
            wet=node(t,'TexNoise',-808,-480);link(t,uv,wet.inputs[0]);param(wet,'Scale',1.15);param(wet,'Detail',4.)
            puddle=node(t,'MapRange',-537,-460)
            for i,val in enumerate([.4,.58,.043,.297]):param(puddle,i+1,val)
            link(t,wet.outputs[0],puddle.inputs[0]);link(t,puddle.outputs[0],b.inputs['Coat Roughness'])
            param(b,'Coat Weight',.97)
            dim=node(t,'MixRGB',-128,500);dim.blend_type='MULTIPLY'
            param(dim,0,1.);param(dim,2,(.35,.397,.49,1.));link(t,color,dim.inputs[1]);color=dim.outputs[0]
            param(bump,'Strength',.115 if kind=='Stone' else .076)
    link(t,color,b.inputs['Base Color'])
    param(b,'Metallic',metal);param(b,'Roughness',rough)
    if kind in ('Porcelain','Enamel','Hair','Berries'):
        param(b,'Coat Weight',.32 if kind!='Hair' else .14)
        param(b,'Coat Roughness',.23 if kind!='Hair' else .4)
    if kind in ('Linen','Silk','Coat'):param(b,'Sheen Weight',.18)
    if kind=='Glassware':
        param(b,'Specular IOR Level',.134);param(b,'Roughness',.321)
    if kind=='Silk':
        if 'Thin Film Thickness' in b.inputs:param(b,'Thin Film Thickness',338.)
        param(b,'Metallic',.24);param(b,'Roughness',.33)
    if kind=='Berries':
        param(b,'Subsurface Weight',.146);param(b,'Subsurface Scale',.0026)
    if kind=='Skin':
        param(b,'Subsurface Weight',.088);param(b,'Subsurface Scale',.008)
    if kind in ('Foliage','Flower','Linen'):
        thin=node(t,'BsdfTranslucent',100,-510)
        link(t,color,thin.inputs[0])
        mix=node(t,'MixShader',390,110);param(mix,0,.31 if kind=='Flower' else (.16 if kind=='Linen' else .245))
        link(t,b.outputs[0],mix.inputs[1]); link(t,thin.outputs[0],mix.inputs[2])
        link(t,mix.outputs[0],out.inputs[0])
    if kind in ('Bulb','Lantern','Sign','Dots'):
        if kind=='Sign':link(t,color,b.inputs['Emission Color'])
        else:param(b,'Emission Color',(*rgb('ffbb6e' if night else 'ffde98'),1.))
        param(b,'Emission Strength',{'Bulb':8. if night else 4.,'Lantern':6. if night else .28,'Dots':12. if night else 2.3,'Sign':1.15 if night else .15}[kind])
    return mat

def single(name,hexcol,rough=.6,metal=0.,radiance=0.):
    if name in matcache:return matcache[name]
    m=B.data.materials.new(name);matcache[name]=m;m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    c=(*rgb(hexcol),1.);param(b,'Base Color',c)
    param(b,'Roughness',rough);param(b,'Metallic',metal)
    if radiance:param(b,'Emission Color',c);param(b,'Emission Strength',radiance)
    return m

def select_mats(name,centers,colors):
    # Choose finishes from the source palette without flattening the colours.
    x,y,z=centers.T
    r,g,b=colors.T
    col=(np.clip(np.where(colors<.0031308,colors*12.92,colors**(1/2.4)*1.055-.055)*255+.5,0,255)).astype('i')
    tokens=col[:,0]*65536+col[:,1]*256+col[:,2]
    def iscol(seq):return np.isin(tokens,[int(h,16) for h in seq.split()])
    default='Ink'
    rules=[]
    if name=='shop':
        default='Timber'
        sign=(z>2.095)&(y>3.11)
        rules=[('Plaster',iscol('F3E3C0 CEB998 A58B72 E2CBA5 847360')),
               ('Ochre',(y>3.87)&~sign),('Enamel',iscol('28534B 467062 648774 192E2D 1F443D 46605B 323832')),
               ('Linen',(z>2.13)&(y>2.317)&(y<2.935)),
               ('Brass',iscol('C99450 F7CE81 6E6352 B36536')),('Sign',sign&iscol('FFF1CE F7CE81')),
               ('Bulb',iscol('FFDF94')),('Tart',(abs(x)>1.)&(y>1.102)&(y<1.605)&(z>1.22)&(z<1.74))]
    elif name in ('tree_a','tree_b','verge','planter','flowers','accents'):
        default='Foliage'
        rules=[('Flower',((r>g*.92)|(b>g*.85))&(b+r>.26)),
               ('Bark',(r>g*1.3)&(r<.32)&(b<.10))]
        if name=='accents':rules += [('Enamel',iscol('254E44 383F38 FFF1CE')),('Brass',iscol('BC8645 E8B662 E6B976'))]
    elif name=='butterfly':default='Silk'
    elif name=='lane':default='Stone';rules=[('Street',z>3.76)]
    elif name=='border':default='Stone'
    elif name in ('menu','bistro','tea','lamp','wheel','bicycle'):
        default='Timber' if name not in ('bicycle','wheel','lamp') else 'Enamel'
        rules=[('Metal',iscol('BDD0CC 62807C B2C9C3 31575B 233C37 3B554C')),('Brass',iscol('C79B55 DBB46F AF8744 C08340'))]
        if name=='lamp':rules.append(('Lantern',iscol('EAD6A7 FFE7AD F5D491 FFE8AF EDD5A9 FFF1CD')))
        if name in ('tea','bistro'):
            rules += [('Tart',(y>.742)&(abs(x)<.365)),
                      ('Berries',(y>.785)&(r>.22)&(g<.065)&(b<.075)),
                      ('Porcelain',iscol('F8F0D8 FCF8EB E7DCC1 375C64 6D9793 7AB9B3 FFF3DB ECE1BA')),
                      ('Metal',iscol('BDD0CC')),('Brass',iscol('DBB46F AF8744')),
                      ('Glassware',iscol('AF6D3D BB7441 77411F B86D35 D5975B'))]
    elif name.startswith('p') and '_' in name:
        default='Coat'
        rules=[('Skin',iscol('ffcb9b ffd3b1 ffcea2')),('Hair',(y>1.12)&(r<.17)&(g<.105)),('Enamel',y<.142)]
    else:default='Plaster'
    slots=[default]
    indices=np.zeros(len(x),dtype=np.int32)
    for key,where in rules:
        if not where.any():continue
        if key not in slots:slots.append(key)
        indices[where]=slots.index(key)
    return slots,indices

def cast_mesh(name):
    # Sample the artists' original curves more finely for close-ups. Articulate
    # the entire head about the neck to keep facial details on the skin.
    sys.path.insert(0,str(ROOT/'art'))
    import people
    sys.path.pop(0)
    class Closeup(people.Model):
        def ball(self,center,radii,color,sides=10,rings=6,rot=(0,0,0)):
            super().ball(center,radii,color,sides*2,rings*2,rot)
    i,part=name[1:].split('_');i=int(i)
    m=Closeup() if portrait else people.Model()
    if part=='body':
        people.torso(m,i)
        start=len(m.verts)
        for build in (people.face,people.locks,people.headwear):build(m,i)
    else:
        build=people.arm if 'arm' in part else people.leg
        build(m,i,1 if part[-1]=='R' else -1)
    v=np.array(m.verts,'f')
    if i==0 and part=='body':
        # Keep both front webbing strips outside the hoodie, under the clasps.
        braces=np.all(np.isclose(v[:,6:9],rgb('1b706d')),axis=1)&(v[:,2]>.08)
        v[braces,2]+=.0095
    if part=='body':
        yaw,pitch,lean={0:(-.402,.418,-.02),16:(.249,-.063,.023),1:(-.27,.15,-.05)}[i] if portrait else {0:(.19,.026,-.065),16:(.19 if night else -.41,-.193,.067),1:(-.178,.15,-.065)}[i]
        if shot=='terrace' and i!=1:
            yaw,pitch,lean=(1.056,-.257,.046) if i==16 else (-.263,.218,-.047)
        mat=np.array(Matrix.Rotation(yaw,3,'Y') @ Matrix.Rotation(pitch,3,'X') @ Matrix.Rotation(lean,3,'Z'))
        pivot=np.array([0.,1.097,.016])
        v[start:,:3]=(v[start:,:3]-pivot)@mat.T+pivot
        v[start:,3:6]=v[start:,3:6]@mat.T
    return v,np.array(m.indices,'i').reshape(-1,3)

def data_for(name):
    if name.startswith('p') and '_' in name:return cast_mesh(name)
    path=next(folder/(name+'.glb') for folder in (FILM,BASE,MODELS) if (folder/(name+'.glb')).exists())
    data=path.read_bytes()
    size=struct.unpack_from('<I',data,12)[0]; doc=json.loads(data[20:20+size]); start=28+size
    assert doc['bufferViews'][0]['byteStride']==36
    vertices=np.frombuffer(data,'<f4',doc['accessors'][0]['count']*9,start).reshape(-1,9)
    tri=np.frombuffer(data,'<i4',doc['accessors'][3]['count'],start+doc['bufferViews'][1]['byteOffset']).reshape(-1,3)
    return vertices,tri

meshes={}
def asset(name,pos=(0,0,0),heading=0.,scale=1.,parent=None):
    if name not in meshes:
        raw,tri=data_for(name)
        coords=raw[:,:3]
        normal=raw[:,3:6].copy()
        colors=raw[:,6:].copy()
        centers=coords[tri].mean(axis=1)
        palette,idx=select_mats(name,centers,colors[tri[:,0]])
        if name.startswith('p') and '_' in name:
            # Unify shading within curved forms, never across orthogonal edges.
            from collections import defaultdict
            groups=defaultdict(list)
            for j,v in enumerate(np.rint(coords*20000).astype('i')):groups[tuple(v)].append(j)
            initial=normal.copy()
            for group in groups.values():
                if len(group)<2:continue
                for j in group:
                    n=initial[j];near=[initial[k] for k in group if n.dot(initial[k])>.435]
                    if near:
                        vec=sum(near);normal[j]=vec/max(1e-6,np.linalg.norm(vec))
        if name in ['home','bank','inn','market','library','school']:
            colors=.68*colors+.32*colors.mean(axis=1)[:,None]
        def rotated(arr):
            arr=arr[:,[0,2,1]].copy();arr[:,1]*=-1.
            return np.ascontiguousarray(arr)
        geo=B.data.meshes.new(name)
        geo.vertices.add(len(raw));geo.loops.add(tri.size);geo.polygons.add(len(tri))
        geo.vertices.foreach_set('co',rotated(coords).ravel())
        geo.loops.foreach_set('vertex_index',np.ascontiguousarray(tri.ravel()))
        geo.polygons.foreach_set('loop_start',np.arange(0,tri.size,3,dtype='i'))
        geo.update(calc_edges=True)
        attr=geo.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
        rgba=np.ones((len(raw),4),np.float32);rgba[:,:3]=colors
        attr.data.foreach_set('color',rgba.ravel())
        for p in palette:geo.materials.append(surface(p))
        geo.polygons.foreach_set('material_index',idx)
        geo.polygons.foreach_set('use_smooth',np.ones(len(tri),dtype=bool))
        geo.normals_split_custom_set_from_vertices(rotated(normal))
        meshes[name]=geo
    obj=new_obj(name,meshes[name])
    obj.location=P(*pos);obj.rotation_euler.z=heading;obj.scale=(scale,)*3
    if parent:obj.parent=parent
    return obj

# --- stage ---
def box(name,pt,dim,mat,bevel=0.):
    x,h,z=dim
    # Direct creation avoids context evaluated by primitive operators.
    v=[P(x*i/2,h*j/2,z*k/2) for i,j,k in [(-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1),(-1,1,-1),(1,1,-1),(1,1,1),(-1,1,1)]]
    mesh=B.data.meshes.new(name)
    mesh.from_pydata(v,[],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)])
    obj=new_obj(name,mesh);obj.location=P(*pt);mesh.materials.append(mat)
    if bevel:
        m=obj.modifiers.new('Soft edges','BEVEL');m.width=bevel;m.segments=3
    return obj

def curve(name,points,width,mat):
    data=B.data.curves.new(name,'CURVE');data.dimensions='3D';data.bevel_depth=width;data.bevel_resolution=2;data.resolution_u=8
    line=data.splines.new('POLY');line.points.add(len(points)-1)
    for p,q in zip(line.points,points):p.co=(*P(*q),1.)
    obj=new_obj(name,data);data.materials.append(mat);return obj

def sphere(name,pos,r,mat):
    key='orb-'+mat.name
    if key not in meshes:
        import bmesh
        bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=14,v_segments=8,radius=1.)
        geom=B.data.meshes.new(key);bm.to_mesh(geom);bm.free()
        for f in geom.polygons:f.use_smooth=True
        geom.materials.append(mat)
        meshes[key]=geom
    obj=new_obj(name,meshes[key]);obj.location=P(*pos)
    obj.scale=(r,r,r) if isinstance(r,(int,float)) else r
    return obj

def set_sky():
    w=B.data.worlds.new('Bay air');S.world=w;w.use_nodes=True;t=w.node_tree
    bg=t.nodes.get('Background')
    t.nodes.get('World Output').location=(750,0)
    env=(*rgb('5367bb' if night else 'afceff'),1.)
    camera=node(t,'LightPath',-900,410)
    tex=node(t,'TexCoord',-1070,0)
    axis=node(t,'SeparateXYZ',-850,0);link(t,tex.outputs['Normal'],axis.inputs[0])
    cr=node(t,'ValToRGB',-450,130)
    cr.color_ramp.elements[0].color=(*rgb('c77593' if night else 'fff2c9'),1)
    cr.color_ramp.elements[1].color=(*rgb('1c3971' if night else '4eabed'),1)
    cr.color_ramp.interpolation='EASE'
    slope=node(t,'Math',-650,-40);slope.operation='MULTIPLY';param(slope,1,-2.65 if night else -5.52)
    link(t,axis.outputs['Z'],slope.inputs[0]);link(t,slope.outputs[0],cr.inputs[0])
    mix=node(t,'MixRGB',-120,235);param(mix,1,env)
    link(t,camera.outputs['Is Camera Ray'],mix.inputs[0]);link(t,cr.outputs[0],mix.inputs[2])
    link(t,mix.outputs[0],bg.inputs['Color'])
    strength=node(t,'Math',-150,-130);strength.operation='MULTIPLY_ADD'
    link(t,camera.outputs['Is Camera Ray'],strength.inputs[0])
    param(strength,1,.68 if night else 1.2);param(strength,2,.42 if night else .79)
    link(t,strength.outputs[0],bg.inputs['Strength']);bg.location=(308,130)
    if night:
        light('Blue dusk','SUN',(-5,6,-1),.49,'8ab3ff',.24,(0,0,0))
        light('Cool fill','AREA',(-2,7,5),280,'8dbeff',6.,(0,1.,1.))
    else:
        light('Honey sun','SUN',(-5.25,3.6,-.69) if macro or portrait else (7.7,4.46,2.65),8.7 if macro or portrait else 7.7,'ffdb9e',.048,(0,0,0))
        light('Soft bounce','AREA',(-4,4,4),210,'ffe7c2',5.,(0,1,1.))
        light('Sky rim','AREA',(0,6,-2),390,'ffefc4',4.5,(0,1,2))

def glass():
    m=single('Thin pane','e3f4f5',.085,.9)
    t=m.node_tree
    b=t.nodes.get('Principled BSDF')
    clear=node(t,'BsdfTransparent');mix=node(t,'MixShader')
    link(t,clear.outputs[0],mix.inputs[1]);link(t,b.outputs[0],mix.inputs[2])
    param(mix,0,.075 if night else .095)
    link(t,mix.outputs[0],t.nodes.get('Material Output').inputs[0])
    # Single sheet panes, no need to duplicate the Fresnel reflection.
    for s in [-1,1]:
        x=1.86*s
        d=B.data.meshes.new('Glass')
        d.from_pydata([P(x+w,h,-.068) for w,h in [(-.87,.73),(.87,.73),(.87,2.57),(-.87,2.57)]],[],[(0,1,2,3)])
        new_obj('Display glass',d);d.materials.append(m)

def person(index,at,rotation,scale,walk=0.,wave=0.):
    group=new_obj(['Alex','Mia'][index] if index!=16 else 'Ruby',None)
    group.location=P(*at);group.rotation_euler.z=rotation;group.scale=(scale,)*3
    for key in ['body','legL','legR','armL','armR']:
        side=-1 if key[-1]=='L' else 1
        obj=asset('p%d_'%index+key,parent=group)
        if key!='body':
            arm=key.startswith('arm')
            pivot=P(.218*side,.953,0) if arm else P(.10*side,.507,0)
            theta=walk*side*(.75 if arm else -1.)
            beta=side*.082 if arm else 0.
            if arm and wave and side==1:
                aim=((.29,.18,.16) if night else (.204,.249,.211)) if index==1 else ((.114,.10,.32) if portrait else (.17,.123,.266))
                obj.rotation_euler=P(.05,-.359,.009).rotation_difference(P(*aim)).to_euler()
                obj.location=pivot-obj.rotation_euler.to_matrix()@pivot
                continue
            obj.rotation_euler=(theta,beta,0.)
            obj.location=pivot-obj.rotation_euler.to_matrix()@pivot
    return group

def pot(x,z,r,h):
    m=single('Burnished terracotta','ad522f',.53)
    rim=single('Red clay lip','cb7451',.64)
    n=40;profile=[(r*.59,.077),(r*.67,.09),(r*.91,.07+h*.83),(r*.99,.07+h*.86),(r,.07+h*.97),(r*.96,.07+h),(r*.865,.07+h),(r*.825,.07+h*.85)]
    v=[P(x+rad*cos(i*2*pi/n),y,z-rad*sin(i*2*pi/n)) for rad,y in profile for i in range(n)]
    faces=[(k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for k in range(len(profile)-1) for i in range(n)]
    d=B.data.meshes.new('Gardener');d.from_pydata(v,[],faces)
    d.materials.append(m);d.materials.append(rim)
    for f in d.polygons:f.use_smooth=True;f.material_index=int(f.index>n*2)
    new_obj('Flowerpot',d)
    sphere('Soil',(x,.07+h*.88,z),(r*.88,r*.88,.042),single('Earth','413322'))
    asset('flowers',(x,.07+h*.906,z),R(-1.,1.),r*4.4)

def garland(a,b,sag,count):
    def lerp(p):return tuple(x+(y-x)*p-(sag*4*p*(1-p) if j==1 else 0.) for j,(x,y) in enumerate(zip(a,b)))
    cable=single('Braided cable','473c32',.51)
    curve('String lights',[lerp(k/48) for k in range(49)],.008,cable)
    for j in range(1,count):
        x,y,z=lerp(j/count)
        drop=R(.045,.105)
        curve('Socket',[(x,y,z),(x,y-drop,z)],.014,cable)
        sphere('Opal',(x,y-drop-.038,z),(.039,.039,.047),single('Festoon','ffb55c',.22,0.,11. if night else .45))
        if night and j%3==1:light('Festoon glow','POINT',(x,y-drop-.106,z),5,'ffac5d',.104)

def dapples(anchor,sun,radius,clusters):
    # A leafy branch just out of frame picks out the light on the paving.
    r=random.Random(7103).uniform
    v=[]; f=[]
    a=P(*anchor);d=P(*sun).normalized()
    e=d.cross(Vector((0,0,1))).normalized();h=d.cross(e)
    for x,z in clusters:
        center=a+e*x+h*z
        for j in range(54):
            pt=center+e*r(-.62,.62)*radius+h*r(-.48,.48)*radius+d*r(-.11,.11)*radius
            angle=r(-pi,pi);u=cos(angle)*e+sin(angle)*h
            l=radius*r(.052,.22);b=d.cross(u)*r(.29,.61)*l
            k=len(v)
            v.extend([pt-u*l,pt-.33*u*l+b,pt+.44*u*l+b*.84,pt+u*l,pt+.44*u*l-b*.84,pt-.33*u*l-b])
            f.append(tuple(k+i for i in range(6)))
    mesh=B.data.meshes.new('Canopy');mesh.from_pydata(v,[],f)
    o=new_obj('Canopy',mesh)
    o.visible_camera=False;o.visible_glossy=False;o.visible_diffuse=False

def leaves():
    # Folded edges give the little maple leaves shadows even when on the ground.
    r=random.Random(705).uniform
    tints=['ba4524','ea6929','e59b2b','b45623','eca242','dc812d']
    side=[(0,1),(.18,.62),(.3,.68),(.24,.19),(.68,.51),(.615,.27),(.95,.235),(.56,-.098),(.694,-.34),(.31,-.256),(.42,-.53),(.096,-.41),(0,-.56)]
    loop=side+[(-x,z) for x,z in side[-2:0:-1]]
    for i in range(135):
        x=r(-5.1,5.22);z=r(2.59,5.25)
        if 3.48<z<4.09:continue
        if z<3.48 and abs(x)<1.72:continue
        radius=r(.024,.079)
        height=.077 if z<3.45 else .029
        p=[(0,0,0)]+[P(a,r(.04,.161),-b) for a,b in loop]
        faces=[(0,(j+1)%len(loop)+1,j+1) for j in range(len(loop))]
        mesh=B.data.meshes.new('Maple');mesh.from_pydata(p,[],faces)
        color=tints[i%len(tints)]
        mesh.materials.append(single('Leaf'+color,color,.56))
        obj=new_obj('Fallen maple',mesh);obj.location=P(x,height,z)
        obj.rotation_euler.z=r(-pi,pi);obj.scale=(radius,)*3

def meadow():
    # The tip of a single daisy in the strip of grass by the street lamp.
    x,z=-4.4,3.59
    head=(x-.019,.546,z-.045)
    patch=asset('flowers',(x,.08,z))
    for j in range(3):
        asset('verge',(x+.49*j-.94,.073,z-1.824-.474*j),-.31+j*.421,.85)
    for dx,dz in [(-.266,-.115),(.35,-.07),(-.44,-.27),(.19,-.349),(.049,-.45)]:
        asset('flowers',(x+dx,.08,z+dz),4.2*dx,1.034+dz*.31)
    insect=asset('butterfly',(head[0]-.003,.556,head[2]+.003),-.907,1.28)
    insect.rotation_euler.x=.282;insect.rotation_euler.y=-.038
    # Catch-light on the near edge of the wings.
    light('Silver lining','AREA',(x+.35,.77,z-.55),7.8,'ffca74',.133,head)
    light('Sky card','AREA',(x-.256,.84,z+.17),1.05,'bfdfff',.31,head)
    r=random.Random(5550).uniform
    pollen=single('Sunlit seeds','ffd569',.46,0.,7.6)
    for j in range(124):
        sphere('Pollen',(r(x-.46,x+.48),r(.36,.83),r(z-.91,z-.049)),r(.00025,.00193),pollen)
    for j in range(39):
        sphere('Firefly',(r(x-.68,x+.51),r(.192,.544),r(z-1.31,z-.38)),r(.0018,.0059),pollen)
    glass=single('Morning dew','efffff',.028)
    bs=glass.node_tree.nodes.get('Principled BSDF')
    param(bs,'Transmission Weight',.953);param(bs,'IOR',1.333)
    vs,tri=data_for('flowers')
    # Scatter drops on upward facing petal and leaf vertices. 
    is_top=(vs[:,1]>.328)&(vs[:,4]>.575)&(vs[:,2]>-.13)
    for v in np.random.default_rng(4527).choice(vs[is_top],size=575,replace=False):
        rad=.00033+r(0.,1.)**5*.00154
        loc=P(x,.08,z)+P(*v[:3])+P(*v[3:6])*rad*.324
        drop=sphere('Dew',(0,0,0),(rad,rad,rad*.92),glass)
        drop.location=loc
    B.data.objects.get('Honey sun').data.energy=3.7

def town():
    set_sky()
    box('Foundation',(0,-.148,0),(135.,.27,117.),single('Lawn','62823d',.93))
    box('Side streets',(0,-.125,1.17),(62,.281,6.8),single('Shoulder','827363'))
    box('Harbour road',(0,-.124,6.45),(72,.25,4.7),single('Bitumen','434852'))
    asset('lane');asset('border')
    asset('shop',(0,.066,-2))
    asset('accents',(0,.066,-2))
    glass()
    for sign in [-1,1]:
        for j in [-1,1]:
            x=1.86*sign+.506*j
            light('Pastry display','POINT',(x,1.805,-.58),23 if night else 14,'ffb963',.12)
        light('Porch sconce','POINT',(3.025*sign,1.973,.485),33 if night else 2,'ffb660',.138)
        light('Fascia wash','AREA',(1.51*sign,3.18,1.26),27 if night else 13,'ffd699',1.68,(sign*1.41,3.62,0))
        if night:light('Bakery spill','AREA',(1.86*sign,1.5,.07),49,'ffaa5e',1.2,(1.64*sign,.3,3.))
        asset('planter',(sign*1.86,.68,.235),0.,.986)
        for j in range(3):
            x=sign*[4.23,7.32,15.69][j]
            asset('verge',(x,.203,-1.08),0. if sign>0 else pi,.94)
            asset('tree_a' if (j==1)==(sign==1) else 'tree_b',(x,.17,[-.43,-1.7,-.41][j]),sign*.72+j,.99+.13*j+.07*sign)
        for k in range(2):
            asset('tree_b' if k else 'tree_a',(sign*(3.15+k*5.54),.02,-5.65),sign*1.87+k,1.34+.24*k)
        asset('verge',(sign*7.27,.062,1.74),sign*pi*.021,.84)
        asset('tree_b' if sign>0 else 'tree_a',(sign*7.32,.061,2.14),sign*.69,1.27)
        asset('tea',(sign*2.21,.076,1.19),sign*.182,.992)
        for x in [sign*(4.71 if sign>0 else 4.84),sign*11.73]:
            asset('lamp',(x,.08,3.48),sign*.12)
            if night:light('Lantern pool','POINT',(x,2.49,3.48),105,'ffb354',.22)
        for j in range(3):
            asset('flowers',(sign*(3.66+.51*j),.185,.454),sign*.61+j,.85+.18*(j%2))
        asset('flowers',(sign*4.46,.08,3.42),sign*.23,.64)
        asset('flowers',(sign*4.96,.08,3.38),sign*1.3,.81)
        for idx in range(4):
            asset('tree_b' if idx%2 else 'tree_a',(sign*(2.+3.2*idx),0.,-9.8),idx-.02,1.27+R(-.14,.62))
        asset('home' if sign<0 else 'market',(sign*11.5,.06,-2))
        asset('bank' if sign<0 else 'inn',(sign*23.,.06,-2))
        for j in range(3):
            asset('tree_b' if j%2 else 'tree_a',(sign*(18.+j*2.1),.02,R(-1.,1.)),0.,1.14)
        garland((sign*3.29,3.82,.118),(sign*7.2,4.22,2.1),.57,10)
    if night:
        garland((-4.84,3.22,3.48),(-10.6,3.19,3.48),.65,12)
        garland((4.71,3.22,3.48),(11.7,3.19,3.48),.65,12)
        light('Porch overhead','AREA',(0,2.46,.32),31,'ffaf62',.82,(0,.18,1.14))
        light('Sign light','AREA',(0,5.85,2.),49,'ffcb85',1.5,(0,4.24,.41))
    asset('menu',(-.99,.074,1.08),.315,.96)
    pot(-3.32,1.03,.202,.37);pot(-3.64,1.24,.142,.247)
    pot(3.25,.796,.214,.414);pot(.99,.76,.147,.288)
    cycle=asset('bicycle',(4.08 if portrait else 3.43,.087,2.91),-1.71,1.05)
    cycle.rotation_euler.y=.105
    for z in [-.46,.55]:asset('wheel',(0,.266,z),parent=cycle)
    flower=asset('flowers',(0.,.978,.55),-.4,.48,parent=cycle)
    if not portrait:person(1,(-.463 if shot=='terrace' else -.22,.242,.225),.32,1.,0.,1.4)
    if portrait:
        alex=person(0,(2.28,.077,2.83),-.41,1.07,.091)
        alex.rotation_euler.y=-.076
        person(16,(1.41,.078,2.912),.48,.756,-.09,.44)
        butterfly=asset('butterfly',(1.797,1.081,3.082),-.382,1.983)
        butterfly.rotation_euler.x=1.235
        butterfly.rotation_euler.y=-.171
        light('Butterfly bounce','AREA',(1.32,1.65,4.02),14.5,'ffe8d2',1.55,(1.78,1.18,3.1))
        light('Backlight','AREA',(2.47,3.01,1.79),178,'ffce7c',1.36,(1.85,1.,3.03))
    elif shot=='terrace':
        person(0,(1.412,.088,2.53),-.71,1.052,.32)
        person(16,(.555,.085,2.94),-.43,.766,-.301)
    else:
        person(0,(1.38,.079,2.52),-2.18,1.06,.18)
        person(16,(.21,.078,2.36),-2.842,.754,-.19,.6)
    for i in range(10):
        asset('tree_a' if i%2 else 'tree_b',((-1 if i%2 else 1)*(4.25+.85*i),0.,-5.23+.92*(i%3)),.63*i,1.05)
        for j in [-1,1]:
            asset('verge',(j*(3.93+i*1.032),.061,-.38),.16*i,.92)
    # A hedge, neighbouring cottages and a garden party across the lane.
    for s in (-1,1):
        asset('home',(s*7.4,.0,-10.8),-.21*s,1.12)
        for k in range(6):
            asset('tree_b' if k%2 else 'tree_a',(s*(4.45+k*.84),-.55,-2.14-k%2),s*.42*k,.53+.09*(k%3))
        if night:
            garland((s*4.2,2.28,-1.5),(s*8.4,2.68,-1.6),.64,15)
            light('Neighbour terrace','POINT',(s*6.05,1.44,-.29),70,'ff9841',.42)
    if night:
        after_rain()
    if portrait or macro:
        pollen()
    if macro:
        dapples((-3.18,1.514,1.07),(-5.25,3.6,-.69),.228,[(-.23,-.15),(.33,.12),(.15,.235),(-.36,.18)])
    if dew:meadow()
    if shot=='terrace':
        leaves()
        dapples((4.61,2.8,4.49),(7.7,4.46,2.65),1.61,[(-1.66,-1.55),(-.89,-1.88),(-1.92,-1.02),(.61,-.39),(.83,.16),(-1.73,.39),(-1.2,.66),(-.81,.79),(.4,.87)])
        light('Facade bounce','AREA',(-1.62,3.06,4.83),163,'ffecce',3.,(-.13,1.1,1.35))
    # A second row of trees is reflected in the shop panes.
    for i in range(7):asset('tree_b' if i%2 else 'tree_a',(i*4.3-13,.0,16.),i*.8,1.34)
    for j in range(4):asset('tree_a',(24.*(-1)**j,0.,-9.+4.6*j),1.46,2.46)

def pollen():
    warm=single('Lit pollen','ffcf72',.74,0.,4.7)
    r=random.Random(1923).uniform
    if portrait:
        for i in range(136):
            x,y,z=r(.06,3.6),r(.31,2.53),r(.115,3.66)
            if .92<x<2.83 and y>.96 and z>2.:continue
            sphere('Seed',(x,y,z),r(.0013,.0065),warm)
        garland((.42,2.004,.194),(3.21,1.98,.418),.38,11)
    if macro:
        light('Glint','AREA',(-2.24,1.37,.78),4.65,'ffe8bf',.48,(-2.24,.83,1.25))
        for i in range(29):
            sphere('Mote',(r(-2.72,-1.7),r(.91,1.27),r(.23,1.04)),r(.00044,.00165),warm)

def after_rain():
    r=random.Random(263).uniform
    # Thin broken rings, only on the asphalt beside the kerb.
    ripple=single('Ripple','364455',.075,.49)
    for j in range(26):
        x,z,rad=r(-5.,3.05),r(4.16,5.54),r(.024,.094)
        for n in range(1+(j%3==0)):
            radius=rad*(1.+.39*n)
            start=r(-1.,4.)
            curve('Rain ring',[(x+radius*sin(start+k*.22),.0261,z+radius*cos(start+k*.22)) for k in range(26)],.00185,ripple)
    # Drops catching the shop lights as they fall from the trees.
    glint=single('Raindrop','ffe1b4',.09,.73,1.6)
    blue=single('Mizzle','9abef4',.15,.6,.39)
    for i in range(435):
        x,y,z=r(-6.,5.),r(.13,4.65),r(-.15,6.)
        if -2.42<x<2.73 and z<2.88:continue
        rad=r(.0007,.00263)
        obj=sphere('Drip',(x,y,z),(rad,rad,rad*r(3,12.)),glint if i%6==1 else blue)
        obj.rotation_euler.y=-.133

def camera(eye,look,focal,aperture,focus=None):
    c=new_obj('Miniature lens',B.data.cameras.new('Camera'))
    c.location=P(*eye);orient(c,look);c.data.lens=focal
    c.data.clip_start=.023
    c.data.dof.use_dof=True
    c.data.dof.focus_distance=(P(*(focus or look))-c.location).dot(c.rotation_euler.to_matrix()@Vector((0,0,-1)))
    c.data.dof.aperture_fstop=aperture
    c.data.dof.aperture_blades=9
    S.camera=c
    print('LENS',c.data.dof.focus_distance,c.data.dof.aperture_fstop,flush=True)

def shoot():
    if shot=='terrace':camera((2.24,3.54,10.94),(-.108,2.15,.461),27.5,.227,(.2,2.,1.61))
    elif shot=='lanterns':camera((-5.21,1.49,8.842),(-.15,2.057,.658),26.7,.239,(-.18,1.6,1.27))
    elif dew:camera((-4.36,.733,4.025),(-4.397,.54,3.542),54.3,5.61,(-4.423,.562,3.545))
    elif shot=='brunch':camera((-2.686,1.513,2.228),(-2.206,.921,1.222),55.7,3.9,(-2.239,.902,1.37))
    elif portrait:camera((1.6,1.266,5.79),(1.762,1.268,2.94),44.7,.559,(1.79,1.22,3.06))
    elif shot=='shower':camera((4.66,1.12,8.09),(0,1.65,1.13),31.,.258,(0,1.54,1.34))
    else:camera((-4.19,2.46,7.26),(-.17,1.93,.39),28.5,.192,(-1.,1.32,1.205))
    if night:
        S.use_nodes=True;t=S.node_tree;t.nodes.clear()
        src=t.nodes.new('CompositorNodeRLayers');out=t.nodes.new('CompositorNodeComposite')
        bloom=t.nodes.new('CompositorNodeGlare');bloom.glare_type='FOG_GLOW';bloom.quality='HIGH'
        for n,v in [('Threshold',.91),('Strength',.45),('Size',.62)]:
            if n in bloom.inputs:param(bloom,n,v)
        t.links.new(src.outputs[0],bloom.inputs[0]);t.links.new(bloom.outputs[0],out.inputs[0])
    print('SCENE PREPARED',shot,len(B.data.objects),flush=True)
    B.ops.render.render(write_still=True)

town()
shoot()
