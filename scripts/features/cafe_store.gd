extends RefCounted

const Floor=preload("res://scripts/features/cafe_floor.gd")
const CASES=[Vector3(-5.8,1.22,-1.52),Vector3(-2.33,1.12,-1.04),Vector3(6.26,1.22,-1.52)]
var menu=preload("res://scripts/features/cafe_menu.gd").new()

func register(v):
 v.cafe=self
 v.add_screen("cafe_menu",menu.draw,menu.back,menu.command)
 v.add_action("cafe","pictures","Menu  ·  Drinks and snacks",menu.open)

func job_label(g):return "Serve guests" if g.s.employed else "Apply for job"

func nearby(g):
 for i in g.cafe_people.size():
  if g.pos.distance_to(Floor.GUESTS[i])<1.68:return ["guest",i]
 if g.pos.distance_to(Vector2(0,6.98))<1.12:return ["exit"]
 if g.pos.y<1.47:
  if g.pos.x< -1.57:return ["sweets"]
  if g.pos.x>4.35:return ["drinks"]
  if g.pos.x>.86 and g.pos.x<2.2:return ["job"]
 return ["mia"]

func hud(g):
 var r=g.view.x-g.margin
 g.quiet.clock_button(g,"phone")
 g.button(g.margin+128,16,87,46,"More","cafe_more",g.PAPER,"",16)
 g.button(g.margin+225,16,131,46,"Menu","cafe_menu",g.CREAM,"cupcake",16)
 g.button(g.margin+366,16,131,46,job_label(g),"cafe_job",g.MINT,"briefcase",16)
 if g.Life.CafePaths.unlocked(g.sim):
  g.button(g.margin+507,16,140,46,"Career paths","cafe_paths",g.GOLD,"cup",16)
 g.button(r-86,16,86,46,"Exit","leave",g.PAPER,"",16)
 g.quiet.stick(g)
 var near=nearby(g)
 for i in g.cafe_people.size():
  var p=g.cam.unproject_position(g.cafe_people[i].node.position+Vector3.UP*2.02)
  if p.y<83 or p.y>g.view.y-52 or p.x<27 or p.x>g.view.x-27:continue
  g.ui.draw_circle(p,16,g.GOLD if near==["guest",i] else g.PAPER,true,-1,true)
  g.pic("chat",p.x,p.y,23)
  g.hit(g.rect(p.x-22,p.y-22,44,44),"cafe_guest_"+str(i))
 match near[0]:
  "guest":g.quiet.action_button(g,g.venues.cafe_guests.label(g,near[1]),"cafe_use","chat")
  "exit":g.quiet.action_button(g,"Coast Avenue","leave","compass")
  "sweets":g.quiet.action_button(g,"Snacks","cafe_use","cupcake")
  "drinks":g.quiet.action_button(g,"Drinks","cafe_use","cup")
  "job":g.quiet.action_button(g,job_label(g),"cafe_job","briefcase")
  _:g.quiet.action_button(g,"Order with Mia","cafe_use","chat")

func _guest(g,i):
 var offset=Floor.GUESTS[i]-g.pos
 if offset.length()>1.68:
  g.walk_to(Floor.GUESTS[i])
  if not g.path.is_empty():g.cafe_approach=i
  return
 g.hero.aim=atan2(offset.x,offset.y)
 g.venues.cafe_guests.open(g,i)

func approach(g):
 var i=g.cafe_approach
 if i<0:return
 if g.pos.distance_to(Floor.GUESTS[i])<=1.33:_guest(g,i)
 elif g.path.is_empty():g.cafe_approach=-1

func _mia(g):
 if g.page=="":g.display("site")
 g.venues.learning.chat_here(g,0)

func _job(g):
 if g.s.employed:g.venues.cafe_shift.start(g)
 else:g.begin_exchange("hire")

func action(g,op):
 match op:
  "cafe_more":
   if g.page=="":g.display("site")
   g.activate("site_more")
  "cafe_menu":menu.open(g)
  "cafe_job":_job(g)
  "cafe_paths":g.venues.cafe_paths.open(g)
  "cafe_guest_0","cafe_guest_1","cafe_guest_2":_guest(g,int(op.right(1)))
  "cafe_use":
   var near=nearby(g)
   match near[0]:
    "guest":_guest(g,near[1])
    "exit":g.activate("leave")
    "sweets":menu.open(g,2)
    "drinks":menu.open(g,1)
    "job":_job(g)
    _:_mia(g)

func tap(g,p):
 for i in g.cafe_people.size():
  var actor=g.cafe_people[i].node.position
  var a=g.cam.unproject_position(actor+Vector3.UP*.4)
  var b=g.cam.unproject_position(actor+Vector3.UP*1.48)
  if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))<24:
   _guest(g,i)
   return
 if p.distance_to(g.cam.unproject_position(g.clerk.node.position+Vector3.UP*1.22))<36:
  _mia(g)
  return
 for i in CASES.size():
  var pt=g.cam.unproject_position(CASES[i])
  if (p-pt).abs().x<53 and absf(p.y-pt.y)<31:
   menu.open(g,1 if i==2 else 2)
   return
 g.touch_scene(p)
