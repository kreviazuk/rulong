extends RefCounted

const Learner=preload("res://data/zh/bay33.json")

const Words=preload("zh.tres")
const PINE="123e3d"
const FOREST="1f6758"
const GLASS="103c3de0"
const MINT="d9ecdd"
const PAPER="fff6dc"
const CREAM="fffdf2"
const GOLD="ffca58"
const CORAL="ff9264"
const GAITS={"idle":"Rest","walk":"Walk","trot":"Trot","gallop":"Gallop","pedal":"Pedal","brake":"Brake","coast":"Coast"}
const MODES={"practice":"Practice","free":"Free ride","time":"Time trial"}
const FAULTS={
 "log":["Missed the jump","Build speed and jump on the gold ring."],
 "bike":["Too fast over the log","Brake to 5 m/s before the log."],
 "bridge":["At the bridge edge","Line up before crossing the bridge."],
 "edge":["Off the trail","Ease off the turn to return to the middle."],
 "turn":["Lost grip","Brake before the bend. Aim for 7 m/s."]
}
var hot:Dictionary={}
var _zh=false
var _page=""
var _x=0.

static func entrance(chinese:bool)->String:
 return Words.zh["Forest Trails"] if chinese else "Forest Trails"

func rect(id:String)->Rect2:
 return hot.get(id,Rect2())

func layout(m):
 hot.clear()
 _zh=m.chinese
 _page=m.phase
 var s=m.run.state
 if m.paused:_page="pause"
 elif s.fault not in ["","fork"]:_page="fault"
 var x=m.field.position.x+24.
 var right=m.field.end.x-24.
 var top=m.field.position.y+16.
 var base=m.field.end.y-22.
 _x=x
 match _page:
  "select":
   hot.horse=Rect2(x+18,137,167,52)
   hot.bike=Rect2(x+195,137,167,52)
   for i in 3:hot[MODES.keys()[i]]=Rect2(x+18+117*i,241,110,47)
   hot.start=Rect2(x+18,343,344,53)
   hot.exit=Rect2(x+18,412,109,43)
   hot.swap=Rect2(x+135,412,125,43)
   hot.language=Rect2(x+268,412,94,43)
  "ride":
   hot.pause=Rect2(right-56,top,56,48)
   hot.view=Rect2(right-158,top,94,48)
   if s.s>=m.track.SPLIT-m.run.CHOICE_LEAD and s.s<=m.track.SPLIT:
    hot.ridge=Rect2(298,top+71,202,76)
    hot.creek=Rect2(500,top+71,202,76)
   var turn=right-180. if m.left_handed else x
   var power=x if m.left_handed else right-223.
   hot.left=Rect2(turn,base-77,86,77)
   hot.right=Rect2(turn+94,base-77,86,77)
   hot.reverse=Rect2(turn+38,base-132,104,46)
   hot.gas=Rect2(power+(0 if m.left_handed else 122),base-90,101,90)
   var inner=power+(111 if m.left_handed else 0)
   hot.brake=Rect2(inner,base-60,112,60)
   hot.action=Rect2(inner,base-150,112,80)
  "pause":
   hot.swap=Rect2(326,179,168,44)
   hot.language=Rect2(506,179,168,44)
   hot.resume=Rect2(326,235,348,53)
   if m.phase=="ride":hot.retry=Rect2(326,300,348,48)
   hot.select=Rect2(326,360,168,46)
   hot.exit=Rect2(506,360,168,46)
  "finish","fault":
   hot["again" if _page=="finish" else "retry"]=Rect2(322,267,356,53)
   hot.select=Rect2(322,332,172,48)
   hot.exit=Rect2(506,332,172,48)

func _t(key):
 return Words.zh.get(key,key) if _zh else key

# Draw with the same typeface as the paddock while keeping the original
# English trail signs intact in the Chinese interface.
func _label(h,text,x,y,px,color,width):
 var font=h.FONT
 var size=int(px)
 var w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if w>width:
  size=maxi(11,floori(px*width/w))
  w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var p=Vector2(x-w*.5,y+(font.get_ascent(size)-font.get_descent(size))*.5)
 h.ui.draw_string(font,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,h.ink(color))

func _box(h,r,c,rad=14):
 h.box(r.position.x,r.position.y,r.size.x,r.size.y,c,rad)

func _pad(h,r,c,rad=14):
 h.box(r.position.x,r.position.y+3,r.size.x,r.size.y,"062a2b54",rad)
 _box(h,r,c,rad)

func _button(h,id,label,bg=MINT,fg=PINE,px=18):
 var r=rect(id)
 _pad(h,r,bg)
 _label(h,label,r.get_center().x,r.get_center().y,px,fg,r.size.x-12)

func _settings(h,m):
 _button(h,"language","English" if _zh else Learner.data.language)
 _button(h,"swap",_t("Left hand" if m.left_handed else "Right hand"))

# Illustrated trail patch, with a switchback winding through the pines.
func _patch(h,x,y):
 h.dot(x,y,32,PAPER)
 h.dot(x,y,29,"89d6bb")
 h.dot(x+10,y-12,8,GOLD)
 h.poly([Vector2(x-27,y+8),Vector2(x-8,y-19),Vector2(x+8,y+9)],FOREST)
 h.poly([Vector2(x-16,y-8),Vector2(x-8,y-19),Vector2(x-1,y-7),Vector2(x-9,y-11)],CREAM)
 h.poly([Vector2(x-28,y+8),Vector2(x+11,y-6),Vector2(x+28,y+7),Vector2(x+21,y+19),Vector2(x+11,y+26),Vector2(x-8,y+27),Vector2(x-22,y+18)],PINE)
 h.poly([Vector2(x+13,y+3),Vector2(x-8,y+10),Vector2(x+2,y+15),Vector2(x-10,y+27),Vector2(x+4,y+29),Vector2(x+10,y+15),Vector2(x,y+10)],GOLD)

func _selection(h,m):
 var x=_x
 var cx=x+190
 _pad(h,Rect2(x,26,380,447),PAPER,24)
 h.box(x,26,380,96,PINE,24)
 h.box(x,92,380,30,PINE)
 _patch(h,x+58,74)
 _label(h,entrance(_zh),x+228,60,31,CREAM,247)
 _label(h,_t("Pony Club   /   240 m loop"),x+228,94,17,"a6e7c5",254)
 for choice in ["horse","bike"]:
  var on=m.vehicle==choice
  _button(h,choice,_t("Horse" if choice=="horse" else "Mountain bike"),FOREST if on else MINT,CREAM if on else PINE,19)
 var info=_t("%s    ·    Bond %d    ·    Skill %d")%[m.pony,m.bond,m.level] if m.vehicle=="horse" else _t("Club bike   ·   Free to borrow")
 _label(h,info,cx,215,17,FOREST,335)
 for id in MODES:
  var on=m.mode==id
  _button(h,id,_t(MODES[id]),FOREST if on else MINT,CREAM if on else PINE)
 var hint=_t("Set your pace. Take either trail back to camp.")
 if m.mode=="practice":
  hint=_t("Speed assist on. Jump when the ring turns gold." if m.vehicle=="horse" else "Speed assist on. Slow down before turns.")
 elif m.mode=="time":
  hint=_t("Target %.0f s   ·   Retry +3 s")%m.target
  if m.best>0.:hint+="    "+_t("Best %.1f s")%m.best
 if m.run.state.flags:
  _label(h,_t("Hold toward gold flags   ·   Miss +%d s")%m.run.FLAG_COST,cx,304,16,FOREST,338)
 _label(h,hint,cx,326 if m.run.state.flags else 316,17,PINE,338)
 _button(h,"start",_t("Start riding"),GOLD,PINE,23)
 _button(h,"exit",_t("Pony Club"))
 _settings(h,m)

func _retry(h,m,bg):
 var key="Retry from %d m   +3 s" if m.mode=="time" else "Retry from %d m"
 _button(h,"retry",_t(key)%m.track.CHECKPOINTS[m.run.state.checkpoint],bg)

func _dialog(h,m):
 _box(h,m.field,"0c292b54",0)
 var s=m.run.state
 if _page=="pause":
  _pad(h,Rect2(304,71,392,357),PAPER,22)
  _label(h,_t("Paused"),500,103,30,PINE,350)
  var act="Jump" if m.vehicle=="horse" else "Brake"
  _label(h,_t("WASD   Ride")+"     "+_t("Space")+"   "+_t(act)+"     "+_t("X   Reverse"),500,139,16,FOREST,354)
  _label(h,_t("R   Retry")+"     "+_t("V   View")+"     "+_t("Esc   Pause"),500,160,16,FOREST,354)
  _settings(h,m)
  _button(h,"resume",_t("Resume"),GOLD,PINE,21)
  if hot.has("retry"):_retry(h,m,MINT)
 else:
  _pad(h,Rect2(300,98,400,304),PAPER,22)
  var title=""
  var detail=""
  var sub=""
  if _page=="fault":
   var key="bike" if s.fault=="log" and m.vehicle=="bike" else s.fault
   title=_t(FAULTS[key][0])
   detail=_t(FAULTS[key][1])
   sub="%d m    /    240 m"%int(s.s)
   _retry(h,m,GOLD)
  else:
   title=_t("Back at camp")
   if m.mode=="time":title=_t("Target reached" if s.elapsed<=m.target else "Over target")
   var route=_t("Ridge" if s.branch<0 else "Creek")
   var clean=_t("Clean run") if s.retries==0 else (_t("1 retry") if s.retries==1 else _t("%d retries")%s.retries)
   detail="%s    ·    240 m    ·    %s"%[route,clean]
   if s.flags:
    var flags=_t("%d/%d flags")%[s.hits,m.track.FLAGS.size()]
    detail="%s    ·    %s    ·    %s"%[route,flags,clean]
   sub="%.2f s"%s.elapsed
   if m.mode=="time":sub+="    /    "+(_t("New best") if m.record else _t("Best %.1f s")%m.best)
   _button(h,"again",_t("Ride again"),GOLD,PINE,21)
  _label(h,title,500,142,29,PINE,358)
  _label(h,detail,500,186,18,FOREST,360)
  _label(h,sub,500,228,23,PINE,360)
 _button(h,"select",_t("Change ride"))
 _button(h,"exit",_t("Pony Club"))

func draw(h,m):
 match _page:
  "select":_selection(h,m)
  "ride":_ride(h,m)
  "pause","finish","fault":_dialog(h,m)

func _ride(h,m):
 var s=m.run.state
 var top=m.field.position.y+16.
 var x=m.field.position.x+24.
 var pony=m.vehicle=="horse"
 _pad(h,Rect2(x,top,195,73),GLASS,17)
 _label(h,"%.1f m/s"%s.speed,x+60,top+22,21,CREAM,108)
 _label(h,_t(GAITS[s.gait]),x+148,top+22,17,GOLD,78)
 _label(h,_t("Stamina" if pony else "Grip"),x+45,top+51,15,MINT,76)
 var gauge=s.stamina if pony else 1.-s.slip
 h.box(x+89,top+48,90,8,"072d2c",4)
 h.box(x+89,top+48,90*gauge,8,CORAL if gauge<.3 else "8ae8bc",4)
 _progress(h,m,top)
 # Briefly show the split below the instruments without hiding the rider.
 if m.mode=="time" and s.checkpoint>0 and s.elapsed-s.splits[-1]<1.45:
  var station=int(m.track.CHECKPOINTS[s.checkpoint])
  _pad(h,Rect2(x,top+80,195,32),GOLD)
  _label(h,"%d m    /    %.2f s"%[station,s.splits[-1]],x+97,top+96,17,PINE,173)
 _button(h,"view",_t("Follow" if m.side else "Side"),GLASS,CREAM)
 _pad(h,hot.pause,GLASS)
 var c=hot.pause.get_center()
 for side in [-1,1]:h.box(c.x+side*6-3,c.y-10,6,20,CREAM,2)
 _drive(h,m)
 _guide(h,m,top+71)

func _progress(h,m,top):
 var s=m.run.state
 var timed=m.mode=="time"
 var caption="%.1f / %.0f s"%[s.elapsed,m.target] if timed else _t(MODES[m.mode])
 _pad(h,Rect2(286,top,428,46),GLASS)
 _label(h,caption,353,top+23,17,CORAL if timed and s.elapsed>m.target else CREAM,120)
 _label(h,"%d m"%int(s.s),667,top+23,17,CREAM,81)
 h.box(425,top+20,190,6,"ffffff60",3)
 h.box(425,top+20,190*s.s/m.track.LENGTH,6,GOLD,3)
 for i in m.track.CHECKPOINTS.size():
  h.dot(425+190*m.track.CHECKPOINTS[i]/m.track.LENGTH,top+23,4,GOLD if i<=s.checkpoint else CREAM)
 h.dot(615,top+23,5,CREAM)
 h.dot(425+190*s.s/m.track.LENGTH,top+23,7,GOLD)

func _arrow(h,c,dir,tint):
 h.line(c.x+dir*9,c.y,c.x-dir*6,c.y-13,tint,5)
 h.line(c.x+dir*9,c.y,c.x-dir*6,c.y+13,tint,5)

func _drive(h,m):
 var s=m.run.state
 var pony=m.vehicle=="horse"
 for id in ["left","right","reverse","brake","gas","action"]:
  var r=hot[id]
  var c=r.get_center()
  var active=m.controls.active(id)
  var tint=GOLD if active else ("d8f3dff2" if id=="gas" else GLASS)
  var ink=PINE if id=="gas" or active else CREAM
  var waiting=pony and s.can_jump
  var skid=not pony and (s.slip>.04 or (s.s>26. and s.s<m.track.LOG-m.run.APPROACH and s.speed>m.run.LOG_SPEED))
  if id=="action" and (waiting or skid):
   tint=GOLD if waiting else CORAL
   ink=PINE
  if id=="action":
   h.dot(c.x,c.y+3,40,"062a2b54")
   h.dot(c.x,c.y,40,tint)
   if waiting or skid:h.ui.draw_arc(c,44,0,TAU,48,tint,4,true)
  else:
   _pad(h,r,tint,22 if id in ["left","right","gas"] else 16)
  match id:
   "left","right":
    var dir=-1 if id=="left" else 1
    var at_fork=s.s>=m.track.SPLIT-m.run.CHOICE_LEAD and s.s<=m.track.SPLIT
    _arrow(h,c-Vector2(0,10 if at_fork else 0),dir,ink)
    if at_fork:_label(h,"Ridge" if dir<0 else "Creek",c.x,c.y+19,16,ink,80)
   "gas":_label(h,_t("Go"),c.x,c.y,24,ink,92)
   "brake":_label(h,_t("Slow"),c.x,c.y,18,ink,99)
   "reverse":_label(h,_t("Reverse"),c.x,c.y,16,ink,95)
   "action":
    _label(h,_t("Jump" if pony else "Brake"),c.x,c.y-8,21,ink,100)
    _label(h,_t("Space"),c.x,c.y+15,14,ink,98)
    if pony and not waiting and s.s>=21. and s.s<m.track.LOG-m.run.APPROACH and s.speed>0. and s.jump<=0.:
     var eta=(m.track.LOG-s.s)/s.speed
     if eta<2.8:h.ui.draw_arc(c,44,-PI*.5,TAU*(1.-eta/2.8)-PI*.5,48,MINT,4,true)

func _flags(h,m,y):
 var s=m.run.state
 if s.flag_time>0.:
  var result=_t("Flag passed") if s.on_line else _t("Missed   +%d s")%m.run.FLAG_COST
  var tally=_t("%d/%d flags")%[s.hits,m.track.FLAGS.size()]
  _pad(h,Rect2(350,y,300,37),MINT if s.on_line else CORAL)
  _label(h,result+"    ·    "+tally,500,y+18,17,PINE,276)
  return true
 var side=m.run.flag_direction()
 if side==0:return false
 var remaining=ceili(m.track.FLAGS[s.passed]-s.s)
 var centre=side*m.track.FLAG_X
 var lined=absf(s.x-centre)<=m.track.FLAG_RADIUS
 var hint=_t("On line" if lined else ("Hold left" if side<0 else "Hold right"))
 var color=MINT if lined else GOLD
 _pad(h,Rect2(350,y,300,60),GLASS)
 _arrow(h,Vector2(500+side*123,y+19),side,color)
 _label(h,"%d/%d    ·    %s    ·    %d m"%[s.passed+1,m.track.FLAGS.size(),hint,remaining],500,y+18,17,color,222)
 var scale=42.
 h.box(500-2.6*scale,y+39,5.2*scale,8,"ffffff60",4)
 h.box(500+(centre-m.track.FLAG_RADIUS)*scale,y+37,2.*m.track.FLAG_RADIUS*scale,12,GOLD,5)
 h.dot(500+s.x*scale,y+43,8,PINE)
 h.dot(500+s.x*scale,y+43,6,CREAM)
 return true

func _guide(h,m,y):
 var s=m.run.state
 var d=s.s
 var cue=""
 var alarm=false
 var split=m.track.SPLIT
 if d>=split-m.run.CHOICE_LEAD and d<=split:
  _junction(h,s,y)
  return
 if s.flags and s.speed>=0. and _flags(h,m,y):return
 if s.speed<0.:cue="Reverse"
 elif absf(s.x)>m.track.sample(d,s.branch).width*.68:
  cue="Keep to the middle"
  alarm=true
 elif s.slip>.04:
  cue="Slipping! Brake"
  alarm=true
 elif d<12.:cue="Hold Go"
 elif d>=19. and d<m.track.LOG and s.jump<=0.:
  if m.vehicle=="horse":
   cue="Jump now!" if s.can_jump else ("Speed up" if s.speed<3.5 else "Log ahead")
   alarm=s.can_jump
  else:
   alarm=s.speed>m.run.LOG_SPEED
   cue="Brake to 5 m/s" if alarm else "Keep below 5 m/s"
 elif d>=56. and d<=90.:
  alarm=m.vehicle=="bike" and s.speed>7. and m.mode!="practice"
  cue="Slow to 7 m/s" if alarm else "Right bend"
 elif d>=94. and d<=m.track.BRIDGE_END:cue="Wooden bridge"
 elif d>split and d<m.track.JOIN:cue="Ridge" if s.branch<0 else "Creek"
 elif d>=217.:cue="Camp"
 if cue=="":return
 var text=cue+("   ·   "+_t(cue) if _zh else "")
 var w=clampf(h.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+35,126,410)
 _pad(h,Rect2(500-w*.5,y,w,36),GOLD if alarm else GLASS)
 _label(h,text,500,y+18,17,PINE if alarm else CREAM,w-22)

func _junction(h,s,y):
 _pad(h,Rect2(298,y,404,76),GLASS,18)
 var prompt="Tap left or right, then hold Go" if s.fault=="fork" else "Choose a trail"
 _label(h,_t(prompt),500,y+18,17,GOLD,379)
 for dir in [-1,1]:
  var x=500+dir*99
  var name="Ridge" if dir<0 else "Creek"
  var text=name+("   "+_t(name) if _zh else "")
  var ink=GOLD if s.branch==dir else CREAM
  _arrow(h,Vector2(x+dir*70,y+49),dir,ink)
  _label(h,text,x-dir*14,y+49,20,ink,134)
