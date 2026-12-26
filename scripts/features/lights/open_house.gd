extends "res://scripts/features/lights/call_book.gd"

const Stage=preload("res://scripts/features/lights/hearth_stage.gd")
const UI=preload("res://scripts/features/lights/hearth_ui.gd")
const Words=preload("res://scripts/features/lights/walk_art.gd")
const DURATION=2.4
var stage=Stage.new()
var hot=[]
var cells=[]
var routes=[]
var decor={}
var stops=[]
var place=""
var names=[]
var positions=[]
var steps=[[],[]]
var current=[P.ENTRY,P.ENTRY]
var who=-1
var taste=0
var selected=-1
var pick=-1
var elapsed=0.
var leaving=false
var message=""
var caption=""
var idle=0.
var roaming=0

func start(h):
 who=active(h.s)
 if who<1:return
 if h.data.get("day",0)!=h.s.day or h.data.get("who",-1)!=who or h.data.hosting!=(V.visitor(h.s)>0):
  begin(h.sim,who,true)
  h.save()
 taste=V.personality(h.s,who)
 var home=h.s.extensions.lights.get("hearth",{})
 var built=V.N.villa_visitor(h.s)>0
 var housing=who%2
 var pop=V.Residents.world(h.s).get("people",[])
 if not pop.is_empty():housing=int(pop[V.IDS.find(who)].home)
 place="Your place" if h.data.hosting else h.sim.PEOPLE[who]+"'s "+V.Residents.HOMES[housing]
 var theme=int(home.get("theme",0)) if built else (taste+housing)%4
 decor={"theme":theme,"turns":{},"locks":{},"pet":0,"plants":0,"body":h.sim.Lights.Vitality.body(h.s),
  "style":h.s.extensions.get("wardrobe",{}).get("style",[0,0,0,0])}
 if built:
  cells=h.s.extensions.lights.build.cells
  decor.turns=home.get("turns",{})
  decor.locks=home.get("locks",{})
 else:
  cells=P.create(6 if h.data.hosting else [6,2,0,1][housing]).cells
  if not h.data.hosting:
   cells[5][1]=FIXTURE[taste]
   cells[42][1]=[28,18,23,32,21][taste]
   cells[32][1]=[8,24,14,6,19][taste]
 # The two people share public paths. Closing private doors on a copy
 # ensures that neither can route through them during a visit.
 routes=cells.slice(0,P.SIZE,1,true)
 for key in decor.locks:
  var at=int(key)
  if at>=P.SIZE or routes[at][1] in [1,29]:continue
  for edge in [2,3]:
   if routes[at][edge]==2:routes[at][edge]=1
 stops=[_fixture([7,32,6,3]),_fixture([FIXTURE[taste],2,28,21]),_fixture([21,28,2,13,17])]
 names=["Tea for two",HOBBY[taste],"Time capsule"]
 current=[P.ENTRY,_route(P.ENTRY,stops[0]).back()]
 if current[1]==P.ENTRY:current[1]=_beside(P.ENTRY)
 positions=[_point(current[0]),_point(current[1])]
 if h.data.hosting:
  positions.reverse()
  current.reverse()
 message="We saved your seat." if h.data.bits else "Pick a pastime or tap the room to explore."
 caption="Tea and a shared hobby unlock the time capsule."
 if h.data.bits==7:caption="See your keepsakes in Memories."

func _point(i):return Vector2(i%9,i/9)

func _route(a,b):return P.route(routes,0,int(a),int(b))

func _fixture(kinds):
 for kind in kinds:
  for i in P.SIZE:
   if cells[i][1]==kind and not _route(P.ENTRY,i).is_empty():return i
 # Even an empty or remodeled room supports a picnic by the entrance.
 return P.ENTRY

func _beside(cell):
 for near in [cell+1,cell-1,cell+9,cell-9]:
  if near<0 or near>=P.SIZE or routes[near][1]!=0:continue
  if not P.closed(routes[cell],routes[near],cell,near):return near
 return cell

func mount(_h,node):
 stage.start(node)
 _sync(_h,0.)

func release():stage.clear()

func _sync(h,dt):
 var cast=[]
 var together=elapsed>0.
 for i in 2:
  var pose="idle" if steps[i].is_empty() else "walk"
  if together:pose="talk" if elapsed<DURATION*.5 or pick==1 else ["eat","play","work"][selected]
  var q=positions[i]
  if current[0]==current[1] and steps[0].is_empty() and steps[1].is_empty():q.x+=.29 if i else -.29
  cast.append({"key":"me" if i==0 else "guest","id":0 if i==0 else who,"age":28,"x":q.x,"y":q.y,
   "active":i==0,"pose":pose,"target":current[1-i] if together else -1,"paired":together,"listener":(i==0)==(elapsed<DURATION*.5)})
 stage.sync(cells,0,cast,decor,h.s.time,dt)

func _go(i,cell):
 var path=_route(current[i],cell)
 if path.is_empty():return false
 # Rejoin the last reached square when redirected in the middle of a step.
 if positions[i]==_point(current[i]):path.pop_front()
 steps[i]=path
 return true

func tick(h,dt):
 if who<1:return
 var walking=false
 for i in 2:
  if steps[i].is_empty():continue
  var goal=_point(steps[i][0])
  positions[i]=positions[i].move_toward(goal,dt*3.8)
  if positions[i]==goal:current[i]=steps[i].pop_front()
  walking=true
 if not walking:
  if pick>=0:
   elapsed+=dt
   if elapsed>=DURATION:
    var result=complete(h.sim,selected,pick)
    message=result if result!="" else "Our plans have changed."
    if result!="":
     caption=V.latest(h.s,who).label+"   ·   "+_reward(h,selected,pick)+"   ·   %d min"%MINUTES[selected]
     if selected==2:caption+="   ·   Memories → Keepsakes"
    _cancel()
  elif selected<0:
   idle+=dt
   if idle>5. and h.s.time<h.data.until:
    idle=0.
    roaming=(roaming+1)%3
    var target=stops[roaming]
    var path=_route(current[1],target)
    if not path.is_empty() and path.back()!=current[0]:_go(1,target)
 _sync(h,dt)

func _cancel():
 selected=-1
 pick=-1
 elapsed=0.
 idle=0.

func _select(h,i):
 var why=blocked(h.s,h.data,i)
 if why!="":return h.toast(why)
 selected=i
 message=["What should we have with tea?",HINT[taste],"What shall we bury for next year?"][i]
 caption="Choose together. Time passes only when you finish."

func _reward(h,i,j):
 if j:return "Trust +4"
 var key=choices(h.s,who,i)[j][1]
 return V.Daily.TITLES[V.Daily.SKILLS.find(key)]+" XP  /  Trust +2"

func _play(h,j):
 var why=blocked(h.s,h.data,selected)
 if why!="":
  _cancel()
  return h.toast(why)
 var dest=stops[selected]
 var path=_route(current[0],dest)
 if path.is_empty() or not _go(1,_beside(path.back())):return h.toast("We need space by the door")
 _go(0,dest)
 pick=j
 caption=choices(h.s,who,selected)[j][0]+"  ·  "+("Meet by the entrance" if dest==P.ENTRY else "Meet by the "+P.STUFF[cells[dest][1]].to_lower())

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  match b[1]:
   "leave":leaving=true
   "stay":leaving=false
   "end":h.action.call("end_visit",who)
   "zoom":stage.set_zoom(not stage.zoomed)
   "start":_select(h,b[2])
   "pick":_play(h,b[2])
   "cancel":
    _cancel()
    _go(0,current[0])
    _go(1,current[1])
    message="We can always try something else."
    caption="Choose a pastime or tap the floor to explore."
  return
 if selected>=0 or leaving:return
 var q=p-Vector2(0,43)
 if not Rect2(Vector2.ZERO,Stage.SIZE).has_point(q):return
 if stage.actor_at(q)=="guest":
  for i in [1,0,2]:
   if blocked(h.s,h.data,i)=="":return _select(h,i)
  message="Come back for tea soon!"
  return
 var prop=stage.furniture_at(q)
 if prop>=0:
  if prop in stops:return _select(h,stops.find(prop))
  message=P.STUFF[cells[prop][1]]+"  ·  "+V.TASTES[taste]
 var to=stage.cell_at(q) if prop<0 else prop
 if to>=0:
  if to==current[1] or (not steps[1].is_empty() and to==steps[1].back()):to=_beside(to)
  if not _go(0,to):h.toast("That room is private")

func _button(h,x,y,w,height,label,op,v,bg):
 h.btn(x,y,w,height,label,bg,UI.IVORY if bg==UI.SEA else UI.INK,18)
 hot.append([Rect2(x,y,w,height),op,v])

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,UI.IVORY)
 h.box(0,0,710,43,UI.MINT)
 h.text(place,147,21,20,UI.INK,276)
 h.text("Until %02d:%02d"%[int(h.data.until)/60,int(h.data.until)%60],358,21,18,UI.SEA)
 if not h.data.hosting and selected<0 and not leaving:_button(h,432,1,129,41,"Leave","leave",null,UI.IVORY)
 _button(h,568,1,140,41,"Overview" if stage.zoomed else "Follow", "zoom",null,UI.SEA)
 if stage.texture()!=null and DisplayServer.get_name()!="headless":
  h.ui.draw_texture_rect(stage.texture(),Rect2(0,43,710,358),false)
 h.text(caption,355,426,18,UI.INK,684)
 h.face(who,762,47,68)
 h.text(h.sim.PEOPLE[who],894,32,23,UI.INK,183)
 h.text(V.TASTES[taste]+"  ·  "+str(int(V.profile(h.s,who).trust))+" trust",894,62,16,UI.SEA,184)
 h.box(725,91,260,72,UI.MILK,14)
 Words.lines(h,"Heading home already?" if leaving else message,855,127,13,18,UI.INK)
 if leaving:
  Words.lines(h,"If you leave, you can't visit again today.",855,223,13,18,UI.INK)
  _button(h,733,283,244,60,"Stay","stay",null,UI.MINT)
  _button(h,733,361,244,56,"Head home","end",null,UI.CLAY)
 elif pick>=0:
  h.text(names[selected],855,216,22,UI.INK,254)
  h.text("On our way" if elapsed<=0 else "Together",855,257,18,UI.SEA)
  h.box(744,290,222,10,UI.MILK,4)
  if elapsed>0:h.box(744,290,222*elapsed/DURATION,10,UI.SEA,4)
  _button(h,733,361,244,56,"Stop","cancel",null,UI.SKY)
 elif selected>=0:
  for i in 2:
   var y=178+i*96
   _button(h,726,y,258,85,"","pick",i,UI.MINT if i==0 else UI.GOLD)
   h.text(choices(h.s,who,selected)[i][0],855,y+27,20,UI.INK,246)
   h.text(_reward(h,selected,i),855,y+58,16,UI.INK,246)
  _button(h,733,382,244,52,"Maybe later","cancel",null,UI.SKY)
 else:
  for i in 3:
   var y=179+i*76
   var done=int(h.data.bits)&(1<<i)
   var locked=i==2 and h.data.bits!=3 and not done
   var suffix="Done" if done else ("Locked" if locked else "%d min"%MINUTES[i])
   _button(h,726,y,258,66,names[i]+"   ·   "+suffix,"start",i,UI.MILK if locked or done else (UI.GOLD if i==2 else UI.MINT))
  var album=0
  for i in V.IDS.size():
   if int(h.data.album)&(1<<i):album+=1
  h.text("Keepsakes    %d / 19"%album,855,424,18,UI.SEA)
