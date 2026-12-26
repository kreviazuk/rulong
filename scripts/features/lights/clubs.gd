extends RefCounted

const Catalog=preload("res://scripts/features/festival/catalog.gd")
const Book=preload("res://scripts/features/daily_book.gd")
const Residents=preload("res://scripts/features/lights/residents.gd")
const Num=Book.Learning
const TABS=["Club games","Invitations","Side stories"]
const NAMES=["Model Car Club","Hide & Seek","Birdwatchers","Island Racers","Tide Pool Club","Antique Society","Downhill Club","Putting Club","Night Market Club","Lighthouse Mysteries"]
const KEYS=["mini","hide","gull","kart","tide","auction","cart","golf","night","ghost"]
const PARTIES=["Seaside picnic","Rooftop dance","Artists' tea"]
const STORIES=[
 ["The motor starts smoking before the final.","Lend a spare","Fix it together","Your teammate put both names on the trophy.","The repaired car beat a brand-new one!"],
 ["A giggle in the treehouse. One minute left.","Sneak around","Pretend not to hear","Friends jumped out and showered you with petals.","The friend in hiding sent a treasure map."],
 ["A gull snatches the bakery sign.","Chase it alongshore","Paint a new sign","The gull raised chicks on the old sign.","People lined up for photos with the new sign."],
 ["The team wants an old garage for practice.","Rally the neighbors","Draw the bends","The neighbors arrived with paint and ladders.","Everyone named the new curve Maple Bend."],
 ["A tiny octopus is stranded at low tide.","Call the captain","Dig a channel","The captain sent a photo of it back at sea.","It rode the current away, leaving a shell."],
 ["Engraved wedding rings fall from a record player.","Ask around town","Fix it for clues","The couple invited you to their golden anniversary.","The owner recognized a proposal on the record."],
 ["No one wants to go downhill first.","Guide a beginner","Make a cushion","The beginner volunteered for safety duty.","Old boxes became the town's favorite padded wall."],
 ["A ginger cat is asleep on the putting hole.","Hold a parasol","Make a detour","The cat came back with kittens.","The detour became the hardest hole."],
 ["Rain puts out half the market lanterns.","Call everyone in","Fix the lights","Everyone agreed to share meals on rainy days.","The lights formed a glowing fish."],
 ["Soft knocks echo through the old inn at midnight.","Take a friend","Map the sounds","Two lost squirrels were hiding in the attic.","An old wind chime was tapping the window."]]
var tab=0
var idx=0
var guests=[]
var theme=0
var page=0

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=9 or d.get("key") not in KEYS:return false
 for k in ["party","story","prize"]:
  if not Num.integer(d.get(k),0,s.day):return false
 if not Num.integer(d.get("branch"),0,1) or not Num.integer(d.get("stars"),0,3):return false
 if not Num.integer(d.get("base"),0,Catalog.read(s,d.key).rounds) or not Num.integer(d.get("record"),0,Catalog.read(s,d.key).best):return false
 if not d.get("wins") is Dictionary:return false
 for k in d.wins:
  if k not in KEYS or not Num.integer(d.wins[k],1,s.day):return false
 return true

func start(h):
 if h.data.is_empty():
  var old=Catalog.read(h.s,"mini")
  h.data.merge({"key":"mini","base":old.rounds,"record":old.best,"wins":{},"prize":0,"party":0,"stars":0,"story":0,"branch":0})
  h.save()
 idx=KEYS.find(h.data.key)

func tick(_h,_dt):pass

static func person(day):
 return Residents.IDS[(int(day)*3+4)%19]

static func story(day):
 return (int(day)-1)%10

static func ready(h):
 return h.data.prize!=h.s.day and Catalog.read(h.s,h.data.key).rounds>h.data.base

func challenge(h):
 var d=h.data
 var key=KEYS[idx]
 if key!=d.key:
  if ready(h):
   idx=KEYS.find(d.key)
   return h.toast("Welcome back! Claim your club prize first.")
  d.key=key
  var row=Catalog.read(h.s,key)
  d.base=row.rounds
  d.record=row.best
  h.save()
 if h.action.is_valid():h.action.call("game",key)

func claim(h):
 if ready(h) and KEYS[idx]!=h.data.key:
  idx=KEYS.find(h.data.key)
  return h.toast("Here's your club. Tap to claim your prize.")
 if not ready(h):return h.toast("One prize a day. Finish a round first.")
 var d=h.data
 var row=Catalog.read(h.s,d.key)
 var prize=18 if row.best>d.record else 10
 d.wins[d.key]=int(d.wins.get(d.key,0))+1
 d.prize=h.s.day
 d.base=row.rounds
 d.record=row.best
 h.s.cash+=prize
 h.sim.reward(Residents.IDS[KEYS.find(d.key)],2)
 Book.benefit(h.sim,{"fun":25,"social":15})
 h.sim.event(NAMES[KEYS.find(d.key)]+"  ·  Club prize $%d"%prize)
 h.save()
 h.toast("Won $%d. Captain's friendship +2"%prize)

func host(h):
 if h.data.party==h.s.day:return h.toast("You've hosted today. Try tomorrow.")
 if guests.is_empty():return h.toast("Invite one to three friends first")
 if h.s.time+60>1439:return h.toast("It's late. Meet tomorrow.")
 var matches=0
 for id in guests:
  if id%3==theme:matches+=1
  h.sim.reward(id,3 if id%3==theme else 1)
 var stars=mini(3,1+matches+int(guests.size()==3))
 h.data.party=h.s.day
 h.data.stars=stars
 h.sim.advance(60,5)
 Book.benefit(h.sim,{"social":12*stars,"fun":8*stars},["cooking","music","painting"][theme],stars)
 var line=PARTIES[theme]+"  ·  %d guests, %d stars"%[guests.size(),stars]
 h.sim.event(line)
 if Residents.active(h.s):Residents.bulletin(h.sim,line)
 h.toast(line)
 h.save()

func respond(h,b):
 if h.data.story==h.s.day:return
 if h.s.time+30>1439:return h.toast("Too late today")
 h.data.story=h.s.day
 h.data.branch=b
 h.sim.advance(30)
 var id=person(h.s.day)
 h.sim.reward(id,3 if b==0 else 1)
 Book.benefit(h.sim,{"social":25} if b==0 else {"fun":20},"" if b==0 else Book.SKILLS[story(h.s.day)%5],2)
 h.sim.event(h.sim.PEOPLE[id]+"  ·  "+STORIES[story(h.s.day)][1+b])
 h.save()
 h.toast("Return tomorrow to see what happens")

func input(h,kind,p):
 if kind!="down":return
 for i in 3:
  if Rect2(18+i*172,14,161,49).has_point(p):
   tab=i
   return
 match tab:
  0:
   for i in 10:
    if Rect2(20+i%2*216,83+i/2*70,206,61).has_point(p):idx=i
   if Rect2(482,362,224,59).has_point(p):challenge(h)
   if Rect2(722,362,238,59).has_point(p):claim(h)
  1:
   for i in 3:
    if Rect2(498+i*159,189,149,56).has_point(p):theme=i
   for i in 10:
    if not Rect2(20+i%5*91,95+i/5*108,85,101).has_point(p):continue
    if page*10+i>=19:continue
    var id=Residents.IDS[page*10+i]
    if guests.has(id):guests.erase(id)
    elif guests.size()<3:guests.append(id)
    else:h.toast("Up to three guests")
   if Rect2(23,344,438,65).has_point(p):page=1-page
   if Rect2(501,346,452,63).has_point(p):host(h)
  2:
   for i in 2:
    if Rect2(309+i*330,336,310,74).has_point(p):respond(h,i)

func draw(h):
 var d=h.data
 h.box(0,0,1000,450,"f7e9d5")
 for i in 3:h.btn(18+i*172,14,161,49,TABS[i],"246d68" if i==tab else "fffdf7","ffffff" if i==tab else "294958")
 h.text("Today's party  "+("%d stars"%d.stars if d.party==h.s.day else "No plans")+"    /    Prizes from %d clubs"%d.wins.size(),759,38,17,"355768",430)
 if tab==0:
  for i in 10:
   var key=KEYS[i]
   var x=20+i%2*216
   var y=83+i/2*70
   h.btn(x,y,206,61,NAMES[i],"ffd372" if idx==i else "fffdf7")
   h.dot(x+14,y+30,6,Catalog.TICKETS[key][2])
  var key=KEYS[idx]
  var c=Catalog.TICKETS[key]
  var row=Catalog.read(h.s,key)
  h.box(460,80,522,356,"fffdf5",21)
  h.box(476,94,489,147,c[2],17)
  h.dot(561,166,51,"ffdfa6")
  h.face(Residents.IDS[idx],561,166,106)
  h.text(c[0],780,136,25,"fffdf7",321)
  h.text(c[1],782,190,18,"fff5d7",325)
  h.text("Best %d      Rounds %d      Awards %d"%[row.best,row.rounds,d.wins.get(key,0)],721,277,19)
  h.text("One daily prize    /    Finish $10, set a record $18",721,320,17,"ac583c",459)
  h.btn(482,362,224,59,"Join & play" if key!=d.key else "Play")
  h.btn(722,362,238,59,("Claim prize" if key==d.key else "Find prize") if ready(h) else ("Try tomorrow" if d.prize==h.s.day else "Finish a round"),"bde9d6" if ready(h) else "e3e6e0")
 elif tab==1:
  for i in 10:
   if page*10+i>=19:break
   var id=Residents.IDS[page*10+i]
   var x=20+i%5*91
   var y=95+i/5*108
   h.box(x,y,85,101,"ffd373" if guests.has(id) else "fffdf7",14)
   h.face(id,x+42,y+33,57)
   h.text(h.sim.PEOPLE[id],x+42,y+70,15)
   h.text(PARTIES[id%3].get_slice(" ",1).capitalize(),x+42,y+89,13,"8b5a45")
  h.btn(23,344,438,65,"More friends   ·   %d / 2"%(page+1),"fffdf6")
  h.box(482,80,496,355,"fffdf7",22)
  for i in guests.size():h.face(guests[i],611+i*115,132,92)
  if guests.is_empty():h.text("Tap portraits on the left to invite",729,131,22)
  for i in 3:h.btn(498+i*159,189,149,56,PARTIES[i],"ffca62" if theme==i else "dce9dc")
  h.text("Invite three and match their favorite theme",731,286,18)
  h.btn(501,346,452,63,"Host "+PARTIES[theme]+"   ·   60 min","256b64","ffffff")
 else:
  var id=person(h.s.day)
  var row=STORIES[story(h.s.day)]
  h.box(17,82,966,349,"fffdf7",24)
  h.dot(155,220,101,"ffdc90")
  h.face(id,155,218,208)
  h.text(h.sim.PEOPLE[id],155,363,24)
  if d.story and d.story<h.s.day:
   h.text("Last time   /   "+STORIES[story(d.story)][3+int(d.branch)],628,126,18,"a25540",636)
  h.text(row[0],630,206,23,"224352",625)
  if d.story==h.s.day:
   h.text("You chose "+row[1+int(d.branch)]+". Come back tomorrow.",630,332,20,"2b7564")
  else:
   h.text("Help today  ·  30 min",631,274,18,"5c7777")
   for i in 2:
    h.btn(309+i*330,336,310,74,"","bbe6d4" if i==0 else "ffd17e")
    h.text(row[1+i],464+i*330,358,19)
    h.text("Bond +3, Social +25" if i==0 else Book.TITLES[story(h.s.day)%5]+" +2, Bond +1",464+i*330,388,16)
