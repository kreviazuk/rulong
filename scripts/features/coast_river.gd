extends RefCounted

# 苍天堀 is part of the same stage. Coordinates and local stop order are shared
# by the street, the map, the walking guide and the outdoor story hooks.
const LEFT=19.
const RIGHT=144.8
const LIMIT=-158.5
const BANK_START=14.
const BANK_END=174.
const NORTH=-134.
const SOUTH=-118.
const MID=(NORTH+SOUTH)*.5
const BRIDGES=[[32.,5.,"maple_bridge"],[86.,7.,"lantern_bridge"],[133.,5.,"tide_bridge"]]
const SHOPS=[["river_pub",51.,1.],["river_arcade",86.,-1.],["river_pool",119.,-1.],["river_mart",112.,1.]]
const AREA="苍天堀"
const NAMES=["毘沙门桥","灯市桥","严桥","酒吧","街机厅","台球厅","便利店"]
const STREETS=["苍天堀大街","苍天堀侧道","招福町"]
const STOPS=[Vector2(54,-154),Vector2(111,-139),Vector2(68,-94)]
const SIDES=["法眼寺横丁","文左卫门大道"]
const SIDE_STOPS=[Vector2(86,-104.5),Vector2(140,-98)]
const LANES=[[Vector2(86,-113),Vector2(86,-98)],[Vector2(140,-113),Vector2(140,-84)]]
const ROW=20.4
const DOOR=ROW-4.6
const FRONTAGES=[
 [24.,41.,51.,64.,75.,86.,97.,108.,119.,142.],
 [23.,41.,51.,61.,76.,96.,112.,122.,132.]
]
const BACK=[23.,34.,44.,54.,64.,74.,86.,98.,108.,119.,129.,140.]
const EAST_END=[-97.,-108.,-141.,-152.]
const WEST_END=[-141.,-152.]
var strings=[]
var pedestrians={}
var circuits=[]

func goal(i):
 if i<BRIDGES.size():return Vector2(BRIDGES[i][0],MID)
 var shop=SHOPS[i-BRIDGES.size()]
 return Vector2(shop[1],MID+shop[2]*DOOR)

func bearing(i):
 if i<BRIDGES.size():return [-.56,-.12,.58][i]
 return 0. if SHOPS[i-BRIDGES.size()][2]<0. else PI

func shop_focus(p):
 if absf(absf(p.y-MID)-DOOR)>3.8:return 0.
 for i in SHOPS.size():
  var distance=p.distance_to(goal(BRIDGES.size()+i))
  if distance<3.8:return 1.-smoothstep(1.5,3.8,distance)
 return 0.

func name_at(p):
 if p.y>NORTH and p.y<SOUTH:
  for i in BRIDGES.size():
   if absf(p.x-BRIDGES[i][0])<=BRIDGES[i][1]*.5:return NAMES[i]
 if absf(p.x-86.)<5. and p.y> -111. and p.y< -100.:return SIDES[0]
 if absf(p.x-140.)<3. and p.y> -111.:return SIDES[1]
 if p.y> -91.:return STREETS[2]+"南侧"
 var street=STREETS[0] if p.y< -147. else (STREETS[2] if p.y> -105. else STREETS[1])
 if p.x<BRIDGES.front()[0]:return street+"西侧"
 if p.x>BRIDGES.back()[0]:return street+"东侧"
 return street

func nearby(p):
 if p.y> -100.:return ""
 for i in NAMES.size():
  if p.distance_squared_to(goal(i))<4.:
   return BRIDGES[i][2] if i<BRIDGES.size() else SHOPS[i-BRIDGES.size()][0]
 return ""

func ground(s):
 # Expose the existing bay at y=-.84 instead of a coplanar blue overlay.
 for interval in [[-258.,NORTH],[SOUTH,168.]]:
  var z=(interval[0]+interval[1])*.5
  var length=interval[1]-interval[0]
  var x=(BANK_START+BANK_END)*.5
  var width=BANK_END-BANK_START
  s.floorplate(Vector3(x,.15,z),Vector2(width,length),3)
  s.slab(Vector3(x,-.61,z),Vector3(width,1.18,length),s.pigment("7d7466"),2,false)
 for side in [-1.,1.]:
  var z=MID+side*((SOUTH-NORTH)*.5+.12)
  s.slab(Vector3((BANK_START+BANK_END)*.5,-.51,z),Vector3(BANK_END-BANK_START,1.30,.24),s.pigment("97735c"))
 # A continuous curb blocks players and both bike axles, even at the
 # ends of the river. The walking grid reads the same clip boxes.
 var start=BANK_START
 for span in BRIDGES:
  var stop=span[0]-span[1]*.5+.5
  s.clip_boxes.append(Rect2(start,NORTH-.5,stop-start,SOUTH-NORTH+1.))
  start=span[0]+span[1]*.5-.5
 s.clip_boxes.append(Rect2(start,NORTH-.5,BANK_END-start,SOUTH-NORTH+1.))

func setup(s):
 preload("res://scripts/features/coast_bridges.gd").new().setup(s,self)
 var food=preload("res://scripts/features/coast_yokocho.gd").new()
 # Uneven gaps between façades lead to the back lanes. Leave the approaches
 # at x=32, 68, 104 and 140 open all the way from Oak Street.
 for row in FRONTAGES.size():
  var side=-1. if row==0 else 1.
  var yaw=0. if row==0 else PI
  for i in FRONTAGES[row].size():
   var x=FRONTAGES[row][i]
   var pos=Vector2(x,MID+side*ROW)
   var key="cottage"+str((i*5+row*2)%6)
   var scale_by=1.12+.07*((i+row)%3)
   for shop in SHOPS:
    if x==shop[1] and side==shop[2]:
     key=shop[0]
     break
   var signed_shop=key.begins_with("river_")
   var facade=s.district.house(s,key,pos,yaw,1.19 if signed_shop else scale_by,signed_shop)
   # Let the water reflect the two rows of windows on the middle preset.
   facade.layers=1
   if not signed_shop:food.dress(s,facade,i+row*10)
   if not signed_shop and i%2==0:
    _tree(s,x-3.65,pos.y-side*4.,1.24)
 for i in BACK.size():
  var model=s.district.house(s,"cottage"+str((i+3)%6),Vector2(BACK[i],-162.3),0.,1.14+.06*(i%3))
  food.dress(s,model,i+19)
  if i%2==1:_tree(s,BACK[i]+3.55,-157.2,1.38)
 for z in EAST_END:
  var end=s.district.house(s,"cottage"+str(posmod(int(z),6)),Vector2(149.,z),-PI*.5,1.19)
  s.district.urban.dress(s,end,EAST_END.find(z)+4)
 for z in WEST_END:
  s.district.house(s,"cottage"+str(posmod(int(z),6)),Vector2(15.,z),PI*.5,1.19)
 for side in [-1.,1.]:
  var bank=MID+side*9.1
  for x in [23.,44.,61.,78.,94.,110.,124.,143.]:
   _lamp(s,x,bank)
  for x in [41.,75.,107.,121.]:
   s.model("bench",Vector3(x,.15,bank),PI if side>0 else 0.)
  for x in [20.,56.,99.,140.]:
   _tree(s,x,bank,1.26)
 # The middle approach at x=68 is marked by the illuminated entrance.
 for x in [32.,104.,140.]:
  var flags=s.model("bunting",Vector3(x,.15,-99.),0.,1.,5)
  flags.visibility_range_end=[25.,42.,63.][s.quality]
  for k in [-1.,1.]:s.obstacles.append([Vector2(x+k*4.78,-99.),.38*.38])
 for x in [37.,69.,103.,132.]:_lamp(s,x,-151.)

 # Frame the ends of the promenade where it continues beyond the map.
 for x in [16.,147.,151.,157.,164.]:
  for side in [-1.,1.]:
   _tree(s,x,MID+side*11.8,1.6+.18*posmod(int(x),4))
 for i in BRIDGES.size()-1:
  var a=BRIDGES[i][0]+.62
  var b=BRIDGES[i+1][0]-.62
  var loop=Curve2D.new()
  for p in [Vector2(a,-113.),Vector2(a,-139.),Vector2(b,-139.),Vector2(b,-113.),Vector2(a,-113.)]:
   loop.add_point(p)
  circuits.append(loop)

func _lamp(s,x,z):
 var lamp=s.model("lamp",Vector3(x,.15,z),0.,1.,5)
 lamp.material_override=s.garden.lantern
 if z< -147.:s.district.signs.plate(s,lamp,STREETS[0])
 elif x in [44.,110.]:s.district.signs.plate(s,lamp,STREETS[1])
 lamp.visibility_range_end=[25.,42.,58.][s.quality]
 s.trees.append([lamp,Vector2(x,z)])
 s.obstacles.append([Vector2(x,z),.43*.43])
 s.bulb(lamp.position+Vector3.UP*2.54,"ffbc71",5.6,5.1)

func _tree(s,x,z,scale_by):
 s.model("tree_a",Vector3(x,.15,z),x,scale_by,3)
 s.model("coastal_bush",Vector3(x,.15,z),.45,.78,3)

# Two continuous circuits meet in opposing lanes on the wide bridge. Reuse
# the coastal walker rigs, only loading and posing them within sight.
func stroll(s,point,dt):
 if point.y> -74.:
  for actor in pedestrians.values():actor.body.visible=false
  return
 var count=4+s.quality*2
 var range_sq=pow([22.,34.,46.][s.quality],2)
 var camera=Vector2(s.cam.position.x,s.cam.position.z)
 for i in count*circuits.size():
  var loop=circuits[i%circuits.size()]
  var length=loop.get_baked_length()
  var offset=floorf(float(i)/circuits.size())+.23+.18*(i%circuits.size())
  var distance=fposmod(offset*length/count+s.seconds*(.99+.06*(i%3)),length)
  var pos=loop.sample_baked(distance)
  var ahead=loop.sample_baked(fposmod(distance+.38,length))
  var actor=pedestrians.get(i)
  if pos.distance_squared_to(point)>range_sq:
   if actor:actor.body.visible=false
   continue
  if not actor:
   var model="walker_a" if i%4 in [0,3] else "walker_b"
   var scene=load("res://assets/coast/actors/mini_"+model+".glb")
   actor=s.family._spawn(s,scene,model,s.mat(6,float(i%3)))
   pedestrians[i]=actor
  var direction=(ahead-pos).normalized()
  var gap=pos-point
  if gap.length_squared()<5.:
   var side=direction.orthogonal()
   if gap.dot(side)<0.:side=-side
   var step=pos+side*.87*(1.-smoothstep(.55,2.2,gap.length()))
   if not s._blocked(step):pos=step
  var body=actor.body
  var yaw=atan2(-direction.x,-direction.y)
  body.rotation.y=lerp_angle(body.rotation.y,yaw,1.-exp(-dt*10.)) if body.visible else yaw
  body.position=Vector3(pos.x,.15,pos.y)
  var sight=Geometry2D.get_closest_point_to_segment(pos,point,camera)
  body.visible=pos.distance_squared_to(sight)>.24
  if not body.visible:continue
  actor.phase=fposmod(distance/actor.stride,1.)
  s.family._pose(actor,1.,true,true,.1*sin(s.seconds+i))
