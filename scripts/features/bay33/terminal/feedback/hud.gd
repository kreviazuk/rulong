extends RefCounted

# The host supplies one captured pointer in field coordinates. Commit taps
# on release only, so losing focus or dragging off a fare never buys it.
const Icons = preload("icons.gd")
const Words = preload("zh.tres")
const Trips = preload("res://scripts/features/lights/trips.gd")
const ITEM = ["scarf","camera","boots","jug"]
const STEPS = ["Check-in","Bag drop","Security","Gate %s","Aircraft door","Seat %s"]
const ACTION = ["Check in","Drop bag","Open tray","Check pass","Enter cabin","Check seat"]
const MOTION = {"drop":"Bag on belt","scan":"Scanning","board":"Checking pass","fly":"Taking off"}
const ERRORS = {
 "invalid":"Cannot use this save.", "save":"Save failed. Nothing changed.",
 "cash":"Not enough money for this ticket.", "late":"Not enough time tonight.",
 "walk":"Finish your walk first.", "drop":"Check your suitcase at bag drop first.",
 "jug":"The tea jug is too big. Try a smaller item.", "full":"The tray is full. Tap an item to remove it.",
 "pair":"Pack two items before going through security.", "seat":"Select a seat before boarding.",
 "pass":"Show your boarding pass at the gate.", "locked":"Follow the signs to the next stop.",
 "phase":"Follow the signs to the next stop.", "path":"Path blocked. Tap a clear spot on the floor.",
 "gate":"Wrong gate. Look for %s.", "row":"Wrong seat. Look for %s."
}
const NAVY = "143847"
const INK = "113347"
const GLASS = "103646ea"
const PAPER = "fff9eb"
const GOLD = "ffca59"
const MINT = "c6ebe1"
const TEAL = "0d746f"
const RED = "a63132"
const ROSE = "ffe0d2"
const LINEN = "efe7d5"
const GREY = "456270"
const SIZE = Vector2(396,424)

var pressed = ""
var began = Vector2.ZERO
var last = Vector2.ZERO
var dragged = false
var _zh = false
var _words = Words.get_meta("zh")

func message(code:String,chinese:bool) -> String:
 var line = ERRORS.get(code,"")
 return _words.get(line,line) if chinese else line

func _t(line):
 return _words.get(line,line) if _zh else line

# Raw drawing preserves the English announcement and its Chinese hint,
# even when the surrounding Town Life UI translates strings automatically.
func _text(h,value,x,y,size,color,width):
 var font = h.FONT
 var px = int(size)
 var line = str(value)
 var w = font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w>width:
  px = maxi(11,floori(px*width/w))
  w = font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var at = Vector2(x-w*.5,y+(font.get_ascent(px)-font.get_descent(px))*.5)
 h.ui.draw_string(font,at.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

func _button(h,a,id,label,x,y,w,height,tone=GOLD,size=17):
 var r = Rect2(x,y,w,height)
 a.hot[id] = r
 var lift = 2 if pressed==id and r.has_point(last) else 0
 h.box(x,y+3,w,height,"09253247",13)
 h.box(x,y+lift,w,height,tone,13)
 _text(h,label,x+w*.5,y+lift+height*.5,size,PAPER if tone in [TEAL,NAVY,GLASS] else INK,w-12)

func _gate(i):
 return "A"+str(i+1)

func _seat(i):
 return Trips.SEATS[i][0].left(2) if i>=0 else "–"

func _flight(i):
 return "MB %d"%(201+i*2)

func _index(stop):
 if stop.begins_with("gate"):return 3
 if stop.begins_with("seat"):return 5
 return {"desk":0,"drop":1,"security":2,"door":4}[stop]

func _step(stop):
 var line = _t(STEPS[_index(stop)])
 if stop.begins_with("gate"):return line%_gate(int(stop.right(1)))
 if stop.begins_with("seat"):return line%_seat(int(stop.right(1)))
 return line

func _announcement(s):
 if s.zone=="bridge":return ["Walk along the bridge to the aircraft door.",[]]
 if s.zone=="cabin":
  if s.panel=="seat":return ["Seat %s confirmed. Please fasten your seat belt.",[_seat(s.st)]]
  return ["Welcome aboard. Your seat is %s.",[_seat(s.st)]]
 if s.p==2:return ["Flight %s has moved from gate %s to gate %s.",[_flight(s.d),_gate(s.d),_gate(s.gate)]]
 if s.p==1:
  if s.checked:return ["Please place two items in the tray at security.",[]]
  return ["Please take your suitcase to bag drop 02.",[]]
 return ["Welcome to Bay Airport. Please check in at desk 01.",[]]

func _caption(h,s,x,y,w):
 var warning = ERRORS.has(s.result)
 var line = _announcement(s)
 if warning:
  line = [ERRORS[s.result],[]]
  if s.result=="gate":line[1]=[_gate(s.gate)]
  if s.result=="row":line[1]=[_seat(s.st)]
 elif s.result=="repack":line = ["Repack at security and choose a new seat.",[]]
 elif s.result=="checked":line = ["Your bag is checked. Go to security.",[]]
 elif s.near=="drop" and s.goal=="drop":line = ["Drag your case to the belt or tap to check it in.",[]]
 var bg = RED if warning else GLASS
 var ht = 58 if _zh else 44
 h.box(x-w*.5,y-ht*.5,w,ht,bg,15)
 var left = x-w*.5+24
 if warning:
  h.dot(left,y,12,PAPER)
  _text(h,"!",left,y,19,RED,18)
 else:
  for j in 5:
   var r = 2.+(2.-absf(2-j))*3.+1.5*sin(s.time*4.+j)
   h.box(left-11+j*5,y-r,3,2*r,GOLD,1)
 _text(h,line[0]%line[1],x+16,y-(11 if _zh else 0),17,PAPER,w-57)
 if _zh:_text(h,_t(line[0])%line[1],x+16,y+12,16,"ffeaad",w-57)

func _stick(a):
 return Vector2(a.field.position.x+85,a.field.end.y-85)

func _ticket(h,a,s):
 var x = a.field.end.x-220
 var bg = "fff7df"
 a.hot["pass"] = Rect2(x,14,204,54)
 h.box(x,17,204,54,"1232464d",11)
 h.box(x,14,204,54,bg,11)
 h.box(x+5,20,52,42,"e3f0d9",8)
 Icons.paint(h,"jet",x+31,41)
 if s.p==0:
  _text(h,_t("Departures"),x+127,41,18,INK,128)
 else:
  _text(h,_flight(s.d),x+95,30,15,TEAL,70)
  _text(h,_gate(s.gate)+"   "+_seat(s.st),x+161,30,16,INK,65)
  _text(h,_t("Boarding pass"),x+127,51,16,INK,130)
 for j in 2:h.dot(x+60,14+j*54,4,NAVY)

func _guide(h,a,s):
 var x = a.field.position.x+16
 var step = _index(s.goal)
 a.hot.guide = Rect2(x,14,221,54)
 h.box(x,14,221,54,GLASS,14)
 h.dot(x+27,41,17,GOLD)
 _text(h,"0"+str(step+1),x+27,41,17,INK,31)
 _text(h,_step(s.goal),x+124,30,18,PAPER,150)
 _text(h,_t("Follow me")+"   ·   %.1f m"%s.distance,x+124,52,14,MINT,147)
 h.line(x+202,36,x+207,41,GOLD,2)
 h.line(x+207,41,x+202,46,GOLD,2)
 # In narrow aisles the floor marker is almost always behind the walker.
 # In the hall, reserve a projected silhouette for the character and hair.
 if s.zone!="hall" or s.near==s.goal or s.distance>12.:return
 var point = a.stage.project(s.target,.12)
 if not a.field.grow(-34.).has_point(point):return
 var body = a.stage.project(s.pos,1.)
 var half_height = body.distance_to(a.stage.project(s.pos,.0))
 if absf(point.x-body.x)<half_height*.58+23. and absf(point.y-body.y)<half_height+36.:return
 if point.y<88 or point.y>a.field.end.y-92:return
 var at = point-Vector2(0,18+2*sin(3*s.time))
 h.oval(point.x,point.y,13,5,"17364580")
 h.oval(point.x,point.y,10,3,GOLD)
 h.poly([at+Vector2(-9,-5),at+Vector2(9,-5),at+Vector2(0,6)],NAVY)
 h.poly([at+Vector2(-6,-4),at+Vector2(6,-4),at+Vector2(0,3)],GOLD)
 a.hot.marker = Rect2(at-Vector2(24,20),Vector2(48,48))

func _field(h,a,s):
 var x = a.field.end.x-206
 var y = a.field.end.y-76
 if s.motion!="":
  h.box(366,y,268,53,GLASS,16)
  _text(h,_t(MOTION[s.motion]),500,y+20,18,PAPER,231)
  h.box(390,y+37,220,5,"70989b",2)
  h.box(390,y+37,220*s.progress,5,GOLD,2)
  return
 _guide(h,a,s)
 _ticket(h,a,s)
 var hub = _stick(a)
 h.dot(hub.x,hub.y,56,"15344352")
 h.ui.draw_arc(hub,56,0,TAU,48,Color("fffdf6ce"),2.,true)
 var grip = hub+a.stick*37.
 h.dot(grip.x,grip.y,22,"fff8ebb7" if a.stick.is_zero_approx() else PAPER)
 var verify = s.p==2 and (s.near.begins_with("gate") or s.near.begins_with("seat"))
 if s.near==s.goal or verify:
  var drop = s.goal=="drop" and s.near=="drop"
  var label = _t(ACTION[_index(s.near)])
  _button(h,a,"use","" if drop else label,x,y,187,56,GOLD,19)
  if drop:
   Icons.paint(h,"case",x+31,y+27)
   _text(h,label,x+118,y+28,18,INK,124)
   var rect = Rect2(x,y-91,187,64)
   a.hot.belt = rect
   h.box(x,y-91,187,64,TEAL if rect.has_point(last) and pressed=="use" else GLASS,14)
   for j in 9:
    h.box(x+13+j*19,y-83,8,47,"547781",4)
   _text(h,"↓",x+93,y-59,31,PAPER,32)
 elif s.zone!="hall":
  _button(h,a,"unboard",_t("Change seat"),x,y,187,52,GLASS)
 # Keep the concourse unobstructed when walking. The pass always repeats
 # the bilingual announcement, including the old and new gate numbers.
 if s.result!="" or not s.moving:
  _caption(h,s,483,y+26,554)

func _head(h,a,x,y,title):
 h.box(x,y+4,SIZE.x,SIZE.y,"10334547",22)
 h.box(x,y,SIZE.x,SIZE.y,PAPER,22)
 h.box(x+18,y+19,5,27,TEAL,2)
 _text(h,title,x+176,y+32,23,INK,286)
 _button(h,a,"close","×",x+339,y+10,43,42,LINEN,25)
 h.line(x+18,y+64,x+378,y+64,"d9dbcd",1.6)

func _desk(h,a,x,y):
 _head(h,a,x,y,_t("Check-in"))
 _text(h,_t("Check-in takes 15 min. Allow 50 min for the trip."),x+198,y+84,15,GREY,362)
 for i in 3:
  var r = y+101+i*83
  var item = Trips.DEST[i]
  h.box(x+14,r,368,75,LINEN,13)
  Icons.landscape(h,i,x+23,r+11)
  _text(h,_flight(i)+"   ·   "+_gate(i),x+181,r+23,15,TEAL,184)
  _text(h,h.localized(item.n),x+181,r+48,17,INK,184)
  _button(h,a,"go"+str(i),_t("Check in")+" $"+str(item.fee),x+277,r+12,97,49,GOLD,16)
 _button(h,a,"book",_t("Stamp book"),x+16,y+359,364,49,MINT,18)

func _security(h,a,s,x,y):
 _head(h,a,x,y,_t("Pack your tray"))
 _text(h,_t("Tap or drag two items into the tray."),x+198,y+85,16,GREY,365)
 for i in 4:
  var k = "bag"+str(i)
  var col = x+16+i%2*186
  var row = y+105+floori(i*.5)*68
  var color = MINT if i in s.b else (ROSE if i==3 and s.result=="jug" else LINEN)
  var rect = Rect2(col,row,177,60)
  a.hot[k] = rect
  h.box(col,row,177,60,color,12)
  Icons.paint(h,ITEM[i],col+31,row+29)
  _text(h,h.localized(Trips.ITEMS[i]),col+112,row+30,16,INK,117)
  if i in s.b:
   h.dot(col+166,row+8,10,TEAL)
   _text(h,"✓",col+166,row+8,13,PAPER,18)
 var tray = Rect2(x+16,y+246,364,74)
 a.hot.tray = tray
 var lit = pressed.begins_with("bag") and tray.has_point(last)
 h.box(x+16,y+246,364,74,TEAL if lit else INK,13)
 _text(h,_t("Carry-on"),x+91,y+270,16,PAPER,135)
 _text(h,"%d / 2"%s.b.size(),x+91,y+294,18,GOLD,132)
 for j in 2:
  var bx = x+167+j*105
  h.box(bx,y+255,96,56,PAPER if j<s.b.size() else GREY,10)
  if j<s.b.size():Icons.paint(h,ITEM[int(s.b[j])],bx+48,y+283)
  else:_text(h,"+",bx+48,y+282,24,MINT,40)
 _text(h,_t("Tap again to remove an item."),x+198,y+338,15,GREY,353)
 _button(h,a,"sec",_t("Clear security"),x+16,y+359,364,49,GOLD if s.b.size()==2 else MINT,18)
func _boarding(h,s,x,y):
 h.box(x+16,y+77,364,109,NAVY,15)
 _text(h,_flight(s.d),x+70,y+99,18,GOLD,94)
 _text(h,h.localized(Trips.DEST[s.d].n),x+240,y+99,18,PAPER,236)
 for i in 22:
  h.box(x+29+i*15.6,y+118,8,1,"aacbcf")
 for i in 2:
  h.dot(x+16+i*364,y+118,6,PAPER)
 var row = [[_t("Gate"),_gate(s.gate)],[_t("Seat"),_seat(s.st)],[_t("Carry-on"),"%d / 2"%s.b.size()]]
 for i in 3:
  _text(h,row[i][0],x+76+121*i,y+135,14,MINT,104)
  _text(h,row[i][1],x+76+121*i,y+164,23,GOLD if i==0 else PAPER,106)

func _gate_panel(h,a,s,x,y):
 _head(h,a,x,y,_t("Choose a seat"))
 _boarding(h,s,x,y)
 for i in 3:
  var row = y+194+i*53
  var bg = MINT if i==s.st else LINEN
  a.hot["seat"+str(i)] = Rect2(x+16,row,364,46)
  h.box(x+16,row,364,46,bg,12)
  h.dot(x+38,row+23,11,TEAL if i==s.st else PAPER)
  if i==s.st:_text(h,"✓",x+38,row+23,15,PAPER,19)
  _text(h,h.localized(Trips.SEATS[i][0]),x+106,row+23,17,INK,104)
  _text(h,_t(Trips.SEATS[i][1]),x+265,row+23,16,GREY,208)
 _button(h,a,"back_sec",_t("Repack"),x+16,y+359,142,49,LINEN)
 _button(h,a,"board",_t("Board"),x+168,y+359,212,49,GOLD if s.st>=0 else MINT,19)

func _seat_panel(h,a,s,x,y):
 _head(h,a,x,y,_t("Seat check"))
 _boarding(h,s,x,y)
 # Keep a final physical seat check separate from the purchase and flight.
 var row = int(s.near.right(1))
 h.box(x+16,y+200,364,92,MINT,14)
 _text(h,_seat(row)+"   ✓",x+198,y+229,27,TEAL,162)
 _text(h,_t(Trips.SEATS[row][1]),x+198,y+267,17,INK,350)
 _text(h,_t("You can change your seat at the gate."),x+198,y+324,16,GREY,359)
 _button(h,a,"unboard",_t("Change seat"),x+16,y+359,147,49,LINEN)
 _button(h,a,"fly",_t("Take off   ·   15 min"),x+172,y+359,208,49,GOLD,18)

func _pass_panel(h,a,s,x,y):
 _head(h,a,x,y,_t("Boarding pass") if s.p else _t("Departures"))
 if s.p==0:
  _text(h,_t("Flight"),x+71,y+98,16,GREY,93)
  _text(h,_t("Destination"),x+209,y+98,16,GREY,177)
  _text(h,_t("Gate"),x+342,y+98,16,GREY,72)
  h.box(x+16,y+120,364,198,INK,15)
  for i in 3:
   var cy = y+152+i*66
   _text(h,_flight(i),x+71,cy,18,GOLD,92)
   _text(h,h.localized(Trips.DEST[i].n),x+209,cy,17,PAPER,184)
   _text(h,_gate(i),x+342,cy,21,MINT,60)
   if i!=2:h.line(x+35,cy+33,x+361,cy+33,"385668",1.3)
  _text(h,_t("Listen for your flight number."),x+198,y+362,17,TEAL,350)
  return
 _boarding(h,s,x,y)
 if s.p==1:
  Icons.paint(h,"case",x+73,y+253)
  _text(h,_t("Checked" if s.checked else "Issued"),x+226,y+254,22,TEAL,206)
  _text(h,_step(s.goal),x+198,y+323,21,INK,354)
  _text(h,h.localized(Trips.ITEMS[Trips.DEST[s.d].fav])+"   ★",x+198,y+370,17,GREY,352)
  return
 var seat = s.zone=="cabin"
 var label = "Welcome aboard" if seat else "New gate"
 _text(h,_t(label),x+198,y+218,17,GREY,357)
 var value = _seat(s.st) if seat else _gate(s.d)+"    →    "+_gate(s.gate)
 _text(h,value,x+198,y+266,31,TEAL,357)
 if s.zone=="bridge":
  _button(h,a,"unboard",_t("Change seat"),x+16,y+351,364,57,LINEN)
  return
 _text(h,_t("Walk to a seat" if seat else "Walk to a gate"),x+198,y+318,17,INK,359)
 for i in 3:
  var id = "to_seat" if seat else "to_gate"
  _button(h,a,id+str(i),_seat(i) if seat else _gate(i),x+16+i*124,y+347,116,59,MINT,21)

func _drag_icon(h,a):
 if not dragged:return
 var icon = ""
 if pressed.begins_with("bag"):icon=ITEM[int(pressed.right(1))]
 elif pressed=="use" and a.hot.has("belt"):icon="case"
 if icon=="" or not a.field.has_point(last):return
 h.dot(last.x,last.y-20,31,"0a25384a")
 h.dot(last.x,last.y-23,31,PAPER)
 Icons.paint(h,icon,last.x,last.y-23)

func draw(h,a):
 var s = a.view()
 _zh = s.language
 if s.panel=="":
  _field(h,a,s)
 else:
  var x = a.field.end.x-SIZE.x-15
  var y = roundf((a.field.size.y-SIZE.y)*.5)
  match s.panel:
   "desk":_desk(h,a,x,y)
   "security":_security(h,a,s,x,y)
   "gate":_gate_panel(h,a,s,x,y)
   "seat":_seat_panel(h,a,s,x,y)
   "pass":_pass_panel(h,a,s,x,y)
  _caption(h,s,(a.field.position.x+x)*.5,a.field.end.y-50,minf(569.,x-a.field.position.x-28))
 _drag_icon(h,a)

func _hit(a,p):
 for id in a.hot:
  if a.hot[id].has_point(p):return id
 return ""

func cancel():
 pressed = ""
 dragged = false
 last = Vector2.ZERO
 began = Vector2.ZERO

func _steer(a,p):
 var direction = (p-_stick(a))/48.
 a.stick = direction.limit_length() if direction.length()>.11 else Vector2.ZERO

func input(h,a,kind,p):
 if kind=="cancel":
  cancel()
  a.stick = Vector2.ZERO
  return
 if kind=="down":
  cancel()
  began = p
  last = p
  pressed = _hit(a,p)
  if pressed=="" and a.panel=="":
   if p.distance_to(_stick(a))<73:
    pressed = "stick"
    _steer(a,p)
   else:pressed = "floor"
  return
 if pressed=="":return
 if p.distance_to(began)>9.:dragged=true
 if kind=="move":
  if pressed=="stick":_steer(a,p)
  elif pressed=="floor" and dragged:a.turn((p.x-last.x)*.006)
  last = p
  return
 if kind!="up":return
 var key = pressed
 var moved = dragged
 var dest = _hit(a,p)
 cancel()
 a.stick = Vector2.ZERO
 if key=="floor":
  if not moved and a.field.has_point(p):a.pick(p)
  return
 if key in ["belt","tray","stick"]:return
 if key.begins_with("bag") and moved:
  # Dropping an item that is already in the tray leaves it there.
  if dest=="tray" and int(key.right(1)) not in h.data.b:a.command(h,key)
  return
 if key=="use" and moved and a.hot.has("belt"):
  if dest=="belt":a.command(h,"use")
  return
 if dest==key and not moved:a.command(h,"guide" if key=="marker" else key)
