extends RefCounted

# X/Z in metres. A plot is keyed by its cross street, side (-1 north)
# and house number. Only registered plots open a venue. Other façades are
# deliberately left free for new places without changing the walking grid.
const XS=[9.,32.,68.,104.,140.]
const ZS=[12.,-18.,-48.,-78.]
const LOTS=[23.,44.,56.,80.,92.,116.,128.]
const PARK=Vector2(86,-33)
const BEACH=Vector2(-26,-48)
const DONKI=22
const ARCADE=24
const ENTRIES={
 DONKI:[116.,-18.,1.],
 ARCADE:[128.,-18.,-1.],
 10:[23.,-18.,-1.],4:[44.,-18.,-1.],2:[56.,-18.,-1.],
 11:[44.,-18.,1.],7:[56.,-18.,1.],8:[80.,-18.,1.],
 12:[116.,-18.,-1.],3:[23.,12.,1.],13:[92.,12.,-1.],
 1:[44.,-48.,-1.],5:[56.,-48.,-1.],14:[128.,-48.,-1.],
 6:[44.,-78.,-1.],9:[80.,-78.,1.]
}
const BOUNDS=Rect2(7.,-83.8,137.8,101.6)
const CROSSING=Rect2(-11.5,-51.6,3.5,7.2)
const Bay=preload("res://scripts/features/coast_bay.gd")
const Fair=preload("res://scripts/features/coast_word_park.gd")
var forest=preload("res://scripts/features/wilds/forest.gd").new()
var harbor=preload("res://scripts/features/harbor/directory.gd").new()
var fair=Fair.new()
var bay=Bay.new()
var landmarks=[]
var details=preload("res://scripts/features/coast_trim.gd").new()
var displays=preload("res://scripts/features/coast_displays.gd").new()
var fill_lights=[]
var evening=preload("res://scripts/features/coast_night_lights.gd").new()
var buildings=[]
var addresses={}
var plots=[]
var districts=["Coast Avenue","Shops","Maple Park","Seaside Station","Homes","White Beach","North Oak St","South Harbor St"]

func name_at(p):
 if p.y< -83. and p.x>35. and is_instance_valid(forest.root) and forest.contains(p):return "Maple Woods"
 if p.y>20. and harbor.contains(p):return harbor.NAME
 if p.x< -9.75 or (p.x==-9.75 and bay.quay.contains(p)):return bay.label(p)
 if p.x<12.:return districts[0]
 if Fair.at_gate(p):return "Word Park"
 if absf(p.x-86.)<16. and absf(p.y+33.)<14.:return districts[2]
 p.y-=Bay.bend(p.x)
 if p.x>=104. and p.y< -33.:return districts[3]
 if p.y< -63.:return districts[6]
 if p.y< -33.:return districts[4]
 return districts[1 if p.y< -3. else 7]

func door(id):
 if id==0:return Vector2(9.04,0.)
 var lot=ENTRIES[id]
 return Bay.along(Vector2(lot[0],lot[1]+lot[2]*4.5))

func entrance(point):
 for id in ENTRIES:
  var gap=point-door(id)
  if absf(gap.x)<2.17 and absf(gap.y)<2.37:return id
 return -1

func contains(p):
 if p.y< -82. and p.x>35. and is_instance_valid(forest.root) and forest.contains(p):return true
 if harbor.contains(p):return true
 if p.x< -9.02:return CROSSING.has_point(p) or bay.contains(p)
 if p.x<7.:return p.y>=BOUNDS.position.y and p.y<BOUNDS.end.y
 p.y-=Bay.bend(p.x)
 if not BOUNDS.has_point(p):return false
 if p.x>11.67 and p.x<19.:
  for z in ZS:
   if absf(p.y-z)<3.85:return true
  return false
 return true

# The two display lights follow the nearest door and fade out before the
# neighbouring pair would switch on. No permanent light per shop window.
func storefront(s,center):
 var best=4.45*4.45
 var nearest=-1
 if center.x>18.:
  for id in ENTRIES:
   var dist=door(id).distance_squared_to(center)
   if dist<best:
    best=dist
    nearest=id
 var fade=1.-smoothstep(1.65,4.45,sqrt(best))
 var energy=0.
 if nearest!=-1:
  var side=ENTRIES[nearest][2]
  var at=door(nearest)
  energy=([1.14 if side>0 else 0.,.72,1.68][maxi(0,s.hours)])*fade
  energy=evening.fill(nearest,energy)
  if s.advanced:energy*=1.31
  for j in 2:
   fill_lights[j].position=Vector3(at.x+(-2.57 if j==0 else 2.57),2.68,at.y-side*1.04)
 if s.blackout:energy=0.
 for lamp in fill_lights:
  lamp.visible=energy>.001
  lamp.light_energy=energy
 return fade

func night_lights(s,minutes):
 evening.update(s,minutes)

func setup(s):
 for i in 2:
  var light=OmniLight3D.new()
  light.light_color=Color("ffe0b8")
  light.omni_range=4.68
  light.omni_attenuation=1.28
  light.light_specular=.04
  light.visible=false
  s.add_child(light)
  fill_lights.append(light)
 bay.build(s)
 for id in ENTRIES:
  var lot=ENTRIES[id]
  addresses[Vector3(lot[0],lot[1],lot[2])]=id
 var fronts=preload("res://scripts/features/harbor/fronts.gd").new()
 var index=0
 for z in ZS:
  for side in [-1.,1.]:
   for x in LOTS:
    if absf(x-86.)<10. and absf(z+side*8.5+33.)<13.:continue
    var address=Vector3(x,z,side)
    var id=addresses.get(address,-1)
    var kind="cottage"+str(posmod(index+int(x)+int(side),6))
    if id==DONKI:kind="donki"
    elif id==ARCADE:kind="arcade"
    elif id>=0:kind=Life.KEY[id]
    var scale_by=1.19 if id>=0 else 1.04+.15*(index%3)
    var street=z+Bay.bend(x)
    var spot=Vector2(x,street+side*8.65)
    house(s,kind,spot,0. if side<0 else PI,scale_by,id)
    if harbor.PLOTS.has(address):fronts.decorate(s,buildings[-1][1],harbor.PLOTS[address])
    plots.append({"address":address,"id":id,"model":kind,"position":spot})
    # Frame the door with blossom pots, a small light pool and shade.
    var yaw=0. if side<0 else PI
    if id>=0:
     var front=Vector3(x,.15,spot.y-side*2.47)
     var trim=s.model("shop_garden",front,yaw,1.,5)
     trim.visibility_range_end=[17.,30.,42.][s.quality]
     trim.layers=4
     trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
     buildings[-1].append(trim)
     var lamp=s.bulb(Vector3(x,2.46,street+side*4.86),"ffb462",5.8,5.6)
     evening.install(s,buildings[-1][1],id,lamp)
     for dir in [-1.,1.]:
      s.obstacles.append([Vector2(x+dir*3.46,street+side*5.28),.78*.78])
    for dir in [-1.,1.]:
     var base=Vector3(x+dir*4.86,.15,street+side*(5.35+.53*((index+int(dir))%3)))
     if base.x<19.:continue
     if dir>0 or id>=0:
      s.model("tree_a",base,index+dir,1.17+.18*(index%3),3)
      s.model("coastal_bush",base,.32,.82,3)
     else:
      s.model("verge",base,yaw,1.,3)
      s.clip_boxes.append(Rect2(base.x-1.,base.z-1.98,2.,3.96))
    index+=1
 # East end of each street, with room for more blocks behind the terminus.
 for z in ZS:
  for offset in [-10.,0.,10.]:
   var cottage="cottage"+str(posmod(int(z/10.+offset/10.),6))
   if z==-18. and offset==0.:
    # Turn one unregistered cottage towards the inlet, outside the walking
    # grid. The remaining pair frame the ferry clock from the arcade street.
    house(s,cottage,Vector2(157.,-41.),PI*.5,1.25,-1)
    _overlook(s,Bay.along(Vector2(145.45,z)))
   else:
    house(s,cottage,Bay.along(Vector2(149.,z+offset)),-PI*.5,1.25,-1)
  for x in [32.,68.,104.,140.]:
   for side in [-1.,1.]:
    var at=Vector3(x-3.24*side,.15,z+3.24*side+Bay.bend(x))
    if x==Fair.GATE.x and z==ZS[-1] and side<0.:at.x+=2.1
    var post=s.model("lamp",at,0.,1.,5)
    post.material_override=s.garden.lantern
    post.visibility_range_end=[21.,38.,52.][s.quality]
    s.trees.append([post,Vector2(at.x,at.z)])
    s.obstacles.append([Vector2(at.x,at.z),.42*.42])
    if side>0:s.bulb(at+Vector3.UP*2.53,"ffc375",5.,5.)
 for x in [17.,35.5,65.,107.5,137.]:
  var flags=s.model("bunting",Vector3(x,.15,-18.+Bay.bend(x)),PI*.5,1.,5)
  flags.visibility_range_end=[25.,42.,63.][s.quality]
  for side in [-1.,1.]:
   var foot=Bay.along(Vector2(x,-18.+side*4.78))
   s.obstacles.append([foot,.38*.38])
 # Inner courtyards and leafy end stops for the north/south streets.
 for z in [-94.,-63.,-33.,-3.,28.]:
  for x in LOTS:
   if z==-33. and absf(x-86.)<10.:continue
   var pos=Vector3(x-1.5,.15,z+Bay.bend(x))
   s.model("tree_a",pos,x,1.82,3)
   s.model("hedge",pos,0.,1.3,3)
   s.clip_boxes.append(Rect2(pos.x-2.22,pos.z-.9,4.44,1.8))
   s.model("tree_a",pos+Vector3(3.,0.,.7),z,1.57,3)
 for z in [-89.,23.]:
  for x in XS.slice(1):
   if z<0. and x==Fair.GATE.x:continue
   if z>0. and x in harbor.LINKS:continue
   for j in [-1.,1.]:
    s.model("tree_a",Vector3(x+j*1.64,.15,z+Bay.bend(x)),x*z,2.12,3)
 preload("res://scripts/features/harbor/promenade.gd").new().build(s)
 preload("res://scripts/features/harbor/shops.gd").new().build(s)
 preload("res://scripts/features/harbor/lookouts.gd").new().install(s)
 fair.build(s)
 for i in ZS.size():
  var z=ZS[i]
  var pole=s.model("directions",Vector3(12.42,.15,z+2.81),-PI*.5,1.,5)
  pole.visibility_range_end=38.
  s.trees.append([pole,Vector2(12.42,z+2.81)])
  s.obstacles.append([Vector2(12.42,z+2.81),.46*.46])
 var parks=preload("res://assets/coast/parks.scn").instantiate()
 s.add_child(parks)
 for row in parks.get_meta("props"):
  var prop=s.model.callv(row)
  if row[0]=="lamp":
   prop.material_override=s.garden.lantern
   s.trees.append([prop,Vector2(prop.position.x,prop.position.z)])
 for row in parks.get_meta("lights"):s.bulb.callv(row)
 s.obstacles.append_array(parks.get_meta("obstacles"))
 for node in parks.get_children():
  if node.has_meta("occluder"):s.trees.append([node,node.get_meta("occluder")])
  if s.quality<2:
   node.layers=4
   node.visibility_range_end=minf(node.visibility_range_end,34. if s.quality==0 else 52.)
   if node is MultiMeshInstance3D:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if node is MeshInstance3D:
   var mat=node.mesh.surface_get_material(0)
   if mat.has_meta("strength"):s.lightmats.append([mat,mat.get_meta("strength")])

func _overlook(s,p):
 var trim=preload("res://scripts/features/coast_batch.gd").new()
 trim._box(p.x,.27,p.y,.54,.26,12.4,"c2a985")
 trim._box(p.x,.72,p.y,.107,.076,12.4,"285963")
 trim._box(p.x,1.12,p.y,.21,.096,12.4,"ad663b")
 for j in range(-4,5):
  var z=p.y+1.52*j
  trim._box(p.x,.75,z,.21,.94,.21,"26525a")
  trim._box(p.x,1.22,z,.26,.09,.26,"eeb451")
  if abs(j)>=2:
   trim._box(p.x-.13,.44,z,.65,.52,1.41,"a75937")
   trim._box(p.x-.13,.68,z,.73,.112,1.47,"ebb57b")
   for k in 7:
    var pos=Vector3(p.x-.12+.11*cos(k),.8+.08*sin(k+j),z-.61+.2*k)
    trim._piece(pos,Vector3(.38,.22,.29),["427658","5a923d","8ead45"][k%3],Basis(Vector3.RIGHT,k*.44))
    trim._piece(pos+Vector3(-.065,.16,.0),Vector3(.13,.14,.12),["fff8c1","ed7881","ffb052"][k%3],Basis(Vector3.RIGHT,k))
 var rail=MultiMeshInstance3D.new()
 rail.name="ClockOverlook"
 rail.multimesh=trim._mesh(trim.cube)
 rail.material_override=s.mat(2)
 rail.visibility_range_end=62.
 rail.layers=4
 s.add_child(rail)

const Life=preload("res://scripts/life.gd")

func house(s,key,p,yaw,scale_by,id=-1):
 # The arcade occupies a converted single-storey cottage. Keep its tiled
 # roof and arched doorway, with a distinct marquee and prize windows.
 var shell="cottage3" if id==ARCADE else key
 var model=s.model(shell,Vector3(p.x,.15,p.y),yaw,scale_by,2,1. if id>=0 else 2.)
 if id==ARCADE:model.name=key
 if id==DONKI:
  var sign=preload("res://scripts/features/donki_sign.gd").new()
  sign.name="ShopName"
  var panel=QuadMesh.new()
  panel.size=Vector2(5.64,1.88)
  sign.mesh=panel
  sign.layers=model.layers
  sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  sign.position=Vector3(0,3.86,2.212)
  model.add_child(sign)
 else:
  details.build(s,model,key,id)
  if id>=1:displays.build(s,model,id)
 model.visibility_range_end=[51.,79.,107.][s.quality]
 var ext=Vector2(3.53,2.55)*scale_by
 if absf(sin(yaw))>.5:ext=Vector2(ext.y,ext.x)
 var box=Rect2(p-ext,ext*2.)
 s.clip_boxes.append(box.grow(.33))
 buildings.append([AABB(Vector3(box.position.x,0,box.position.y),Vector3(box.size.x,8.9,box.size.y)),model])

func sight(start,end):
 # Hide only the façade between the lens and Alex. A wall behind the
 # avatar should stay visible even if the camera is very close to it.
 _hide_between(buildings,start,end)
 _hide_between(landmarks,start,end)

func _hide_between(rows,start,end):
 for row in rows:
  var occludes=row[0].grow(.23).intersects_segment(start,end)!=null
  for i in range(1,row.size()):
   if row[i].visible==occludes:row[i].visible=not occludes
