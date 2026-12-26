extends RefCounted

const B=preload("res://scripts/features/lights/commons_book.gd")
const Art=preload("res://scripts/features/lights/commons_art.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const OFFSETS=[Vector2(0,6),Vector2(0,-5),Vector2(5,0)]
const POSTS=[Vector2(-3.5,0),Vector2(3.5,0),Vector2(-2,4),Vector2.ZERO]
const PANEL=366.
const ROUTE="commons:"
const GREEN=Color("174b49eb")
const BLUE=Color("153849ec")
var props=[]
var clip=[]
var stamp=[]
var box
var carrying=-1
var on_site=false
var crew=[]
var target=-1
var result=""
var party_time=0.
var desk=Desk.new()

func center(c,i):
 return c.guide.goal(c.stage.district,B.SITES[i])+OFFSETS[i]

func location(c,d,i):
 return center(c,d.spot)+POSTS[i]

func approach(c,d,i):
 return location(c,d,i)+Vector2(0,1.5 if i==3 else 1.)

func clear(c):
 for obj in props:
  if is_instance_valid(obj):obj.free()
 props.clear()
 if is_instance_valid(box):box.free()
 box=null
 carrying=-1
 for area in clip:c.stage.clip_boxes.erase(area)
 if not clip.is_empty():c.guide.grid=null
 clip.clear()
 stamp=[]
 crew=[]
 on_site=false

func anchor(c,pos,art):
 var obj=Node3D.new()
 obj.position=Vector3(pos.x,c.stage.ground_height(pos),pos.y)
 c.stage.add_child(obj)
 art.commit(obj)
 props.append(obj)

func rebuild(c,d,active):
 for i in 3:
  var running=active and i==d.spot
  var level=int(d.levels[i])
  if not running and level==0:continue
  var pos=center(c,i)
  var art=Art.new()
  art.start(c.stage,i!=0)
  var pattern=[]
  for j in 3:pattern.append((int(d.design[i])>>j)&1)
  art.outpost(i,level,d.parts if running else pattern)
  anchor(c,pos,art)
  var area=Rect2(pos-Vector2(1.24,.67),Vector2(2.48,1.34))
  clip.append(area)
  c.stage.clip_boxes.append(area)
  # A fair can open under the player's feet, including on the next morning.
  # Move to the same clear spot used when walking back with a delivery.
  if area.has_point(c.point):c.point=pos+Vector2(0,1.5)
  if running:
   for j in 3:
    var counter=Art.new()
    counter.start(c.stage,i!=0)
    counter.booth(i,j)
    anchor(c,location(c,d,j),counter)
 c.guide.grid=null

# Share the existing neighborhood actors and their skeletons. A guest or
# date keeps that commitment and leaves their supplies at the booth.
func sync(g,c):
 var d=B.read(g.s)
 if d.is_empty():
  if not stamp.is_empty():clear(c)
  return
 var celebrating=c.mode=="commons" and result!=""
 var active=celebrating or (B.pending(d) and g.s.time>=480 and g.s.time<1260)
 var state=[active,d.spot,d.parts[0],d.parts[1],d.parts[2],d.end,d.day]
 if stamp!=state:
  clear(c)
  stamp=state
  rebuild(c,d,active)
 var close=c.point.distance_squared_to(center(c,d.spot))<18.*18.
 on_site=active and close and not c.stroll.active() and c.mode in ["walk","commons"]
 crew.clear()
 if on_site:
  for id in d.team:
   if not B.busy(g.s,id):crew.append(int(id))
 var held=int(d.carry) if on_site and c.mode in ["walk","commons"] and c.stage.travel!="bike" else -1
 if held==carrying:return
 carrying=held
 if is_instance_valid(box):box.free()
 if held<0:return
 var art=Art.new()
 art.start(c.stage,d.spot!=0)
 art.basket(d.spot,held%2)
 box=Node3D.new()
 c.stage.family.family[0].body.add_child(box)
 art.commit(box)

func animate(g,c,dt):
 if not on_site or c.mode not in ["walk","commons"]:return
 var d=B.read(g.s)
 var rig=c.stage.family
 var celebrating=c.mode=="commons" and result!=""
 if celebrating:
  party_time+=dt
  var person=rig.family[0]
  person.body.rotation.y=PI
  person.rig.set_bone_pose_rotation(person.bone[rig.L_ARM],Quaternion(Vector3.FORWARD,1.34)*Quaternion(Vector3.RIGHT,.35))
  person.rig.set_bone_pose_rotation(person.bone[rig.L_ARM+1],Quaternion(Vector3.FORWARD,1.05+.3*sin(g.time*8.)))
 if carrying>=0:
  var actor=rig.family[0]
  for arm in [rig.L_ARM,rig.R_ARM]:
   actor.rig.set_bone_pose_rotation(actor.bone[arm],Quaternion(Vector3.RIGHT,.57))
   actor.rig.set_bone_pose_rotation(actor.bone[arm+1],Quaternion(Vector3.RIGHT,.94))
 for id in crew:
  var actor=c.neighbors.actors.get(id)
  if actor==null:actor=c.neighbors._spawn(c.stage,id)
  var i=0
  while int(d.team[i])!=id:i+=1
  var at=location(c,d,i)
  var start=at
  var walking=false
  if celebrating:
   var goal=center(c,d.spot)+[Vector2(-2.35,.95),Vector2(1.16,1.29),Vector2(-1.23,1.59)][i]
   at=at.move_toward(goal,party_time*1.9)
   walking=not at.is_equal_approx(goal)
  var distance=at.distance_to(c.point)
  var look_at=c.point if distance<5. else center(c,d.spot)+Vector2(0,1.5)
  var dir=at-look_at
  var wave=celebrating and not walking or d.parts[i]<0 and distance>2. and int(g.time+i)%6<2
  if celebrating:
   dir=start-at if walking else at-Vector2(c.stage.cam.position.x,c.stage.cam.position.z)
  var yaw=atan2(dir.x,dir.y)
  var path={"pos":at,"yaw":yaw,"walking":walking,"gesture":"wave" if wave else ("work" if distance>5 else "look")}
  actor.body.visible=true
  rig.resident(actor,path,dt,false,yaw)

func guide_to(g,c,i):
 var d=B.read(g.s)
 if not B.pending(d) or B.blocked(g.sim)!="" or i<0 or i>3:return
 sync(g,c)
 c.guide.start(g,c,B.SITES[d.spot],false,ROUTE+str(i))

func arrive(g,c,i):
 var d=B.read(g.s)
 if not B.pending(d):return
 c.stage.zoom=6.8 if i==3 else 3.9
 c.stage.elevation=.43 if i==3 else .24
 c.stage.orbit=0. if i==3 else -1.03
 c.heading=0.
 c.stage.update(0.,c.point,c.heading,false,true)
 if i==3 and d.carry<0 and B.progress(d)<3:g.notice("Tap a name or walk up to a neighbor.")

func nearby(g,c):
 if not on_site or c.mode!="walk" or c.guide.destination>=0:return -1
 var d=B.read(g.s)
 if not B.pending(d) or B.blocked(g.sim)!="":return -1
 if d.carry>=0 or B.progress(d)==3:
  return 3 if c.point.distance_to(location(c,d,3))<=2.1 else -1
 for i in 3:
  if d.parts[i]<0 and c.point.distance_to(location(c,d,i))<=1.85:return i
 return -1

func label(g,c):
 var i=nearby(g,c)
 if i<0:return ""
 var d=B.read(g.s)
 if i<3:return "Pick supplies" if int(d.team[i]) not in crew else "Join "+g.Life.PEOPLE[int(d.team[i])]
 return "Drop off" if d.carry>=0 else "Open the fair"

func command(g,c,op):
 if c.mode=="walk":
  if op.begins_with("fair_to:") and on_site:
   var i=int(op.get_slice(":",1))
   guide_to(g,c,i)
  elif op=="fair" and c.primary(g)=="fair":
   var d=B.read(g.s)
   target=nearby(g,c)
   if target<0:return
   if target==3 and d.carry>=0:
    if B.put(g.sim):
     sync(g,c)
     g.notice("%d / 3 delivered"%B.progress(d) if B.progress(d)<3 else "Ready to open!")
    return
   result=""
   c.show(g,"commons")
  return
 if c.mode!="commons":return
 if op=="fair_cancel":
  c.show(g,"walk")
  return
 if op not in ["fair_0","fair_1"] or result!="":return
 var d=B.read(g.s)
 if not B.pending(d) or target<0 or c.point.distance_to(location(c,d,target))>2.1:
  c.show(g,"walk")
  return
 var pick=int(op.right(1))
 if target==3:
  result=B.finish(g.sim,pick)
  if result!="":
   party_time=0.
   c.stage.zoom=6.3 if g.view.x/g.view.y<1.6 else 5.3
   c.stage.orbit=0.
   c.stage.elevation=.23
   return
 elif B.choose(g.sim,target,pick):
  g.notice("Bring the basket back to the stand.")
 c.show(g,"walk")

func controls(g,c):
 if not on_site or c.guide.destination>=0 or B.blocked(g.sim)!="":return
 var d=B.read(g.s)
 if not B.pending(d):return
 var pos=g.view.x-g.margin-367
 var done=B.progress(d)
 if d.carry>=0 or done==3:
  var description="Open the fair" if done==3 else B.MATERIAL[d.spot][int(d.carry)/2][int(d.carry)%2]
  var r=g.rect(pos,13,366,51)
  g.card(r,GREEN,17,2)
  g.txt(description+"   ·   Find the stand",pos+183,38,18,g.WHITE,1,342)
  g.hit(r,c.CMD+"fair_to:3")
 else:
  for i in 3:
   var x=pos+i*123
   var r=g.rect(x,13,119,53)
   var ready=d.parts[i]>=0
   g.card(r,GREEN if ready else BLUE,16,2)
   g.txt(g.Life.PEOPLE[int(d.team[i])],x+59,29,18,g.WHITE,1,110)
   g.txt("Delivered" if ready else B.LABELS[d.spot][i],x+59,50,14,g.MINT if ready else g.GOLD,1,110)
   if not ready:g.hit(r,c.CMD+"fair_to:"+str(i))

func choice(g,c,x,y,w,label,op,bg):
 desk.btn(x,y,w,54,label,bg,"173f48",19)
 g.hit(g.rect(x,y,w,54),c.CMD+op)

func draw(g,c):
 var d=B.read(g.s)
 var h=desk
 h.ui=g.ui
 # Compose the live camera and conversation side by side, leaving
 # the whole group visible even with the larger tablet safe areas.
 var width=PANEL+g.margin
 h.ui.draw_texture_rect(c.stage.viewport.get_texture(),Rect2(Vector2(-width*.35,0),g.view),false)
 h.box(g.view.x-width,0,width,g.view.y,"153849")
 var x=g.view.x-g.margin-350
 var y=(g.view.y-440)*.5
 var mid=x+166
 h.text(B.FAIR[d.spot],mid,y+31,23,"ffda8a",318)
 h.box(x,y+63,332,152,"fff5df",19)
 if target<3:
  var id=int(d.team[target])
  h.face(id,x+51,y+110,75)
  h.text(g.Life.PEOPLE[id] if id in crew else "Left by "+g.Life.PEOPLE[id],x+201,y+96,23,"173f48",206)
  h.text(B.LABELS[d.spot][target],x+201,y+128,18,"36745e",206)
  h.text("Wish   ·   "+B.HINTS[d.spot][target][(int(d.want)>>target)&1],mid,y+181,19,"173f48",312)
  for j in 2:choice(g,c,x,y+234+j*68,332,B.MATERIAL[d.spot][target][j],"fair_"+str(j),["ffca68","c5e6da"][j])
 else:
  for j in 3:h.face(int(d.team[j]),mid+86*(j-1),y+113,82)
  h.text("%d of 3 wishes matched"%B.score(d),mid,y+179,20,"173f48",300)
  if result=="":
   choice(g,c,x,y+234,332,"Open day   ·   Friendship +3","fair_0","ffca68")
   choice(g,c,x,y+302,332,"Market day   ·   $%d"%(12+5*B.score(d)),"fair_1","c5e6da")
  else:
   h.text(result,mid,y+262,20,"ffda8a",320)
   h.text("Built   ·   "+B.NEXT[int(d.levels[d.spot])-1],mid,y+319,19,"fff5df",320)
 choice(g,c,x,y+374,332,"Back to the bay" if result!="" else "Maybe later","fair_cancel","d9e7ef")
 h.ui=null
