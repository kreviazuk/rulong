extends "res://scripts/features/bay33/interior/feedback/controls.gd"

const Learner=preload("res://data/zh/bay33.json")

const Catalog=preload("res://scripts/features/bay33/interior/feedback/catalog.gd")
const Words=preload("res://assets/coast/bay33/interior/feedback/interior.tres")
const INK="153f42"
const PINE="287467"
const DEEP="103539"
const MILK="fff8e8"
const SAND="efe4cc"
const GOLD="ffcc66"
const MINT="d0e8db"
const CLAY="ad4838"
const ROOMS=["Living","Beds","Cook","Bath","Play"]
const FINISH={"walls":["Cream","Seafoam","Clay","Indigo"],"floors":["Oak","Walnut","Terrazzo","Ash"]}
const PAINT={"walls":["ffe5bf","9ed8cf","e69879","476384"],"floors":["da9863","94543d","d0e4d7","edd6b4"]}
const LINES={
 1:"Curl up in bed.",2:"Sink into the soft sofa.",3:"Simmer soup on the stove.",
 4:"Enjoy a soak in the tub.",5:"Flush the toilet.",6:"Grab a snack from the fridge.",
 7:"Meet me at the dining table.",8:"Switch on the floor lamp.",9:"Let's try the home cinema.",
 10:"Jog on the treadmill.",11:"Turn on the console.",12:"Play a tune on the piano.",
 13:"Set the canvas on the easel.",14:"Write code on your PC.",15:"Look inside the fish tank.",
 16:"Pick a book from the bookcase.",25:"Put the blocks in the toy box.",26:"Load the washer.",
 27:"Hang it in the wardrobe.",28:"Write at your desk.",29:"Stretch out on the double bed.",
 30:"The cat loves the cat tree.",31:"Bake cookies in the oven.",32:"Set the tea on the coffee table."}
const CUES={"bounds":"Try another tile.","entry":"Keep the stairs and entrance clear.",
 "door":"Leave space for the door to open.","yard":"Leave the garden as it is.",
 "path":"Leave a path for the family.","busy":"Someone needs this spot.","occupied":"That space is taken.",
 "locked":"Check the room or bed assignment.","cash":"Not enough cash.","empty":"No changes yet.",
 "preview":"Buy a home to save changes.","draft":"Confirm the design before using furniture.",
 "save":"Save failed. Nothing changed.","stale":"Home updated. Reopen the editor.",
 "invalid":"Invalid data. Nothing was saved.","late":"Too late today. Try tomorrow.",
 "saved":"All set. Take a look around!","done":"Done!"}
const SIDE=264
const TOP=54
const NEEDS=["Fullness","Energy","Hygiene","Bladder","Social","Fun"]
const BARS=["e49145","297d72","549ec2","748abd","a76b98","df7352"]
var zh=false

static func title(chinese):
 return String(Words.get_message("Interior")) if chinese else "Interior"

func area(m):
 return Rect2(0,TOP,m.view.x-SIDE,m.view.y-TOP)

func _t(en):
 if not zh:return en
 var trans=String(Words.get_message(en))
 if not trans.is_empty():return trans
 for prefix in ["Available at age ","Bed belongs to "]:
  if en.begins_with(prefix):return String(Words.get_message(prefix))+en.trim_prefix(prefix)
 return en

# These labels are already translated. Never auto-translate an English
# example or change the name of a member of the household.
func _text(h,line,x,y,w,px=16,color=INK):
 var font=h.FONT
 var width=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if width>w:
  px=maxi(10,floori(px*w/width))
  width=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var at=Vector2(x-width*.5,y+(font.get_ascent(px)-font.get_descent(px))*.5)
 h.ui.draw_string(font,at.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

func _button(h,m,id,label,x,y,w,height,bg,fg=INK,px=16):
 var down=pressed==id and not drag
 var rect=Rect2(x,y,w,height)
 m.hot[id]=rect
 h.box(x,y,w,height,GOLD if down else bg,mini(13,int(height*.31)))
 _text(h,label,x+.5*w,y+.5*height,w-8,px,INK if down else fg)

func _header(h,m):
 var x=m.field.size.x
 h.box(0,0,m.view.x,TOP,INK)
 _button(h,m,"exit",_t("Back"),10,7,76,40,MILK)
 h.line(23,21,17,27,INK,2)
 h.line(17,27,23,33,INK,2)
 h.box(98,6,156,42,DEEP,14)
 for i in 3:
  var here=m.level==i
  _button(h,m,"level:"+str(i),["1F","2F","B1"][i],99+i*52,7,50,40,GOLD if here else DEEP,INK if here else MILK,17)
 var zoom=m.follow if m.mode=="walk" else m.stage.zoom>=0
 var lens="Wide" if zoom else ("Follow" if m.mode=="walk" else "Zoom")
 _button(h,m,"view",_t(lens),268,7,94,40,"32605f",MILK)
 if m.mode=="edit":_button(h,m,"walk",_t("Walk"),370,7,96,40,MINT)
 else:_button(h,m,"edit",_t("Design"),370,7,96,40,MINT)
 _button(h,m,"language","English" if zh else Learner.data.language,474,7,83,40,"32605f",MILK)
 var middle=(557+x)*.5
 var cash="$%d"%int(h.s.cash)
 var price=m.draft.cost
 if m.mode=="edit" and price and m.draft.owned:cash+="  −  $%d"%price
 elif m.mode=="walk":cash=h.sim.time_label()+"   "+cash
 _text(h,cash,middle,27,x-572,18,"ffbaa5" if m.draft.owned and price>h.s.cash else MILK)
 if m.mode=="edit":
  var label=_t("Confirm" if m.draft.owned else "Preview only")+"    $%d"%price
  _button(h,m,"commit",label,x+10,6,SIDE-20,42,GOLD if m.draft.owned and m.draft.dirty else MINT,INK,18)
 else:_button(h,m,"yard",_t("Courtyard"),x+10,6,SIDE-20,42,GOLD,INK,18)

func _shelf(h,m,x,height):
 for i in 5:
  var active=m.room==i+1
  _button(h,m,"room:"+str(i+1),_t(ROOMS[i]),x+8+50*i,109,48,39,INK if active else SAND,MILK if active else INK,14)
 var gap=height/3.
 for i in 6:
  var id=m.CATALOG[m.room][i]
  var key_id="item:"+str(id)
  var current=id==m.item
  var left=x+10+i%2*125
  var y=156+i/2*gap
  var tall=gap-6
  m.hot[key_id]=Rect2(left,y,119,tall)
  h.box(left,y+2,119,tall,"dfceb3",12)
  h.box(left,y,119,tall,GOLD if pressed==key_id or current else "fffef7",12)
  var size=minf((tall-22.)/52.,1.34)
  Catalog.icon(h,id,left+42,y+(tall-20.)*.5,size)
  _text(h,"$%d"%m.Draft.price(id),left+96,y+(tall-20.)*.5,40,15,INK if current else PINE)
  _text(h,_t(m.P.STUFF[id]),left+59.5,y+tall-13,110,15)

func _palette(h,m,x,height):
 var y=113.
 for kind in ["walls","floors"]:
  var chosen=int(m.draft.finish[kind][m.level])
  var name=_t("Walls" if kind=="walls" else "Floor")
  _text(h,name+"  ·  "+_t(FINISH[kind][chosen]),x+101,y+13,182,17)
  _text(h,"$%d"%m.Draft.FINISH_PRICE[kind],x+224,y+13,52,16,PINE)
  var row_height=height/2.+16.
  var tall=row_height-40.
  for i in 4:
   var at=x+11+61*i
   var top=y+31
   var id=kind+":"+str(i)
   m.hot[id]=Rect2(at,top,57,tall)
   h.box(at,top,57,tall,PINE if chosen==i else ("f9c561" if pressed==id else SAND),11)
   h.box(at+3,top+3,51,tall-6,PAINT[kind][i],9)
   if kind=="walls":
    h.box(at+9,top+10,39,tall-22,"ffffff48",4)
    h.box(at+11,top+12,35,tall-26,PAINT[kind][i],3)
    h.box(at+4,top+tall-12,49,6,"fff8d985",3)
   elif i==2:
    for j in 21:
     h.dot(at+9+(j*29)%37,top+10+fposmod(j*23.,tall-21.),1+j%3,["b98460","fff2cd","79b5aa"][j%3])
   else:
    for j in 3:
     h.box(at+16+12*j,top+5,1,tall-10,"87422970")
     h.box(at+5+12*j,top+tall*(.26+.21*j),11,1,"87422970")
     h.box(at+9+12*j,top+8,2,tall*.14,"fff3ce61",1)
   if chosen==i:
    h.dot(at+29,top+tall*.5,12,PINE)
    h.line(at+23,top+tall*.5,at+27,top+tall*.5+4,MILK,2.5)
    h.line(at+27,top+tall*.5+4,at+35,top+tall*.5-5,MILK,2.5)
  y+=row_height

func _hint(h,m,x,y):
 if m.item in LINES:
  var name=m.P.STUFF[m.item]
  var line=LINES[m.item]
  _text(h,name+"   ·   "+String(Words.get_message(name)),x,y-20,SIDE-24,17,PINE)
  if carrying:
   var cue="Release to cancel." if m.hover<0 else "Release to place."
   if m.issue!="":cue=CUES.get(m.issue,m.issue)
   var bg=CLAY if m.issue!="" else (PINE if m.hover>=0 else INK)
   h.box(x-SIDE*.5+10,y-5,SIDE-20,38,bg,12)
   _text(h,_t(cue),x,y+14,SIDE-30,16,MILK)
   return
  _text(h,line,x,y+1,SIDE-18,15)
  _text(h,String(Words.get_message(line)),x,y+22,SIDE-18,14,PINE)
  return
 var first_line="Drag furniture into place."
 var last_line="Drag empty space to turn the view."
 if m.mode=="walk":
  first_line="Tap the floor to walk."
  last_line="Choose furniture to use it."
 elif m.page=="swatches":
  first_line="Try a finish on this floor."
  last_line="Only the final choices count."
 _text(h,_t(first_line),x,y-11,SIDE-16,16,PINE)
 _text(h,_t(last_line),x,y+12,SIDE-16,14)

func _edit(h,m,x):
 var shelf=m.page=="catalog"
 _button(h,m,"catalog",_t("Furniture"),x+10,62,119,40,PINE if shelf else SAND,MILK if shelf else INK,17)
 _button(h,m,"swatches",_t("Finishes"),x+135,62,119,40,SAND if shelf else PINE,INK if shelf else MILK,17)
 var bottom=m.view.y
 if shelf:_shelf(h,m,x,bottom-286)
 else:_palette(h,m,x,bottom-286)
 _hint(h,m,x+SIDE*.5,bottom-92)
 var enabled=[m.item>0,m.source>=0,m.draft.can_undo(),m.draft.can_redo()]
 for i in 4:
  var id=["rotate","remove","undo","redo"][i]
  _button(h,m,id,_t(id.capitalize()),x+8+i*63,bottom-51,59,43,
   (MINT if i!=1 else "ffcfb6") if enabled[i] else SAND,INK if enabled[i] else "7d7565",15)

# On a short screen the third through fifth residents share a single
# portrait strip. Their full name stays in the heading as they take turns.
func _family(h,m,x):
 var count=m.members.size()
 var rows=(count+1)/2
 var compact=m.view.y<447+rows*53
 var heading=_t("Family")
 if compact:heading+="   ·   "+m.members[m.actor].name
 _text(h,heading,x+SIDE*.5,80,SIDE-18,20)
 var n=0
 for who in m.members:
  var person=m.members[who]
  var w=48 if compact else 120
  var left=x+(SIDE-count*50)*.5+n*50 if compact else x+9+n%2*125
  var top=104 if compact else 104+n/2*53
  var chosen=who==m.actor
  h.box(left,top,w,48,PINE if chosen else SAND,15)
  h.face(person.get("portrait",person.id),left+24,top+24,36)
  if not compact:_text(h,person.name,left+80,top+24,69,16,MILK if chosen else INK)
  m.hot["actor:"+who]=Rect2(left,top,w,48)
  n+=1
 return 162 if compact else 109+rows*53

func _status(m):
 if m.tour.action_time>0. or m.message=="done":
  if m.receipt!="":
   var label=_t("In progress" if m.tour.action_time>0. else "Done!")
   return label+"   ·   "+_t(m.P.USE[int(m.receipt)][0])
 var walking=m.tour.requested or not m.tour.route.is_empty()
 if m.item>0 and (walking or m.arrived>=0):
  return _t("Heading to" if walking else "Arrived")+"   ·   "+_t(m.P.STUFF[m.item])
 return m.members[m.actor].name+"   ·   "+_t("Walking" if walking else "At home")

# Show the same need values as Home Life. The selected furniture determines
# which other meter accompanies Energy on small screens.
func _needs(h,m,x,y):
 var person=m.draft.home.actors.get(m.actor,m.tour.desk.data.actors[m.actor])
 var values=m.Visit.H.needs(h.s,person,m.actor)
 var order=[1]
 for effect in m.P.USE[m.item][3]:
  var index=m.Visit.H.Daily.NEEDS.find(effect)
  if index>=0 and index not in order:order.append(index)
 for index in [5,0,2,4,3]:
  if index not in order:order.append(index)
 var rows=clampi(int((m.view.y-280-y)/43.),1,3)
 var height=35+43*rows
 h.box(x+10,y,SIDE-20,height,"e2eee1",13)
 _text(h,_status(m),x+SIDE*.5,y+17,SIDE-34,16,INK)
 for i in rows*2:
  var left=x+22+i%2*116
  var top=y+44+i/2*43
  var index=order[i]
  var value=int(values[index])
  _text(h,_t(NEEDS[index]),left+32,top,67,14,PINE)
  _text(h,str(value),left+90,top,29,15,INK)
  h.box(left,top+13,104,7,"c1d5c8",3)
  h.box(left,top+13,104*value*.01,7,BARS[index],3)
 return y+height

func _walk(h,m,x):
 var center=x+SIDE*.5
 var y=m.view.y
 var bottom=_needs(h,m,x,_family(h,m,x))
 var artwork=(bottom+y-155)*.5
 var scale_value=clampf((y-155-bottom)/58.,1.4,3.)
 var label=_t("Select a piece")
 if m.item in LINES:
  var action=m.P.USE[m.item]
  var person=m.tour.desk.data.actors[m.actor]
  var minutes=m.Visit.A.cost(str(m.item),int(person.trait))
  label=_t(action[0])+(Learner.data.minutes if zh else "   ·   %d min")%minutes
  Catalog.icon(h,m.item,center,artwork,scale_value)
 else:
  var who=m.members[m.actor]
  h.face(who.get("portrait",who.id),center,artwork,scale_value*45.)
 _hint(h,m,center,y-110)
 if _in_use(m):
  # A running action replaces the touch target. Its progress reflects the
  # live animation duration, not the number of household minutes charged.
  label=_t("On the way")
  if m.tour.action_time>0.:
   var progress=1.-m.tour.action_time/m.tour.duration
   h.box(x+14,y-68,SIDE-28,6,SAND,3)
   h.box(x+14,y-68,(SIDE-28)*progress,6,PINE,3)
   label=_t(m.P.USE[m.item][0])+"   ·   %d%%"%floori(progress*100.)
  h.box(x+12,y-57,SIDE-24,46,INK,13)
  _text(h,label,center,y-34,SIDE-47,17,MILK)
 else:_button(h,m,"use",label,x+12,y-57,SIDE-24,46,GOLD if m.item>0 else SAND,INK,17)

func _confirm(h,m):
 m.hot.clear()
 h.box(0,0,m.view.x,m.view.y,"112a32a0")
 var x=m.view.x*.5
 var y=m.view.y*.5
 h.box(x-201,y-86,402,180,MILK,22)
 _text(h,_t("Discard changes?"),x,y-47,370,23)
 _text(h,_t("Your home and cash will stay as they are."),x,y-9,370,16)
 _button(h,m,"cancel",_t("Keep editing"),x-181,y+24,176,48,MINT)
 _button(h,m,"discard",_t("Discard"),x+5,y+24,176,48,CLAY,MILK)

func draw(h,m):
 zh=m.root.language.chinese
 if DisplayServer.get_name()!="headless":
  h.ui.draw_texture_rect(m.stage.viewport.get_texture(),m.field,false)
 _header(h,m)
 var x=m.field.size.x
 h.box(x,TOP,SIDE,m.view.y-TOP,MILK)
 if m.mode=="edit":_edit(h,m,x)
 else:_walk(h,m,x)
 if not carrying and (m.issue!="" or m.message!="" and m.message!="done"):
  var bad=m.issue!=""
  var cue=m.issue if bad else m.message
  var line=_t(CUES.get(cue,cue))
  var w=clampf(h.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+46.,134.,x-24)
  h.box((x-w)*.5,m.view.y-56,w,42,CLAY if bad else INK,18)
  _text(h,line,x*.5,m.view.y-35,w-16,17,MILK)
 if m.prompt:_confirm(h,m)
