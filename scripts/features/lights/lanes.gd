extends RefCounted

const Num=preload("res://scripts/features/learning_book.gd")
const Date=preload("res://scripts/features/first_date_book.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const Art=preload("res://scripts/features/lights/lanes_art.gd")
const Bowl=preload("res://scripts/features/lights/lanes_bowl.gd")
const Hoops=preload("res://scripts/features/lights/lanes_hoops.gd")
const Moles=preload("res://scripts/features/lights/lanes_moles.gd")
const GAMES=["Pin Break","Pier Hoops","Mole Meadow"]
const LIMITS=[30,30,500]
const PASTEL=["dec6f4","ffda9c","bce8c0"]
const REPLAY=Rect2(518,288,195,58)
const LEAVE=Rect2(286,288,195,58)
var stage=preload("res://scripts/features/lights/lanes_stage.gd").new()
func mount(_h,g):stage.mount(g)
func release():stage.release()

var mode="lobby"
var game_id=0
var opponent=0
var cabinet
var high=false
var bonus=false

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=3 or not Num.integer(d.get("outing"),0,s.day):return false
 for k in ["best","plays"]:
  if not d.get(k) is Array or d[k].size()!=3:return false
  for i in 3:
   if not Num.integer(d[k][i],0,LIMITS[i] if k=="best" else 999999):return false
 for i in 3:
  if not d.plays[i] and d.best[i]:return false
 return d.outing==0 or d.plays[0]>0

func start(_h):
 mode="lobby"

func launch(h):
 var seed_value=int(h.s.day)*1000003+int(h.data.get("plays",[0,0,0])[game_id])*97
 if game_id==0:
  cabinet=Bowl.new()
  cabinet.setup(opponent,h.sim.PEOPLE[opponent],seed_value+opponent*31)
 elif game_id==1: cabinet=Hoops.new()
 else:
  cabinet=Moles.new()
  cabinet.setup(seed_value)
 stage.clear()
 mode="play"

func complete(h):
 if mode!="play" or not cabinet.finished:return
 mode="result"
 var d=h.data
 if d.is_empty():d.merge({"plays":[0,0,0],"best":[0,0,0],"outing":0})
 var total=cabinet.score
 high=total>d.best[game_id]
 if high:d.best[game_id]=total
 d.plays[game_id]=mini(999999,int(d.plays[game_id])+1)
 bonus=game_id==0 and opponent>0 and d.outing<h.s.day
 if bonus:
  d.outing=h.s.day
  h.sim.reward(opponent,1)
  Daily.benefit(h.sim,{"fun":8,"social":6})
  h.sim.event("Bowled with %s at Pier Arcade."%h.sim.PEOPLE[opponent])
 if game_id==0:h.sim.Lights.CITY.league.record(h.sim,"lanes",total)
 h.save()

func suspend():
 if mode=="play":
  cabinet.input("cancel",Vector2.ZERO)
  mode="paused"

func back(_h):
 match mode:
  "lobby":return false
  "play":suspend()
  "paused":mode="play"
  _:
   cabinet=null
   mode="lobby"
 return true

func tick(h,dt):
 if mode=="play":
  cabinet.tick(dt)
  if cabinet.finished:complete(h)

func input(h,kind,p):
 if mode=="play":
  cabinet.input(kind,p)
  return
 if kind!="down":return
 match mode:
  "lobby":
   for i in 3:
    if Rect2(24+i*322,67,304,356).has_point(p):
     game_id=i
     if i==0:mode="guests"
     elif i==2:mode="ready"
     else:launch(h)
     return
  "guests":
   for i in 20:
    if Rect2(29+190*(i%5),63+78*(i/5),179,70).has_point(p):
     opponent=0 if i==0 else Date.ADULTS[i-1]
     return
   if Rect2(695,382,277,58).has_point(p):launch(h)
  "paused","result","ready":
   if LEAVE.has_point(p):
    cabinet=null
    mode="lobby"
   elif REPLAY.has_point(p):
    if mode=="paused":mode="play"
    else:launch(h)

func lobby(h):
 h.box(0,0,1000,450,"272345")
 h.box(0,0,1000,61,"392952")
 Art.bulbs(h,49,29,14,22,h.time)
 Art.bulbs(h,660,29,14,22,h.time)
 h.text("P I E R    A R C A D E",500,30,26,"ffe294",285)
 for i in 3:
  var px=24+i*322
  h.box(px,74,304,356,"151733",22)
  h.box(px,67,304,356,PASTEL[i],22)
  h.box(px+8,74,288,340,"fff4db",17)
  h.box(px+17,83,270,170,["544380","a15553","65aa83"][i],14)
  var x=px+152
  var lift=sin(h.time*2.+i)*4
  for j in 5:Art.star(h,x+[-101,-82,-7,83,106][j],108+((j*61+i*43)%63),6+lift*.3,"ffe88d")
  h.oval(x,219,104,17,"15204045")
  match i:
   0:
    for j in 3:Art.pin(h,x+8+j*32,210-minf(j,1)*6,2.3,j*.23-.16)
    Art.marble(h,x-46,180+lift,49,h.time*.75)
   1:
    h.box(x+82,103,13,85,"ffddb0",5)
    for j in 7:h.line(x-4+j*14,172,x+13+j*8,216,"fee4bc",3)
    h.line(x-5,171,x+87,171,"ff7644",8)
    Art.orange(h,x-36,159+lift*3,48,h.time)
   2:
    h.oval(x,211,101,19,"b67346")
    h.oval(x,206,89,16,"5e3839")
    Art.critter(h,x-42,181-lift,.97,0)
    Art.critter(h,x+33,167+lift,1.49,1)
  h.text(GAMES[i],x,276,26,"283756")
  h.text(["Bowling   ·   Solo or with a friend","Basketball   ·   10 shots","Whack the moles   ·   25 s"][i],x,306,17,"614e55",268)
  h.text("Best   %d       Plays   %d"%[h.data.get("best",[0,0,0])[i],h.data.get("plays",[0,0,0])[i]],x,336,18,"32675c")
  h.btn(px+22,359,260,45,["Pick a player","Shoot hoops","How to play"][i],PASTEL[i],"2b3750",19)

func guests(h):
 h.box(0,0,1000,450,"2e2851")
 h.text("Who wants to bowl?",500,29,26,"ffe58b")
 for i in 20:
  var id=0 if i==0 else Date.ADULTS[i-1]
  var x=29+190*(i%5)
  var y=63+78*(i/5)
  h.box(x,y,179,70,"ffce63" if opponent==id else "fff4de",14)
  h.face(id,x+37,y+35,61)
  h.text("Solo" if not id else h.sim.PEOPLE[id],x+121,y+35,20,"2b3957",104)
 h.text("Three frames each. Two rolls per frame. Clear all ten pins!",347,397,18,"fff6d3",621)
 var extra="First match together each day earns friendship." if h.data.get("outing",0)<h.s.day else "Play again for a new record."
 h.text(extra,347,425,17,"c4e6d8",621)
 h.btn(695,382,277,58,"Bowl solo" if not opponent else "Invite "+h.sim.PEOPLE[opponent],"ffd16e","273654",20)

func draw(h):
 if mode=="lobby":
  stage.clear()
  return lobby(h)
 if mode=="guests":return guests(h)
 if mode=="ready":lobby(h)
 else:cabinet.draw(h,stage)
 if mode=="play":return
 h.box(0,0,1000,450,"110e27bd")
 h.box(222,73,556,304,PASTEL[game_id],24)
 h.box(229,80,542,290,"fff6e3",20)
 var heading="Paused"
 var body="Your score is safe while paused."
 var extra="Quit to discard this round."
 var action="Resume"
 if mode=="ready":
  heading="Mole Meadow"
  body="Tap moles for 25 seconds. Skip the ducks!"
  extra="Gold moles are worth 5. Build a streak for more."
  action="Start"
  for i in 3:Art.critter(h,344+156*i,166,.84,i)
 elif mode=="result":
  heading="New record!" if high else "Round complete"
  body=cabinet.report()
  extra="Friendship +1   ·   Fun +8   ·   Social +6" if bonus else "Personal best   %d"%h.data.best[game_id]
  action="Play again"
 if mode!="ready":h.text("%s     %d"%[GAMES[game_id],cabinet.score],500,172,31,"27705f",500)
 h.text(heading,500,111,25,"56325d",482)
 h.text(body,500,223,20,"2c3751",492)
 h.text(extra,500,254,18,"73435b",493)
 h.btn(286,288,195,58,"Quit round" if mode=="paused" else "Arcade","e7e2e4","2b3753",20)
 h.btn(518,288,195,58,action,"ffca61","283652",20)
