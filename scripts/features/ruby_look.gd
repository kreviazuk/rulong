extends RefCounted
# Growth is measured from the soles to the crown; hair ornaments don't count.
# The original five-part rig and the head's local coordinates stay unchanged so
# the same walk, blink and speech animations work on the street and on stage.
const Builder=preload("res://scripts/features/decor_room.gd")
const HEIGHTS=[103,109,115,121,127,133,139,145,151]
const CROWN=1.723
const HIP=.507
const COLLAR=1.06
const HAIR="4b1511"
const LOCK="5c211b"
const CREAM="fff6d9"
const GOLD="ffb528"
# Blouse, skirt, sleeves, shoes, bow. Age four keeps the imported colours.
const OUTFITS={
 5:["ffac39","ed6146","fff3cc","d93d4a","e83b42"],
 6:["29b0a5","218497","fff4db","cf364f","ffa625"],
 7:["4c95e1","304b85","fff6e6","354a72","ec4663"],
 8:["bc7acc","813e98","fce0e6","793865","ff9e33"],
 9:["79b15a","28776d","fff9da","a34336","f2be3b"],
 10:["ed8545","803852","fff2ce","8e3f2e","23ac98"],
 11:["5587b1","293f66","daf2fe","274760","e33550"],
 12:["d13b55","293959","f8e9c9","b12945","ec284a"]}
static var _wardrobe={}
static var _pins={}

static func height(age:int)->int:
 return HEIGHTS[clampi(age,4,12)-4]

static func _scale(age:int)->float:
 return .79+.025*(clampi(age,4,12)-4)

static func local_height(age:int)->float:
 return CROWN*.79*height(age)/(HEIGHTS[0]*_scale(age))

# In mixed scenes Alex's cartoon rig is shorter than the portrait scale.
static func in_town(age:int)->float:
 return lerpf(1.,.874,(clampi(age,4,12)-4)/8.)

static func dress(_g,actor,age:int):
 if actor.id!=16:return
 age=clampi(age,4,12)
 actor.node.scale=Vector3.ONE*_scale(age)
 if actor.get("look_age")==age:return
 if not actor.has("look_parts"):
  var items=[]
  for pivot in actor.parts:
   var model=pivot.get_child(0)
   var view=model.find_children("*","MeshInstance3D",true,false)[0]
   items.append({"view":view,"original":view.mesh,"pivot":pivot.position})
  actor.look_parts=items
 var lift=local_height(age)-CROWN
 var leg=lift*.61
 var stretch=(lift-leg)/(COLLAR-HIP)
 if not _wardrobe.has(age):
  var meshes=[]
  for i in 5:
   var original=actor.look_parts[i].original
   meshes.append(original if age==4 else _garment(original,i,age,stretch,leg))
  _wardrobe[age]=meshes
 for i in 5:
  var item=actor.look_parts[i]
  var pivot=actor.parts[i]
  item.view.mesh=_wardrobe[age][i]
  if i==0:
   item.view.get_parent().position.y=lift
  else:
   var offset=item.pivot
   offset.y+=leg if i>=3 else lift-(COLLAR-offset.y)*stretch
   pivot.position=offset
   item.view.get_parent().position=-offset
 actor.look_age=age

static func pin(actor,tag:String):
 if actor.id!=16:return
 var body=actor.parts[0].get_child(0)
 var badge=body.get_node_or_null("InterestPin")
 if tag not in ["art","nature","science","kindness"]:
  if badge:badge.visible=false
  return
 if not _pins.has(tag):_pins[tag]=_make_pin(tag)
 if not badge:
  badge=MeshInstance3D.new()
  badge.name="InterestPin"
  badge.material_override=body.find_children("*","MeshInstance3D",true,false)[0].material_override
  body.add_child(badge)
 badge.mesh=_pins[tag]
 badge.visible=true

# Original swatches are the 8-bit linear colours of p16_*.glb. Only replace
# fabrics; the eye, skin and hair colours must match the four-year-old model.
static func _swatches(age):
 var c=OUTFITS[age]
 var shirt=Color(c[0])
 var skirt=Color(c[1])
 var sleeve=Color(c[2])
 var shoes=Color(c[3])
 var bow=Color(c[4])
 var dyes={
  0xf52430:shirt,0xa71b26:shirt.darkened(.16),0xf83e48:shirt.lightened(.27),
  0xdc1728:skirt,0xe43747:skirt.lightened(.40),0xe43544:skirt.lightened(.32),
  0xffd3a9:sleeve,0xb2947d:sleeve.darkened(.18),
  0x98040f:shoes,0x4a040d:shoes.darkened(.30),
  0xd3091b:bow,0xfa2a37:bow.lightened(.29)}
 for key in dyes:dyes[key]=dyes[key].srgb_to_linear()
 return dyes

static func _garment(original,i,age,stretch,leg):
 var arrays=original.surface_get_arrays(0)
 var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
 var dyes=_swatches(age)
 for j in points.size():
  var p=points[j]
  var key=colors[j].to_rgba32()>>8
  if dyes.has(key):colors[j]=dyes[key]
  if i==0:
   # The cross-body satchel replaces the nursery pinafore pocket.
   if age==12 and .62<p.y and p.y<.78 and key in [0xa71b26,0xf83e48,0xfff3d7,0xff7d0e]:p.z*=.29
   if p.y<COLLAR:p.y-=(COLLAR-p.y)*stretch
   else:p=_hair(p,key,age)
  elif i<3:
   # The upper arm and sleeve grow downwards around the original shoulder.
   p.y+=leg+(p.y-HIP)*stretch
  elif key==0xdc1728:
   p.y+=leg+(p.y-HIP)*stretch
  else:
   # Preserve the sole and shoe shape while lengthening the leg.
   p.y+=leg*clampf((p.y-.145)/(HIP-.145),0.,1.)
  points[j]=p
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_COLOR]=colors
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,original.surface_get_material(0))
 if i==0:
  var b=Builder.new()
  b._primitives()
  _style(b,age,stretch)
  var accessories=_bake(b)
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,accessories.surface_get_arrays(0))
  mesh.surface_set_material(1,accessories.surface_get_material(0))
 return mesh

static func _hair(p,key,age):
 # Identify the original twin tails by their ellipsoid, matching locks and
 # ties, never by a GLB index. Gather them into the hair under the new style.
 var side=signf(p.x)
 var center=Vector3(.292*side,1.392,-.091)
 if (key==0x2a0908 and absf(((p-center)/Vector3(.126,.143,.137)).length_squared()-1.)<.003) or (key==0x38100c and p.z<.03) or key==0xff7d0e:
  return Vector3(.188*side,1.412,-.096)+(p-center)*.16
 if age>=8 and key in [0xd3091b,0xfa2a37]:
  var bow=Vector3(.176,1.536,.248)
  return bow+(p-bow)*.68+Vector3(.001,0,-.013)
 return p

static func _bake(b):
 var mesh=b._mesh()
 b.camera.free()
 b.free()
 return mesh

static func _style(b,age,stretch):
 var accent=OUTFITS[age][4]
 var chest=.921-.139*stretch
 var waist=.602-.458*stretch
 match age:
  5:
   for s in [-1,1]:
    b.oval(.284*s,1.523,-.103,.131,.141,.131,HAIR)
    b.oval(.322*s,1.570,-.051,.086,.078,.081,LOCK)
    b.oval(.315*s,1.446,.026,.070,.039,.042,GOLD,18*s)
    b.oval(.078*s,chest,.128,.081,.054,.025,CREAM,21*s)
  6:
   for s in [-1,1]:
    _braid(b,s,1.387,-.058,3,accent)
    b.b(.115*s,.791-.269*stretch,.132,.034,.424*(1.+stretch),.033,"90442e",4*s,22*s)
    b.oval(.108*s,chest-.029,.158,.023,.021,.012,GOLD)
   b.oval(0,.754-.306*stretch,-.177,.191,.247,.118,"b9422d")
   b.b(0,.773-.287*stretch,-.245,.311,.211,.097,"e97235")
   b.b(0,.796-.264*stretch,-.298,.056,.041,.012,GOLD)
  7:
   _pony(b,1.569,.242,accent)
   for s in [-1,1]:
    b.b(.08*s,chest,.137,.043,.209,.019,CREAM,44*-s)
    b.oval(.053*s,chest-.074,.167,.069,.041,.021,accent,24*s)
   b.oval(0,chest-.077,.182,.031,.034,.020,GOLD)
  8:
   for s in [-1,1]:
    b.oval(.266*s,1.283,-.057,.113,.217,.157,HAIR,-10*s)
    b.oval(.25*s,1.179,-.116,.121,.098,.150,LOCK,17*s)
    b.oval(.066*s,waist,.165,.082,.050,.025,CREAM,22*s)
   b.oval(0,waist,.182,.032,.035,.018,GOLD)
  9:
   for s in [-1,1]:
    _braid(b,s,1.408,-.135,4,"ec5e47")
   _scarf(b,chest,"ffab26","d5552a")
  10:
   _braid(b,1,1.451,-.114,5,accent)
   for s in [-1,1]:
    b.oval(.055*s,chest,.151,.059,.049,.022,CREAM,19*s)
   for k in 3:
    b.oval(0,chest-.052-.047*k,.158,.014,.014,.012,GOLD)
   b.b(0,waist,.149,.307,.039,.03,"783022")
   b.b(0,waist,.17,.064,.049,.014,GOLD)
  11:
   for s in [-1,1]:
    b.oval(.211*s,1.206,-.201,.125,.330,.116,HAIR,-11*s,0,12)
    b.oval(.106*s,1.132,-.285,.151,.351,.111,LOCK,8*s,0,10)
    b.b(.079*s,chest,.127,.035,.21,.032,CREAM,-44*s)
   b.b(0,chest-.094,.158,.063,.131,.029,accent,-6)
   b.b(0,chest-.041,.166,.068,.064,.028,"e14d57",45)
  12:
   _pony(b,1.541,.370,accent)
   _scarf(b,chest,"ffdea2","f68b3d")
   b.b(-.044,.805-.255*stretch,.147,.041,.437*(1.+stretch),.032,"7a3827",24,0,-9)
   b.b(-.104,chest-.025,.16,.047,.035,.014,GOLD,24)
   b.b(.052,waist-.006,.195,.222,.183,.094,"a04930")
   b.b(.052,waist+.036,.241,.228,.099,.019,"d76a32")
   b.b(.052,waist,.259,.052,.048,.019,GOLD)

static func _braid(b,s,y,z,count,tie):
 b.oval(.298*s,y,z,.089,.101,.113,HAIR)
 for i in count:
  var r=.073-.006*i
  b.oval((.337+.013*(i%2))*s,y-.067-i*.076,z,r,.084,r,LOCK if i%2 else HAIR,26*s*(-1 if i%2 else 1))
 var end=y-.076*count-.039
 b.oval(.354*s,end-.042,z,.044,.071,.052,LOCK,23*s)
 b.oval(.351*s,end,z,.056,.029,.056,tie,-9*s)

static func _pony(b,y,length,tie):
 b.oval(0,y,-.275,.125,.116,.073,tie)
 b.oval(0,y-length+.055,-.411,.155,length,.145,HAIR,0,0,-14)
 b.oval(.058,y-length-.026,-.439,.114,length,.119,LOCK,8,0,-11)
 for s in [-1,1]:
  b.oval(.134*s,y,-.326,.086,.061,.055,tie,29*s)

static func _scarf(b,y,col,trim):
 b.oval(0,y+.060,0,.201,.069,.168,col)
 b.oval(.067,y-.046,.144,.036,.109,.033,col,19)
 b.oval(.096,y-.085,.151,.038,.017,.034,trim,19)
 b.oval(.042,y+.021,.145,.061,.046,.039,trim)

static func _make_pin(tag):
 var b=Builder.new()
 b._primitives()
 var x=-.232
 var y=1.489
 var z=.247
 match tag:
  "nature":
   for i in 5:
    var a=TAU*i/5.
    b.oval(x+.052*cos(a),y+.052*sin(a),z,.046,.036,.025,CREAM,72*i)
   b.oval(x,y,z+.024,.041,.041,.024,GOLD)
   b.oval(x-.055,y-.058,z-.019,.054,.029,.024,"78bd38",26)
  "kindness":
   b.b(x,y-.018,z,.109,.109,.036,"f32854",45)
   for s in [-1,1]:
    b.oval(x+.037*s,y+.02,z,.054,.052,.026,"f32854")
   b.oval(x-.041,y+.041,z+.020,.018,.009,.008,"ffbb96",32)
  "science":
   b.oval(x,y,z,.074,.074,.047,"2f94fa")
   b.oval(x,y,z+.039,.115,.019,.019,"ffd545",27)
   b.oval(x-.067,y+.066,z,.022,.022,.022,CREAM)
  "art":
   b.oval(x,y,z,.100,.073,.027,"ffbe68",22)
   var paints=["ff3567","25b48c","5675e5","66241d"]
   for i in 4:
    var a=TAU*i/4.+.92
    b.oval(x+.059*cos(a),y+.041*sin(a),z+.022,.022,.021,.01,paints[i])
 return _bake(b)
