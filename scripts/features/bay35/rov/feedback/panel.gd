extends "controls.gd"

const FONT = preload("res://assets/maple.ttf")
const WORDS = preload("words.tres")
const OCEAN = Color("092638ed")
const GLASS = Color("092638d4")
const DEEP = Color("072337")
const LINE = Color("a7eeff56")
const PAPER = Color("f6fcf9")
const FOAM = Color("b9e0ea")
const MINT = Color("75f3d1")
const GOLD = Color("ffca61")
const CORAL = Color("ff9974")
const IDS = ["case","camera","radio","lamp","compass","bottle"]
const NAMES = ["Orange case","Camera","Yellow radio","Red lantern","Compass","Green bottle"]
const COLORS = [Color("ff9147"),PAPER,Color("ffdb59"),Color("ff7460"),GOLD,MINT]
const ZONES = ["Wreck","Reef","Seagrass"]
const CLUES = {
 "case":["The orange case is beneath the beam.","Aim between the posts, below the beam."],
 "camera":["Find the camera behind the beam.","Approach the camera from the right of the wreck."],
 "radio":["The yellow radio is west of the wreck.","The radio sits on a low ledge."],
 "lamp":["Find the red lantern past the western reef.","The lantern is just above the sand."],
 "compass":["Look east of the wreck for a gold compass.","Hover above the sand near the seagrass."],
 "bottle":["Find the bottle beyond the eastern seagrass.","Look above the ledge for green glass."]
}
const NOTES = {
 "fast":"Too fast · Tap Hold to brake","fish":"Wait for the fish to pass",
 "full":"Basket full · Return to the beach","duplicate":"Already collected · Switch echoes",
 "blocked":"Steer around the obstacle","hold":"Hold on · Thrusters compensating",
 "drift":"Hold off · Drifting","saved":"In the basket · Scan again or return",
 "low":"Low power · Return soon","empty":"No echoes here · Move and scan again",
 "repeat":"Replay clue"
}
var _ui: Control
var _zh := false
var _styles := {}
var _card := Rect2()
var _pad := 0.

static func entry_label(chinese: bool) -> String:
 return WORDS.line("Marine Research Station",chinese)

func line(s) -> String:
 var focused: bool = s.phase == "dive" and s.focus in s.echoes
 var id: String = s.focus if focused else s.mission
 var near: bool = focused and s.aim.get("distance",99.) < 3.0
 return CLUES[id][int(near)]

func _t(en: String) -> String:
 return WORDS.line(en,_zh)

func _hit(id: String,x: float,y: float,w: float,h: float):
 rectangles["rov:"+id] = Rect2(x,y,w,h)

func _r(id: String) -> Rect2:
 return rectangles["rov:"+id]

func layout(s):
 rectangles.clear()
 var size: Vector2 = s.size
 _pad = clampf(s.margin,16.,maxf(24.,size.x*.5-462.))
 var c := size * .5
 var right := size.x - _pad
 var bottom := size.y - 16.
 if s.paused:
  _card = Rect2(c - Vector2(279,185),Vector2(558,370))
  _hit("pause",c.x+6.,c.y+111.,246.,50.)
  _hit("exit",c.x-252.,c.y+111.,246.,50.)
  _hit("language",_card.end.x-83.,_card.position.y+13.,62.,44.)
 elif s.phase == "check":
  _card = Rect2(right-381.,c.y-196.,376.,392.)
  var p := _card.position
  _hit("exit",_pad,16.,132.,46.)
  _hit("language",p.x+295.,p.y+18.,61.,44.)
  _hit("repeat",p.x+20.,p.y+217.,115.,44.)
  _hit("mute",p.x+142.,p.y+217.,46.,44.)
  _hit("mission",p.x+195.,p.y+217.,161.,44.)
  var checks: Array = s.get("diagnostics",[true,true,true])
  if checks.size() == 3 and not false in checks:
   _hit("launch",p.x+20.,p.y+318.,336.,54.)
 elif s.phase == "report":
  _card = Rect2(c-Vector2(358,202),Vector2(716,404))
  _hit("language",c.x+273.,c.y-184.,62.,44.)
  _hit("retry",c.x+6.,c.y+126.,327.,52.)
  _hit("exit",c.x-333.,c.y+126.,327.,52.)
 elif s.phase == "dive":
  _hit("pause",right-47.,12.,47.,48.)
  _hit("return",right-137.,12.,83.,48.)
  _hit("language",right-202.,12.,58.,48.)
  _hit("mute",right-257.,12.,48.,48.)
  _hit("repeat",c.x+141.,12.,48.,52.)
  _hit("stick",_pad+9.,bottom-145.,144.,144.)
  for i in 4:
   _hit(["scan","next","hold","view"][i],c.x-211.+i*107.,bottom-52.,101.,52.)
  _hit("up",right-135.,bottom-162.,66.,50.)
  _hit("down",right-135.,bottom-50.,66.,50.)
  _hit("left",right-204.,bottom-106.,64.,50.)
  _hit("right",right-64.,bottom-106.,64.,50.)
  _hit("grab",right-135.,bottom-106.,66.,50.)

func _box(r: Rect2,color:=GLASS,radius:=14,edge:=LINE):
 var key := [color,radius,edge]
 if not _styles.has(key):
  var style := StyleBoxFlat.new()
  style.bg_color = color
  style.set_corner_radius_all(radius)
  style.set_border_width_all(1)
  style.border_color = edge
  style.shadow_size = 3
  style.shadow_color = Color("02203333")
  style.shadow_offset = Vector2(0,2)
  _styles[key] = style
 _ui.draw_style_box(_styles[key],r)

func _label(value: String,at: Vector2,px:=16,color:=PAPER,width:=320.,left:=false):
 var length := FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if length > width:
  px = maxi(10,floori(px*width/length))
  length = FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var baseline := at+Vector2(0. if left else -.5*length,.5*(FONT.get_ascent(px)-FONT.get_descent(px)))
 _ui.draw_string(FONT,baseline.round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _button(id: String,key: String,fill:=GLASS,px:=16,icon:=""):
 var r := _r(id)
 var ink := DEEP if fill in [GOLD,MINT,PAPER] else PAPER
 _box(r,fill.lightened(.18) if _held("rov:"+id) else fill,13)
 var offset := 0.
 if not icon.is_empty():
  _icon(icon,r.get_center() if key.is_empty() else Vector2(r.position.x+21.,r.get_center().y),ink)
  if not key.is_empty(): offset = 12.
 if not key.is_empty():
  _label(_t(key),r.get_center()+Vector2(offset,0),px,ink,r.size.x-14.-offset*2.)

func _bar(pos: Vector2,width: float,ratio: float,tint: Color):
 _ui.draw_line(pos,pos+Vector2(width,0),LINE,4.,true)
 _ui.draw_line(pos,pos+Vector2(width*clampf(ratio,0.,1.),0),tint,4.,true)

func _stroke(center: Vector2,points: Array,color: Color,thickness:=2.):
 var path := PackedVector2Array()
 for v in points: path.append(center+v)
 _ui.draw_polyline(path,color,thickness,true)

func _icon(id: String,c: Vector2,tint: Color):
 match id:
  "pause":
   for i in [-1,1]: _ui.draw_line(c+Vector2(4*i,-8),c+Vector2(4*i,8),tint,4.,true)
  "repeat":
   _ui.draw_arc(c,8.,-PI/2.,PI,30,tint,2.,true)
   _stroke(c,[Vector2(-3,-12),Vector2(1,-8),Vector2(-3,-4)],tint)
  "mute","audio":
   _stroke(c,[Vector2(0,-8),Vector2(-6,-3),Vector2(-10,-3),Vector2(-10,3),Vector2(-6,3),Vector2(0,8),Vector2(0,-8)],tint)
   if id == "mute":
    for k in [-1,1]: _ui.draw_line(c+Vector2(4,4*k),c+Vector2(11,-4*k),tint,2.,true)
   else:
    for r in [6.,10.]: _ui.draw_arc(c,r,-.9,.9,18,tint,2.,true)
  "up","down","left","right":
   var v: Vector2 = {"up":Vector2.UP,"down":Vector2.DOWN,"left":Vector2.LEFT,"right":Vector2.RIGHT}[id]
   var w := v.orthogonal()
   _stroke(c,[-4.*v-7.*w,3.*v,-4.*v+7.*w],tint,2.6)
  "scan":
   for radius in [5.,9.]: _ui.draw_arc(c,radius,0.,TAU,32,tint,1.4,true)
   _ui.draw_line(c,c+Vector2(7,-7),tint,2.,true)
   _ui.draw_circle(c,2.,tint,true,-1.,true)
  "check":
   _stroke(c,[Vector2(-5,0),Vector2(-1,4),Vector2(6,-4)],tint,2.4)

func draw(ui: Control,s):
 _ui = ui
 _zh = s.chinese
 if s.paused: _pause(s)
 elif s.phase == "check": _check(s)
 elif s.phase == "report": _report(s)
 elif s.phase == "dive": _dive(s)
 else:
  var c: Vector2 = s.size*.5
  var p := Vector2(c.x,s.size.y-60.)
  _box(Rect2(p-Vector2(132,29),Vector2(264,58)))
  _label(_t("Descending" if s.phase == "descend" else ("Reserve power · Surfacing" if s.low else "Surfacing")),p-Vector2(0,5),18,PAPER,240.)
  _bar(p+Vector2(-110,15),220.,s.phase_time/(2. if s.phase=="descend" else 2.4),MINT)
 if rectangles.has("rov:language"): _button("language","EN" if _zh else "\u4e2d\u6587")
 if rectangles.has("rov:mute"): _button("mute","",GLASS,15,"mute" if s.muted else "audio")
 _ui = null

func _check(s):
 var p := _card.position
 var i := IDS.find(s.mission)
 _button("exit","Leave")
 _box(_card,OCEAN,24)
 _label(_t("White Sand Beach")+"  /  ROV 35",p+Vector2(22,23),13,MINT,250.,true)
 _label(_t("ROV dive"),p+Vector2(20,54),28,PAPER,262.,true)
 var checks: Array = s.get("diagnostics",[true,true,true])
 for index in 3:
  var a := p+Vector2(20+index*114,81)
  _box(Rect2(a,Vector2(108,35)),Color("164354"),11)
  if index < checks.size() and checks[index]:
   _icon("check",a+Vector2(17,17),MINT)
  else:
   for side in [-1,1]:
    var delta := Vector2(5,5*side)
    _ui.draw_line(a+Vector2(17,17)-delta,a+Vector2(17,17)+delta,Color("ff6a6f"),2.5,true)
  _label(_t(["Power","Sonar","Arm"][index]),a+Vector2(63,17),14,PAPER,73.)
 _ui.draw_circle(p+Vector2(27,141),5.,COLORS[i],true,-1.,true)
 _label("%02d / 06   ·   "%[i+1]+_t(ZONES[s.targets[i].zone]),p+Vector2(41,141),15,GOLD,310.,true)
 _label(line(s),p+Vector2(20,171),18,PAPER,336.,true)
 _label(_t(line(s) if _zh else "Listen for the location. Recover the item, then return."),p+Vector2(20,195),14,FOAM,336.,true)
 _button("mission","Next mission")
 _button("repeat","Repeat",GLASS,16,"repeat")
 _label(_t("Use the left stick to move and the arrows to turn or dive."),p+Vector2(188,279),14,FOAM,333.)
 _label(_t("Scan, steer around obstacles, then hold to grab."),p+Vector2(188,300),15,PAPER,333.)
 if rectangles.has("rov:launch"):
  _button("launch","Launch",GOLD,21)
 else:
  _box(Rect2(p+Vector2(20,318),Vector2(336,54)),Color("842339"),13,Color("ff6a6f"))
  _label(_t("Check failed. Leave and re-enter."),p+Vector2(188,345),17,PAPER,315.)


func _dive(s):
 var c: Vector2 = s.size*.5
 var ready: bool = s.ready == "ok" and not s.aim.is_empty()
 var id: String = s.focus if s.focus in s.echoes else s.mission
 _marker(s,ready)
 _box(Rect2(_pad,12,255,52))
 var tint := CORAL if s.battery < 19. else MINT
 var b := Vector2(_pad+16.,32.)
 _label("%d%%"%ceili(s.battery),b,16,tint,57.,true)
 _bar(b+Vector2(0,15),50.,s.battery*.01,tint)
 _label(_t(ZONES[s.zone]),Vector2(_pad+134.,28.),15,PAPER,100.)
 _label("%.1f m   ·   %.2f m/s"%[maxf(0.,5.4-s.pos.y),s.vel.length()],Vector2(_pad+133.,48.),13,FOAM,121.)
 _label("%d / 3"%s.cargo.size(),Vector2(_pad+222.,28.),14)
 for j in 3:
  var tone: Color = COLORS[IDS.find(s.cargo[j])] if j < s.cargo.size() else LINE
  _ui.draw_rect(Rect2(_pad+201.+j*15.,44.,12.,7.),tone)
 var subtitle := Vector2(c.x-29.,38.)
 _box(Rect2(c.x-196.,12.,330.,52.))
 _label(line(s),subtitle-Vector2(0,10),16,PAPER,310.)
 var sub := _t(line(s)) if _zh else _t("Primary" if id==s.mission else "Bonus")+"   /   "+_t(NAMES[IDS.find(id)])
 _label(sub,subtitle+Vector2(0,11),14,MINT,306.)
 _button("repeat","",GLASS,15,"repeat")
 _button("pause","",GLASS,15,"pause")
 _button("return","Return")
 _radar(s)
 _joystick()
 for key in ["up","down","left","right"]:
  var r := _r(key)
  _box(r,MINT if _held("rov:"+key) else GLASS)
  var color := DEEP if _held("rov:"+key) else PAPER
  _icon(key,r.get_center()-Vector2(0,7),color)
  _label(_t({"up":"Rise","down":"Dive","left":"Left","right":"Right"}[key]),r.get_center()+Vector2(0,10),13,color,57.)
 _button("grab","Grab",MINT if ready else GOLD)
 _button("scan","Scan",MINT if s.echoes.is_empty() else GLASS,16,"scan")
 _button("next","Next echo")
 _button("hold","Holding" if s.hold else "Hold",MINT if s.hold else GLASS)
 _button("view",{"chase":"Chase","cockpit":"Cockpit","arm":"Claw"}[s.view])
 # Keep the lower centre clear for propellers and the basket transfer.
 var p := Vector2(s.size.x-_pad-128.,128.)
 _box(Rect2(p-Vector2(128,54),Vector2(256,108)))
 var i := IDS.find(s.mission)
 var secured: bool = s.mission in s.cargo
 var target := _t("Primary")+"   /   "+_t(NAMES[i])
 if secured: _icon("check",p+Vector2(-107,-33),MINT)
 else: _ui.draw_circle(p+Vector2(-107,-33),4.,COLORS[i],true,-1.,true)
 _label(target,p+Vector2(8,-33),14,MINT if secured else FOAM,199.)
 _label(_t(_guide(s)),p-Vector2(0,5),17,MINT if ready or s.arm else GOLD,235.)
 if s.arm > 0.:
  _bar(p+Vector2(-107,24),214.,s.arm,MINT)
 elif s.aim.is_empty():
  _label(_t("Press Hold to stop drifting."),p+Vector2(0,25),15,FOAM,232.)
 else:
  var b1: float = rad_to_deg(s.aim.angle)
  var b2: float = s.aim.dy
  var turn := _t("Ahead") if absf(b1)<3. else ("← " if b1<0 else "→ ")+str(roundi(absf(b1)))+"°"
  var lift := _t("On level") if absf(b2)<.19 else _t("Up" if b2>0 else "Down")+" %.2f m"%absf(b2)
  var detail := _t("Claw error")+" %.2f m"%s.aim.reach if s.aim.distance<2.8 else _t("Range")+" %.1f m"%s.aim.distance
  _label(turn+"   /   "+lift,p+Vector2(0,17),14,FOAM,230.)
  _label(detail,p+Vector2(0,36),14,FOAM,230.)

func _guide(s) -> String:
 if s.arm > 0.: return "Claw extending" if s.arm < .45 else "Stowing item"
 if s.ready == "full": return NOTES.full
 if s.ready == "ok": return "On target · Grab now"
 if s.note in NOTES: return NOTES[s.note]
 if s.contact: return "Back away and turn"
 if s.battery<16. and fmod(s.time,6.) < 2.: return NOTES.low
 if s.aim.is_empty(): return "Scan for echoes"
 if s.occluded or s.ready=="blocked": return NOTES.blocked
 if s.ready == "fish": return NOTES.fish
 if s.ready == "fast": return "Hold still" if s.hold else NOTES.fast
 if absf(s.aim.angle) > deg_to_rad(15.): return "Turn left" if s.aim.angle<0 else "Turn right"
 if absf(s.aim.dy) > .28: return "Rise slightly" if s.aim.dy>0 else "Dive slightly"
 if s.aim.distance < 1.55: return "Back up"
 if s.aim.distance > 1.88: return "Move closer"
 return "Align the claw"

func _marker(s,ready: bool):
 if s.aim.is_empty() or s.arm>0.: return
 var p: Vector2 = s.marker*s.size
 if not Rect2(Vector2(12,76),s.size-Vector2(24,156)).has_point(p): return
 var tint := MINT if ready else (CORAL if s.occluded else GOLD)
 for i in 4:
  var a: float = i*PI*.5
  _ui.draw_arc(p,18.,a+.32,a+1.25,12,Color("06233498"),5.,true)
  _ui.draw_arc(p,18.,a+.32,a+1.25,12,tint,2.4,true)
 var label := p+Vector2(0,37 if p.y<118. else -37)
 _box(Rect2(label-Vector2(31,12),Vector2(62,24)),GLASS,8)
 _label("%.1f m"%s.aim.distance,label,14,tint,54.)

func _radar(s):
 var p := Vector2(_pad+76.,150.)
 _ui.draw_circle(p,66.,GLASS,true,-1.,true)
 for r in [22.,44.,66.]: _ui.draw_arc(p,r,0.,TAU,64,LINE,1.2,true)
 for v in [Vector2.DOWN,Vector2.RIGHT]: _ui.draw_line(p-64.*v,p+64.*v,LINE,1.,true)
 # North and contacts rotate with the bow. This scope never dispatches input.
 var north := Vector2.UP.rotated(-s.yaw)
 if s.scans > 0:
  # Show only obstacles blocking this depth. A plate disappears once
  # the sub has risen high enough to pass over it.
  var boat := Vector2(s.pos.x,s.pos.z)
  for item in s.obstacles:
   var box: AABB = item.box
   if box.end.y < s.pos.y-.4 or box.position.y > s.pos.y+.4: continue
   var a := Vector2(box.position.x,box.position.z)
   var b := Vector2(box.end.x,box.end.z)
   var shape := PackedVector2Array()
   for corner in [a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]:
    shape.append(p+((corner-boat)*6.).rotated(-s.yaw).limit_length(57.))
   if boat.distance_to((a+b)*.5) > 10.: continue
   shape.append(shape[0])
   _ui.draw_polyline(shape,Color("70adbb"),1.5,true)
 _label("N",p+72.*north,12,PAPER)
 if s.ping < 2.:
  for delay in [0.,.48]:
   var t := clampf((s.ping-delay)/1.5,.01,.99)
   _ui.draw_arc(p,55. if s.reduced else 64.*t,0.,TAU,64,Color(MINT,1.-t),2.,true)
 for hit in s.sonar:
  var dot: Vector2 = p+Vector2.UP.rotated(hit.angle)*clampf(hit.distance*6.,10.,59.)
  var active: bool = hit.id == s.focus
  _ui.draw_circle(dot,4.,GOLD if active else MINT,true,-1.,true)
  if active: _ui.draw_arc(dot,7.,0.,TAU,24,GOLD,1.4,true)
 _ui.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-7),p+Vector2(5,5),p+Vector2(0,3),p+Vector2(-5,5)]),PAPER)
 var foot := p+Vector2(0,92)
 _box(Rect2(foot-Vector2(72,12),Vector2(144,24)),GLASS,9)
 var flow := Vector2(s.current.x,s.current.z).rotated(-s.yaw).normalized()
 var side := flow.orthogonal()
 _stroke(foot+Vector2(55,0),[-7.*flow,7.*flow,flow+4.*side,7.*flow,flow-4.*side],MINT,1.7)
 _label(_t("Echoes")+" %d   "%s.echoes.size()+_t("Flow")+" %.2f"%s.current.length(),foot-Vector2(11,0),13,FOAM,109.)

func _joystick():
 var p := _r("stick").get_center()
 _ui.draw_circle(p,66.,Color("09263885"),true,-1.,true)
 _ui.draw_arc(p,66.,0.,TAU,72,LINE,2.,true)
 for key in ["up","down","left","right"]:
  var v: Vector2 = {"up":Vector2.UP,"down":Vector2.DOWN,"left":Vector2.LEFT,"right":Vector2.RIGHT}[key]
  _icon(key,p+51.*v,FOAM)
 var thumb := p+_stick*THROW
 _ui.draw_circle(thumb,24.,Color(MINT,.65) if _held("rov:stick") else Color(PAPER,.36),true,-1.,true)
 _ui.draw_arc(thumb,24.,0.,TAU,40,FOAM,1.5,true)

func _pause(s):
 _ui.draw_rect(Rect2(Vector2.ZERO,s.size),Color("02203373"))
 var p := _card.position
 _box(_card,OCEAN,24)
 _label(_t("Dive paused"),p+Vector2(26,36),24,PAPER,370.,true)
 var labels := ["Move and strafe","Turn left or right","Rise or dive","Hold position","Scan","Switch echoes","Grab","Cycle views","Return","Read the clue again"]
 var keys := ["WASD","Q / E","R / F",_t("Space"),"G","Tab","X","V","H","T"]
 for i in 10:
  var k := p+Vector2(26.+float(i%2)*256.,89.+floorf(i*.5)*35.)
  _box(Rect2(k-Vector2(0,14),Vector2(66,28)),Color("164354"),9)
  _label(keys[i],k+Vector2(33,0),14,MINT,56.)
  _label(_t(labels[i]),k+Vector2(77,0),15,PAPER,163.,true)
 _label(_t("Use Hold to brake between moves."),p+Vector2(279,261),15,FOAM,500.)
 _button("pause","Resume",GOLD,18)
 _button("exit","Leave")

func _report(s):
 _ui.draw_rect(Rect2(Vector2.ZERO,s.size),Color("02203344"))
 var p := _card.position
 _box(_card,OCEAN,24)
 var done: bool = s.mission in s.cargo
 _label(_t("Dive log")+"   /   ROV 35",p+Vector2(24,23),14,FOAM,320.,true)
 _label(_t("Target recovered" if done else ("Returned safely" if s.cargo.is_empty() else "Other finds recovered")),p+Vector2(24,54),24,MINT if done else GOLD,550.,true)
 _route(s,Rect2(p+Vector2(25,84),Vector2(303,225)))
 _label(_t("Recovered")+"   %d / 3"%s.cargo.size(),p+Vector2(359,94),17,FOAM,300.,true)
 for i in 3:
  var loc := p+Vector2(359,128+34*i)
  if i<s.cargo.size():
   var id: String = s.cargo[i]
   var index := IDS.find(id)
   _ui.draw_circle(loc+Vector2(5,0),5.,COLORS[index],true,-1.,true)
   _label(_t(NAMES[index]),loc+Vector2(22,0),17,PAPER,181.,true)
   _label(_t("Primary" if id==s.mission else "Bonus"),loc+Vector2(279,0),14,GOLD,92.)
  elif i==0: _label(_t("Empty basket"),loc,16,FOAM,300.,true)
  _ui.draw_line(loc+Vector2(0,17),loc+Vector2(326,17),LINE,1.)
 var values := ["%.1f m"%s.meters,"%02d:%02d"%[floori(s.duration/60.),int(s.duration)%60],str(s.scans),str(s.misses)]
 for i in 4:
  var loc := p+Vector2(398.+i*82.,239.)
  _label(_t(["Distance","Time","Scans","Misses"][i]),loc,13,FOAM,80.)
  _label(values[i],loc+Vector2(0,22),16,PAPER,80.)
 _label(_t("Reserve power used" if s.low else ("Try another clue next time." if done else "Try again with the arm camera.")),p+Vector2(522,298),14,CORAL if s.low else MINT,325.)
 _button("exit","Leave")
 _button("retry","Try another dive",GOLD,18)

func _route(s,r: Rect2):
 _box(r,Color("103e50"),14)
 var p := r.get_center()
 var scale := 8.1
 for i in range(-2,3):
  for v in [Vector2.RIGHT,Vector2.UP]:
   var mid: Vector2 = p+v*i*4.*scale
   var end: Vector2 = v.orthogonal()*scale*12.
   _ui.draw_line(mid-end,mid+end,Color("77d7de32"),1.)
 for obj in s.obstacles:
  var a: Vector3 = obj.box.position
  var b: Vector3 = obj.box.size
  _ui.draw_rect(Rect2(p+Vector2(a.x,a.z)*scale,Vector2(b.x,b.z)*scale),Color("428092"))
 _label(_t("Route"),r.position+Vector2(34,19),13,FOAM,56.)
 _label("N",r.position+Vector2(282,19),14,FOAM)
 for item in s.targets:
  var pt: Vector2 = p+Vector2(item.pos.x,item.pos.z)*scale
  if item.id == s.mission: _ui.draw_arc(pt,8.,0.,TAU,24,GOLD,1.5,true)
  _ui.draw_circle(pt,4.,GOLD if item.id in s.cargo else LINE,true,-1.,true)
 var pts := PackedVector2Array()
 for v in s.trail: pts.append(p+Vector2(v.x,v.z)*scale)
 if pts.size()>1: _ui.draw_polyline(pts,MINT,2.3,true)
 if not pts.is_empty():
  _ui.draw_circle(pts[0],4.,PAPER,true,-1.,true)
  _ui.draw_circle(pts[-1],4.,MINT,true,-1.,true)
