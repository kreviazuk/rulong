extends RefCounted

const Rules=preload("res://scripts/features/quay/wheel_rules.gd")
const INK="15384b"
const GLASS="102f43e8"
const CREAM="fffaec"
const GOLD="ffcf64"
const MINT="a3edce"
const BUTTONS={
 "ride":Rect2(274,362,216,62),"hunt":Rect2(510,362,216,62),
 "motion":Rect2(682,14,179,46),"exit":Rect2(873,14,113,46),
 "left":Rect2(16,374,97,60),"right":Rect2(124,374,97,60),
 "slow":Rect2(739,374,112,60),"snap":Rect2(862,374,122,60),
 "keep":Rect2(320,252,170,54),"end":Rect2(510,252,170,54)
}
const PHASES={"boarding":"Boarding","rising":"Going up","summit":"At the top","falling":"Going down","landing":"Arriving"}
const MOVING=["rising","summit","falling"]
const HOLD=0.16

var confirming=false
var turn=0.0
var preview:ImageTexture
var _pressed=""
var _held=0.0
var _last_x=0.0
var _drag=0.0

func _lift():
 _pressed=""
 _held=0.0
 turn=0.0

func reset():
 _lift()
 confirming=false
 _drag=0.0
 preview=null

# A single temporary print from the game viewport, never the host screen.
# Reading pixels is only needed on the shutter press, never while panning.
func snapshot(view:SubViewport,crop:bool):
 if DisplayServer.get_name()=="headless":return
 var image=view.get_texture().get_image()
 if image==null or image.is_empty():return
 if crop:
  var scale=Vector2(image.get_size())/Vector2(1000,450)
  image=image.get_region(Rect2i(Rules.FRAME.position*scale,Rules.FRAME.size*scale))
 image.resize(roundi(image.get_width()*144.0/image.get_height()),144,Image.INTERPOLATE_BILINEAR)
 preview=ImageTexture.create_from_image(image)

func step(dt):
 if _pressed in ["left","right"]:
  _held+=dt
  if _held>=HOLD and turn==0.0:
   turn=-1.0 if _pressed=="left" else 1.0
   # A long press continues the same ten-degree step as a tap.
   _drag+=deg_to_rad(10.0)*turn

func take_drag():
 var delta=_drag
 _drag=0.0
 return delta

func _hit(ride,p):
 if not Rect2(0,0,1000,450).has_point(p):return ""
 if confirming:
  for id in ["keep","end"]:
   if BUTTONS[id].has_point(p):return id
  return ""
 if ride.phase in ["landing","returning","done"]:return ""
 if BUTTONS.motion.has_point(p):return "motion"
 if ride.phase=="ready":
  for id in ["ride","hunt"]:
   if BUTTONS[id].has_point(p):return id
  return ""
 if BUTTONS.exit.has_point(p):return "exit"
 if ride.phase in MOVING:
  for id in ["left","right","slow","snap"]:
   if BUTTONS[id].has_point(p):return id
  return "pan"
 return ""

# The Desk owns the pointer. Sliding off a button consumes the gesture,
# even if that finger later lifts over a different action.
func input(ride,kind,p):
 if kind=="cancel":
  _lift()
  _drag=0.0
  return ""
 if kind=="down":
  if _pressed!="":return ""
  _pressed=_hit(ride,p)
  _last_x=p.x
  return ""
 if _pressed=="" or kind not in ["move","up"]:return ""
 if _pressed=="pan":
  if ride.phase in MOVING:
   _drag+=deg_to_rad((_last_x-p.x)*0.12)
   _last_x=p.x
  if kind=="up":_lift()
  return ""
 if _hit(ride,p)!=_pressed:
  _lift()
  return ""
 if kind!="up":return ""
 var id=_pressed
 if turn!=0.0:id=""
 _lift()
 if id=="exit" or id=="keep":
  confirming=id=="exit"
  return ""
 if id=="end":confirming=false
 return id

func _button(h,id,label,bg=GLASS,fg=CREAM,offset=0):
 var r:Rect2=BUTTONS[id]
 var c=r.get_center()
 var p=r.position
 h.box(p.x,p.y+3,r.size.x,r.size.y,"0a273960",18)
 h.box(p.x,p.y,r.size.x,r.size.y,bg,18)
 if id==_pressed:h.box(p.x,p.y,r.size.x,r.size.y,"40999a55",18)
 h.text(label,c.x+offset,c.y,19,fg,r.size.x-14-absf(offset)*2)

func _wheel(h,c,angle):
 var ring=Color(MINT)
 h.ui.draw_arc(c,15,0,TAU,32,ring,2,true)
 for i in 6:
  var edge=c+Vector2(sin(angle+i*PI/3),cos(angle+i*PI/3))*15
  h.ui.draw_line(c,edge,ring,1.5,true)
  h.dot(edge.x,edge.y,4 if i==0 else 2.5,GOLD if i==0 else CREAM)
 h.dot(c.x,c.y,3,GOLD)

func _camera(h,x,y):
 h.box(x-14,y-9,28,19,INK,5)
 h.box(x-8,y-12,14,6,INK,2)
 h.dot(x,y,7,GOLD)
 h.dot(x,y,4,INK)
 h.dot(x+10,y-5,1.5,GOLD)

func _motion(h,on):
 _button(h,"motion","Low motion",MINT if on else GLASS,INK if on else CREAM,-19)
 h.box(812,27,37,20,"287b73" if on else "547186",10)
 h.dot(839 if on else 822,37,7,CREAM)

func _ready(h,ride):
 h.box(16,14,180,46,GLASS,21)
 _wheel(h,Vector2(45,37),0.0)
 h.text("At the pier",121,37,20,CREAM)
 _motion(h,ride.low_motion)
 h.box(254,281,492,158,GLASS,24)
 h.text("Take a ride above the bay",500,306,23,CREAM)
 h.text("Drag to enjoy the view or snap three landmarks.",500,337,17,MINT,460)
 _button(h,"ride","Scenic ride",MINT,INK)
 _button(h,"hunt","Photo hunt",GOLD,INK,16)
 _camera(h,547,393)

func _status(h,ride):
 h.box(16,14,209,46,GLASS,21)
 _wheel(h,Vector2(44,37),ride.angle)
 h.text(PHASES[ride.phase],116,37,17,CREAM,96)
 var metres=roundi(Rules.RADIUS*(1-cos(ride.angle)))
 h.text("%d m"%metres,192,37,17,GOLD,49)
 if ride.phase!="landing":
  _motion(h,ride.low_motion)
  _button(h,"exit","End ride")
 if not ride.hunt:return
 h.box(262,14,393,46,GLASS,21)
 for i in Rules.NAMES.size():
  var x=286+126*i
  var found=ride.rules.found.has(i)
  h.dot(x,37,9,MINT if found else "7493a1")
  if found:
   h.line(x-4,37,x-1,40,INK,2.5)
   h.line(x-1,40,x+5,33,INK,2.5)
  else:h.dot(x,37,6,INK)
  h.text(Rules.NAMES[i],x+59,37,16,MINT if found else CREAM,96)

func _finder(h,ride,target):
 var fresh=target>=0 and not ride.rules.found.has(target)
 var color=Color(GOLD if fresh else (MINT if target>=0 else CREAM))
 for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
  var p=Rules.FRAME.get_center()+corner*Rules.FRAME.size*0.5
  var path=PackedVector2Array([p-Vector2(corner.x*23,0),p,p-Vector2(0,corner.y*20)])
  h.ui.draw_polyline(path,Color("112e4099"),7,true)
  h.ui.draw_polyline(path,color,3,true)
 if target>=0:
  h.box(428,298,144,34,GLASS,17)
  h.text(Rules.NAMES[target],500,315,18,color)

func _controls(h,ride):
 for id in ["left","right"]:
  var d=-1 if id=="left" else 1
  var x=36 if id=="left" else 201
  _button(h,id,id.capitalize(),GLASS,CREAM,-d*10)
  h.line(x-d*8,395,x,404,CREAM,3)
  h.line(x,404,x-d*8,413,CREAM,3)
 _button(h,"slow","Slow down" if not ride.slow else "Speed up",MINT if ride.slow else GLASS,INK if ride.slow else CREAM)
 _button(h,"snap","Snap",GOLD,INK,17)
 _camera(h,890,404)
 var hunting=ride.hunt and ride.rules.found.size()<Rules.NAMES.size()
 var target=Rules.target(ride.art.camera) if hunting else -1
 if hunting:_finder(h,ride,target)
 if ride.notice_time>0.0 and preview:
  _postcard(h,ride)
  return
 var tip=""
 if ride.notice_time>0.0:tip=ride.notice
 elif hunting:tip=_hint(ride,target)
 if tip!="":
  h.box(300,382,400,44,GLASS,20)
  h.text(tip,500,404,18,GOLD if ride.notice_time>0.0 else CREAM,374)

func _hint(ride,target):
 if target>=0 and not ride.rules.found.has(target):return "In frame! Tap Snap."
 # Objects behind a side window cannot be projected. Use their bearing
 # instead so the hint still works with the camera at either limit.
 var nearest=TAU
 var name=""
 for i in Rules.LANDMARKS.size():
  if ride.rules.found.has(i):continue
  var dir=Rules.LANDMARKS[i]-ride.art.camera.global_position
  var offset=atan2(dir.x,-dir.z)-ride.yaw
  if absf(offset)<absf(nearest):
   nearest=offset
   name=Rules.NAMES[i].to_lower()
 return "Look %s for the %s."%["left" if nearest<0 else "right",name]

func _postcard(h,ride):
 var width=roundi(72.0*preview.get_width()/preview.get_height())
 var x=269+width
 var center=(x+730)*.5
 h.box(253,347,478,94,"0c283962",16)
 h.box(253,344,478,94,CREAM,16)
 h.ui.draw_texture_rect(preview,Rect2(265,355,width,72),false)
 var caption="Sky Wheel   ·   Maple Bay"
 if ride.hunt:caption="%d of 3 found   ·   %d pts"%[ride.rules.found.size(),ride.score]
 h.text(ride.notice,center,376,20,INK,706-x)
 h.text(caption,center,407,16,"257767",706-x)

func _confirm(h,ride):
 h.box(0,0,1000,450,"071e3480")
 h.box(292,119,416,211,GLASS,24)
 h.text("Return to the platform?",500,165,25,CREAM)
 var detail="You'll keep your %d points."%ride.score if ride.score else "This will end your ride early."
 h.text(detail,500,210,18,MINT,380)
 _button(h,"keep","Keep riding",MINT,INK)
 _button(h,"end","End ride",GOLD,INK)

func draw(h,ride):
 if ride.phase=="ready":_ready(h,ride)
 elif PHASES.has(ride.phase):
  _status(h,ride)
  if ride.phase in MOVING:_controls(h,ride)
  if confirming:_confirm(h,ride)
 if ride.fade>0.0:h.box(0,0,1000,450,Color(Color(INK),ride.fade))
