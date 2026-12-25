extends RefCounted

# The sizes here are in the local metres of art/houses.py. The old door,
# planter boxes, sign and shop_garden stay in place. All props inherit the
# house transform and hide with it, including when the camera crosses a plot.
const Batch=preload("res://scripts/features/coast_batch.gd")
const IVORY="ffefd0"
const PAPER="fff8e6"
const GOLD="efb34e"
const OAK="bd7240"
const WALNUT="734138"
const INK="27384a"
const JADE="288474"
const BERRY="c9344c"
const GLOW="ffe2a0"
const SIDES=[-1.,1.]
const LEAVES=["217453","439d54","81bf47","b0d458"]
const PETALS=["ff5688","ffc14a","fff6da","c590ff","fa463e","ff9673"]
var boxes=Batch.new()
var rods=Batch.new()
var bowls=Batch.new()
var rounds=Batch.new()
var petals=Batch.new()
var stems=CylinderMesh.new()
var cups=CylinderMesh.new()
var sphere=SphereMesh.new()
var blade=ArrayMesh.new()

func _init():
 for form in [stems,cups]:
  form.height=1.
  form.radial_segments=10
  form.rings=0
 cups.bottom_radius=.34
 sphere.height=1.
 sphere.radial_segments=9
 sphere.rings=4
 # One folded blade, pinched at the stalk and curled at its tip. Use the
 # same seven vertices for broad petals, fine leaves and trailing vines.
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3.ZERO,Vector3(-.5,.46,-.03),
  Vector3(-.35,.82,.09),Vector3(0,1,.19),Vector3(.35,.82,.09),
  Vector3(.5,.46,-.03),Vector3(0,.52,.11)])
 var normals=PackedVector3Array()
 for p in a[Mesh.ARRAY_VERTEX]:
  normals.append(Vector3(p.x,-p.y*.34,1).normalized())
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_INDEX]=PackedInt32Array([6,0,1,6,1,2,6,2,3,6,3,4,6,4,5,6,5,0])
 blade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)

func build(s,model,id):
 if id in [1,2,3,4,5,6,7,10,11,12]:_clear_stock(model,id)
 match id:
  1:_home()
  2:_market()
  3:_inn()
  4:_bakery()
  5:_clinic()
  6:_school()
  7:_garage()
  8:_bank()
  9:_library()
  10:_florist()
  11:_diner()
  12:_post()
  13:_museum()
  14:_station()
  24:_arcade()
  _:return
 for pair in [[boxes,boxes.cube],[rods,stems],[bowls,cups],[rounds,sphere],[petals,blade]]:
  if pair[0].pieces.is_empty():continue
  var node=MultiMeshInstance3D.new()
  node.multimesh=pair[0]._mesh(pair[1])
  node.material_override=s.mat(2)
  node.layers=4
  node.visibility_range_end=[18.,28.,39.][s.quality]
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  model.add_child(node)

# Replace the stock in front of the windows, leaving the frames, planters,
# pots and shelves. The generated GLBs have one indexed triangle surface.
# Rebuild its indices on this instance, never mutate the shared mesh.
func _clear_stock(model,id):
 var data=model.mesh.surface_get_arrays(0)
 var vertices=data[Mesh.ARRAY_VERTEX]
 var normals=data[Mesh.ARRAY_NORMAL]
 var indices=data[Mesh.ARRAY_INDEX]
 var keep=PackedInt32Array()
 for i in range(0,indices.size(),3):
  var a=vertices[indices[i]]
  var b=vertices[indices[i+1]]
  var c=vertices[indices[i+2]]
  # houses.py adds a second, darker underside in the same plane. Our
  # two-sided street shader already draws the cloth from either side.
  if id in [2,3,4,7,10] and normals[indices[i]].y<-.6 and normals[indices[i]].z<-.35:
   var lo=a.min(b).min(c)
   var hi=a.max(b).max(c)
   if lo.y>2.43 and hi.y<3.01 and lo.z>2. and hi.z-lo.z>.59:continue
  if _stock(a,b,c,id):continue
  keep.append(indices[i])
  keep.append(indices[i+1])
  keep.append(indices[i+2])
 if keep.size()==indices.size():return
 data[Mesh.ARRAY_INDEX]=keep
 var local_mesh=ArrayMesh.new()
 local_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 model.mesh=local_mesh

func _stock(a:Vector3,b:Vector3,c:Vector3,id:int):
 var lo=a.min(b).min(c)
 var hi=a.max(b).max(c)
 if lo.z<2.03 or lo.y<.55 or lo.x*hi.x<1.:return false
 # Planter fronts have a second pair of boxes upstairs at the inn.
 if id==3:return lo.y>2.98 and hi.y<3.32 and _planter_face(lo,hi)
 if hi.y>1.72:return false
 if id==2:
  # The two original rows of fruit on the market stand.
  return lo.z>2.064 and hi.z<2.51 and lo.y>.62 and hi.y<1.21 and hi.x-lo.x<.41
 if id==11:
  var near=minf(absf(lo.x),absf(hi.x))
  var far=maxf(absf(lo.x),absf(hi.x))
  if hi.z>2.22:return false
  if lo.y>1.29 and hi.y<1.65:return near>1.67 and far<2.09
  # The old short centre posts would hang above the new metal table feet.
  return lo.y>.89 and hi.y<1.26 and near>1.92 and far<2.05
 if hi.y<1.15 and _planter_face(lo,hi):return true
 if id==10:
  return lo.z>2.448 and hi.z<2.603 and hi.y>.695 and hi.y<1.64
 if id!=4 or lo.y<.902 or hi.z-lo.z>.002:return false
 return absf(lo.z-2.094)<.002 or absf(lo.z-2.102)<.002 or absf(lo.z-2.112)<.002

func _planter_face(lo:Vector3,hi:Vector3):
 # The four flat flower and leaf faces from art/houses.py:planter.
 return lo.z>2.372 and hi.z<2.407 and hi.z-lo.z<.002 and hi.x-lo.x<.28

func _box(p,w,h,d,col,turn=0.):
 boxes._piece(p,Vector3(w,h,d),col,Basis(Vector3.BACK,turn))

func _oval(p,w,h,d,col,turn=0.):
 rounds._piece(p,Vector3(w,h,d),col,Basis(Vector3.BACK,turn))

func _pot(p,r,h,col,invert=false):
 bowls._piece(p,Vector3(r*2,h,r*2),col,Basis(Vector3.RIGHT,PI if invert else 0.))

func _disk(p,r,h,col,face=false):
 rods._piece(p,Vector3(r*2,h,r*2),col,Basis(Vector3.RIGHT,PI*.5 if face else 0.))

func _rod(a,b,r,col):
 var v=b-a
 rods._piece((a+b)*.5,Vector3(r*2,v.length(),r*2),col,Basis(Quaternion(Vector3.UP,v.normalized())))

func _leaf(p,angle,length,width,col,tilt=0.):
 var frame=Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,tilt)
 petals._piece(p,Vector3(width,length,length),col,frame)

func _arc(p,w,h,start,sweep,r,col,n=8):
 var prev=p+Vector3(w*cos(start),h*sin(start),0)
 for i in range(1,n+1):
  var a=start+sweep*i/n
  var next=p+Vector3(w*cos(a),h*sin(a),0)
  _rod(prev,next,r,col)
  prev=next

func _shelf(p,w,col=OAK,depth=.36):
 _box(p,w,.065,depth,col)
 _box(p+Vector3(0,-.012,depth*.5),w,.029,.016,GOLD)
 for side in SIDES:
  var end=p+Vector3(side*(w*.5-.067),0,0)
  _rod(end+Vector3(0,-.18,-depth*.48),end+Vector3(0,-.03,depth*.37),.024,WALNUT)

func _pendant(p,top,col):
 _rod(p,p+Vector3.UP*(top-p.y),.013,INK)
 _disk(p+Vector3.UP*.122,.052,.092,GOLD)
 _pot(p+Vector3.UP*.034,.152,.134,col,true)
 _disk(p+Vector3.DOWN*.028,.16,.026,GOLD)
 _oval(p+Vector3.DOWN*.068,.117,.127,.117,GLOW)

func _bloom(p,r,col,n=7,phase=0.):
 for i in n:
  _leaf(p,phase+i*TAU/n,r,r*(.76 if n<7 else .51),col,-.15+.09*(i%3))
 _oval(p+Vector3.BACK*r*.16,r*.62,r*.60,r*.48,"ffb339" if col!=PETALS[1] else "9d4930")

func _windowbox(x,y,w,hue):
 var count=roundi(w/.157)
 for i in count:
  var base=Vector3(x+w*((i+.5)/count-.5),y+.167,2.39)
  var tip=base+Vector3(.028*sin(i*2.15),.129+.055*cos(i*2.659),.032)
  _rod(base,tip,.009,LEAVES[0])
  for d in SIDES:_leaf(base,.984*d,.126,.073,LEAVES[(i+int(d)+2)%4])
  _bloom(tip,.062+.018*(i%2),[IVORY,hue,"ffb055",hue][i%4],6,i)

func _spray(base,height,kind,count):
 for i in count:
  var a=2.4*i+kind*.71
  var rad=0. if i==0 else .207 if i<7 else .125
  var head=base+Vector3(cos(a)*rad,height*(1. if i==0 else .84+.14*sin(i*3.67)),sin(a)*rad)
  var start=base+Vector3(cos(a)*.066,0,sin(a)*.066)
  _rod(start,head,.012,LEAVES[i%2])
  for j in 2:
   var tilt=.71*(1-2*j)+.37*sin(a)
   _leaf(start.lerp(head,.27+.19*j),tilt,.157+.058*j,.091,LEAVES[(i+j)%4],.33*cos(a))
  var r=.081+.026*cos(a)
  if kind==3:
   # A tight cluster of lavender florets on the tall stems.
   for j in 4:
    _oval(head+Vector3(.023*(j%2),.049*j,0),.082-.008*j,.084,.071,["9261de","b67aff","d6a5ff"][j%3])
  else:
   _bloom(head,r*1.14,PETALS[kind if i%4!=3 else 2],9 if kind==1 else 6,a)
 for i in 11:
  var a=TAU*i/11
  _leaf(base+Vector3(.122*cos(a),.01,.122*sin(a)),-1.31*cos(a),.211,.114,LEAVES[i%4],1.16*sin(a))

# The fox on the marquee is repeated in miniature behind the two claws.
func _fox(p,k):
 var fur="ed7933"
 _oval(p,1.04*k,.72*k,.45*k,fur)
 for side in SIDES:
  for r in [[.29,.39,"713935",-.035],[.24,.34,fur,.04],[.126,.20,"ffb19c",.112]]:
   _box(p+Vector3(.369*side,.248,r[3])*k,r[0]*k,r[1]*k,.116*k,r[2],side*.37)
  _oval(p+Vector3(.22*side,-.132,.168)*k,.495*k,.293*k,.13*k,IVORY,side*.24)
  _oval(p+Vector3(.209*side,.021,.229)*k,.084*k,.11*k,.06*k,INK)
  _oval(p+Vector3(.195*side,.046,.26)*k,.025*k,.026*k,.013*k,PAPER)
  _oval(p+Vector3(.302*side,-.068,.233)*k,.10*k,.049*k,.03*k,"ff917f")
 _oval(p+Vector3(0,-.064,.252)*k,.111*k,.081*k,.082*k,INK)

func _arcade():
 # Brass-edged theatre marquee. The existing street shader illuminates
 # the round bulbs at dusk, so this costs no extra per-window lights.
 _box(Vector3(0,3.13,2.287),4.57,1.091,.276,"ba4141")
 _box(Vector3(0,3.13,2.43),4.46,1.,.061,"ee6542")
 _fox(Vector3(0,3.941,2.27),1.36)
 for side in SIDES:
  for i in 18:
   _oval(Vector3((i-8.5)*.251,3.134+side*.462,2.493),.082,.082,.079,GLOW)
  for i in 3:
   _oval(Vector3(side*2.165,2.90+i*.239,2.493),.084,.084,.086,GLOW)
  var x=side*2.04
  # A striped canvas hood, swinging paw, and a shelved prize nestled
  # among the balls. Each booth faces the street in the plot frame.
  for i in 7:
   var col=IVORY if i%2 else "e75d4b"
   var u=x+(i-3)*.28
   boxes._box(u,2.47,2.42,.28,.093,.85,col,.34)
   _box(Vector3(u,2.285,2.808),.28,.133,.072,col)
   _oval(Vector3(u,2.222,2.808),.279,.154,.075,col)
  _box(Vector3(x,1.534,2.164),1.447,1.466,.069,"265269")
  for end in SIDES:
   _box(Vector3(x+end*.731,1.514,2.256),.072,1.584,.26,GOLD)
   _box(Vector3(x+end*.67,1.531,2.214),.026,1.448,.025,"4afff2")
  _shelf(Vector3(x,.956,2.38),1.622,"ba4141",.46)
  _fox(Vector3(x+.08*side,1.356,2.338),.626)
  for j in 9:
   var u=(j-4)*.159
   var y=1.061+.039*(j%2)+.28*pow(absf(u),3.)
   _oval(Vector3(x+u,y,2.518),.207,.202,.221,["f5b343","5bc8b7","fa7759","ffc8a8"][j%4])
  var hinge=Vector3(x-.132*side,1.952,2.439)
  _rod(hinge,hinge+Vector3.UP*.344,.023,INK)
  _disk(hinge,.097,.127,GOLD)
  for dir in SIDES:
   var joint=hinge+Vector3(.231*dir,-.143,0)
   _rod(hinge,joint,.032,IVORY)
   _rod(joint,joint+Vector3(-.084*dir,-.145,0),.032,IVORY)
   _disk(joint,.047,.089,GOLD,true)

func _florist():
 for side in SIDES:
  var x=side*1.978
  for j in 3:
   var p=Vector3(x-.598+.581*j,.656,2.452)
   var kind=([0,1,3] if side<0. else [4,2,5])[j]
   _disk(p,.234,.016,"623937")
   _disk(p+Vector3.DOWN*.156,.249,.048,IVORY)
   _spray(p,[.445,.696,.514][j],kind,10)
   if j!=1:
    var tag=p+Vector3(.057,.005,.269)
    _rod(tag+Vector3(0,-.122,-.09),tag+Vector3(0,.091,0),.009,WALNUT)
    _box(tag,.158,.106,.017,IVORY,.14)
    _bloom(tag+Vector3.BACK*.009,.044,PETALS[kind],5)
  # A split-level florist's rail and two woven hanging baskets. Leave
  # the upper lights of the original glass panes and the door clear.
  var basket=Vector3(x-side*.527,1.707,2.306)
  for d in SIDES:
   _rod(basket+Vector3(.166*d,0,0),Vector3(basket.x,2.635,basket.z),.011,WALNUT)
  _pot(basket,.192,.167,OAK)
  for j in 3:
   _disk(basket+Vector3.UP*(.068-.052*j),.201-.018*j,.021,"f7bf72")
  _spray(basket+Vector3.UP*.083,.219,2 if side<0. else 0,5)
  for j in 2:
   var root=basket+Vector3(.126*SIDES[j],.078,.147)
   for i in 6-j:
    var next=root+Vector3(.027*sin(i*2),-.068,.009)
    _rod(root,next,.008,LEAVES[0])
    _leaf(root,2.23*(1-2*(i%2)),.102,.069,LEAVES[(j+i)%4])
    root=next
  _shelf(Vector3(x+side*.283,1.557,2.202),.855,WALNUT,.27)
  for j in 3:
   var pot=Vector3(x+side*.283+(j-1)*.268,1.674,2.212)
   _pot(pot,.104,.168,["fff0b7","66c7b7","ff9d86"][j])
   _disk(pot+Vector3.UP*.076,.112,.042,IVORY)
   for k in 7:
    _leaf(pot+Vector3.UP*.084,(k-3)*.42,.122+.073*sin(k*.52),.076,LEAVES[k%4],cos(k*2)*.68)

func _loaf(p,angle):
 _oval(p,.445,.207,.236,"d6722e",angle)
 _oval(p+Vector3(0,.024,.018),.421,.194,.221,"ffb444",angle)
 for k in [-1,0,1]:
  _oval(p+Vector3(.109*k,.047+.015*angle*k,.111-.018*abs(k)),.038,.113,.029,"ffe6a3",-.61)

func _croissant(p):
 for i in range(-3,4):
  var u=absf(i/3.)
  _oval(p+Vector3(i*.056,-.064*u*u,.056*u),.136-.062*u,.217-.119*u,.163-.077*u,
   ["ffb13c","dc722c","ff982a","db6228"][abs(i)],-.82*i/3.)
 for i in range(-1,2):
  _oval(p+Vector3(.053*i,.038,.072),.031,.071,.029,"ffda79",-.3*i)

func _berry(p):
 _oval(p,.09,.111,.085,"ed3747",-.215)
 for i in 3:_leaf(p+Vector3.DOWN*.04,(i-1)*1.143+PI,.056,.031,"58a244")
 for i in 3:_oval(p+Vector3((i-1)*.022,.013*(i%2),.04),.009,.015,.009,IVORY)

func _cake(p,r,h,col):
 _disk(p+Vector3.UP*(h*.5),r,h,col)
 _disk(p+Vector3.UP*(h*.45),r+.003,.029,IVORY)
 _disk(p+Vector3.UP*(h*.77),r+.002,.018,BERRY)
 _disk(p+Vector3.UP*h,r+.006,.041,PAPER)
 for k in 9:
  var a=k*TAU/9
  var cream=p+Vector3(r*.86*cos(a),h+.023,r*.86*sin(a))
  _oval(cream,.083,.079,.085,PAPER)
  if k%3==2:_berry(cream+Vector3.UP*.076)

func _bakery():
 for side in SIDES:
  var x=1.945*side
  _windowbox(x,.404,1.673,"ff788a")
  _pendant(Vector3(x,2.137,2.293),2.682,"b83c44")
  for row in 2:
   var y=.916+.462*row
   _shelf(Vector3(x,y,2.298),1.562,WALNUT,.411)
   for j in range(-1,2):
    var p=Vector3(x+j*.482,y+.036,2.287)
    _oval(p,.478,.049,.388,IVORY)
    if side<0:
     if row==0:_loaf(p+Vector3.UP*.117,.104*j)
     else:_croissant(p+Vector3.UP*.126)
    elif row==1:
     _cake(p+Vector3.UP*.019,.174,.163,["ee9c59","88483a","ffbe81"][j+1])
    else:
     for k in SIDES:
      var q=p+Vector3(k*.113,.085,.027)
      _pot(q,.098,.133,["e84f6b","6cbbaa","cd772e"][j+1])
      _oval(q+Vector3.UP*.079,.203,.112,.184,"e08f3b")
      for l in 3:
       var radius=.168-l*.045
       _oval(q+Vector3.UP*(.136+.033*l),radius,.067,radius,"ffebbe" if j else "734237")
      _oval(q+Vector3.UP*.253,.065,.061,.075,BERRY)
   _box(Vector3(x+.26*side,y,2.513),.21,.109,.02,IVORY,.1*side)
   for j in 3:
    _box(Vector3(x+.26*side+(j-1)*.046,y,2.526),.021,.045-j*.007,.006,WALNUT,-.3)
 # A wicker basket of long baguettes beside the step.
 var basket=Vector3(-1.169,.266,2.482)
 _pot(basket,.218,.524,OAK)
 for i in 6:
  _disk(basket+Vector3.UP*(i*.085-.198),.169+.013*i,.025,"ffd17c")
 for j in range(-1,2):
  var p=basket+Vector3(j*.127,.412+.057*(1-abs(j)),.046-.08*abs(j))
  var angle=-j*.292
  _oval(p,.141,.765,.147,"ffa339",angle)
  for k in 4:
   var pos=p+Vector3.UP.rotated(Vector3.BACK,angle)*(.032+k*.077)
   _oval(pos+Vector3.BACK*(.069-k*.004),.032,.091,.037,"ffe2a1",angle-.91)

func _burger(p):
 _oval(p+Vector3.UP*.051,.431,.099,.405,"e5812e")
 _disk(p+Vector3.UP*.109,.212,.072,"73322b")
 boxes._piece(p+Vector3.UP*.148,Vector3(.339,.024,.34),"ffc63b",Basis(Vector3.UP,.33))
 _disk(p+Vector3.UP*.172,.191,.044,"ed4333")
 for k in 10:
  var a=k*TAU/10
  _oval(p+Vector3(.176*cos(a),.212,.169*sin(a)),.144,.049,.136,LEAVES[2+k%2],.22*cos(a*5.))
 _oval(p+Vector3.UP*.274,.452,.171,.428,"ffa23c")
 for k in 9:
  var a=k*TAU/9
  _oval(p+Vector3(.141*cos(a),.336,.12*sin(a)),.03,.019,.023,IVORY,a)

func _soda(p,shake):
 var col="6ed6cd" if shake else "df4642"
 _pot(p+Vector3.UP*.166,.108,.326,col)
 _disk(p+Vector3.UP*.158,.096,.093,IVORY)
 _disk(p+Vector3.UP*.329,.114,.028,PAPER)
 _rod(p+Vector3.UP*.334,p+Vector3(.058,.551,0),.013,BERRY)
 _rod(p+Vector3(.058,.551,0),p+Vector3(.139,.565,0),.013,BERRY)
 if shake:
  for k in 4:
   var w=.203-k*.039
   _oval(p+Vector3.UP*(.35+.031*k),w,.077,w,PAPER)
  _oval(p+Vector3(-.018,.493,0),.075,.074,.075,BERRY)

func _diner():
 for side in SIDES:
  var x=side*1.986
  # Extend the original countertop flush with its top and retain the booths.
  _box(Vector3(x,1.272,2.312),1.59,.108,.524,IVORY)
  _box(Vector3(x,1.272,2.579),1.61,.056,.024,"c83f38")
  for j in 2:
   var leg=Vector3(x+(j-.5)*1.217,.618,2.39)
   _disk(leg,.032,1.214,"afced0")
   _disk(leg+Vector3.DOWN*.547,.113,.062,INK)
   _disk(leg+Vector3.DOWN*.492,.072,.059,GOLD)
  _pendant(Vector3(x+side*.319,2.155,2.336),2.502,"d04b39")
  var tray=Vector3(x+side*.013,1.349,2.33)
  _disk(tray,.256,.041,INK)
  _disk(tray+Vector3.UP*.02,.25,.042,PAPER)
  _soda(tray+Vector3(side*.538,-.019,.004),side>0.)
  if side<0:
   _burger(tray+Vector3.UP*.043)
   var fries=tray+Vector3(.456,.105,.043)
   _pot(fries,.139,.237,"d93130")
   _disk(fries+Vector3.BACK*.122,.049,.024,GOLD,true)
   for i in 11:
    var u=(i-5)/5.
    _box(fries+Vector3(.112*u,.161+.037*sin(i*1.98),.039*cos(i*3.72)),.038,.238,.039,
     "ffe189" if i%2 else "ffb434",-.424*u)
  else:
   for i in 4:
    _disk(tray+Vector3.UP*(.075+i*.055),.188,.055,"ba6532")
    _disk(tray+Vector3.UP*(.088+i*.055),.192,.034,"ffbc58")
   _oval(tray+Vector3.UP*.277,.282,.047,.251,"bc6937")
   _berry(tray+Vector3(-.063,.341,.048))
   _berry(tray+Vector3(.042,.353,.03))
   for i in 2:
    var sauce=tray+Vector3(-.603+i*.213,.109,.023)
    _oval(sauce,.178,.278,.175,[BERRY,"ffc233"][i])
    _disk(sauce+Vector3.UP*.12,.064,.066,IVORY)
    _pot(sauce+Vector3.UP*.184,.042,.091,BERRY,true)
    _disk(sauce+Vector3.BACK*.083,.05,.018,PAPER,true)
 # Painted specials board on the left, inside the shop's collision envelope.
 var menu=Vector3(-1.318,.556,2.491)
 _box(menu,.636,.798,.076,OAK)
 _box(menu+Vector3.BACK*.04,.56,.701,.025,"234940")
 for side in SIDES:
  _box(menu+Vector3(.248*side,-.104,-.012),.055,.897,.09,WALNUT,.104*side)
 _oval(menu+Vector3(0,.238,.064),.326,.114,.024,"ffca76")
 _oval(menu+Vector3(0,.059,.064),.316,.065,.024,"ffca76")
 _box(menu+Vector3(0,.104,.067),.331,.028,.022,"fe8772")
 for j in range(-2,3):
  _oval(menu+Vector3(j*.066,.146,.067),.099,.034,.024,"c3eb92",.27*cos(j*2))
  _oval(menu+Vector3(j*.048,.248+.017*sin(j*2),.081),.021,.011,.012,IVORY)
 for i in 4:
  _box(menu+Vector3(-.06,-.062-i*.067,.064),.243+.07*cos(i*2),.019,.012,IVORY)
  _box(menu+Vector3(.172,-.062-i*.067,.064),.062,.023,.012,GOLD)

func _tea(p,col):
 _oval(p+Vector3.UP*.145,.343,.288,.293,col)
 _arc(p+Vector3(.142,.164,0),.108,.086,-1.94,3.88,.019,col)
 _rod(p+Vector3(-.12,.117,0),p+Vector3(-.24,.268,0),.033,col)
 _disk(p+Vector3(-.249,.271,0),.041,.024,GOLD)
 _oval(p+Vector3.UP*.281,.225,.054,.209,IVORY)
 _oval(p+Vector3.UP*.326,.061,.061,.061,GOLD)
 for i in range(-2,3):
  _oval(p+Vector3(.055*i,.147,.144-.007*i*i),.029,.029,.028,IVORY)

func _cup(p,col):
 _disk(p+Vector3.UP*.011,.133,.023,IVORY)
 _pot(p+Vector3.UP*.104,.094,.164,col)
 _disk(p+Vector3.UP*.19,.099,.017,GOLD)
 _disk(p+Vector3.UP*.199,.077,.006,WALNUT)
 _arc(p+Vector3(.087,.109,0),.067,.05,-1.92,3.84,.013,col,6)

func _books(p,n):
 for j in n:
  var q=p+Vector3(.027*sin(4*j),.053+j*.107,.018*cos(2*j))
  var col=[BERRY,INK,JADE,OAK][j%4]
  _box(q,.379,.087,.238,IVORY)
  for side in SIDES:_box(q+Vector3.UP*.044*side,.405,.019,.259,col)
  _oval(q+Vector3(-.187,0,0),.079,.105,.269,col)
  _box(q+Vector3(.057,0,.121),.024,.076,.01,col)

func _home():
 for side in SIDES:
  var x=side*2.032
  _windowbox(x,.709,1.4,"ff788a")
  _shelf(Vector3(x,1.271,2.215),1.116,IVORY,.275)
  if side<0:
   _tea(Vector3(x-.163,1.304,2.228),JADE)
   _cup(Vector3(x+.244,1.304,2.225),"f3aa64")
  else:
   _books(Vector3(x-.216,1.304,2.225),3)
   _cup(Vector3(x+.183,1.304,2.233),BERRY)
 # An envelope above the brass slot.
 _box(Vector3(-.991,1.217,2.116),.344,.389,.211,BERRY)
 _oval(Vector3(-.991,1.409,2.113),.382,.166,.256,"ef574b")
 _box(Vector3(-.991,1.288,2.225),.248,.047,.024,INK)
 _disk(Vector3(-.991,1.136,2.232),.033,.019,GOLD,true)

func _market():
 for side in SIDES:
  var x=side*1.981
  # Rounded apples, oranges, pears and lemons in the original wooden stall.
  for k in 5:
   for j in 2:
    var kind=(0 if side<0 else 2)+(1 if k>1 else 0)
    var fruit=Vector3(x+(k-2)*.321,.884+.184*j,2.417-.225*j)
    var col=["ef493b","ffa62d","a3d643","ffdc43"][kind]
    _oval(fruit,.307,.25 if kind==3 else .293,.271,col,.12*cos(k*3))
    if kind==2:_oval(fruit+Vector3.UP*.105,.217,.17,.193,col)
    var top=fruit+Vector3.UP*(.168 if kind==2 else .119)
    _rod(top,top+Vector3(.018,.065,0),.012,WALNUT)
    _leaf(top,.98*(1-2*(k%2)),.124,.063,LEAVES[1])
    _oval(fruit+Vector3(-.073,.055,.106),.044,.059,.019,"fff3b5",-.52)
  _shelf(Vector3(x,1.354,2.278),1.68)
  for j in 3:
   var p=Vector3(x+(j-1)*.518,1.476,2.285)
   _pot(p,.211,.158,OAK)
   for k in 3:_disk(p+Vector3.UP*(.074-k*.047),.212-k*.014,.023,"f8c376")
   for i in 7:
    var a=i*TAU/6
    var berry=p+Vector3(.118*cos(a),.119,.116*sin(a)) if i<6 else p+Vector3.UP*.233
    var hue=["ab5ab7","ef4341","ffca4d"][j if side>0 else 2-j]
    _oval(berry,.152,.16,.158,hue)
    _leaf(berry+Vector3.UP*.06,.85*sin(i*3.63),.09,.043,LEAVES[1])
   _box(p+Vector3(0,-.037,.218),.143,.109,.017,IVORY,.139)
   _disk(p+Vector3(0,-.037,.235),.028,.01,JADE,true)
  _pendant(Vector3(x,2.113,2.329),2.724,JADE)

func _case(p,col):
 # A rounded travel trunk with two straps, brass catches and a bent handle.
 _box(p,.552,.32,.284,col)
 _box(p,.446,.419,.283,col)
 for side in SIDES:
  for end in SIDES:
   _disk(p+Vector3(side*.223,end*.159,0),.055,.282,col,true)
  _box(p+Vector3(.164*side,0,0),.045,.434,.299,WALNUT)
  _box(p+Vector3(.164*side,.074,.152),.061,.069,.013,GOLD)
 _arc(p+Vector3.UP*.206,.098,.065,0.,PI,.019,WALNUT)
 _box(p+Vector3(.035,-.064,.147),.145,.082,.014,IVORY,.24)
 _disk(p+Vector3(.036,-.066,.16),.029,.012,BERRY,true)

func _inn():
 _case(Vector3(-1.761,.217,2.39),OAK)
 _case(Vector3(-1.679,.646,2.393),"369f96")
 _case(Vector3(1.563,.217,2.383),BERRY)
 for side in SIDES:
  var x=side*1.994
  _windowbox(1.986*side,2.852,1.442,"fe6154")
  _shelf(Vector3(x,.982,2.279),1.279,WALNUT,.41)
  if side>0:
   _tea(Vector3(x,1.015,2.274),"b54736")
   for d in SIDES:_cup(Vector3(x+.409*d,1.015,2.326),IVORY)
  else:
   _disk(Vector3(x,1.061,2.25),.222,.074,WALNUT)
   _oval(Vector3(x,1.125,2.25),.404,.289,.372,GOLD)
   _disk(Vector3(x,1.304,2.25),.036,.102,WALNUT)
   _disk(Vector3(x,1.357,2.25),.066,.023,GOLD)
  _pendant(Vector3(x,1.95,2.255),2.583,"a43851")

func _clinic():
 for side in SIDES:
  var x=side*1.999
  _windowbox(1.924*side,.589,1.08,"fa77b3")
  _shelf(Vector3(x,1.148,2.279),1.05,JADE,.334)
  for i in 4:
   var p=Vector3(x+.242*(i-1.5),1.183,2.269)
   var h=.194+.112*((i+1)%2)
   var hue=["b45f31","49b79c","4274a0","994231"][i]
   _disk(p+Vector3.UP*(h*.5),.088,h,hue)
   _oval(p+Vector3.UP*h,.175,.117,.175,hue)
   _disk(p+Vector3.UP*(h+.068),.064,.063,PAPER)
   _disk(p+Vector3.UP*(h*.51),.092,.118,PAPER)
   _box(p+Vector3(0,h*.51,.093),.072,.023,.011,BERRY)
   _box(p+Vector3(0,h*.51,.096),.023,.075,.011,BERRY)
  _pendant(Vector3(x,2.089,2.254),2.498,JADE)

func _school():
 for side in SIDES:
  var x=side*2.143
  _windowbox(x,.553,1.57,BERRY)
  _shelf(Vector3(x,1.041,2.275),1.37,WALNUT,.42)
  _books(Vector3(x+.384*side,1.075,2.293),3)
  if side<0:
   var globe=Vector3(x+.18,1.437,2.312)
   _disk(globe+Vector3.DOWN*.339,.155,.048,OAK)
   _rod(globe+Vector3.DOWN*.32,globe,.021,GOLD)
   _arc(globe,.285,.285,1.124,PI,.018,GOLD,12)
   _oval(globe,.478,.478,.478,"4bbddb")
   for i in 5:
    var dx=.117*cos(i*1.65)
    var dy=.136*sin(i*2.426)
    _oval(globe+Vector3(dx,dy,sqrt(.055-dx*dx-dy*dy)),.136,.096+.051*(i%2),.055,LEAVES[2+i%2],i*1.35)
  else:
   var cup=Vector3(x-.193,1.196,2.26)
   _pot(cup,.151,.239,JADE)
   _disk(cup+Vector3.UP*.109,.159,.038,GOLD)
   for j in range(-2,3):
    var tip=cup+Vector3(.091*j,.388+.067*cos(j*2.14),.042*cos(j))
    _rod(cup,tip,.029,[BERRY,GOLD,INK,"5bbdda",OAK][j+2])
    _pot(tip+Vector3.UP*.029,.029,.064,IVORY,true)
    _oval(tip+Vector3.UP*.064,.021,.023,.021,INK)

func _garage():
 # The shutter occupies the entire right bay. Keep the tools on the left.
 _shelf(Vector3(-1.949,1.077,2.238),1.558,INK)
 var wheel=Vector3(-2.294,1.443,2.251)
 _disk(wheel,.329,.215,INK,true)
 _disk(wheel+Vector3.BACK*.109,.253,.033,"d8decf",true)
 _disk(wheel+Vector3.BACK*.127,.211,.022,INK,true)
 for j in 6:
  var a=j*PI/3.
  _rod(wheel+Vector3.BACK*.143,wheel+Vector3(.22*cos(a),.22*sin(a),.143),.028,"d8decf")
 _disk(wheel+Vector3.BACK*.153,.079,.054,BERRY,true)
 for j in 2:
  var p=Vector3(-1.747+j*.296,1.268,2.251)
  _disk(p,.124,.316,"e94739" if j else GOLD)
  for d in SIDES:_disk(p+Vector3.UP*(.151*d),.128,.03,"d1e2dd")
  _rod(p+Vector3.UP*.168,p+Vector3(.079,.33,0),.028,INK)
  _disk(p+Vector3.BACK*.121,.062,.022,PAPER,true)
  var wrench=Vector3(p.x,1.938,2.164)
  _rod(wrench+Vector3(-.091,-.18,0),wrench+Vector3(.068,.104,0),.026,"c4d9e9")
  _arc(wrench+Vector3(.084,.142,0),.069,.069,1.963,4.347,.022,"c4d9e9")
  _disk(wrench+Vector3(-.092,-.183,0),.049,.052,"c4d9e9",true)

func _bank():
 for side in SIDES:
  var x=2.054*side
  var dial=Vector3(x,1.785,2.121)
  _disk(dial,.323,.082,GOLD,true)
  _disk(dial+Vector3.BACK*.042,.273,.036,INK,true)
  for i in 12:
   var a=i*PI/6
   _oval(dial+Vector3(.233*cos(a),.233*sin(a),.065),.03,.03,.012,IVORY)
  for tip in [Vector3(-.103,.107,.084),Vector3(.164,.095,.084)]:
   _rod(dial+Vector3.BACK*.084,dial+tip,.014,IVORY)
  _disk(dial+Vector3.BACK*.095,.034,.024,GOLD,true)
  _shelf(Vector3(x,.846,2.26),1.114,INK)
  for i in 4:
   var base=Vector3(x+.249*(i-1.5),.895,2.259)
   for j in [4,7,11,6][i]:
    var coin=base+Vector3.UP*(j*.035)
    _disk(coin,.106,.035,"d98e30")
    _disk(coin+Vector3.UP*.01,.11,.017,"ffe16b")

func _library():
 for side in SIDES:
  var x=2.018*side
  # Deepen the spines already painted on the two shelf faces.
  for j in 2:
   var y=.874+.551*j
   for i in 8:
    var h=.257+.041*((i+j+3)*3%5)
    var p=Vector3(x-.568+.161*i,y+.049+h*.5,2.166)
    var col=[JADE,BERRY,INK,"659244",WALNUT][(i+j+3)%5]
    _box(p,.139,h,.107,col)
    _oval(p+Vector3.BACK*.052,.14,h,.061,col)
    for d in SIDES:
     _box(p+Vector3(0,d*(h*.5-.053),.086),.124,.017,.011,GOLD)
    _disk(p+Vector3.BACK*.085,.03,.011,IVORY,true)
  _shelf(Vector3(x,1.979,2.239),1.344,WALNUT,.332)
  _books(Vector3(x-.314*side,2.012,2.269),4)
  var lamp=Vector3(x+.283*side,2.027,2.267)
  _disk(lamp,.14,.043,WALNUT)
  _disk(lamp+Vector3.UP*.151,.026,.261,GOLD)
  _pot(lamp+Vector3.UP*.347,.184,.196,JADE,true)
  _disk(lamp+Vector3.UP*.246,.183,.028,GOLD)
  _oval(lamp+Vector3.UP*.223,.117,.096,.117,GLOW)

func _post():
 _windowbox(-2.061,.529,1.656,"ff5247")
 _shelf(Vector3(-1.978,1.037,2.291),1.426,BERRY,.431)
 for i in 4:
  var p=Vector3(-2.31+.524*(i%2)+.051*sin(i),1.193+.249*floorf(i*.5),2.296)
  _box(p,.46,.241,.307,OAK if i%2 else "e8aa68")
  _box(p,.478,.024,.314,IVORY)
  _box(p,.024,.248,.318,IVORY)
  _box(p+Vector3(.113,.057,.158),.124,.065,.01,PAPER,.137)
  _disk(p+Vector3.BACK*.167,.031,.022,BERRY,true)
 for i in 3:
  var tube=Vector3(-1.498,1.093,2.211+.097*i)
  _rod(tube,tube+Vector3(.062,.421+.084*cos(i*4),0),.046,IVORY)
  _disk(tube+Vector3(.025,.174,0),.05,.066,BERRY)
 # Airmail envelopes next to the existing round postbox.
 for i in 3:
  var letter=Vector3(1.689,1.047+i*.298,2.134)
  _box(letter,.525,.256,.045,PAPER)
  for side in SIDES:_rod(letter+Vector3(.252*side,.119,.031),letter+Vector3(0,-.043,.031),.009,OAK)
  _disk(letter+Vector3(0,-.042,.039),.033,.011,BERRY,true)
  _box(letter+Vector3(.189,.071,.035),.072,.064,.015,JADE if i==1 else BERRY)

func _museum():
 for side in SIDES:
  var x=side*2.006
  _pendant(Vector3(x,2.889,2.337),3.118,INK)
  var plinth=Vector3(x,.325,2.356)
  _disk(plinth+Vector3.DOWN*.128,.168,.324,IVORY)
  for j in [0.,.319]:_disk(plinth+Vector3.DOWN*j,.231,.068,GOLD)
  var vase=plinth+Vector3.UP*.269
  var col=JADE if side<0 else "b34c35"
  _oval(vase,.375,.478,.375,col)
  _disk(vase+Vector3.UP*.219,.08,.167,col)
  _pot(vase+Vector3.UP*.299,.132,.082,col)
  for offset in [.022,-.019]:_disk(vase+Vector3.UP*offset,.191,.018,GOLD)
  _disk(vase+Vector3.UP*.334,.135,.028,GOLD)
  _disk(vase+Vector3.UP*.351,.106,.012,INK)
  for d in SIDES:
   _arc(vase+Vector3(.095*d,.132,0),.111,.121,-PI*.5,PI*d,.017,GOLD)
   var post=Vector3(x+.396*d,.294,2.634)
   _disk(post,.023,.567,GOLD)
   _disk(post+Vector3.DOWN*.247,.083,.063,INK)
   _oval(post+Vector3.UP*.277,.089,.089,.089,GOLD)
  _arc(Vector3(x,.524,2.634),.395,.162,PI,PI,.026,BERRY)

func _station():
 _case(Vector3(-2.218,.761,2.399),JADE)
 _case(Vector3(-1.831,.218,2.65),OAK)
 # Timetable and coloured route dots beside the original bus-stop pole.
 _box(Vector3(1.549,1.395,2.149),.593,.97,.093,INK)
 _box(Vector3(1.549,1.395,2.197),.518,.901,.017,PAPER)
 _box(Vector3(1.549,1.746,2.214),.448,.138,.026,JADE)
 for i in 5:
  var y=1.57-.129*i
  _disk(Vector3(1.385,y,2.223),.039,.018,[BERRY,JADE,GOLD][i%3],true)
  _box(Vector3(1.57,y,2.218),.189,.022,.012,INK)
  _box(Vector3(1.718,y,2.218),.046,.022,.012,INK)
 _pendant(Vector3(-2.084,2.099,2.332),2.594,INK)
