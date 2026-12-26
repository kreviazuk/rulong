extends RefCounted

const Routes=preload("res://scripts/features/lights/walk_book.gd")
const Words=preload("res://scripts/features/lights/walk_stories.gd")
const Guide=preload("res://scripts/features/coast_guide.gd")
const Places=preload("res://scripts/features/lights/landmarks.gd")
const Town=preload("res://scripts/features/lights/town.gd")
const A=preload("res://scripts/features/lights/walk_art.gd")
var who=1
var site=15
var kid=""
var from_home=""
var tab=0
var selected=-1
var branch=0
var texture
var recall=false
var full=false

func start(h):
 var suggested=Routes.invitation(h.s)
 who=suggested[0]
 site=suggested[1]
 recall=h.data.get("passed",0)==h.s.day
 var r=Routes.route(h.s)
 if not r.is_empty():
  who=int(r.who)
  site=int(r.site)
  kid=r.kid

func tick(_h,_dt):pass

func focus(h,origin):
 if not Routes.route(h.s).is_empty() or not origin:return
 match origin.key:
  "town":site=Places.DESTINATIONS[origin.game.project]
  "residents":who=Routes.IDS[origin.game.index]
  "family":who=origin.game.who
  "hearth":
   var parent=Routes.N.family(h.s).get("who",-1)
   if parent>0:
    who=int(parent)
    var person=origin.game.world.members[origin.data.selected]
    if person.id==16 and person.name in Routes.children(h.s,who):
     kid=person.name
     from_home=kid
    elif person.id==who:from_home="partner"
  "kids":
   var parent=Routes.N.partner(h.s)
   if parent>0:who=parent
   var kids=Routes.Kids.profiles(h.s)
   var i=origin.game.selected
   if i<kids.size() and kids[i].name in Routes.children(h.s,who):kid=kids[i].name

func cell(i):
 return Rect2(462+i%5*103,87+i/5*69,96,60)

func person(i):
 return Rect2(460+i%5*104,88+i/5*86,98,78)

func load_card(h,id):
 var entry=h.data.get("cards",{}).get(str(id),{})
 if entry.is_empty():return h.toast("Walk here together to collect this card")
 selected=id
 branch=int(entry.pick)
 texture=null
 for row in h.data.photos:
  if row.site!=id:continue
  var image=Image.new()
  if image.load_jpg_from_buffer(Marshalls.base64_to_raw(row.jpg))==OK:texture=ImageTexture.create_from_image(image)
  break

func album(h):
 tab=2
 selected=-1
 var list=h.data.get("photos",[])
 if not list.is_empty():return load_card(h,int(list[0].site))
 for key in h.data.get("cards",{}):
  load_card(h,int(key))
  return

func input(h,kind,p):
 if kind!="down":return
 if full:
  if Rect2(683,363,292,62).has_point(p):full=false
  elif Rect2(687,272,288,68).has_point(p) and h.data.cards[str(selected)].seen==3:branch=1-branch
  return
 var booked=not Routes.route(h.s).is_empty()
 for i in 3:
  if Rect2(462+i*171,16,163,52).has_point(p):
   if i==2:album(h)
   elif i==1 and booked:h.toast("Cancel your walk before changing partners")
   else:tab=i
   return
 if tab==2:
  if selected>=0 and Rect2(30,24,392,178).has_point(p):
   full=true
   return
  for i in 25:
   if cell(i).has_point(p):load_card(h,i)
  if selected>=0 and Rect2(39,368,372,54).has_point(p):
   var a=h.data.cards[str(selected)]
   if a.seen==3:branch=1-branch
   elif not booked:
    site=selected
    who=int(a.who)
    kid=a.kid if a.kid in Routes.children(h.s,who) else ""
    tab=0
   else:h.toast("Finish or cancel your walk first")
  return
 if tab==1:
  for i in 19:
   if person(i).has_point(p):
    who=Routes.IDS[i]
    kid=""
    tab=0
    return
 else:
  for i in 25:
   if cell(i).has_point(p):
    if booked:h.toast("Cancel your walk before changing places")
    else:site=i
    return
 if Rect2(41,288,367,52).has_point(p) and not booked:
  var names=Routes.children(h.s,who)
  if names.is_empty():tab=1
  else:
   names.push_front("")
   kid=names[(names.find(kid)+1)%names.size()]
 if Rect2(37,362,148,57).has_point(p):
  if booked:
   Routes.cancel(h.sim)
   h.toast("Walk canceled. Plan another anytime.")
  elif not recall:
   Routes.state(h.sim).passed=h.s.day
   recall=true
   h.save()
   h.toast("Declined. You can still invite someone.")
  else:
   var next=Routes.invitation(h.s)
   who=next[0]
   site=next[1]
   kid=""
   tab=0
 if Rect2(193,362,221,57).has_point(p):
  var reason=Routes.blocked(h.s,who,kid)
  if reason!="":return h.toast(reason)
  if not booked:
   var lead=0
   if Routes.N.family(h.s).get("who",-1)==who:
    if from_home=="partner":lead=1
    elif kid!="" and from_home==kid:lead=2
   if not Routes.begin(h.sim,who,site,kid,lead):return
  h.action.call("depart",site)

func draw(h):
 h.box(0,0,1000,450,"f1e6d0")
 if full:
  draw_full(h)
  return
 var booked=not Routes.route(h.s).is_empty()
 for i in 3:
  h.btn(462+i*171,16,163,52,["Destination","Companion","Cards  %d / 25"%h.data.get("cards",{}).size()][i],A.SEA if i==tab else A.MILK,A.MILK if i==tab else A.INK,18)
 h.box(19,20,411,418,"c9baa0",19)
 h.box(19,15,411,418,A.MILK,19)
 if tab==1:
  for i in 19:
   var id=Routes.IDS[i]
   var r=person(i)
   var p=r.get_center()
   h.box(r.position.x,r.position.y,98,78,A.GOLD if who==id else A.MILK,14)
   h.face(id,p.x,p.y-10,55)
   h.text(h.sim.PEOPLE[id],p.x,p.y+26,15)
 else:
  for i in 25:
   var r=cell(i)
   var p=r.get_center()
   var highlight=i==(selected if tab==2 else site)
   var seen=int(h.data.get("cards",{}).get(str(i),{}).get("seen",0))
   var fill=A.GOLD if highlight else (A.MINT if seen else A.MILK)
   h.box(r.position.x,r.position.y,96,60,fill,13)
   h.text(Guide.NAMES[i],p.x,p.y-6,17,A.INK,91)
   for k in 2:h.dot(p.x-6+k*12,p.y+15,3.8,A.CORAL if seen&(1<<k) else "c5baa6")
 if tab==2:
  draw_album(h)
  return
 A.vignette(h,29,24,391,h.time,site)
 A.stamp(h,372,70,site)
 h.dot(91,162,47,A.MILK)
 h.face(who,91,161,87)
 var label=Guide.NAMES[site]
 var project=Places.DESTINATIONS.find(site)
 if project>=0 and h.s.extensions.lights.get("town",{}).get("projects",Places.EMPTY)[project]>0:
  label=Town.PROJECTS[project][0]
 h.text(h.sim.PEOPLE[who]+"   →   "+label,274,204,21,A.INK,264)
 h.text(Words.ROWS[site][1],224,238,18,A.SEA,372)
 var relay=Routes.N.family(h.s).get("who",-1)==who
 h.text("Take turns leading 12 m on your first walk" if relay else "25 min   ·   Daily bonus for bond and skills",224,267,15,"906246",375)
 var family=Routes.children(h.s,who)
 var line="Walking with "+h.sim.PEOPLE[who]+" today" if booked else "Pick a neighbor for company"
 if not family.is_empty():
  line=("Just the two of us" if kid=="" else "Bring "+kid)+("" if booked else "  ·  Tap to switch")
 h.btn(40,289,369,51,line,A.MINT,A.INK,17)
 h.btn(37,362,148,57,"Cancel walk" if booked else ("Today's invite" if recall else "Pass today"),"efdcc0",A.INK,17)
 h.btn(193,362,221,57,"Keep walking" if booked else "Go for a walk",A.GOLD,A.INK,20)

func memory(h):
 var row=h.data.cards[str(selected)]
 return row if row.pick==branch else row.get("other",{})

func draw_album(h):
 if selected<0:
  A.vignette(h,29,24,391,h.time,15)
  h.text("First postcard",223,231,25,A.SEA)
  h.text("Reach the spot and pick an ending together",223,285,18,A.INK,379)
  h.text("Two endings each. Last six places keep photos.",223,323,16,A.INK,379)
  return
 var a=h.data.cards[str(selected)]
 if texture and a.pick==branch:A.cover(h,texture,Rect2(31,26,387,175))
 else:A.vignette(h,30,36,389,h.time,selected)
 A.stamp(h,376,58,selected)
 h.box(42,38,88,33,"16434bdc",14)
 h.text("Expand",86,54,16,A.MILK)
 var m=memory(h)
 var mate="Early collection" if m.is_empty() else h.sim.PEOPLE[int(m.who)]+(" and "+m.kid if m.kid!="" else "")
 h.text(Guide.NAMES[selected]+"   ·   "+Words.ROWS[selected][0],224,224,21,A.SEA,380)
 h.text(mate if m.is_empty() else "Day %d   %02d:%02d   /   "%[m.day,int(m.time)/60,int(m.time)%60]+mate,225,257,16,"976141",369)
 A.lines(h,Words.ROWS[selected][5+branch],225,312,16,19)
 h.btn(39,368,372,54,"See other ending" if a.seen==3 else "Visit again and take another path",A.MINT)

func draw_full(h):
 var a=h.data.cards[str(selected)]
 var words=Words.ROWS[selected]
 h.box(15,16,637,418,A.MILK,20)
 if texture and a.pick==branch:
  A.cover(h,texture,Rect2(27,29,613,338))
 else:
  A.vignette(h,27,30,613,h.time,selected)
  if not memory(h).is_empty():h.face(memory(h).who,333,251,130)
  h.text("The story lives on here",334,342,18,A.SEA)
 A.stamp(h,594,375,selected)
 var m=memory(h)
 var mate="Early collection" if m.is_empty() else h.sim.PEOPLE[int(m.who)]+(" and "+m.kid if m.kid!="" else "")
 h.text(("" if m.is_empty() else "Day %d   ·   "%m.day)+Guide.NAMES[selected]+"   /   "+mate,314,398,21,A.SEA,495)
 h.text(words[0],823,53,25,A.SEA,310)
 A.lines(h,words[2],824,119,15,18)
 h.box(694,171,260,40,A.MINT,16)
 h.text(words[3+branch],824,191,18,A.INK)
 A.lines(h,words[5+branch],824,252,15,18)
 if a.seen==3:h.btn(688,294,281,48,"Other ending",A.MILK)
 else:h.text("Walk again for another ending",825,319,17,"8f5938")
 h.btn(684,364,291,60,"Close postcard",A.GOLD)
