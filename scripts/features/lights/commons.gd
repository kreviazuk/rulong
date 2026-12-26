extends "res://scripts/features/lights/commons_book.gd"

const A=preload("res://scripts/features/lights/visit_art.gd")
const Words=preload("res://scripts/features/lights/walk_art.gd")
var site=0
var hot=[]
var confirm=false

func start(h):
 site=int(h.data.get("spot",0))

func tick(_h,_dt):pass

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  if b[1]=="site":
   site=b[2]
   confirm=false
  elif b[1]=="cancel":confirm=true
  elif b[1]=="keep":confirm=false
  elif b[1]=="leave":
   cancel(h.sim)
   confirm=false
  elif pending(h.data) and h.data.spot!=site:
   site=int(h.data.spot)
  else:
   var why=blocked(h.sim)
   if why!="":return h.toast(why)
   if not enroll(h.sim,site):
    return h.toast("Come back tomorrow for a new project")
   h.action.call("commons_walk",site)
  return

func icon(h,i,x,y):
 h.dot(x,y,42,["f7cc8e","b3e4ef","b9e3c4"][i])
 match i:
  0:
   h.oval(x,y+19,34,8,"e29860")
   h.oval(x,y,23,21,"9d582e")
   h.oval(x,y,19,17,"f7cc8e")
   h.box(x-30,y-3,60,24,"bd6c36",7)
   h.box(x-32,y-5,64,10,"fff0da",4)
   for n in 4:h.box(x-27+n*14,y-5,8,10,"cd5141")
   for n in 3:h.line(x-24,y+9+n*4,x+24,y+9+n*4,"eda963",2)
  1:
   for n in 4:
    h.poly([Vector2(x,y-5),Vector2(x,y-5)+Vector2(27,0).rotated(n*PI*.5),Vector2(x,y-5)+Vector2(27,0).rotated((n+1)*PI*.5)],["e9864b","fff3c3","5e90c3","f6b344"][n])
   h.line(x,y+22,x+18,y+28,A.INK,2)
   h.box(x+6,y+20,6,11,"dc6249")
  2:
   for j in 3:
    var pos=Vector2(x+(j-1)*17,y-14+abs(j-1)*10)
    h.line(x,y+17,pos.x,pos.y,"3c8b49",4.)
    for k in 6:
     var pt=pos+Vector2(8,0).rotated(TAU*k/6)
     h.dot(pt.x,pt.y,5,["ed8353",A.PAPER,"ef6790"][j])
    h.dot(pos.x,pos.y,5,A.GOLD)
   h.box(x-19,y+9,38,22,"bc6246",6)
   h.box(x-23,y+8,46,8,"e88258",3)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,"f4ebdb")
 var d=h.data
 var progress_here=pending(d) and d.spot==site
 var complete=completed(d,h.s)
 var team=d.team if progress_here or (complete and d.spot==site) else crew(h.s,site)
 for i in 3:
  var y=14+i*144
  var on=site==i
  var level=int(d.get("levels",[0,0,0])[i])
  A.card(h,16,y,370,130,A.SEA if on else A.PAPER)
  icon(h,i,73,y+65)
  h.text(FAIR[i],244,y+32,22,A.PAPER if on else A.INK,228)
  h.text(PLACE[i],244,y+65,18,A.MINT if on else A.SEA,224)
  for k in 3:h.box(154+k*63,y+91,56,8,A.GOLD if k<level else ("59858b" if on else "e8d9bd"),4)
  hot.append([Rect2(16,y,370,130),"site",i])
 A.card(h,402,14,580,418)
 h.text("Open every day   ·   08:00 – 21:00",691,44,19,A.SEA,544)
 for i in team.size():
  var id=int(team[i])
  var x=515+i*176
  h.dot(x,114,46,["c3e0ee","f9d1b6","cbe6c3"][i])
  h.face(id,x,114,93)
  h.text(h.sim.PEOPLE[id],x,178,20,A.INK,161)
  var role=LABELS[site][i]
  if progress_here and d.parts[i]>=0:role=MATERIAL[site][i][int(d.parts[i])]
  h.text(role,x,205,16,A.TEAL,161)
 h.line(430,230,953,230,"e7d6bc",2)
 var level=int(d.get("levels",[0,0,0])[site])
 var text="Pick supplies with three neighbors. Bring each one to the stand and open the fair."
 if confirm:text="Leave the fair? This clears unfinished deliveries. Your permanent upgrades stay."
 elif progress_here:text="%d of 3 delivered. "%progress(d)+("Choose a way to open the fair." if progress(d)==3 else "Tap a neighbor's name on site to walk over.")
 elif pending(d):text="Finish "+FAIR[d.spot]+" first. Your work is saved."
 elif complete:text="Today's fair is over. Pick a new project tomorrow."
 Words.lines(h,text,692,271,27,19)
 h.text("Next upgrade   ·   "+NEXT[level] if level<3 else "Lanterns lit   ·   Fully furnished",692,321,18,A.RUST,528)
 var label="Walk to "+PLACE[site]
 if progress_here:label="Return to the fair"
 elif pending(d):label="Show current project"
 elif complete:label="Finished for today"
 if progress_here:
  h.btn(429,350,207,62,"Keep working" if confirm else "Cancel project","eee1cc")
  h.btn(645,350,310,62,"Leave fair" if confirm else label,A.PEACH if confirm else A.GOLD)
  hot.append([Rect2(429,350,207,62),"keep" if confirm else "cancel",null])
  hot.append([Rect2(645,350,310,62),"leave" if confirm else "go",null])
 else:
  h.btn(434,350,516,62,label,A.MINT if complete else A.GOLD)
  if not complete:hot.append([Rect2(434,350,516,62),"go",null])
