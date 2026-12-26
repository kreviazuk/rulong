extends RefCounted

# One 1000 x 500 composition, with bleed for tablets and wide screens. Three
# cached layers let the sky twinkle and the water move behind the campers.
const BLOSSOM=[Color("ed85ac"),Color("59c9b5"),Color("f66b47"),Color("aaccec")]
const PINE=Color("0a132e")
const WARM=Color("ffcb74")
const PEARL=Color("fff2ba")
const BEACON=Vector2(639,296)
const MOON=Vector2(532,38)
const FIRE=Vector2(244,440)
var _sky
var _coast
var _camp
var _halo
var _site=-1
var _season=-1
var _points=PackedVector2Array()
var _colors=PackedColorArray()
var _indices=PackedInt32Array()
var _rng=RandomNumberGenerator.new()
var _twinkles=[]

func draw(g,site:int,season:int,t:float):
 if _site!=site or _season!=season:_paint(site,season)
 var ui=g.ui
 ui.draw_set_transform(g.origin)
 ui.draw_mesh(_sky,null)
 _shimmer(ui,t)
 ui.draw_mesh(_coast,null)
 _ripples(ui,t)
 ui.draw_mesh(_camp,null)
 _sparks(ui,t)
 ui.draw_set_transform(Vector2.ZERO)

func _paint(site,season):
 _site=site
 _season=clampi(season,0,3)
 _rng.seed=81739+site
 _twinkles.clear()
 _sky_gradient()
 _stars()
 _crescent()
 _sky=_layer()
 _islands()
 _bay()
 if _site==18:_lighthouse()
 else:_blossoms()
 _coast=_layer()
 _bank()
 _tent()
 _watchers()
 _flowers()
 _camp=_layer()
 if not _halo:
  var grad=Gradient.new()
  grad.offsets=PackedFloat32Array([0.,.15,.49,.79,1.])
  grad.colors=PackedColorArray([Color.WHITE,Color("ffffffbd"),Color("ffffff4a"),Color("ffffff0f"),Color("ffffff00")])
  _halo=GradientTexture2D.new()
  _halo.gradient=grad
  _halo.width=128
  _halo.height=128
  _halo.fill=GradientTexture2D.FILL_RADIAL
  _halo.fill_from=Vector2(.5,.5)
  _halo.fill_to=Vector2(1.,.5)

func _layer():
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=_points
 data[Mesh.ARRAY_COLOR]=_colors
 data[Mesh.ARRAY_INDEX]=_indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 _points=PackedVector2Array()
 _colors=PackedColorArray()
 _indices=PackedInt32Array()
 return mesh

func _tri(a,b,c,ink):
 var n=_points.size()
 _points.append_array([a,b,c])
 _colors.append_array([ink,ink,ink])
 _indices.append_array([n,n+1,n+2])

func _quad(a,b,c,d,ink,lower=null):
 if lower==null:lower=ink
 var n=_points.size()
 _points.append_array([a,b,c,d])
 _colors.append_array([ink,ink,lower,lower])
 _indices.append_array([n,n+1,n+2,n,n+2,n+3])

func _box(x,y,w,h,ink,lower=null):
 _quad(Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h),ink,lower)

func _line(a,b,w,ink,end=null):
 var d=a.direction_to(b).orthogonal()*(w*.5)
 _quad(a-d,a+d,b+d,b-d,ink,end)

func _oval(p,rx,ry,tone,edge=null,segments=12):
 if edge==null:edge=tone
 var n=_points.size()
 _points.append(p)
 _colors.append(tone)
 for i in segments:
  var a=TAU*i/segments
  _points.append(p+Vector2(cos(a)*rx,sin(a)*ry))
  _colors.append(edge)
  _indices.append_array([n,n+1+i,n+1+(i+1)%segments])

func _mist(p,rx,ry,tone):
 _oval(p,rx,ry,tone,Color(tone,0.),20)

func _shine(p,r,tone):
 _mist(p,r,r,tone)
 _mist(p,r*.49,r*.49,tone)
 _mist(p,r*.19,r*.19,tone.lightened(.19))

func _sky_gradient():
 var garden=_site==17
 var deep=Color("070e2c") if garden else Color("031331")
 var mid=Color("263573") if garden else Color("074369")
 var dusk=Color("f29aae") if garden else Color("75b7c4")
 var gas=Color("a687e4") if garden else Color("69aadb")
 var noise=FastNoiseLite.new()
 noise.seed=4205
 noise.frequency=.011
 noise.fractal_octaves=5
 noise.fractal_gain=.58
 # Use the same positions for stars, fine dust and the hazy galactic band.
 # The colour field only needs sampling once when the player changes shores.
 for j in 86:
  var y=j*6.-132.
  var h=clampf((y+98.)/466.,0.,1.)
  var grad=deep.lerp(mid,h*h).lerp(dusk,pow(h,8.5))
  if garden:grad=grad.lerp(Color("9e4b9e"),.42*exp(-pow((y-311.)/61.,2.)))
  for i in 205:
   var x=i*6.-112.
   var coarse=noise.get_noise_2d(x,y)
   var fine=noise.get_noise_2d(x*4.,y*4.)
   var dist=(x+1.42*y-435.+116.*coarse)/118.
   var density=exp(-dist*dist)*(.77+.51*coarse+.23*fine)
   var tone=grad.lerp(gas,.196*density*(1.-h*.32))
   tone=tone.lightened(maxf(0.,coarse+.4*fine)*.047)
   if not garden:
    # Thin folds of colour sweep over the headland, behind the smaller stars.
    var seam=124.+44.*sin(.009*x+.32)+21.*sin(.024*x)+coarse*6.
    var height=seam-y
    var fade=exp(-pow((x-361.)/366.,2.))*smoothstep(-14.,3.,height)
    var bands=.71+.14*sin(.08*x+.031*y)+.09*sin(.14*x)+.1*fine
    tone=tone.lerp(Color("3adeb6"),fade*bands*.37*exp(-maxf(height,0.)/62.))
   var n=_points.size()
   _points.append(Vector2(x,y))
   _colors.append(tone)
   if i and j:_indices.append_array([n-206,n-205,n,n-206,n,n-1])
 for i in 74:
  var x=_rng.randf_range(-98.,1100.)
  var y=_rng.randf_range(302.,366.)
  var w=_rng.randf_range(37.,144.)
  var ink=Color("ffccbd") if garden else Color("a4f7ee")
  _mist(Vector2(x,y),w,_rng.randf_range(1.,6.),Color(ink,.071))
  _mist(Vector2(x+.28*w,y+1.9),w*.67,1.4,Color(ink,.095))

func _stars():
 var tones=[Color("fff6ce"),Color("aadfff"),Color("d6b2f0"),Color("a6baff")]
 for i in 3550:
  var y=_rng.randf_range(-130.,351.)
  var dust=i>2200
  var x=435.-1.42*y+_rng.randfn(0.,61.) if dust else _rng.randf_range(-105.,1105.)
  var glint=_rng.randf()
  var r=.33+.94*pow(glint,5.)
  var strength=(.27+.63*glint)*(1.-.48*smoothstep(245.,348.,y))
  if dust:
   r*=.77
   strength*=.56
  var color=Color(tones[i%4],strength)
  var pos=Vector2(x,y)
  if glint>.925 and not dust:
   _mist(pos,r*3.4,r*3.4,Color(color,.29))
   if x<662. and y>=-60.:_twinkles.append(pos)
  _oval(pos,r,r,color,Color(color,.12),5)

func _crescent():
 _shine(MOON,84.,Color("ffe8a435"))
 _shine(MOON,37.,Color("ffde8354"))
 # Two circular arcs form the actual crescent, leaving the night sky visible.
 var start=acos(.316)
 for i in 48:
  var a=i/48.
  var b=(i+1)/48.
  var outer=start-.62
  var inside=PI-start-.62
  var cut=MOON+13.9*Vector2.from_angle(-.62)
  _quad(MOON+22.*Vector2.from_angle(outer+a*(TAU-2.*start)),MOON+22.*Vector2.from_angle(outer+b*(TAU-2.*start)),cut+22.*Vector2.from_angle(inside+b*2.*start),cut+22.*Vector2.from_angle(inside+a*2.*start),Color("fff8d0"),Color("ffe9a1"))
 for p in [Vector2(556,52),Vector2(505,26),Vector2(628,94),Vector2(290,43)]:
  _mist(p,8.,8.,Color("e3fcff70"))
  _oval(p,4.,.69,PEARL,Color("fffcdf00"),6)
  _oval(p,.69,5.,PEARL,Color("fffcdf00"),6)

func _shimmer(ui,t):
 for i in _twinkles.size():
  var a=.5+.5*sin(i*21.45+t*(1.81+.77*cos(i)))
  ui.draw_circle(_twinkles[i],.39+a*.48,Color(.74,.93,1.,.54*a),true,-1.,true)
 for i in 2:
  var u=fposmod(t+i*5.81+.32,11.2)
  if u>1.13:continue
  var p=Vector2(423.+201.*i,8.-26.*i)+Vector2(-169.,73.)*u
  var glow=sin(PI*u/1.13)
  for k in 12:
   var ink=Color(.77,.87,1.,.85*glow*(1.-k/12.))
   var at=p+Vector2(5.8,-2.5)*k
   ui.draw_line(at,at+Vector2(5.8,-2.5),ink,1.19,true)
  _light(ui,p,15.,Color(.81,.87,1.,.68*glow))

func _light(ui,p,r,ink):
 ui.draw_texture_rect(_halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,ink)

func _islands():
 var garden=_site==17
 for layer in 3:
  var ink=[Color("81518d"),Color("533975"),Color("272856")][layer] if garden else [Color("386887"),Color("255273"),Color("15315c")][layer]
  var prev=Vector2(-116,365)
  for i in 206:
   var x=-111.+6.*i
   var y=356.+layer*7.+4.*sin(.014*x+layer*3.)+1.5*cos(.057*x+layer)
   y-=24.*exp(-pow((x-42.+55.*layer)/86.,2.))
   y-=15.*exp(-pow((x-698.-34.*layer)/106.,2.))
   var tip=Vector2(x,y-_rng.randf_range(0.,2.35))
   _quad(prev,tip,Vector2(x,382),Vector2(prev.x,382),ink,ink.lightened(.084))
   if layer==2 and i%2 and (x<130. or x>481.):_pine(tip,3.+9.*_rng.randf(),ink)
   prev=tip
 for i in 46:
  var x=93.+_rng.randf_range(0.,690.)
  if x>267. and x<456.:continue
  var y=369.+2.77*sin(x*.029)
  _shine(Vector2(x,y),6.,Color("ffa56553"))
  _box(x,y,2.4,1.3,PEARL)

func _bay():
 var garden=_site==17
 var shimmer=Color("e491ac") if garden else Color("579aa7")
 var ripples=Color("614887") if garden else Color("1a5e89")
 _box(-115,375,1230,17,shimmer,ripples)
 _box(-115,392,1230,115,ripples,Color("101e43"))
 _box(-115,507,1230,135,Color("101e43"),Color("070f2b"))
 for i in 790:
  var x=_rng.randf_range(-114.,1116.)
  var y=376.+pow(_rng.randf(),1.62)*244.
  var f=(y-376.)/245.
  var r=_rng.randf_range(2.,14.)*(.65+f*2.)
  var color=Color("8ed8fa") if i%2 else Color("081636")
  _mist(Vector2(x,y),r,.7+f*2.4,Color(color,.235))
 _mist(Vector2(534,391),52.,16.,Color("ffddbc21"))
 for i in 66:
  var x=_rng.randf_range(419.,589.)
  var y=_rng.randf_range(377.,411.)
  _oval(Vector2(x,y),_rng.randf_range(1.,9.),.49,Color("ffdfb893"),Color("ffe4ab06"),6)

func _pine(p,h,ink):
 _line(p,p-Vector2(0,h),maxf(.61,h*.045),ink)
 for i in 10:
  var slope=(i+1)/11.
  var y=p.y-h+h*slope*.82
  for s in [-1.,1.]:
   var w=h*(.043+slope*_rng.randf_range(.122,.231))
   var tip=Vector2(p.x+s*w,y+h*.095)
   _tri(Vector2(p.x,y-.144*h),Vector2(p.x,y+.085*h),tip,ink)
   if h<32.:continue
   for k in 4:
    var u=(k+1)/5.
    var out=Vector2(p.x+s*w*u,lerpf(y-.124*h,tip.y,u))
    _tri(out+Vector2(-.064*h*s,0),out+Vector2(0,-.031*h),out+Vector2(.049*h*s,.099*h),ink)

func _lighthouse():
 # The striped headland and lamp are deliberately beyond the star targets.
 var x=BEACON.x
 _oval(Vector2(x+21,375),68.,22.,Color("111a3c"),null,27)
 for i in 11:
  var p=Vector2(x-27.+6.*i,372.+3.1*sin(2.7*i))
  _oval(p,14.,6.,Color("101732"))
  if absf(p.x-x)>12.:_pine(p-Vector2(0,10),6.+14.*_rng.randf(),Color("171f43"))
 _box(x-19,347,36,14,Color("eead8f"),Color("554670"))
 _tri(Vector2(x-23,347),Vector2(x-7,338),Vector2(x+12,347),Color("b34b52"))
 _box(x-16,350,4.,5.,PEARL)
 for i in 5:
  var y=304.+11.*i
  var w=7.+i*1.22
  var col=Color("ffd8bd") if i%2==0 else Color("ea6855")
  _quad(Vector2(x-w,y),Vector2(x+w,y),Vector2(x+w+1.22,y+11.),Vector2(x-w-1.22,y+11.),col,col.darkened(.19))
  _quad(Vector2(x+2,y),Vector2(x+w,y),Vector2(x+w+1.22,y+11.),Vector2(x+2,y+11.),Color("161c4884"))
  if i%2==0:_oval(Vector2(x-1,y+4.5),1.62,2.1,Color("252142"))
 _box(x-12,301,24,4,PINE)
 _box(x-7,290,14,11,Color("ffb339"),PEARL)
 _tri(Vector2(x-10,290),Vector2(x+10,290),Vector2(x,281),Color("b13548"))
 _box(x-1,277,2,6,PINE)
 _oval(Vector2(x,277),2.,2.,WARM)
 for i in [-1,1]:
  _box(x+6*i-1,289,2,13,PINE)
  _box(x+11*i-1,296,1.3,7,PINE)
 _box(x-12,296,24,1,PINE)
 _shine(BEACON,28.,Color("ffac344a"))
 _shine(BEACON,11.,Color("fff6ab97"))

func _blossoms():
 var flower=BLOSSOM[_season]
 var root=Vector2(660,362)
 _oval(Vector2(682,376),93.,18.,Color("201b41"),null,24)
 for i in 11:
  var x=605.+8.*i
  _oval(Vector2(x,372.+3.6*sin(i*4.)),12.,10.,Color("2d2351"))
 _line(root+Vector2.DOWN*8.,root-Vector2(7,37),9.,Color("301e40"))
 for i in 7:
  var bough=root+Vector2(-6.,-24.)
  var to=Vector2(609.+i*14.,329.-33.*sin(PI*i/6.))
  _line(bough,to,3.,Color("321934"))
  _line(bough+Vector2.UP*5.,to+Vector2(4,-6),1.4,Color("381d3d"))
  for j in 11:
   var p=to+Vector2(_rng.randf_range(-12.,12.),_rng.randf_range(-9.,7.))
   _oval(p,11.,9.,Color("382453").lerp(flower,.11))
   _oval(p+Vector2(-3,-5),9.,7.,Color("382453").lerp(flower,.48))
   for k in 4:
    _oval(p+Vector2(_rng.randf_range(-9.,0.),_rng.randf_range(-12.,-7.)),1.8,1.59,Color(flower,.81),null,6)
 for i in 7:
  var x=612.+12.*i
  var y=346.+6.*sin(i*.53)
  _line(Vector2(x,y-21.),Vector2(x,y),.85,Color("392146"))
  _oval(Vector2(x,y),2.5,3.8,Color("ffb55a"))
  _shine(Vector2(x,y),15.,Color("ff905764"))
  _oval(Vector2(x,y),1.3,2.8,PEARL)

func _ripples(ui,t):
 if _site==18:
  var aim=.09+.17*sin(t*.73)
  var a=BEACON-Vector2.from_angle(aim-.08)*148.
  var b=BEACON-Vector2.from_angle(aim+.08)*148.
  ui.draw_polygon(PackedVector2Array([BEACON,a,b]),PackedColorArray([Color("fff3ae56"),Color("fff6c500"),Color("fff6c500")]))
  _light(ui,BEACON,24.+6.*sin(t*.73),Color("ffbd6f85"))
 else:
  for i in 13:
   var u=fposmod(t*.196+i*.397,1.)
   var at=Vector2(650.+31.*cos(73.*i)-48.*u+11.*sin(u*TAU),314.+65.*u)
   ui.draw_line(at,at+Vector2(2.5,1.28*sin(6.*u)),Color(BLOSSOM[_season],.75*sin(PI*u)),1.49,true)
 for i in 95:
  var v=fposmod(.52*t+7.37*i,PI)
  var d=fposmod(i*47.13,89.)/89.
  var source=532. if i%3 else 639.
  var x=source+(.8+61.*d)*sin(i*23.43)+4.*sin(v)
  var p=Vector2(x,377.+93.*d*d+sin(v)*1.68)
  var tint=Color("f8debf") if source==532. else WARM
  var w=1.+(4.+6.*d)*sin(v)
  ui.draw_line(p-Vector2(w,0),p+Vector2(w,0),Color(tint,.82*(1.-d)*sin(v)),1.+.88*d,true)

func _beach(x):
 return 427.+.049*x+.00052*maxf(0.,x-320.)*maxf(0.,x-320.)+2.*sin(x*.049)+2.*cos(x*.134)

func _bank():
 for i in 123:
  var x=i*10.-115.
  var a=Vector2(x,_beach(x))
  var b=Vector2(x+10,_beach(x+10.))
  _line(a-Vector2(0,3),b-Vector2(0,3),2.4,Color("a6e0fa77"))
  _quad(a,b,Vector2(x+10.,641),Vector2(x,641),Color("433356"),PINE)
 _mist(Vector2(199,452),237.,47.,Color("ea71444d"))
 for i in 148:
  var x=_rng.randf_range(-108.,628.)
  var y=_beach(x)+4.+_rng.randf_range(0.,119.)
  var width=_rng.randf_range(1.9,11.)
  _oval(Vector2(x,y),width,width*.23,Color("dea3593c") if i%4==0 else Color("171b398d"),null,6)
 for i in 10:
  var x=-108.+22.*i
  var p=Vector2(x,424.+i*.67)
  _pine(p,173.-11.*i+39.*sin(i*3.88),Color("20234b"))
 for i in 7:
  var x=-108.+24.*i
  _pine(Vector2(x,457),257.-.54*x+49.*cos(i*1.842),PINE)
 _pine(Vector2(55,438),116.,Color("131830"))
 _oval(Vector2(107,448),112.,29.,Color("151635"))
 for i in 40:
  var x=-105.+4.85*i
  _oval(Vector2(x,430.+11.*cos(i*2.)),10.,11.,Color("111830"))
 for i in 9:
  var x=652.+14.*i
  _oval(Vector2(x,522.),44.,36.+22.*sin(i*7.01),PINE)
  _pine(Vector2(x+12.,509.),86.+78.*sin(i*.72),PINE)
 _box(759,490,364,146,PINE)

func _tent():
 # Canvas panels, rolled flap, doorway and a striped sleeping mat.
 var peak=Vector2(148,363)
 var left=Vector2(91,451)
 var right=Vector2(202,445)
 _quad(Vector2(44,436),Vector2(93,368),peak,left,Color("bd5340"),Color("772849"))
 _tri(peak,left,right,Color("f79436"))
 _tri(peak,Vector2(110,448),Vector2(183,445),Color("ffcd52"))
 _tri(Vector2(148,381),Vector2(120,448),Vector2(174,445),Color("9d4132"))
 _tri(Vector2(148,381),Vector2(117,439),Vector2(165,437),Color("ffad37"))
 _shine(Vector2(143,424),42.,Color("ffdf725f"))
 _quad(Vector2(120,442),Vector2(168,440),Vector2(177,445),Vector2(111,449),Color("ec5540"))
 for i in 4:
  var p=Vector2(122.+11.*i,442.-.38*i)
  _line(p,p+Vector2(-4,5),2.7,Color("ffdb74"))
 for s in [-1.,1.]:
  _line(peak-Vector2(4*s,6),Vector2(148.+s*55.,448.),3.3,Color("622541"))
  _line(peak,Vector2(148.+s*53.,446.),1.73,Color("ffa548"))
  _line(Vector2(148.+s*35.,416.),Vector2(148.+s*75.,450.),1.,Color("efab5f"))
  _line(Vector2(148.+s*76.,452.),Vector2(148.+s*76.,443.),2.4,Color("70293b"))
  _line(Vector2(148.,375.),Vector2(148.+s*33.,443.),5.4,Color("ffbd46"))
  _line(Vector2(148.+s*19.,418.),Vector2(148.+s*32.,412.),3.5,Color("be4a39"))
 _line(Vector2(94,368),peak,2.,Color("ffb442"))
 _line(Vector2(67,442),Vector2(119,366),1.,Color("ff8f555f"))
 _line(Vector2(35,298),Vector2(35,432),3.,PINE)
 _line(Vector2(284,353),Vector2(284,438),2.7,Color("3a2339"))
 for i in 22:
  var a=i/22.
  var b=(i+1)/22.
  var p=Vector2(35.+249.*a,317.+39.*a+28.*sin(PI*a))
  var q=Vector2(35.+249.*b,317.+39.*b+28.*sin(PI*b))
  if i<10:
   p.x=35.+113.18*pow(a*2.2,1.45)
   q.x=35.+113.18*pow(b*2.2,1.45)
  _line(p,q,1.33,Color("211929"))
  if i%2:
   var bulb=p+Vector2(0,5)
   _line(p,bulb,1.4,PINE)
   _shine(bulb,16.,Color("ff9b343a"))
   _oval(bulb,2.9,3.36,Color("ff9f31"))
   _oval(bulb,2.12,2.6,Color("fff6ae"))
 # Travel cases, rolled bedding and a lantern.
 _box(53,435,33,21,Color("257070"),Color("154159"))
 _box(52,433,35,4,Color("fbe390"))
 for i in [57,78]:_box(i,433,3,23,Color("122040"))
 _oval(Vector2(75,432),8.,7.,Color("643346"))
 _box(53,425,22,13,Color("e06239"),Color("923541"))
 _oval(Vector2(75,431),6.,6.,Color("f28c59"))
 _oval(Vector2(75,431),3.,3.,Color("86324a"))
 _box(194,447,16,9,Color("793642"))
 _box(198,433,9,15,Color("ffd355"))
 _box(197,432,11,3,PINE)
 _box(199,430,7,2,PINE)
 _shine(Vector2(202,440),34.,Color("ffad3553"))
 _box(200,436,5,9,PEARL)

func _watchers():
 _oval(FIRE+Vector2.DOWN*5.,49.,11.,Color("2c1c37"))
 _mist(FIRE+Vector2.DOWN*6.,92.,14.,Color("f6884968"))
 for s in [-1.,1.]:
  _line(FIRE+Vector2(19*s,-6),FIRE-Vector2(19*s,-7),7.,Color("552236"))
  _oval(FIRE+Vector2(s*19,7),4.,4.,Color("8e4536"))
  _oval(FIRE+Vector2(s*19,7),2.,2.,Color("d27036"))
 for i in 8:
  var angle=i*.45
  _oval(FIRE+Vector2(24.*cos(angle),4.+7.*sin(angle)),4.9,3.6,Color("5c3c4a"))
 _oval(Vector2(341,466),74.,7.,Color("211932"))
 _box(290,444,100,19,Color("9a5940"),Color("4c263c"))
 _oval(Vector2(290,453),5.,9.5,Color("c28056"))
 _oval(Vector2(291,453),3.3,6.2,Color("693941"))
 _line(Vector2(294,446),Vector2(388,446),1.7,Color("ed9c60"))
 for i in 2:
  var x=321.+40.*i
  var jacket=Color("ec872b") if i==0 else Color("2a959c")
  var dark=Color("231933")
  for s in [-1.,1.]:
   _oval(Vector2(x+s*8,446),7.,4.,dark)
   _line(Vector2(x+s*9,425),Vector2(x+s*16.,441),7.7,jacket.darkened(.25))
   _oval(Vector2(x+s*16,443),3.8,3.4,Color("a35043"))
  _oval(Vector2(x,434),14.8,13.8,jacket.darkened(.24))
  _oval(Vector2(x-3,433),12.8,13.3,jacket)
  _oval(Vector2(x,424),16.,6.7,jacket.lightened(.15))
  _oval(Vector2(x-1,407),19.8,18.6,Color("fa9a4f"))
  _oval(Vector2(x+1,407),19.2,18.2,dark)
  for k in 8:
   var a=k*.448-.06
   _oval(Vector2(x+14.*cos(a),409.-14.*sin(a)),5.7,5.2,Color("24213f") if not i else Color("5e283f"))
  if i==0:
   _oval(Vector2(x+3,410),16.,15.4,Color("201b37"))
   _oval(Vector2(x-9,397),3.6,2.1,Color("69404c"))
   _oval(Vector2(x-14,403),1.8,1.4,Color("ec844e"))
  else:
   _oval(Vector2(x+2,411),17.,15.,Color("53243b"))
   _oval(Vector2(x+16,418),7.9,10.,Color("5a253b"))
   _oval(Vector2(x+13,411),4.2,2.4,Color("f09545"))
   _oval(Vector2(x,393),19.8,8.7,Color("ba4558"))
   _oval(Vector2(x-3,391),16.3,6.9,Color("e55a53"))
   _oval(Vector2(x+2,383),2.,3.2,Color("fb905d"))

func _flowers():
 # Several staggered silhouettes continue down into the extra tablet area.
 for row in 3:
  var ink=[Color("171935"),Color("11132e"),Color("070f24")][row]
  for i in 143:
   var x=-113.+8.*i
   var y=478.+row*48.-42.*exp(-.00019*x*x)+50.*sin(.006*x-1.25)+18.*sin(.031*x)
   y=maxf(y,471.+row*31.-.00066*(x-241.)*(x-241.))
   if x>403. and x<606.:y+=64.*sin(PI*(x-403.)/203.)
   var p=Vector2(x,y)
   _box(x,y,9.,maxf(2.,640.-y),ink)
   _oval(p,13.,8.,ink,null,7)
   for k in 3:
    var tip=p+Vector2(_rng.randf_range(-14.,14.),-_rng.randf_range(5.,24.))
    _tri(p+Vector2(-3,7),p+Vector2(4,6),tip,ink)
    if i%3==k and row<2:
     var flower=BLOSSOM[_season].darkened(.33+.24*row)
     for j in 4:
      _oval(tip+2.*Vector2.from_angle(j*PI*.5),1.8,1.6,flower,null,5)
     _oval(tip,1.18,1.12,WARM,null,6)

func _sparks(ui,t):
 var flicker=1.+.056*sin(t*12.)+.073*cos(t*6.18)
 _light(ui,FIRE-Vector2(0,10),64.*flicker,Color("ff6b27ae"))
 for i in 4:
  var x=FIRE.x+8.*sin(i*2.2)
  var h=(26.+8.*cos(i*1.8+t*9.54))*(1.-.121*i)
  var tip=Vector2(x+4.*sin(9.*t+i)+3.,FIRE.y-h)
  var base=Vector2(x,FIRE.y)
  var col=Color("ff741c") if i<2 else Color("ffc22d")
  var half=Vector2(6.8-.63*i,0)
  ui.draw_colored_polygon(PackedVector2Array([base-half,tip,base+half]),col)
  ui.draw_circle(base-Vector2(0,2),half.x,col,true,-1,true)
 ui.draw_circle(FIRE-Vector2(0,2),5.7,PEARL,true,-1,true)
 for i in 13:
  var lift=fposmod(.62*t+.149*i,1.)
  var p=FIRE+Vector2((4.+12.*lift)*sin(8.*lift+i*42.),-9.-lift*47.)
  ui.draw_circle(p,1.48-lift,Color(WARM,1.-lift),true,-1,true)
 for i in 22:
  var p=Vector2(16.+i*27.+9.*cos(.92*t+i),448.+41.*sin(21.*i)+12.*sin(t*1.56+i))
  var strength=.5+.5*sin(t*1.12+i*4.37)
  _light(ui,p,6.8,Color(WARM,.42*strength))
  ui.draw_circle(p,1.5,Color(PEARL,strength),true,-1,true)
