extends RefCounted
const Builder=preload("res://scripts/features/decor_room.gd")
const LABELS=["Travel Outfit","Hair","Hair color","Accessories"]
const CHOICES=[["Sunlight","Coast","Pine","Cherry","Wisteria","Night Sail"],["Windswept","Short","Curls","High ponytail"],["Blue-black","Chestnut","Flaxen","Mist gray"],["None","Round glasses","Headphones","Scarf","Shades"]]
# Shirt, sleeves, shorts, pack, shoes. Keep every palette on the original rig.
const PALETTES=[
 ["ffb421","ffb421","365775","188c86","fdf7e1"],
 ["2081bd","ecf9ff","274276","e85639","ffb54c"],
 ["318562","90be6f","745035","bf6c3e","a04329"],
 ["dc334c","fff3ce","2e4771","2e457d","eb374f"],
 ["9c65d9","d4b3ed","5f3b82","157c7b","faf5f3"],
 ["243e65","2e5061","263447","c98b36","222039"]]
const HAIR=["303048","894732","e8ad5f","a6b5ce"]
const HAIR_KEYS=[0x06050d,0x070710,0x0b0c1a]
const IVORY="fff7d9"
const INK="231f36"
const GOLD="f9ad28"
static var bodies={}
static var limbs={}
static var extras={}
static var hairstyles={}

static func put(actor,style):
 if actor.id!=0 or actor.get("wardrobe_style")==style:return
 if not actor.has("wardrobe_original"):
  # Keep mesh references, not vertex edits, on each individual actor.
  var originals=[]
  for part in actor.parts:
   var view=part.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
   originals.append([view,view.mesh])
  actor.wardrobe_original=originals
 var outfit=int(style[0])
 var hair=int(style[1])
 var dye=int(style[2])
 var item=int(style[3])
 var body_key=Vector3i(outfit,hair,dye)
 var body=actor.wardrobe_original[0]
 if body_key==Vector3i.ZERO:body[0].mesh=body[1]
 else:
  if not bodies.has(body_key):
   if bodies.size()>=14:bodies.erase(bodies.keys()[0])
   bodies[body_key]=_paint(body[1],0,outfit,hair,dye)
  body[0].mesh=bodies[body_key]
 for i in range(1,5):
  var pair=actor.wardrobe_original[i]
  if outfit==0:pair[0].mesh=pair[1]
  else:
   var key=Vector2i(outfit,i)
   if not limbs.has(key):limbs[key]=_paint(pair[1],i,outfit,0,0)
   pair[0].mesh=limbs[key]
 var cut=null
 if hair in [2,3]:
  var key=Vector2i(hair,dye)
  if not hairstyles.has(key):hairstyles[key]=_locks(hair,dye)
  cut=hairstyles[key]
 _set_piece(body[0],"HairStyle",cut)
 if item!=0 and not extras.has(item):extras[item]=_accessory(item)
 _set_piece(body[0],"Accessory",extras.get(item))
 actor.wardrobe_style=style.duplicate()

static func _set_piece(view,label,mesh):
 var root=view.get_parent()
 var piece=root.get_node_or_null(label)
 if mesh==null:
  if piece:piece.visible=false
  return
 if not piece:
  piece=MeshInstance3D.new()
  piece.name=label
  root.add_child(piece)
 piece.visible=true
 piece.material_override=view.material_override
 piece.mesh=mesh
static func _palette(part,outfit,dye):
 var swaps={}
 if outfit!=0:
  var tones=PALETTES[outfit]
  var jacket=Color(tones[0])
  var shorts=Color(tones[2])
  var bag=Color(tones[3])
  swaps={
   0xff7403:jacket if part==0 else Color(tones[1]),0xaf5204:jacket.darkened(.20),0xff8b13:jacket.lightened(.31),
   0x09182d:shorts,0x1c2f43:shorts.lightened(.18),0x23374a:shorts.lightened(.26),0xfaedc0:Color(tones[4]),
   0x022926:bag.darkened(.08),0x012f2e:bag.darkened(.13),0x05665c:bag.lightened(.14),
   0x098e70:bag.lightened(.30),0x034743:bag,0x02423c:bag}
 if dye!=0 and part==0:
  var locks=Color(HAIR[dye])
  swaps[0x070710]=locks
  swaps[0x06050d]=locks.darkened(.17)
  swaps[0x0b0c1a]=locks.lightened(.15)
 for k in swaps:swaps[k]=swaps[k].srgb_to_linear()
 return swaps
static func _paint(original,part,outfit,hair,dye):
 var data=original.surface_get_arrays(0)
 var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
 var swaps=_palette(part,outfit,dye)
 for i in colors.size():
  # The GLB stores 8-bit linear RGB. Filter by part and exact source swatch,
  # never by brightness, to preserve freckles, hands, eyes and boot soles.
  var key=colors[i].to_rgba32()>>8
  if swaps.has(key):colors[i]=swaps[key]
  if hair==0 or key not in HAIR_KEYS:continue
  var p=vertices[i]
  if hair in [1,2]:
   var top=maxf(0.,p.y-1.48)
   p.y-=top*(.35 if hair==1 else .25)
   if p.z>.095:
    p.y+=maxf(0.,1.49-p.y)*.62
    p.z*=.955
   elif p.y<1.32:p.y+=.35*(1.32-p.y)
  elif hair==3:
   p.x+=.03*clampf((p.z-.08)/.23,0.,1.)
   p.y-=.16*maxf(0.,p.y-1.52)
  vertices[i]=p
 data[Mesh.ARRAY_VERTEX]=vertices
 data[Mesh.ARRAY_COLOR]=colors
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,original.surface_get_material(0))
 return mesh

static func _make():
 var b=Builder.new()
 b._primitives()
 return b
static func _finish(b):
 var result=b._mesh()
 b.camera.free()
 b.free()
 return result
static func _locks(hair,dye):
 var b=_make()
 var base=Color(HAIR[dye])
 var lit=base.lightened(.13)
 if hair==2:
  for i in 12:
   var a=i*TAU/12.
   b.oval(.238*sin(a),1.50+.018*cos(i*2.69),.227*cos(a)-.006,.116,.114,.117,base if i%3 else lit)
  for i in 7:
   var a=i*TAU/7.
   b.oval(.174*sin(a),1.638+.014*cos(i*3.21),.149*cos(a),.132,.112,.123,base if i%4 else lit)
  b.oval(0.,1.694,0.,.16,.079,.154,base)
 else:
  b.oval(0,1.659,-.226,.136,.096,.107,GOLD)
  b.oval(0,1.716,-.298,.156,.161,.201,base,0,0,19)
  b.oval(0,1.586,-.424,.165,.221,.164,base,0,0,14)
  b.oval(.036,1.407,-.493,.137,.19,.117,base,2,0,17)
  for s in [-1,1]:
   b.oval(.069*s,1.739,-.313,.061,.141,.181,lit,0,0,25)
   b.oval(.29*s,1.266,.103,.042,.156,.057,base,-s*7)
   b.oval(.317*s,1.472,-.026,.067,.128,.076,base)
  b.oval(0.,1.279,-.548,.101,.132,.082,base,16,0,19)
 return _finish(b)
static func _accessory(item):
 var b=_make()
 if item in [1,4]:
  var trim=INK if item==1 else "492132"
  for s in [-1,1]:
   if item==4:
    b.oval(.121*s,1.291,.292,.09,.066,.019,"203452",0,10*s)
    b.b(.143*s,1.317,.312,.02,.045,.006,"d4faff",-34)
   else:
    for i in 16:
     var a=TAU*i/16.
     var x=.117*s+.081*sin(a)
     b.b(x,1.294+.074*cos(a),.308-.19*absf(x),.035,.011,.011,trim,-rad_to_deg(a))
   b.b(.259*s,1.304,.147,.012,.012,.281,trim,0,-s*24)
   b.oval(.203*s,1.304,.273,.016,.013,.013,GOLD)
  b.b(0.,1.306,.299,.093,.011,.014,trim)
 elif item==2:
  for i in 23:
   var a=(i-11)*PI/23.
   b.b(.361*sin(a),1.307+.461*cos(a),.004,.062,.031,.079,INK,-rad_to_deg(a))
  for s in [-1,1]:
   b.oval(s*.342,1.283,.028,.069,.142,.126,INK)
   b.oval(s*.38,1.289,.025,.068,.119,.111,"31bfcb")
   b.oval(s*.422,1.292,.024,.038,.079,.061,GOLD)
   b.b(s*.363,1.395,.017,.043,.183,.061,INK)
 elif item==3:
  b.oval(0.,1.018,.026,.222,.069,.198,"de294b")
  b.oval(0.,.978,.04,.208,.053,.19,"f1494d")
  b.b(.098,.826,.178,.101,.35,.058,"df173c",14)
  b.b(.138,.692,.178,.104,.042,.062,GOLD,14)
  b.b(.009,.864,.198,.077,.256,.06,"c33028",-21)
  b.b(-.025,.772,.205,.078,.032,.065,GOLD,-21)
  b.oval(.049,.972,.214,.072,.078,.063,"ef3846")
 return _finish(b)
