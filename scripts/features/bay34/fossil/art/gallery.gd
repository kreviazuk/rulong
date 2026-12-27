extends "res://scripts/features/bay34/fossil/art/figure.gd"

# Static joinery and props are batched once per activity. The sand relief
# and its cast shadows are instanced eight times, with individual rotations.
const FACE=preload("res://assets/maple.ttf")
const TOOLS=["brush","tap","pick"]
const BED=["e1b779","deaf74","f9cf88","f0c481","bc8856"]
const WALNUT="5f3831"
const TEAL="204f56"
var terrain=[]
var instruments=[]
var table
var felt
var room
var stand
var plaque
var species_labels=[]
var caption=""
var loupe
var pedestal
var sparkle
var selection
var bulb
var caster
var ghost
var lit
var cue

func pack(parent,title,mesh=null,cast=true):
 var node=MeshInstance3D.new()
 node.mesh=_mesh() if mesh==null else mesh
 node.name=title
 if not cast:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

func _finish(col,emission=0.):
 var paint=StandardMaterial3D.new()
 paint.albedo_color=Color(col)
 paint.roughness=.68
 if emission>0:
  paint.emission_enabled=true
  paint.emission=Color(col)
  paint.emission_energy_multiplier=emission
 return paint

func furnish():
 ghost=_finish("346067",.12)
 lit=_finish("9cffee",.4)
 cue=_finish("ffda70",.65)
 _bed()
 _tools()
 _hall()
 _stand()
 _lenses()

func _lenses():
 # A jeweller's turntable for the part being rotated.
 disk(Vector3.ZERO,1.,.075,WALNUT,90.)
 disk(Vector3(0,0,.04),.979,.05,BRASS,90.)
 disk(Vector3(0,0,.072),.928,.021,INK,90.)
 disk(Vector3(0,0,.084),.813,.015,TEAL,90.)
 for i in 36:
  var t=i*TAU/36.
  b(.869*sin(t),.869*cos(t),.097,.017,.103 if i%9==0 else .046,.018,BRASS,-10*i)
 for s in SIDES:oval(0,s*.848,.112,.038,.038,.024,WHITE)
 loupe=pack(camera,"OrientationDial",null,false)
 disk(Vector3(0,-.275,0),4.6,.55,WALNUT)
 disk(Vector3(0,-.14,0),4.67,.083,BRASS)
 disk(Vector3(0,-.06,0),4.42,.167,JADE)
 egg(Vector3(0,.032,0),Vector3(2.83,.021,.85),INK)
 for i in 23:
  var a=TAU*i/23.
  oval(4.2*cos(a),.049,4.2*sin(a),.109,.031,.109,BRASS)
 pedestal=pack(camera,"LivingStudy",null,false)
 for i in 4:
  var a=i*PI*.5
  oval(.11*cos(a),0.,.11*sin(a),.142,.029,.041,WHITE,0,-90*i)
 sparkle=pack(self,"Clean",null,false)
 sparkle.material_override=cue
 disk(Vector3.ZERO,.981,.044,BRASS)
 disk(Vector3(0,.025,0),.927,.03,TEAL)
 selection=pack(self,"Selected",null,false)

func _bed():
 # Polished workbench, inset ruler, brass-bound field frame.
 for i in 21:
  var z=(i-10)*.589
  b(0,-.3,z,14.,.19,.58,["8e5035","a25c3c","834735","955338"][i%4])
  for j in 9:
   b(6.*cos(i*88+j*37),-.199,z+.243*sin(i*44.+j*74.),.99+.3*sin(j),.003,.013,WALNUT)
 b(0,-.137,0,9.25,.256,4.82,WALNUT)
 b(0,-.002,0,8.91,.102,4.36,BED[1])
 for s in SIDES:
  b(0,.086,2.258*s,9.25,.311,.221,WOOD)
  b(0,.221,2.232*s,9.25,.059,.117,OAK)
  b(0,.223,2.144*s,8.94,.051,.039,WALNUT)
  b(4.527*s,.088,0,.237,.32,4.62,WOOD)
  b(4.52*s,.222,0,.14,.07,4.61,OAK)
  for i in 90:
   b((i-44.5)*.099,.254,2.23*s,.013,.012,.103 if i%5==0 else .046,WALNUT)
  for k in SIDES:
   b(4.332*k,.255,2.243*s,.599,.059,.225,BRASS)
   b(4.509*k,.255,2.02*s,.245,.059,.527,BRASS)
   for loc in [Vector2(4.511,1.864),Vector2(4.159,2.243),Vector2(4.511,2.243)]:
    tube(loc.x*k,.296,loc.y*s,.042,.019,WALNUT)
    b(loc.x*k,.309,loc.y*s,.011,.009,.058,BRASS,0,36)
 for i in 332:
  var x=4.397*sin(i*7.045)
  var z=2.106*cos(i*4.63)
  oval(x,.049,z,.032,.013,.023,BED[i%5])
 table=pack(self,"FieldCase")
 b(0,.066,0,8.861,.047,4.27,TEAL)
 for s in SIDES:
  b(0,.087,0.,8.83,.038,.044,BRASS)
  b(2.21*s,.087,0,.044,.038,4.25,BRASS)
  for i in 4:
   var x=(i-1.5)*2.207
   disk(Vector3(x,.088,1.044*s),.933,.014,"163e46")
   for j in 4:
    var t=j*PI*.5+PI*.25
    tube(x+1.198*cos(t),.102,1.044*s+1.118*sin(t),.036,.018,BRASS)
 b(0,.087,0,.044,.038,4.25,BRASS)
 felt=pack(self,"ClassificationBox")
 for variant in 4:
  for n in 6:
   _relief(n,variant)
   terrain.append(_mesh())

func _relief(n,variant):
 var rng=RandomNumberGenerator.new()
 rng.seed=15+variant
 var slices=44
 for k in 10:
  var u=k/9.
  var r=.008+.993*u
  var start=vertices.size()
  for j in slices:
   var t=TAU*j/slices
   var a=t+.027*sin(3*t+u)
   var dx=cos(a)
   var dz=sin(a)
   var shape=1.+.109*sin(t*3.+variant*3.1)+.05*cos(t*5.+u)+.063*cos(t*8.-variant)+.067*sin(t+2.*variant)
   var noise=.044*(sin(t*4.+u*3.21)+.72*cos(t*5.+variant))+rng.randf_range(-.018,.018)
   var basin=exp(-pow((u-.831)*8.,2))
   var mound=.393*(1.-pow(u,1.32+.272*variant))
   var h=mound if n==0 else (mound*.59 if n==1 else basin*.106+.026)
   h=(h+noise*u)*clampf((1.-u)*6.,0.,1.)+.047
   var normal=(.61*u if n<2 else basin*(u-.831)*9.)
   var rgb=Color(BED[rng.randi_range(0,4)]).lerp(Color(BED[variant]),.67)
   if n>=2:rgb=rgb.lerp(Color("c88149"),.64*(1.-u)+.24*basin)
   vertices.append(Vector3(r*dx*shape,h,r*dz*shape))
   colors.append(rgb.lerp(rgb.srgb_to_linear(),.55).darkened(.06))
   normals.append(Vector3(dx*normal+.109*sin(a*5.+variant),1.,dz*normal+.1*cos(a*4.+variant)).normalized())
   if k>0:
    var q=start+j
    var d=start+(j+1)%slices
    indices.append_array(PackedInt32Array([q-slices,q,d-slices,d-slices,q,d]))
 for i in 58:
  var a=rng.randf()*TAU
  var r=.198+.822*sqrt(rng.randf())
  var x=cos(a)*r
  var z=sin(a)*r
  var y=.053+((1.-pow(r,1.32+.272*variant))*(.394 if n==0 else .231) if n<2 else .026+.103*exp(-pow((r-.83)*8.,2)))
  var size=.011+.052*pow(rng.randf(),5.)
  oval(x,y,z,size*1.19,size*.66,size*.782,BED[i%5] if i%7 else "ab6d47",17.,i*36)
 if n==2:
  for j in 7:
   var a=j*TAU/7.
   oval(.348*sin(a),.156,.348*cos(a),.22,.132,.323,["b87143","bc7a50","cd8650"][j%3],8.,rad_to_deg(a))
 if n==1 or n==3:
  for line in 6:
   var prev
   for j in 11:
    var x=-.493+j*.093
    var z=(line-2.5)*.071+.393*x*x
    var y=.083+(.245*(1.-pow(Vector2(x,z).length(),1.32+.272*variant)) if n==1 else .023)
    var cur=Vector3(x,y,z+.043*sin(line*1.05+variant))
    if prev!=null:rod(prev,cur,.016,"d89953" if line%2 else "ffe5a5")
    prev=cur
 if n==0:
  for k in (3+variant):
   var x=(k-(2.+variant)*.5)*.085
   var y=.412-.21*x*x
   oval(x,y,.041*sin(k+.493),.064,.067,.086,"d39e61" if k%2 else "e4b986",25.,23.*variant)

func _tools():
 # All three contact surfaces sit on the local origin.
 var p=Vector3(.222,.392,.034)
 var d=Vector3(.54,.91,.085)
 rod(p,d,.071,WALNUT)
 egg(d,Vector3(.091,.111,.086),WOOD,-23.)
 rod(p*.42,p,.115,BRASS,3)
 rod(p*.498,p*.55,.118,IVORY)
 for j in 12:
  var tip=Vector3((j-5.5)*.035,.003,.026*sin(j))
  rod(tip,p*.46+tip*.52,.026,["ffd288","d18541","fff0c3"][j%3],3)
 instruments.append(pack(self,"FanBrush"))
 rod(Vector3(0,.19,0),Vector3(.752,.914,.1),.086,WOOD)
 rod(Vector3(.452,.63,.062),Vector3(.762,.923,.1),.094,TEAL)
 rod(Vector3(.397,.579,.053),Vector3(.458,.637,.064),.098,BRASS)
 tube(0,.224,0,.156,.433,"647680")
 tube(0,.041,0,.172,.082,"c1d1d4")
 tube(0,.432,0,.164,.061,INK)
 instruments.append(pack(self,"Mallet"))
 for s in SIDES:
  var pinch=Vector3(.15*s,.436,.04)
  var end=Vector3(.348,.93,.08)
  rod(Vector3(.093*s,0,0),pinch,.031,"d9e8f2")
  rod(pinch,end,.035,"769392")
  rod(end.lerp(pinch,.71),end.lerp(pinch,.28),.05,JADE)
  oval(.093*s,.035,0,.049,.067,.048,BRASS)
 instruments.append(pack(self,"Forceps"))

func _hall():
 # The visitor stays by the same reading-room wall as the case revolves.
 # Keep the foreground free for the smaller moving reconstruction.
 b(0,-.871,5.,23.,.1,32.,WALNUT)
 for i in 15:
  var x=(i-7)*1.32
  b(x,-.825,5.,1.306,.071,30.,["7f4732","905433","764535"][i%3])
 b(0,2.9,-9.87,20.,8.,.282,"16414b")
 b(0,-.565,-9.68,20.,.536,.22,"503334")
 for y in [-.32,-.265,2.729]:
  b(0,y,-9.512,20.,.038,.118,BRASS)
 for i in range(-4,5):
  var x=i*2.035
  b(x,1.185,-9.691,1.919,2.783,.093,TEAL)
  b(x,1.185,-9.617,1.758,2.628,.092,"173c47")
  b(x,1.185,-9.57,1.706,2.565,.051,"24515b")
  tube(x+1.018,2.32,-9.431,.092,6.23,WALNUT)
  for y in [-.22,2.64]:tube(x+1.018,y,-9.431,.127,.166,BRASS)
  if abs(i)==2:
   for j in 5:
    var y=-.159+j*.558
    b(x,y,-9.394,1.721,.069,.487,"76452e")
    for k in 8:
     var h=.332+.104*sin(j*7.+k*5.)
     var xx=x+.183*(k-3.5)
     b(xx,y+h*.5,-9.326,.16,h,.281,[TEAL,WALNUT,"864c39","42645b"][k%4])
     b(xx,y+.124,-9.175,.142,.021,.018,"b7834e")
  if abs(i)==1:
   var lamp_x=x*1.475
   tube(lamp_x,2.781,-7.9,.023,2.062,WALNUT)
   tapered(lamp_x,2.012,-7.9,.254,.228,"ad7143")
   tube(lamp_x,1.903,-7.9,.262,.029,BRASS)
   tube(lamp_x,1.577,-7.9,.065,.047,BRASS)
  if abs(i)==3:_palm(x*.866,-6.294)
 room=pack(self,"ReadingRoom",null,false)
 for s in SIDES:
  egg(Vector3(3.002*s,1.765,-7.9),Vector3(.148,.177,.148),BUTTER)
 bulb=pack(self,"AmberPendants",null,false)
 bulb.material_override=_finish("ffcf7c",.926)
 for sign_x in SIDES:
  var halo=OmniLight3D.new()
  halo.position=Vector3(3.002*sign_x,1.756,-7.9)
  halo.omni_range=3.114
  halo.omni_attenuation=.623
  halo.light_color=Color("ffab65")
  halo.light_energy=1.87
  room.add_child(halo)

func _palm(x,z):
 tapered(x,-.389,z,.503,.866,"ad5d38")
 tube(x,.002,z,.427,.133,OAK)
 tube(x,.068,z,.371,.023,WALNUT)
 for i in 12:
  var t=i*2.4
  var r=.49+.22*cos(i*3.)
  var p=Vector3(x+r*sin(t),.47+.231*sin(i*8.),z+r*cos(t))
  var root=Vector3(x,0,z)
  rod(root,p,.021,"355237")
  oval(p.x,p.y,p.z,.161,.485,.099,["398167","548747","397353"][i%3],0.,rad_to_deg(t),42.)

func _stand():
 # Fluted casework with brass trim and a low glazing lip. Two posts tie
 # the backbone into the stand, while the fore and hind feet rest on it.
 b(0,-.431,0,8.86,.781,2.728,WALNUT)
 b(0,-.275,0,8.97,.324,2.799,TEAL)
 b(0,-.058,0,8.94,.093,2.822,BRASS)
 b(0,-.021,0,8.799,.044,2.747,"245056")
 b(0,-.568,0,8.993,.067,2.801,OAK)
 for s in SIDES:
  for i in range(-26,27):b(.164*i,-.278,s*1.402,.038,.292,.021,"133939")
  for k in SIDES:
   var x=4.423*s
   var z=1.369*k
   tube(x,-.074,z,.087,1.124,OAK)
   tube(x,.438,z,.117,.096,BRASS)
   oval(x,.533,z,.094,.098,.094,CHALK)
  b(0,.427,1.368*s,8.81,.039,.043,BRASS)
  b(4.41*s,.427,0,.043,.039,2.71,BRASS)
  var xpost=1.17*s
  tube(xpost,.841,0,.031,1.677,"77513d")
  tube(xpost,1.704,0,.061,.323,BRASS)
  tube(xpost,.053,0,.114,.098,OAK)
  for x in [-1.61,.68]:
   oval(x,.011,s*.441,.511,.012,.234,"162e36")
 stand=pack(self,"Mount")
 for s in SIDES:
  b(0,.223,1.369*s,8.78,.389,.017,WHITE)
  b(4.41*s,.223,0,.017,.389,2.706,WHITE)
 var glass=pack(stand,"Glass",null,false)
 var pane=_finish("abefea")
 pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 pane.albedo_color=Color(.61,.83,.89,.108)
 pane.roughness=.14
 glass.material_override=pane
 for s in SIDES:
  b(0,-.079,s*1.493,2.158,.571,.082,BRASS,0.,0.,-19.*s)
  b(0,-.063,s*1.535,2.064,.454,.044,INK,0.,0.,-19.*s)
  for k in SIDES:
   oval(k*.936,-.053,s*1.574,.037,.039,.039,CHALK)
 plaque=pack(self,"SpecimenBadge")
 for s in SIDES:
  var label=Label3D.new()
  label.font=FACE
  label.font_size=64
  label.outline_size=0
  label.modulate=Color("ffedbb")
  label.shaded=false
  label.double_sided=false
  label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  label.position=Vector3(0,-.05,s*1.573)
  label.rotation_degrees=Vector3(-19.,180. if s<0 else 0.,0.)
  plaque.add_child(label)
  species_labels.append(label)

func inscribe(text):
 if text==caption:return
 caption=text
 var width=FACE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x
 for label in species_labels:
  label.pixel_size=1.661/maxf(width,1.)
  label.text=text
