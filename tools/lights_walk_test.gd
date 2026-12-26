extends SceneTree

const Life=preload("res://scripts/life.gd")
const Walk=Life.Lights.Walk
const Page=preload("res://scripts/features/lights/walk_page.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Words=Page.Words
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func fresh():
 var sim=Life.new(false)
 sim.choose_start("solo")
 return sim

func click(h,x,y):
 h.event("down",Vector2(x,y))
 h.event("up",Vector2(x,y))

# Check the actual English font at a readable size, with the same word
# boundaries as in the postcard and the smaller in-world story panel.
func fits(value,width,wrap_size=0):
 var rows=Page.A.caption_lines(value,Desk.FONT,width,wrap_size) if wrap_size else [value]
 for row in rows:
  if row.strip_edges()=="" or Desk.FONT.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x>width:return false
 return true

func contents():
 var sim=fresh()
 check(sim.valid(sim.s) and not sim.s.extensions.has("lights"),"old solo unchanged")
 var who=[]
 var sites=[]
 for i in 25:
  var next=Walk.invitation(sim.s)
  if next[0] not in who:who.append(next[0])
  if next[1] not in sites:sites.append(next[1])
  var row=Words.ROWS[i]
  check(row.size()==7 and row[3]!=row[4] and row[5]!=row[6],"two original branches")
  for n in 7:
   var caption=row[n]+("  ·  Selected" if n in [3,4] else "")
   check(fits(caption,[310,372,270,311,311,270,270][n],18 if n in [2,5,6] else 0),"fits card "+caption)
  sim.sleep_at(3)
 check(sites.size()==25 and who.size()==19 and not who.has(16),"rotate invitations")
 for id in Walk.IDS:check(fits(Words.NOTES[id],204,17),"personal message "+Words.NOTES[id])
 sites.sort()
 check(sites==range(25) and Words.ROWS.size()==25,"only the original 25 stops issue postcards")
 check(Page.Guide.BASE_NAMES.size()==25 and Page.Guide.NAMES.slice(0,25)==Page.Guide.BASE_NAMES and Page.Places.DESTINATIONS==[17,16,1,14,9,2],"existing map IDs")
 check(Page.Guide.NAMES.size() in [25,33],"optional quay is a separate map")
 check(not sim.s.extensions.has("lights"),"viewing time never enrolls player")

func menu():
 var sim=fresh()
 var h=Desk.new()
 h.action=func(action,site):check(action=="depart" and site==24,"request route to the arcade")
 h.open(sim,"walk",Page)
 click(h,79,399)
 check(h.data.passed==1 and Walk.route(sim.s).is_empty() and sim.s.time==480,"decline without costs")
 click(h,696,35)
 for n in 19:
  var p=h.game.person(n).get_center()
  click(h,p.x,p.y)
  check(h.game.who==Walk.IDS[n],"pick companion")
  click(h,696,35)
 click(h,502,39)
 for i in 25:
  var p=h.game.cell(i).get_center()
  click(h,p.x,p.y)
  check(h.game.site==i,"pick place")
 click(h,312,387)
 check(h.data.route.who==20 and h.data.route.site==24,"invited")
 sim.s.extensions.lights=JSON.parse_string(JSON.stringify(sim.s.extensions.lights))
 h.open(sim,"walk",Page)
 click(h,477,109)
 check(h.game.site==24 and h.game.who==20,"booked route survives reload")
 click(h,89,399)
 check(Walk.route(sim.s).is_empty(),"cancelled")
 click(h,291,377)
 sim.sleep_at(3)
 check(Walk.route(sim.s).is_empty() and sim.valid(sim.s),"unstarted trip expires")
 sim.s.time=1415
 check(not Walk.begin(sim,2,0,""),"late")
 sim.s.time=480
 for id in [-1,0,16,21]:check(not Walk.begin(sim,id,1,""),"adult resident required")
 for site in [-1,3.1,25]:check(not Walk.begin(sim,1,site,""),"site range")
 for site in range(25,33):
  check(not Walk.begin(sim,1,site,"") and Walk.route(sim.s).is_empty(),"no postcard trip to quay "+str(site))
  var bad=Walk.read(sim.s).duplicate(true)
  bad.route={"day":sim.s.day,"site":site,"who":1,"kid":""}
  check(not Walk.valid(bad,sim.s),"reject saved invitation to quay "+str(site))
 check(not Walk.begin(sim,1,1,"Sky"),"cannot invent a child")
 sim.s.extensions.neighborhood={"invited":2,"guest":2,"until":650}
 check(not Walk.begin(sim,2,1,""),"visiting friend stays at home")

func collect():
 var sim=fresh()
 var s=sim.s
 Life.Lights.Residents.setup(sim)
 var pic=Image.create(16,16,false,Image.FORMAT_RGB8)
 pic.fill(Color("54aaba"))
 var jpg=Marshalls.raw_to_base64(pic.save_jpg_to_buffer())
 check(Walk.photo_ok(jpg),"photo format")
 var d=Walk.state(sim)
 for pick in 2:
  if pick:sim.sleep_at(3)
  var before=sim.greet(1)
  for site in 25:
   var item=Words.ROWS[site]
   check(Walk.begin(sim,1,site,""),"accept")
   check(not Walk.begin(sim,2,site,""),"no double book")
   var t=s.time
   check(Walk.finish(sim,(site+2)%25,pick,jpg,item[0])=="","wrong location")
   check(Walk.finish(sim,site,2,jpg,item[0])=="","wrong choice")
   check(Walk.finish(sim,site,pick,jpg,item[0])!="","answer")
   check(Walk.finish(sim,site,pick,jpg,item[0])=="" and s.time==t+25,"one answer")
   check(sim.greet(1)==before+2,"daily reward limit")
   check(d.cards[str(site)].seen==(1 if pick==0 else 3),"both endings retained")
   check(d.photos.front().site==site and d.photos.size()<=Walk.CAP,"bounded album")
   check(sim.valid(JSON.parse_string(JSON.stringify(s))),"valid save")
 check(d.cards.size()==25 and d.photos.size()==6,"all postcards")
 var h=Desk.new()
 h.open(sim,"walk",Page)
 h.game.album(h)
 check(h.game.selected==24 and h.game.texture!=null,"open newest snapshot")
 click(h,123,94)
 click(h,780,310)
 check(h.game.full and h.game.branch==0,"flip ending")
 click(h,759,393)
 click(h,495,112)
 check(h.game.selected==0 and h.game.texture==null,"old location keeps story")
 check(Walk.begin(sim,2,24,""),"revisit")
 Walk.finish(sim,24,1,jpg,Words.ROWS[24][0])
 check(d.photos.size()==6 and d.cards["24"].who==2,"replace one photo")
 s.day+=120
 check(Walk.begin(sim,2,15,"") and Legacy.inherit_home(sim),"handover during plans")
 check(Walk.route(s).is_empty() and Walk.read(s).cards.size()==25 and sim.valid(s),"album inherited alone")
 for site in range(25,33):
  var forged=Walk.read(s).duplicate(true)
  forged.photos=[]
  forged.cards[str(site)]=forged.cards["15"]
  forged.cards.erase("15")
  check(not Walk.valid(forged,s),"reject quay ID in inherited album "+str(site))
 var bad=Walk.read(s).duplicate(true)
 bad.cards["15"].seen=0
 check(not Walk.valid(bad,s),"invalid branch")
 for value in [null,42,"/9j/","x".repeat(65540),jpg.left(jpg.length()-4)]:
  bad=Walk.read(s).duplicate(true)
  bad.photos[0].jpg=value
  check(not Walk.valid(bad,s),"bad photo data")
 bad=Walk.read(s).duplicate(true)
 bad.photos[0].site=bad.photos[1].site
 check(not Walk.valid(bad,s),"reject duplicate photos")
 for record in [{"day":1,"site":26,"who":1,"kid":""},{"day":1,"site":1,"who":16,"kid":""},[],null]:
  bad=Walk.read(s).duplicate(true)
  bad.route=record
  check(not Walk.valid(bad,s),"bad invitation")

func memories():
 var sim=fresh()
 var name=Words.ROWS[15][0]
 check(Walk.begin(sim,1,15,""),"visit with Mia")
 var reward=Walk.finish(sim,15,0,"",name)
 check(reward.contains("Cooking +2") and Life.Daily.points(sim.s,"cooking")==2,"actual mood bonus")
 sim.sleep_at(3)
 var chum=Walk.invitation(sim.s)[0]
 sim.rent()
 check(Walk.N.finish(sim,chum,"visit") and Walk.N.finish(sim,chum,"invite"),"guest in apartment")
 check(Walk.invitation(sim.s)[0]!=chum,"busy guest not invited")
 check(Walk.begin(sim,2,15,""),"revisit with Arthur")
 sim.reward(2,100)
 reward=Walk.finish(sim,15,1,"",name)
 check(reward.contains("Bond +0"),"actual capped bond")
 var h=Desk.new()
 h.open(sim,"walk",Page)
 h.game.album(h)
 check(h.game.memory(h).who==2 and h.game.memory(h).day==2,"recent companion")
 h.game.branch=0
 check(h.game.memory(h).who==1 and h.game.memory(h).day==1,"original companion")
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(copy),"both memories roundtrip")
 copy.extensions.lights.walk.cards["15"].other.time=1550
 check(not sim.valid(copy),"reject invalid memory")
 copy.extensions.lights.walk.cards["15"].erase("other")
 check(sim.valid(copy),"legacy dual ending card")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 contents()
 memories()
 menu()
 collect()
 print("Lights walk: ",checks," checks, passed=",checks-failures,", failures=",failures)
 quit(mini(failures,1))
