extends RefCounted

const Zh=preload("res://scripts/features/bay32/villa/zh.json")
const ActionsZh=preload("res://scripts/features/bay32/villa/feedback/zh.json")
const Yard=preload("res://scripts/features/bay32/villa/rules/yard.gd")
const W=preload("res://scripts/features/lights/hearth_sim.gd")
const INK="173f45"
const SHADE="123439db"
const MILK="fff7e7"
const GOLD="ffcc60"
const MINT="d3e9d9"
const TEAL="24746a"
const PINK="ffd4bc"
const LABEL={"tour":"Explore","family":"Household","garage":"Garage","garden":"Kitchen garden",
 "home":"Go indoors","pool":"Private pool","style":"Villa style","decor":"Terrace"}
const ERRORS={"preview":"Visit only","bounds":"Choose another spot","occupied":"Already occupied",
 "blocked":"Keep the path clear","cash":"Not enough money","stale":"The house has changed",
 "empty":"No changes to undo","save":"Save failed. Nothing changed."}
const COLORS=["d88a4c","398da0","c9678c","719456"]
var chinese=false

func _t(h,s):
 if not chinese:return str(s)
 if Zh.data.has(s):return Zh.data[s]
 if ActionsZh.data.has(s):return ActionsZh.data[s]
 return h.localized(s)

# Draw already-localized strings once. Construction requests always retain
# the original English sentence, even when the hint below it is Chinese.
func _text(h,s,x,y,size,color,width):
 var font=h.FONT
 var px=int(size)
 var line=str(s)
 var w=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w>width:
  px=maxi(10,floori(px*width/w))
  w=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var at=Vector2(x-w*.5,y+(font.get_ascent(px)-font.get_descent(px))*.5)
 h.ui.draw_string(font,at.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

func _button(h,g,id,label,x,y,width,height=41,bg=MINT,size=17):
 var r=mini(14,int(height*.42))
 h.box(x,y+2,width,height,"102d4038",r)
 h.box(x,y,width,height,bg,r)
 _text(h,_t(h,label),x+width*.5,y+height*.5,size,MILK if bg in [TEAL,SHADE,INK] else INK,width-14)
 g.hot[id]=Rect2(x,y,width,height)

func _bar(h,g):
 var name=_t(h,Yard.P.SITES[g.spec.site][0])
 _button(h,g,"tour",name+"   /   "+_t(h,"Explore"),15,14,205,42,SHADE)
 _button(h,g,"view","Wide" if g.stage.close else "Follow",227,14,94,42,SHADE)
 var member=g.members[g.actor]
 h.box(838,14,147,42,SHADE,18)
 if member.id!=16:h.face(member.id,860,35,33)
 else:h.face(member.portrait,860,35,33)
 _text(h,member.name,922,35,17,MILK,82)
 h.poly([Vector2(968,33),Vector2(976,33),Vector2(972,38)],GOLD)
 g.hot.family=Rect2(838,14,147,42)
 if not g.spec.owned:
  h.box(369,14,262,40,SHADE,18)
  _text(h,_t(h,"Visit only"),500,34,16,GOLD,246)
 elif g.preview_time>=0:
  h.box(423,14,154,40,SHADE,18)
  _text(h,_t(h,"Preview")+"  ·  "+_t(h,g.TIMES[g.preview_time]),500,34,16,GOLD,143)
 var stick=g.stick_center
 h.dot(stick.x,stick.y,57,"153c493e")
 h.ui.draw_arc(stick,56,0,TAU,48,Color("ffffffb0"),2.2,true)
 var grip=stick+g.stick*36.
 h.dot(grip.x,grip.y,21,"fff8ebe3" if g.stick.length()>.08 else "fff8eb85")
 var target=g.nearby()
 if target!="":_button(h,g,target,LABEL[target],809,g.field.size.y-69,172,53,GOLD,19)
 if not g.route.is_empty():
  var point=g.stage.project(g.route.back())
  if g.field.grow(-16.).has_point(point):
   h.oval(point.x,point.y,14,7,"fff5cebf")
   h.oval(point.x,point.y,9,4,"f4ad28")

func _head(h,g,title):
 h.box(661,14,326,426,"0b2d3644",23)
 h.box(658,11,326,426,"fff7e7fa",23)
 _text(h,_t(h,title),799,42,23,INK,230)
 _button(h,g,"back","×",926,21,43,39,"f2e4cc",25)
 h.line(675,72,967,72,"e3d4bb",1.4)

func _label(h,text,y,size=17,color=INK):
 _text(h,_t(h,text),821,y,size,color,283)

func _row(h,g,id,text,y,bg=MINT):
 _button(h,g,id,text,675,y,292,42,bg)

func _tour(h,g):
 for i in 4:
  var key=["garden","pool","garage","decor"][i]
  var exists=key=="decor" or g.spec[key]
  var label=_t(h,LABEL[key]) if exists else _t(h,LABEL[key])+" · "+_t(h,"Locked")
  _button(h,g,"go_"+key,label,675+i%2*149,86+i/2*52,143,45,MINT if exists else "e9e3d5")
 _row(h,g,"go_home","Walk to the door",190)
 _row(h,g,"style","Villa style",240,TEAL)
 _row(h,g,"light",_t(h,"Preview light")+"   /   "+_t(h,g.TIMES[g.spec.night]),290)
 if g.yard.can_undo(h.s):_row(h,g,"undo","Undo change",340,PINK)
 else:_label(h,"Select a stop to walk there.",361,16,TEAL)
 _label(h,"Tap to walk. Drag to look around.",404,15)

func _style(h,g):
 for i in 4:
  var active=g.selected_theme==i
  _row(h,g,"theme_"+str(i),W.COLORS[i],87+i*51,GOLD if active else MINT)
  h.dot(701,108+i*51,12,"fffff0")
  h.dot(701,108+i*51,10,COLORS[i])
  if g.spec.theme==i:_text(h,_t(h,"Saved"),932,108+i*51,14,INK,55)
 _label(h,"Shared with Home Life",312,16,TEAL)
 if g.spec.owned:
  _row(h,g,"apply","Use this style",334,TEAL)
  if g.yard.can_undo(h.s):_row(h,g,"undo","Undo change",385,PINK)
 else:_label(h,"Visit only",375)

func _family(h,g):
 var i=0
 for k in g.members:
  var m=g.members[k]
  _row(h,g,"as_"+k,m.name,89+i*53,GOLD if k==g.actor else MINT)
  h.face(m.portrait if m.id==16 else m.id,704,110+i*53,35)
  i+=1
 _label(h,"Choose who will take the next turn.",385,16,TEAL)

func _job(h,g,id,label,y,bg=TEAL):
 # Match the household resolver's per-person speed before confirming.
 var adults=h.s.extensions.lights.get("hearth",{}).get("actors",{})
 var order=g.members.keys().find(g.actor)+1
 var persona=adults.get(g.actor,{}).get("trait",(order*3+int(g.members[g.actor].id))%10)
 var minutes=W.A.cost(id,int(persona))
 var cost=str(minutes)+" "+_t(h,"min")
 _row(h,g,"do_"+id,_t(h,label)+"   ·   "+cost,y,bg)

func _station(h,g):
 var name=g.members[g.actor].name
 _label(h,name+"   /   "+_t(h,Yard.P.SITES[g.spec.site][0]),101,17,TEAL)
 if not g.spec.owned:
  _label(h,"Visit only",209,19)
  _label(h,"Return to Build a Home to buy a lot.",250,16,TEAL)
  return
 match g.page:
  "garden":
   var home=h.s.extensions.lights.get("hearth",{})
   var state=g.spec.plants
   if state==0:
    _label(h,"Choose seeds",145)
    for i in 3:
     _button(h,g,"crop_"+str(i),W.CROPS[i],675+99*i,170,94,42,GOLD if g.crop==i else MINT,16)
    _job(h,g,"sow","Sow seeds",228)
    _label(h,_t(h,"Food")+" +%d    /    $%d"%[W.DELIVERY[g.crop],W.VALUE[g.crop]],289,15,TEAL)
   else:
    _label(h,W.CROPS[g.spec.crop],155,24)
    if state==1:_job(h,g,"water","Water the seedlings",212)
    elif state==2:_label(h,"Watered. Harvest on day %d"%(int(home.water)+g.spec.crop+1),212,17,TEAL)
    else:
     _job(h,g,"pick",_t(h,"Harvest for food")+" +%d"%W.DELIVERY[g.spec.crop],193)
     _job(h,g,"sell",_t(h,"Sell harvest")+" $%d"%W.VALUE[g.spec.crop],246,GOLD)
   if g.spec.tree:
    h.line(681,310,962,310,"e1d1b4",2.)
    var plan=h.s.extensions.lights.build
    _label(h,"Fruit tree",337)
    if plan.water==h.s.day:_label(h,"Tree watered today",389,17,TEAL)
    else:_job(h,g,"18","Pick fruit" if plan.water>plan.harvest else "Water the tree",362,MINT)
  "pool":
   _label(h,"A lap in the sea air",175,21)
   _label(h,"Exercise and freshen up",214,16,TEAL)
   _job(h,g,"20","Swim",325,GOLD)
  "garage":
   _row(h,g,"door","Close garage" if g.garage_open else "Open garage",154,TEAL)
   if g.garage_open and g.spec.car:_job(h,g,"23","Service car",222,GOLD)
   elif not g.spec.car:_label(h,"No car in this home",255)
   else:_label(h,"Open the garage first",255)

func _decor(h,g):
 var task=g.life.REQUESTS[g.request]
 _text(h,task[0],821,94,17,INK,293)
 _label(h,task[0] if chinese else "Match the request or design your own.",119,14,TEAL)
 for i in Yard.SLOTS.size():
  var full=g.spec.items[i]!=0
  _button(h,g,"slot_"+str(i),str(i+1),675+i*42,140,39,38,GOLD if i==g.slot else ("e5daca" if full else MINT))
 var n=0
 for id in Yard.MATERIALS:
  var label=_t(h,Yard.P.STUFF[id])+"  $"+str(Yard.cost(id))
  _button(h,g,"item_"+str(id),label,675+149*(n%2),191+45*(n/2),143,39,GOLD if id==g.chosen else MINT,16)
  n+=1
 _button(h,g,"next","Next request",824,281,143,39,"f2e4cc",16)
 var issue=g.placement_error
 var cue=g.feedback if g.feedback!="" else "Materials charged on placement"
 if issue!="":cue=ERRORS[issue]
 _label(h,cue,346,16,TEAL if issue=="" else "a04132")
 _button(h,g,"undo","Undo",675,373,95,45,PINK if g.yard.can_undo(h.s) else "e5daca")
 _button(h,g,"place",_t(h,"Place")+"  $"+str(Yard.cost(g.chosen)),779,373,188,45,TEAL if issue=="" else "e5daca")

func draw(h,g):
 chinese=h.ui.has_meta("maple_language") and h.ui.get_meta("maple_language").chinese
 if DisplayServer.get_name()!="headless":
  h.ui.draw_texture_rect(g.stage.viewport.get_texture(),g.field,false)
 if g.motion!="":
  h.box(325,g.field.size.y-43,350,10,SHADE,5)
  h.box(327,g.field.size.y-41,346*g.progress,6,GOLD,3)
 elif g.page=="":_bar(h,g)
 else:
  _head(h,g,LABEL[g.page])
  match g.page:
   "tour":_tour(h,g)
   "style":_style(h,g)
   "family":_family(h,g)
   "decor":_decor(h,g)
   _:_station(h,g)
 if g.notice>0.:
  var x=500 if g.page=="" else 332
  var y=g.field.size.y-(89 if g.motion!="" else 45)
  var text=_t(h,g.message)
  var width=clampf(h.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+37.,112.,554.)
  h.box(x-width*.5,y-19,width,38,SHADE,18)
  _text(h,text,x,y,17,MILK,width-18)
