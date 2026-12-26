extends RefCounted

const Book=preload("res://scripts/features/sun_book.gd")
const Room=preload("res://scripts/features/sun_room.gd")
const UI=preload("res://scripts/features/sun_ui.gd")
const PAGE="screen/sun"
const SUMMIT=20
const COURT=21
const STEP=deg_to_rad(4.)
const LINES={
 "gate":["Find the red flag on Cloud Peak.","Find the red flag on Cloud Peak."],
 "aim":["Line up the golden tip with the circle.","Center the golden tip in the ring."],
 "dial":["Turn the stones to make a sun.","Turn the disks to complete the sun."],
 "address":["Who should get this postcard?","Who gets the postcard?"]}
const NOTES=[
 ["Come by for ginger cake. It's still warm!","Have some warm ginger cake!"],
 ["I sketched the view in my red mittens.","I wore red gloves to paint this view."]]
var room=Room.new()
var place=-1
var mode=""
var progress
var cn=false
var message=""
var angle=0.
var tip:Vector3
var pending=-1
var spins=[0.,0.]
var drag_id=-1
var drag_x=0.
var photo_time=0.

func register(v):
 v.sun=self
 v.add_screen("sun",draw,back,command)
 v.add_action("cafe","tin","Mia's Old Coffee Tin",cafe,tin,true)
 v.add_action("cafe","wall","Photo Wall  ·  Mia's Reply",cafe,wall,true)

func tin(g):
 return g.sim.is_solo() and Book.read(g.s).stage<2

func wall(g):
 var p=Book.read(g.s)
 return p.choice==0 and (p.stage==5 or Book.ready(g.s))

func destination(g):
 var p=Book.read(g.s)
 if p.stage==1:return SUMMIT
 if p.stage in [2,3]:return COURT
 if Book.ready(g.s):return Book.PLACES[p.choice]
 return -1

func spot(c):
 var hills=c.stage.district.bay.highlands
 if c.point.distance_squared_to(hills.SUMMIT)<36.:return SUMMIT
 # Include the steps and both pillars, not the trail behind the pyramid.
 if Rect2(hills.PLAZA-Vector2(8.5,9.),Vector2(17,12.5)).has_point(c.point):return COURT
 return -1

func near(g,c):
 return g.sim.is_solo() and c.mode=="walk" and c.guide.destination<0 and spot(c)>=0

func label(g,c):
 var p=Book.read(g.s)
 if spot(c)==COURT:
  if p.stage<2:return "Read the inscription"
  return "Turn the sun disks" if p.stage==2 else "Enter the old post office"
 if p.stage==0:return "Postcard Under the Flag"
 if p.stage==1:return "Look east for the golden tip"
 if p.choice==1 and (p.stage==5 or Book.ready(g.s)):return "Open the summit guestbook"
 return "View postcard"

func cafe(g):
 if g.room!=0 or g.page!="site" or not g.sim.is_solo():return
 place=0
 cn=false
 progress=Book.read(g.s)
 if tin(g):show(g,"clue")
 elif wall(g):reply(g)

func enter(g,c):
 if not near(g,c) or g.page!=c.PAGE:return
 place=spot(c)
 c.next_point=null
 cn=false
 progress=Book.read(g.s)
 if place==SUMMIT:
  if progress.stage==0:show(g,"clue")
  elif progress.stage==1:aim(g)
  elif progress.stage<4:aim(g,true)
  elif progress.choice==1 and (Book.ready(g.s) or progress.stage==5):reply(g)
  else:show(g,"sent")
 elif progress.stage<2:show(g,"gate")
 elif progress.stage==2:
  spins=[0.,0.]
  show(g,"dial")
 else:inside(g,false)

func reply(g):
 if Book.ready(g.s) and not Book.claim(g.sim,place):return
 progress=Book.read(g.s)
 show(g,"reply")

func line():
 match mode:
  "clue":return Book.LINES[0]
  "photo":return Book.LINES[1]
  "room":return Book.LINES[2]
  "confirm":return Book.LINES[3+pending]
  "sent":return Book.LINES[3+progress.choice]
  "reply":
   var first=Book.LINES[5+progress.choice]
   var extra=NOTES[progress.choice]
   return [first[0]+" "+extra[0],first[1]+extra[1]]
 return LINES[mode]

func show(g,next):
 mode=next
 message=""
 drag_id=-1
 g.display(PAGE)
 g.say_english(line()[0])

func back(g):
 if g.page!=PAGE:return
 if mode=="confirm":
  pending=-1
  show(g,"address")
  return
 if is_instance_valid(room.viewport):
  room.release()
  g.venues.coast.stage.set_rendering(true)
 drag_id=-1
 mode=""
 if place==0:g.display("site")
 else:
  var c=g.venues.coast
  c.show(g,"walk")
  c.stage.update(0.,c.point,c.heading,false,true)
 place=-1

func inside(g,opening):
 g.venues.coast.stage.set_rendering(false)
 room.build(g,opening)
 show(g,"room")

# The finder looks through the existing summit camera at the real capstone.
# It never changes Alex's location, the walking camera's orbit or the clock.
func aim(g,complete=false):
 var s=g.venues.coast.stage
 tip=s.get_node("SunPyramid").position+Vector3.UP*20.5
 angle=0. if complete else STEP*3.
 photo_time=0.
 s.family.set_visible(false)
 focus(g)
 show(g,"photo" if complete else "aim")

func focus(g):
 var s=g.venues.coast.stage
 var hills=s.district.bay.highlands
 var eye=hills.SUMMIT
 s.cam.position=Vector3(eye.x,hills.height(eye)+2.35,eye.y)
 s.cam.fov=34.
 var ray=(tip-s.cam.position).rotated(Vector3.UP,angle)
 s.cam.look_at(s.cam.position+ray)
 # Put the tip slightly above the centre, leaving the slope in view.
 s.cam.rotate_object_local(Vector3.RIGHT,-atan(.27*tan(deg_to_rad(s.cam.fov*.5))))
 if s.lens_filter:s.lens_filter.set_shader_parameter("focus_m",ray.length())

func target(g):
 return g.view*Vector2(.5,.365)

func aligned(g):
 var s=g.venues.coast.stage
 var pixel=s.cam.unproject_position(tip)*g.view/Vector2(s.viewport.size)
 return s.cam.is_position_in_frustum(tip) and pixel.distance_to(target(g))<=23.

func pan(g,offset):
 angle=clampf(angle+offset,-STEP*5.,STEP*5.)
 focus(g)
 message=""

func capture_input(g,e):
 if g.page!=PAGE or mode!="aim":return false
 var mouse=e is InputEventMouseButton or e is InputEventMouseMotion
 if mouse and e.device==-1:return false
 if not mouse and not (e is InputEventScreenDrag or e is InputEventScreenTouch):return false
 var id=99 if mouse else e.index
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return false
  if e.pressed:
   if g.get_hit(e.position)!="" or drag_id>=0:return false
   drag_id=id
   drag_x=e.position.x
   return true
  if id==drag_id:
   drag_id=-1
   return true
 elif id==drag_id:
  pan(g,(e.position.x-drag_x)*.61/g.view.y)
  drag_x=e.position.x
  return true
 return false

func tick(g,dt):
 if g.page!=PAGE:return
 if place!=0 and not is_instance_valid(room.viewport):g.venues.coast.stage.resize(g.view)
 if mode=="photo":photo_time+=dt
 if mode=="dial":
  for i in 2:spins[i]=move_toward(spins[i],0.,dt*5.5)
 if mode=="room":room.update(dt)

func command(g,op):
 if g.page!=PAGE or not g.sim.is_solo():return
 var c=g.venues.coast
 if place==0:
  if g.room!=0:return
 elif not c.active or c.mode!="walk" or spot(c)!=place:return
 if op=="listen":
  g.say_english(line()[0])
  return
 if op=="cn":
  cn=not cn
  return
 match mode:
  "clue":
   if op!="take":return
   if progress.stage==0 and not Book.start(g.sim):return
   progress=Book.read(g.s)
   if place==0:
    back(g)
    g.activate("leave")
    if g.page==c.PAGE:c.guide.start(g,c,SUMMIT)
   else:aim(g)
  "aim":
   if op=="left":pan(g,STEP)
   elif op=="right":pan(g,-STEP)
   elif op=="snap":
    if not aligned(g):
     message="A little to the right" if angle>0. else "A little to the left"
    elif Book.photo(g.sim):
     progress=Book.read(g.s)
     aim(g,true)
  "gate","photo","sent":
   if op=="go":
    var id=SUMMIT if mode=="gate" else (COURT if mode=="photo" else destination(g))
    if id<0 or place==id:return
    back(g)
    c.guide.start(g,c,id)
   elif op=="read" and mode=="sent" and progress.stage==5:show(g,"reply")
  "dial":
   if op in ["turn:0","turn:1"]:
    var i=int(op.right(1))
    if Book.turn(g.sim,i):
     progress=Book.read(g.s)
     spins[i]+=1.
     message=""
   elif op=="open":
    if progress.left!=0 or progress.right!=0:message="Line up both gold lines with the sun."
    elif Book.unlock(g.sim):
     progress=Book.read(g.s)
     inside(g,true)
  "room":
   if op=="desk" and room.opened():show(g,"address" if progress.stage==3 else "sent")
  "address":
   if op in ["choose:0","choose:1"]:
    pending=int(op.right(1))
    show(g,"confirm")
  "confirm":
   if op=="send" and Book.send(g.sim,pending):
    progress=Book.read(g.s)
    pending=-1
    show(g,"sent")
  "reply":
   if op=="done":back(g)

func draw(g):
 UI.draw(g,self)
