extends "res://scripts/features/lights/outing_panel.gd"
const SPOTS=[["Sunlit Shoal","5aaeb5","3b8291","Turquoise shallows with coastal fish"],["Coral Reef","3f8f99","286578","Warm coral ledges and lively fighters"],["Deep Shelf","2e6485","1c4260","Open blue current with trophy catches"]]
const BAITS=[["Jig",0,0.0,0.0,"Free handline lure for everyday bites"],["Shrimp",4,0.18,0.15,"Boosts uncommon bites and fish size"],["Squid",8,0.34,0.3,"Attracts rare deep-sea trophy fish"]]
const FISH=[["Silver Smelt",0,14,32,0,"c9e0e8","8cb2c4"],["Ribbon Flounder",0,24,52,1,"dbb78c","b3885b"],["Golden Bream",0,30,64,2,"f5c469","d9953b"],["Parrotfish",1,28,58,0,"6ec5b8","43968e"],["Coral Snapper",1,34,72,1,"f28d79","c95f53"],["Starlight Grouper",1,48,98,2,"8e8bd6","5f5ca8"],["Cobalt Mackerel",2,32,68,0,"6393c2","3d6591"],["Amberjack",2,55,118,1,"e8aa5e","ba7b34"],["Moonfin Tuna",2,85,185,2,"5276a6","2c4973"]]
const TIERS=["Common","Uncommon","Rare"]
const Art=preload("res://scripts/features/lights/visit_art.gd")
const ACTIVE=["wait","bite","reel"]
const LIMIT=999999999
var st={"m":"deck"}
var paused=false
var logbook=false
var won=false
var headline=""
var detail=""

static func initial():
 return {"spot":0,"bait":0,"casts":0,"caught":0,"best":[0,0,0,0,0,0,0,0,0],"bday":0,"bcnt":0,"active":{}}

static func number(value,low,high):
 return (value is float or value is int) and is_finite(value) and value>=low and value<=high

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=8 or not d.has_all(initial().keys()):return false
 if not Num.integer(d.spot,0,2) or not Num.integer(d.bait,0,2):return false
 if not Num.integer(d.casts,0,LIMIT) or not Num.integer(d.caught,0,d.casts):return false
 if not Num.integer(d.bday,0,s.day) or not Num.integer(d.bcnt,0,mini(3,d.caught)):return false
 if (d.bday==0)!=(d.bcnt==0) or (d.caught==0)!=(d.bcnt==0):return false
 if not d.best is Array or d.best.size()!=9:return false
 var count=0
 for i in 9:
  if not Num.integer(d.best[i],0,FISH[i][3]):return false
  if d.best[i]:
   if d.best[i]<FISH[i][2]:return false
   count+=1
 if count>d.caught or (count==0)!=(d.caught==0):return false
 var a=d.active
 if not a is Dictionary:return false
 if a.is_empty():return true
 if d.caught>=d.casts or a.size()!=10 or a.get("m") not in ACTIVE:return false
 if not Num.integer(a.get("id"),3*d.spot,3*d.spot+2) or not Num.integer(a.get("cm"),FISH[a.id][2],FISH[a.id][3]):return false
 if not a.get("sg") is bool or not a.get("rl") is bool or not Num.integer(a.get("round"),0,LIMIT):return false
 if not number(a.get("wt"),0.,2.6) or not number(a.get("pt"),0.,3.):return false
 if not number(a.get("ten"),0.,100.) or not number(a.get("d"),0.,100.):return false
 if a.m=="reel":return a.wt==0 and a.pt>0 and a.ten<100 and a.d>0 and a.d<100 and a.sg==(int(a.round)%2==1)
 return a.wt>0 and a.pt==0 and not a.sg and a.rl and a.ten==0 and a.d==0 and a.round==0

var stage=preload("res://scripts/features/lights/marina_stage.gd").new()
func mount(_h,g):stage.mount(g)
func release():stage.release()

func start(h):
 if not h.data:h.data.merge(initial())
 if h.data.active:
  st=h.data.active
  for k in ["id","cm","round"]:st[k]=int(st[k])
  paused=true

func suspend():
 if st.m in ACTIVE:
  paused=true
  hot.clear()

func back(h):
 hot.clear()
 if logbook:
  logbook=false
 elif st.m=="result":st={"m":"deck"}
 elif st.m in ACTIVE:
  if paused:
   h.save()
   return false
  suspend()
 else:return false
 return true

func seen(h):
 var n=0
 for v in h.data.best:n+=int(v>0)
 return n

# Each paid cast owns a single fish. Resuming a cast doesn't reroll its
# species, size or surges. The desk and the save share the active record.
func cast(h):
 var d=h.data
 if d.active or d.casts>=LIMIT or st.m!="deck" or paused or logbook:return
 var bait=BAITS[d.bait]
 if not ready(h,20,bait[1]):return
 var rng=RandomNumberGenerator.new()
 rng.seed=hash("marina-%d-%d-%d"%[d.casts,d.spot,h.s.day])
 var roll=rng.randf()+bait[2]
 var id=int(d.spot)*3+(2 if roll>.92 else (1 if roll>.52 else 0))
 var size=lerpf(FISH[id][2],FISH[id][3],minf(1.,rng.randf()+bait[3]*rng.randf()))
 if not h.sim.pay(bait[1]):return
 d.casts+=1
 h.sim.advance(20)
 st={"m":"wait","id":id,"cm":roundi(size),"wt":rng.randf_range(1.4,2.5),
  "pt":0.,"round":0,"sg":false,"rl":true,"ten":0.,"d":0.}
 d.active=st
 h.sim.event("Cast a line at "+SPOTS[d.spot][0]+".")
 h.save()
 h.toast("Watch for the splash!")

func finish(h,success,msg,sub):
 if paused or not is_same(st,h.data.active) or st.m not in ACTIVE:return
 if success and (st.m!="reel" or st.d>0):return
 var d=h.data
 d.active={}
 st.m="result"
 won=success
 headline=msg
 detail=sub
 if success:
  d.caught+=1
  var prev=int(d.best[st.id])
  d.best[st.id]=maxi(prev,st.cm)
  headline="New species!" if prev==0 else ("New record!" if st.cm>prev else "Personal best   ·   %d cm"%prev)
  if d.bday!=h.s.day:
   d.bday=int(h.s.day)
   d.bcnt=0
  if d.bcnt<3:
   d.bcnt+=1
   Daily.benefit(h.sim,{"fun":4})
   detail="Fun +4   ·   Released at sea"
  else:detail="Released safely at sea"
  h.sim.event("Landed a %d cm %s at Offshore Club."%[st.cm,FISH[st.id][0]])
 h.toast(headline)
 h.save()

func tick(h,dt):
 if paused or st.m not in ACTIVE or not is_same(st,h.data.active):return
 var elapsed=clampf(dt,0.,.05)
 h.sim.dirty=true
 if st.m in ["wait","bite"]:
  st.wt-=elapsed
  if st.wt<=0.:
   if st.m=="wait":
    st.m="bite"
    st.wt=2.2
    h.toast("A bite! Tap the float or Hook fish.")
   else:finish(h,false,"It got away","Tap the float when you see a splash.")
  return
 st.pt-=elapsed
 var strength=FISH[st.id][4]
 if st.pt<=0.:
  st.sg=not st.sg
  st.round+=1
  var part=posmod(hash("run-%d-%d"%[h.data.casts,st.round]),501)*.001
  st.pt=(1.1+part+.1*strength) if st.sg else (2.1+part-.1*strength)
 if st.rl:
  st.d-=(4. if st.sg else 22.)*elapsed
  st.ten+=((55.+strength*5.) if st.sg else 10.)*elapsed
 else:
  st.d+=((9.+strength*2.5) if st.sg else 3.)*elapsed
  st.ten=maxf(0.,st.ten-(24. if st.sg else 34.)*elapsed)
 if st.ten>=100.:finish(h,false,"Line snapped","Release when the fish surges.")
 elif st.d>=100.:finish(h,false,"Fish escaped","Reel in when the water is calm.")
 elif st.d<=0.:finish(h,true,"","")

func act(h,op,v):
 if paused:
  if op=="resume":paused=false
  if op=="quit":
   paused=false
   act(h,"cancel",null)
  return
 if logbook:
  if op=="close":logbook=false
  return
 match op:
  "spot","bait":
   if st.m=="deck" and Num.integer(v,0,2):
    h.data[op]=int(v)
    h.sim.dirty=true
  "cast":cast(h)
  "wait":h.toast("Hold steady and watch the float.")
  "hook":
   if st.m!="bite":return
   st.m="reel"
   st.wt=0.
   st.ten=22.
   st.d=66.+FISH[st.id][4]*7.
   st.pt=2.2
   h.save()
   h.toast("Reel in calm water. Release during surges.")
  "reel":
   if st.m=="reel" and v is bool:st.rl=v
  "cancel":
   if st.m in ACTIVE:
    h.data.active={}
    st={"m":"deck"}
    h.save()
    h.toast("Line retrieved. The bait has been used.")
  "done":
   if st.m=="result":st={"m":"deck"}
  "log":
   if st.m=="deck":logbook=true

func draw(h):
 hot.clear()
 if logbook:return draw_log(h)
 if stage.host:stage.show(h,self)
 else:draw_sea(h)
 if st.m=="bite":hot.append([Rect2(420,213,160,141),"hook",null])
 draw_card(h)
 if not paused:return
 hot.clear()
 h.box(0,0,1000,450,"153848bf")
 h.box(241,113,518,238,MILK,20)
 h.text("Fishing paused",500,160,27,INK)
 h.text("Back saves this cast for later.",500,208,18,TEAL)
 button(h,266,253,215,68,"Give up this cast","quit",null,PAPER,17)
 button(h,514,253,218,68,"Resume","resume",null,GOLD,19)

func draw_fish(h,cx,cy,sc,col,fin,known):
 var c=col if known else "9fb2ba"
 var f=fin if known else "869aa3"
 h.poly([Vector2(cx-24*sc,cy),Vector2(cx-44*sc,cy-15*sc),Vector2(cx-44*sc,cy+15*sc)],f)
 h.poly([Vector2(cx-6*sc,cy-13*sc),Vector2(cx+6*sc,cy-22*sc),Vector2(cx+14*sc,cy-11*sc)],f)
 h.oval(cx,cy,28*sc,15*sc,c)
 if known:
  h.oval(cx+4*sc,cy+4*sc,18*sc,7*sc,MILK)
  h.dot(cx+16*sc,cy-3*sc,3.5*sc,MILK)
  h.dot(cx+17*sc,cy-3*sc,2.0*sc,INK)

func draw_sea(h):
 var t=h.time
 var bob=sin(t*1.8)*3.0
 var sp=int(h.data["spot"])
 h.box(0,0,1000,165,"d7edf2")
 h.box(0,100,1000,65,"f7e6cf")
 h.oval(530,86,36,36,"fce8c2")
 h.dot(530,86,20,"ffdb8a")
 for i in 3:
  var cx=fmod(80.0+i*230.0+t*(6.0+i*2.0),740.0)-50.0
  var cy=38.0+(i%2)*24.0
  h.oval(cx,cy,34,13,MILK)
  h.oval(cx+18,cy-5,22,11,MILK)
 h.poly([Vector2(18,165),Vector2(72,136),Vector2(148,142),Vector2(215,165)],"9dbbb8")
 h.box(104,116,10,24,MILK)
 h.box(102,112,14,5,CORAL)
 h.dot(109,110,3.5+sin(t*3.0)*1.2,GOLD)
 for i in 2:
  var gx=fmod(200.0+i*260.0+t*(18.0+i*6.0),700.0)-30.0
  var gy=56.0+i*26.0+sin(t*2.5+i)*5.0
  var fl=sin(t*6.0+i*2.0)*4.0
  h.line(gx-8,gy-fl,gx,gy,INK,2)
  h.line(gx,gy,gx+8,gy-fl,INK,2)
 h.box(0,165,1000,285,SPOTS[sp][1])
 h.box(0,275,1000,175,SPOTS[sp][2])
 h.line(0,166,1000,166,"fff2d6",2)
 for i in 4:
  wave(h,40+(i%2)*70,195+i*56,540,t*(1.6+i*0.25)+i)
 h.poly([Vector2(0,262+bob),Vector2(278,274+bob),Vector2(342,324+bob),Vector2(300,450),Vector2(0,450)],MILK)
 h.poly([Vector2(0,276+bob),Vector2(262,286+bob),Vector2(316,328+bob),Vector2(280,450),Vector2(0,450)],"d9a773")
 for i in 4:
  h.line(12,304+i*34+bob,276-i*4,308+i*34+bob,"b88454",2)
 h.line(0,274+bob,264,284+bob,INK,6)
 h.line(264,284+bob,320,328+bob,INK,6)
 h.oval(74,398+bob,28,15,PAPER)
 h.oval(74,398+bob,15,8,"d9a773")
 Art.person(h,0,199,281+bob,"bd5946",t)
 h.oval(172,334+bob,24,20,CORAL)
 h.oval(172,334+bob,11,9,"d9a773")
 h.box(22,304+bob,68,38,TEAL,6)
 h.box(26,310+bob,60,8,MINT,2)
 var bend=14.0+sin(t*22.0)*5.0 if st.m=="bite" else (st.ten*0.48+(sin(t*18.0)*4.0 if st.sg else 0.0) if st.m=="reel" else 0.0)
 h.line(217,302+bob,336,238+bob+bend*0.35,"5c4230",6)
 h.dot(224,296+bob,7,"f7bc84")
 h.line(336,238+bob+bend*0.35,428,198+bob+bend,"8a6548",3)
 h.line(249,285+bob+bend*.09,255,293+bob+bend*.09,"5c4230",4)
 h.dot(255,293+bob+bend*.09,7,GOLD)
 if st.m=="wait" or st.m=="bite":
  var by=286.0+(10.0+sin(t*24.0)*4.0 if st.m=="bite" else sin(t*4.0)*3.0)
  h.line(428,198+bob+bend,494,by,MILK,1.5)
  h.oval(494,by+4,26+sin(t*5.0)*5.0,8,MINT)
  if st.m=="bite":
   h.oval(494,by+4,44+sin(t*14.0)*8.0,14,MILK)
   h.box(410,214,168,36,CORAL,10)
   h.text("BITE! HOOK IT!",494,232,16,INK,160)
  h.dot(494,by,8,CORAL)
  h.dot(494,by-3,5,MILK)
 elif st.m=="reel":
  var fx=398.0+st.d*1.9+sin(t*(12.0 if st.sg else 4.0))*10.0
  var fy=296.0+cos(t*4.5)*9.0
  h.line(428,198+bob+bend,fx,fy,CORAL if st.ten>78.0 else MILK,2.0)
  h.oval(fx,fy+2,30 if st.sg else 20,10,MILK if st.sg else MINT)
  draw_fish(h,fx,fy,0.68,FISH[st.id][5],FISH[st.id][6],true)
 else:
  h.line(428,198+bob,428,248+bob,MILK,1.5)
  h.dot(428,252+bob,5,CORAL)
 h.box(16,16,356,42,INK,12)
 h.text("%s  |  %d/9 Species"%[SPOTS[sp][0],seen(h)],194,37,16,MILK,340)

func draw_card(h):
 h.box(658,16,326,418,MILK,16)
 h.box(658,16,326,48,TEAL,16)
 h.box(658,44,326,20,TEAL)
 h.text("OFFSHORE CLUB",821,40,20,MILK,300)
 if st.m=="deck":
  var sp=int(h.data["spot"])
  var bt=int(h.data["bait"])
  h.text("FISHING SPOT",821,82,14,TEAL,290)
  for i in 3:
   button(h,674+i*101,96,92,44,SPOTS[i][0].split(" ")[1],"spot",i,TEAL if sp==i else PAPER,15)
  h.text(SPOTS[sp][3],821,158,13,INK,296)
  h.text("SELECT BAIT",821,182,14,TEAL,290)
  for i in 3:
   button(h,674+i*101,196,92,46,"%s $%d"%[BAITS[i][0],BAITS[i][1]],"bait",i,TEAL if bt==i else PAPER,14)
  h.text(BAITS[bt][4],821,259,13,INK,296)
  var cl="Cast Line (Free, 20m)" if BAITS[bt][1]==0 else "Cast Line ($%d, 20m)"%BAITS[bt][1]
  button(h,674,282,294,56,cl,"cast",null,GOLD,19)
  h.text("Casts %d   ·   Landed %d"%[int(h.data["casts"]),int(h.data["caught"])],821,354,14,INK,290)
  button(h,674,372,294,48,"Species Log (%d/9)"%seen(h),"log",null,MINT,18)
 elif st.m=="wait" or st.m=="bite":
  var b=st.m=="bite"
  h.box(674,84,294,118,CORAL if b else PAPER,12)
  h.text("FISH ON THE LINE!" if b else "Line in the Water",821,118,20,INK,280)
  h.text("Tap quickly to set the hook!" if b else "Watch the bobber for a splash...",821,152,15,INK if b else TEAL,280)
  if b:
   h.box(692,176,258,12,MILK,6)
   var bw=clampi(int(258.0*st.wt/2.2),0,258)
   if bw>2:
    h.box(692,176,bw,12,INK,6)
  button(h,674,224,294,62,"HOOK FISH!" if b else "Waiting for Bite...","hook" if b else "wait",null,GOLD if b else PAPER,21 if b else 17)
  button(h,674,372,294,48,"Retrieve line","cancel",null,PAPER,16)
 elif st.m=="reel":
  var warn=(not st.sg) and st.pt<0.45
  var bc=CORAL if st.sg else (GOLD if warn else MINT)
  var bt="SURGING! RELEASE LINE!" if st.sg else ("BRACE FOR SURGE..." if warn else "CALM WATERS - REEL IN!")
  h.box(674,78,294,52,bc,10)
  h.text(bt,821,104,17,INK,282)
  h.text("LINE TENSION",734,154,14,INK,130)
  h.text("%d%%"%int(st.ten),934,154,14,INK,60)
  h.box(674,168,294,22,PAPER,8)
  var tw=clampi(int(290.0*st.ten/100.0),0,290)
  if tw>2:
   h.box(676,170,tw,18,CORAL if st.ten>78.0 else (GOLD if st.ten>52.0 else TEAL),6)
  h.text("FISH DISTANCE",738,214,14,INK,136)
  h.text("%d m"%int(st.d),934,214,14,INK,60)
  h.box(674,228,294,22,PAPER,8)
  var dw=clampi(int(290.0*(100.0-st.d)/100.0),0,290)
  if dw>2:
   h.box(676,230,dw,18,TEAL,6)
  button(h,674,276,142,68,"REEL IN","reel",true,TEAL if st.rl else GOLD,19)
  button(h,826,276,142,68,"RELEASE","reel",false,TEAL if not st.rl else MINT,19)
  h.text("Reeling in..." if st.rl else "Giving line...",821,360,14,TEAL,280)
  button(h,674,376,294,44,"Let the fish go","cancel",null,PAPER,16)
 else:
  h.box(674,80,294,268,PAPER,12)
  if won:
   draw_fish(h,821,148,1.25,FISH[st.id][5],FISH[st.id][6],true)
   h.text(FISH[st.id][0],821,210,22,INK,278)
   h.text("%d cm  |  %s"%[st.cm,TIERS[FISH[st.id][4]]],821,244,17,TEAL,278)
   h.text(headline,821,280,16,INK,278)
   h.text(detail,821,314,14,TEAL,278)
  else:
   h.text(headline,821,168,24,INK,278)
   h.text(detail,821,216,16,TEAL,278)
   h.text("All fish return to the sea.",821,264,14,INK,278)
  button(h,674,366,294,52,"Back to Deck","done",null,GOLD,19)

func draw_log(h):
 h.box(0,0,1000,450,"3b8291")
 wave(h,20,38,960,h.time*1.4)
 h.box(24,16,952,418,MILK,16)
 h.box(24,16,952,52,TEAL,16)
 h.box(24,48,952,20,TEAL)
 h.text("OFFSHORE SPECIES LOG",210,42,20,MILK,340)
 h.text("Species %d/9   ·   Landed %d"%[seen(h),int(h.data["caught"])],620,42,16,MINT,320)
 button(h,832,20,136,44,"Deck","close",null,GOLD,17)
 for i in 9:
  var cx=42+(i%3)*310
  var cy=84+int(i/3)*116
  var rec=int(h.data["best"][i])
  h.box(cx,cy,296,104,PAPER if rec>0 else "e7dfd0",10)
  draw_fish(h,cx+52,cy+52,0.72,FISH[i][5],FISH[i][6],rec>0)
  h.text(FISH[i][0],cx+196,cy+28,16,INK if rec>0 else "6f828a",186)
  h.text("%s | %s"%[SPOTS[FISH[i][1]][0].split(" ")[1],TIERS[FISH[i][4]]],cx+196,cy+54,13,TEAL,186)
  h.text("Best   ·   %d cm"%rec if rec>0 else "Not caught yet",cx+196,cy+80,15,INK if rec>0 else "7c8e96",186)
