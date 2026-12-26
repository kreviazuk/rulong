extends SceneTree

const Build=preload("res://scripts/features/lights/build.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Plan=Build.Plan
const Art=Build.Art
var h=Desk.new()
var failures=0
var checks=0

func check(condition,label):
 checks+=1
 if not condition:
  failures+=1
  print("FAIL ",label)

func tap(x,y):
 var p=Vector2(x,y)
 h.event("down",p)
 h.event("up",p)

func reach(i):
 var p=Art.pos(i)
 tap(p.x,p.y)
 for j in 100:h.step(.05)
 check(h.game.pick==i and h.game.route.is_empty(),"reach %d"%i)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var sim=load("res://scripts/life.gd").new(false)
 sim.choose_start("solo")
 h.open(sim,"build",Build)
 var s=sim.s
 check(h.data.is_empty() and Build.valid({},s) and not sim.sleep_at(4),"unowned")
 for i in Plan.SIZE:check(Art.cell(Art.pos(i))==i,"position")
 for n in Plan.SITES.size():
  var data=Plan.create(n)
  check(Build.valid(data,s),"new site")
  for level in 3:
   for j in Plan.SIZE:
    if data.cells[Plan.SIZE*level+j][1]!=0:
     check(not Plan.route(data.cells,level,Plan.ENTRY,j).is_empty(),"site %d level %d object %d"%[n,level,j])
 var bad=Plan.create(0)
 bad.cells[49][1]=1
 check(not Build.valid(bad,s),"blocked landing")
 bad.cells[49][1]=0
 bad.cells[3][1]=2.75
 check(not Build.valid(bad,s),"fractional id")
 bad.cells[3][1]=33
 check(not Build.valid(bad,s),"unknown item")
 bad=Plan.create(0)
 bad.wear[2]=5
 check(not Build.valid(bad,s),"excess wear")
 bad=Plan.create(0)
 bad.cells[49][2]=1
 bad.cells[49][3]=3
 bad.cells[50][3]=5
 check(Plan.route(bad.cells,0,49,40).is_empty(),"blocked by walls")
 bad.cells[49][2]=2
 check(Plan.route(bad.cells,0,49,40)==[49,40],"open door")
 tap(240,27)
 check(h.game.site==1 and h.data.is_empty(),"preview")
 tap(30,27)
 tap(410,30)
 tap(965,96)
 h.event("down",Art.pos(49))
 h.event("move",Art.pos(48))
 h.event("move",Art.pos(47))
 check(h.data.is_empty(),"stroke isolated")
 h.event("up",Art.pos(47))
 check(h.data.cells[103][1]==0 and h.data.cells[102][1]==17 and h.data.cells[101][1]==17,"drag")
 h.event("down",Art.pos(46))
 h.event("cancel",Vector2.ZERO)
 check(h.data.cells[100][1]==0 and h.game.plan.cells[100][1]==0,"cancel")
 tap(330,30)
 tap(339,421)
 check(h.data.cells[101][1]==0 and h.game.level==1,"undo")
 tap(790,95)
 tap(215,423)
 tap(Art.pos(13).x,Art.pos(13).y)
 check(h.data.cells[67][3]==1,"west wall")
 tap(460,423)
 tap(620,300)
 check(h.data.cells==Plan.create(0).cells,"reset")
 tap(330,30)
 s.cash=179
 tap(872,414)
 tap(630,305)
 check(s.cash==179 and not h.data.owned,"insufficient cash")
 s.cash=800
 tap(872,414)
 tap(352,301)
 check(s.cash==800 and not h.data.owned,"cancel quote")
 tap(872,414)
 tap(630,305)
 check(s.cash==620 and h.data.owned and not h.game.design,"purchase")
 s.extensions.lights.build=JSON.parse_string(JSON.stringify(h.data))
 h.open(sim,"build",Build)
 check(Build.valid(h.data,s) and not h.game.design,"round trip")
 s.time=480.
 s.energy=80
 tap(780,402)
 check(h.game.visiting(h),"invite")
 reach(24)
 tap(855,240)
 check(s.time==515 and h.data.bond and s.met.get("1",false),"shared tea")
 var relation=s.friends.get("1",0)
 tap(855,240)
 check(s.friends.get("1",0)==relation,"bond once per day")
 tap(780,402)
 tap(780,402)
 check(not h.game.visiting(h),"one invitation per day")
 reach(6)
 s.meals=0
 tap(855,240)
 check(h.data.wear[1]==0 and s.meals==0,"missing ingredient")
 s.meals=4
 for i in 4:tap(855,240)
 check(s.meals==0 and h.game.broken() and Build.Daily.points(s,"cooking")>0,"cook and wear")
 tap(855,240)
 check(not h.game.broken() and s.meals==0,"repair")
 reach(0)
 tap(855,240)
 check(h.data.water==s.day and not h.game.ripe(h),"water")
 s.time=1438.
 tap(855,240)
 check(s.time==1438.,"midnight")
 var day=s.day
 reach(1)
 tap(926,300)
 tap(620,300)
 check(s.day==day+1 and h.game.ripe(h),"villa sleep")
 reach(0)
 tap(855,240)
 check(not h.game.ripe(h) and s.meals==1,"harvest")
 for i in 2:
  reach(1)
  tap(926,300)
  tap(620,300)
 check(h.game.dirty(h),"dust")
 tap(755,300)
 check(not h.game.dirty(h) and s.time==500,"clean")
 var cash=s.cash
 tap(240,27)
 tap(620,300)
 check(s.cash==cash-125 and h.data.style==1,"relocate")
 s.meals=4
 for id in range(1,25):
  tap(765,32)
  tap(730+57*(2+(id-1)/8),96)
  var p=h.game.tile_button((id-1)%8).get_center()
  tap(p.x,p.y)
  p=Art.pos(40)
  tap(p.x,p.y)
  check(h.data.cells[40][1]==id,"install %d"%id)
  tap(922,32)
  reach(40)
  var before=s.time
  tap(850,238)
  var duration=0 if id==22 else Plan.USE[id][1]
  check(s.time==before+duration,"interact %d"%id)
  if id==22:
   sim.extension_state("pastimes").dog={"id":1,"day":s.day,"follow":true,"feed":0,"pat":0,"walk":0,"log":0,"meters":0.,"bond":1}
   tap(850,238)
   check(s.time==before+15,"play with adopted dog")
 tap(765,32)
 tap(76,421)
 h.event("down",Art.pos(36))
 h.event("up",Art.pos(44))
 for j in range(36,45):check(h.data.cells[j][1]==0,"fast erase %d"%j)
 tap(339,421)
 check(h.data.cells[40][1]==24,"undo fast erase")
 check(Build.valid(JSON.parse_string(JSON.stringify(h.data)),s),"saved end state")
 check(sim.valid(JSON.parse_string(JSON.stringify(s))),"whole save")
 print("Lights build ",checks," checks, failures=",failures)
 quit(mini(failures,1))
