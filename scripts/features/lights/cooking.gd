extends RefCounted

# An optional, hands-on view of an existing stove/oven job. Checkpoints
# come from its saved minutes. The normal queue still owns all settlement.
const A=preload("res://scripts/features/lights/hearth_actions.gd")
const RECIPES={
 "3":["Garden soup","Cut the carrots","Stir the broth","Simmer gently","Sprinkle herbs","Carrots","Herbs"],
 "bake":["Sea salt cake","Sift the flour","Whisk the batter","Bake until golden","Add berries","Flour","Berries"],
 "31":["Butter cookies","Measure flour","Fold the dough","Bake until golden","Dust with sugar","Flour","Sugar"],
 "party":["Family stew","Chop the greens","Stir the stew","Simmer gently","Share the bowls","Greens","Bowls"]}
const COLORS=["ffca6c","bde5d2","c7e7ef"]
const INK="193b48"
const WHITE="fff7e3"
const SAGE="287067"
var op=""
var chef=""
var at=-1
var total=0
var group=0
var action=0
var until=0
var count=0
var clock=0.
var failed=false
var served=false
var label=""
var hot=[]
var tray=[]
var zoom=false

func begin(h,g,recipe=""):
 var r=g.current(h)
 if recipe!="":
  if not r.queue.is_empty():return h.toast("Finish the current queue or choose Cook along in Queue.")
  if not recipe in RECIPES or int(g.world.plan.cells[g.pick][1]) not in A.info(recipe)[0]:return
  if h.s.time+A.cost(recipe,r.trait)+4>1439:return h.toast("Start earlier tomorrow.")
  if not g.world.queue(h,h.data.selected,g.pick,recipe):return
 if r.queue.is_empty() or r.queue[0][1] not in RECIPES:return
 if h.s.time>=1439:return h.toast("It's late. Get some rest.")
 op=r.queue[0][1]
 chef=h.data.selected
 at=int(r.queue[0][0])
 total=A.cost(op,int(r.trait))
 group=int(g.world.plan.cells[at][1])
 g.world.served.erase(chef)
 zoom=g.stage.zoomed
 g.stage.set_zoom(true)
 g.floor_follow=true
 g.change("kitchen")
 h.data.speed=0
 h.save()
 refresh(r)

func refresh(r):
 action=clampi(int(r.progress)*4/total,0,3)
 count=0
 failed=false
 clock=0.
 until=0
 tray=[0,1,2]
 tray.shuffle()

func close(h,g):
 g.stage.set_zoom(zoom)
 g.stage.chef=""
 g.change("queue" if not served else "home")
 h.save()

func step(h,g,dt):
 clock+=dt
 if served:return
 var w=g.world
 var r=g.current(h)
 if h.s.time>=1439:return close(h,g)
 if not until and w.visual[chef].pose=="work":return
 # Pause the shared clock at the next instruction; unrelated family jobs
 # get exactly the same minutes as the chef while anyone is moving.
 w.step(h,minf(dt,.118),1)
 if w.served.has(chef):
  served=true
  label=w.served[chef].result
  h.save()
 elif r.queue.is_empty() or r.queue[0][0]!=at or r.queue[0][1]!=op:
  close(h,g)
 elif until and r.progress>=until:
  refresh(r)
  h.save()

func heat():
 return .5+.47*sin(clock*2.7)

func input(h,g,p):
 for b in hot:
  if not b[0].has_point(p):continue
  hot=[]
  var pick=b[1]
  if pick==-1:return close(h,g)
  if served or until or g.world.visual[chef].pose!="work":return
  if action==2:
   if absf(heat()-.5)>.2:
    failed=true
    return h.toast("Try again when the pointer is in the green band.")
  elif action==1:
   if pick!=[0,1,2][count]:
    failed=true
    return h.toast("Follow the spoon from left to right.")
   count+=1
   if count<3:return
  elif pick!=0:
   failed=true
   return h.toast("Read the recipe and try another item.")
  until=ceili(float(total)*(action+1)/4.)
  if action==2:g.current(h).watched=true
  failed=false
  return

func button(h,x,y,w,txt,index,color):
 h.btn(x,y,w,53,txt,color,WHITE if color==SAGE else INK,16)
 hot.append([Rect2(x,y,w,53),index])

func draw(h,g):
 hot=[]
 var r=g.current(h)
 var row=RECIPES[op]
 var who=g.world.members[chef].name
 h.box(0,0,1000,450,INK)
 if g.stage.texture()!=null and DisplayServer.get_name()!="headless":
  h.ui.draw_texture_rect(g.stage.texture(),Rect2(0,43,710,358),false)
 h.text(who+"   /   "+row[0],355,21,21,"ffdc8a",668)
 h.box(719,5,276,439,WHITE,19)
 h.text("Today's recipe",857,35,21,INK,250)
 for j in 4:
  var y=64+51*j
  var done=served or j<action
  h.box(731,y,252,43,"c3e9d4" if done else ("ffce76" if j==action else "f1e5c9"),12)
  h.text(("Done" if done else str(j+1))+"  ·  "+row[j+1],857,y+22,17,INK,237)
 h.box(737,282,239,9,"e2d4b9",4)
 var t=1. if served else float(r.progress)/total
 if t>0:h.box(737,282,239*t,9,SAGE,4)
 h.text("Food used  ·  %d"%(2 if op=="party" else 1) if served else "%d / %d min   ·   Food %d"%[r.progress,total,h.s.meals],857,316,17,SAGE,250)
 button(h,736,367,242,"Back home" if served else "Pause in Queue",-1,SAGE)
 var ready=g.world.visual[chef].pose=="work"
 if served:
  h.text(label,353,425,17,WHITE,682)
  return
 if not ready or until:
  h.text(row[action+1]+"..." if ready else "Walking to the kitchen...",352,425,20,WHITE)
  return
 h.box(24,310,662,82,"153b49ed",16)
 if action==2:
  h.box(50,344,380,13,"efad64",6)
  h.box(164,344,152,13,"6be0ac",5)
  h.box(46+heat()*380,329,8,42,WHITE,4)
  button(h,451,323,214,"Set heat",0,COLORS[0])
  h.text("Tap when the pointer reaches green.",354,425,17,WHITE)
 else:
  var labels=[row[5 if not action else 6],"Coffee","Ice cubes"]
  if action==1:
   labels=["1   ·   Left","2   ·   Center","3   ·   Right"]
  for j in 3:
   var id=j if action==1 else tray[j]
   var color=COLORS[j]
   if action==1:color=COLORS[0] if j==count else ("81bea5" if j<count else "ebdebf")
   elif failed and id==0:color=SAGE
   button(h,42+j*210,324,201,labels[id],id,color)
  h.text("Follow the spoon across the bowl." if action==1 else "Choose the matching ingredient or tool.",354,425,17,WHITE)
