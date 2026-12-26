extends "res://scripts/features/lights/outing_panel.gd"

const FILMS=[
 ["Mail for the Moon","Airmail  /  Adventure","A pilot finds a letter addressed to the moon.",
  "The last stamp falls into the ocean. Where should the plane go?",
  ["Climb to the moon","Follow its reflection"],
  ["A silver mailbox opens above the clouds.","A night diver finds the letter in a pearl."]],
 ["The Last Viaduct","Railway  /  Mystery","A train arrives at a station erased from every map.",
  "The signal flashes twice. There is no platform. What now?",
  ["Stop at the signal","Ring the bell twice"],
  ["The old stationmaster steps out of the mist.","Hundreds of windows light up across the valley."]],
 ["Blue at Dawn","Ocean  /  Family","A young whale follows a tiny wooden boat.",
  "An old call comes from beyond the reef. How can the boat help?",
  ["Turn off the engine","Light the lantern"],
  ["In the quiet, the family hears the calf at last.","Three blue tails catch the light. The pod is home."]]]
const SEATS=["A1","A2","A3","A4","A5","A6","B1","B2","B3","B4","B5","B6","C1","C2","C3","C4","C5","C6"]
static var SEQ=[0]+N.Date.ADULTS
var mode="lobby"
var film=0
var guest=0
var seat=-1
var corn=false
var beat=0
var ticket={}
var replay=false
var theater
var lobby_root
var screen_stage=preload("res://scripts/features/lights/cinema_stage.gd").new()

func mount(_h,g):
 lobby_root=g
 screen_stage.mount(g)

func release():
 screen_stage.release()
 lobby_root=null
 leave_aisle()

func leave_aisle():
 if theater:theater.release()
 theater=null

func tick(h,dt):
 if theater:theater.step(h.time,dt)

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=2 or not d.get("book") is Array or d.book.size()>12 or not d.get("active") is Dictionary:return false
 var last=int(s.day)+1
 for row in ([] if d.active.is_empty() else [d.active])+d.book:
  if not row is Dictionary or row.size()!=6 or not Num.integer(row.get("day"),1,last-1):return false
  last=int(row.day)
  if not Num.integer(row.get("film"),0,2) or not Num.integer(row.get("guest"),0,20) or int(row.guest) not in SEQ:return false
  if not row.get("corn") is bool or not Num.integer(row.get("seat"),0,17) or (row.guest and int(row.seat)%6==5):return false
  if not Num.integer(row.get("end"),-1,1) or ((row.end==-1)!=is_same(row,d.active)):return false
 return true

func start(h):
 if h.data.is_empty():h.data.merge({"book":[],"active":{}})
 if not h.data.active.is_empty():screen(h.data.active,false)

func screen(row,review):
 replay=review
 ticket=row
 film=int(row.film)
 guest=int(row.guest)
 corn=row.corn
 seat=int(row.seat)
 beat=0
 mode="screen"

func back(_h):
 hot.clear()
 if mode=="aisle":
  leave_aisle()
  mode="screen"
  return true
 if mode=="lobby" or (mode=="screen" and not replay and ticket.end<0):return false
 mode="album" if mode=="screen" and replay else "lobby"
 return true

func cost():return (16 if guest else 8)+(4 if corn else 0)
func seats():return SEATS[seat]+(" + "+SEATS[seat+1] if guest else "") if seat>=0 else "Pick seats"
func company(h,id):
 if not id:return "Just me"
 return h.sim.PEOPLE[int(id)]+("  ·  Date" if N.partner(h.s)==id else "  ·  Friend")

func act(h,op,v):
 match op:
  "film":
   film=v
   mode="order"
   seat=-1
   guest=0
   corn=false
  "album":mode="album"
  "review":screen(h.data.book[v],true)
  "guest":
   guest=SEQ[posmod(SEQ.find(guest)+v,SEQ.size())]
   if guest and seat%6==5:seat=-1
  "corn":corn=not corn
  "seat":
   if guest and v%6==5:return h.toast("Pick the left seat of the pair")
   seat=v
  "pay":
   if seat<0:return h.toast("Pick a seat first")
   if not h.data.active.is_empty() or (not h.data.book.is_empty() and h.data.book[0].day==h.s.day):return h.toast("Tomorrow brings a new show")
   if not ready(h,75,cost()) or not h.sim.pay(cost()):return
   h.data.active={"film":film,"day":int(h.s.day),"guest":guest,"seat":seat,"corn":corn,"end":-1}
   h.sim.advance(75)
   screen(h.data.active,false)
   h.save()
   if is_instance_valid(lobby_root):
    mode="aisle"
    theater=preload("res://scripts/features/lights/auditorium.gd").new()
    theater.prepare(h,lobby_root)
  "walk_in":theater.walking=true
  "watch":
   leave_aisle()
   mode="screen"
  "next":
   beat=2 if replay else beat+1
  "end":
   if replay or ticket.end!=-1 or h.data.active.is_empty():return
   ticket.end=v
   h.data.book.push_front(ticket)
   h.data.active={}
   if h.data.book.size()>12:h.data.book.pop_back()
   if guest:h.sim.reward(guest,2+int(guest%3==film))
   Daily.benefit(h.sim,{"fun":30,"social":12 if guest else 0,"hunger":10 if corn else 0})
   h.sim.event(FILMS[film][0]+"  ·  "+FILMS[film][5][v])
   beat=2
   h.save()
  "leave":back(h)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,"241f3f")
 match mode:
  "aisle":
   h.ui.draw_texture_rect(theater.viewport.get_texture(),Rect2(0,0,1000,364),false)
   h.text("Row "+SEATS[seat].left(1)+"    /    "+seats(),180,406,22,MILK,320)
   if not theater.walking:button(h,362,377,304,55,"Walk to your seat","walk_in")
   elif not theater.seated:h.text("Follow the aisle",500,406,19,MINT)
   button(h,684,377,292,55,"Start film" if theater.seated else "Skip to film","watch",null,GOLD if theater.seated else PAPER)
  "lobby":
   h.text("Now showing",147,39,29,"ffe7ae")
   var sold=not h.data.book.is_empty() and h.data.book[0].day==h.s.day
   h.text("Sold out today   ·   Watch your ticket stubs" if sold else "One show per day   /   $8 per seat   /   75 min",507,39,18,MILK,445)
   button(h,777,12,202,51,"Ticket stubs  ·  %d"%h.data.book.size(),"album",null,PAPER)
   for i in 3:
    var x=17+i*326
    h.box(x,81,312,351,MILK,17)
    landscape(h,i,x+12,95,288,185,h.time)
    h.text(FILMS[i][0],x+156,311,23,INK,282)
    h.text(FILMS[i][1],x+156,343,17,TEAL)
    if sold:h.text("Next show tomorrow",x+156,392,18,INK)
    else:button(h,x+19,367,274,49,"Choose seats","film",i)
  "order":
   h.box(17,15,548,418,"453560",19)
   h.text(FILMS[film][0],290,54,26,MILK)
   h.box(81,91,418,10,"bdedef",5)
   h.text("SCREEN",290,124,15,MINT)
   for i in 18:
    var x=44+i%6*84
    var y=153+i/6*67
    button(h,x,y,73,54,SEATS[i],"seat",i,GOLD if i==seat or (seat>=0 and guest and i==seat+1) else "e3c9cb")
   h.text("Select the first seat of a pair" if guest else "Choose any seat",290,389,19,MILK)
   h.box(579,15,402,418,MILK,20)
   h.text("Invite a neighbor",780,50,23,INK)
   h.face(guest,780,114,84)
   for side in [-1,1]:button(h,748+side*139,86,64,56,"<" if side<0 else ">","guest",side,MINT,25)
   h.text(company(h,guest),780,178,19,INK)
   h.text("My favorite genre!" if guest and guest%3==film else "Seat  ·  "+seats(),780,208,16,TEAL)
   button(h,610,235,340,52,"Popcorn added   ·   Remove" if corn else "Add popcorn  +$4","corn",null,CORAL if corn else PAPER)
   h.text("75 min   /   "+seats(),780,320,18,INK)
   button(h,610,354,340,57,"Pay $%d   &   watch"%cost(),"pay",null,GOLD if seat>=0 else "d5dcd4",22)
  "album":
   h.text("Ticket stubs   /   Replay a favorite ending",500,39,25,MILK)
   if h.data.book.is_empty():h.text("Your last twelve tickets will be kept here.",500,223,20,MINT)
   for i in h.data.book.size():
    var r=h.data.book[i]
    var x=17+i%3*326
    var y=76+i/3*90
    button(h,x,y,312,78,"","review",i,PAPER)
    h.text(FILMS[int(r.film)][0],x+156,y+23,19,INK)
    h.text("Day %d    %s    %s"%[r.day,SEATS[int(r.seat)],company(h,r.guest)],x+156,y+54,15,TEAL,291)
  "screen":
   if screen_stage.host:screen_stage.show(h,film,int(ticket.end) if beat==2 else -1)
   else:landscape(h,film,86,14,828,241,h.time,int(ticket.end) if beat==2 else -1)
   for side in [0,1]:
    for k in 6:
     h.box(9+side*910+k*13,5,14,259,"833250" if k%2==0 else "aa4557",6)
     h.dot(15+side*910+k*13,22,6,"f7c389")
   for k in 15:h.oval(17+k*69,275,31,17,"7c3045")
   h.box(0,274,1000,176,"241f3f")
   h.text(FILMS[film][2],500,301,22,MILK,922)
   if beat==2:
    h.text(FILMS[film][5][int(ticket.end)],500,342,21,GOLD)
    h.text(seats()+"   /   "+company(h,guest),253,397,18,MINT,414)
    button(h,556,371,329,52,"Back to stubs" if replay else "Keep ticket","leave")
   elif beat==0:
    h.text("Which way will the story turn?",500,344,18,MINT)
    button(h,329,372,342,52,"See the ending" if replay else "Decide the ending","next")
   else:
    h.text(FILMS[film][3],500,342,19,MINT)
    for i in 2:button(h,75+435*i,371,415,52,FILMS[film][4][i],"end",i,MINT if i else GOLD)

static func landscape(h,i,x,y,w,b,t,ending=-1):
 var sky=["ed9879","383662","6fb8c6"][i]
 var sea=["b85d75","282647","20677d"][i]
 for j in 20:h.box(x,y+j*b/20.,w,b/20.+1,Color(sky).lerp(Color(["ffd485","c88389","ffe6bc"][i]),j/19.))
 h.dot(x+w*.7,y+58,36,"fff6cd")
 for j in 23:
  var dx=fposmod(j*47-t*6,w-26)+13
  h.dot(x+dx,y+9+(j*27)%77,1.5+sin(t+j),"fff7d9")
 for j in 9:
  var q=w/9.
  var v=x+j*q
  var a=y+b*.71
  h.poly([Vector2(v,a),Vector2(v+q*.5,a-10-38*abs(sin(j*19.))),Vector2(v+q,a)],"785477" if i==1 else "589396")
 h.box(x,y+b*.69,w,b*.31,sea)
 for j in 8:wave(h,x+12+fposmod(j*103.,w-66),y+b*.76+(17*j)%34,41,t+j)
 var u=x+w*.5+(w*.5-78)*sin(t*.59)
 var v=y+b*.45+sin(t*2.)*7
 if w>500:
  if i==0:
   for j in 4:
    var cx=x+55+fposmod(j*183.-t*9,w-110)
    var cy=y+36+j%2*27
    h.oval(cx,cy,41,10,"fff6e294")
    h.oval(cx+6,cy-8,24,12,"fff6e294")
   if ending==0:
    h.box(x+w*.7-20,y+45,40,33,"b6c8ce",8)
    h.box(x+w*.7-13,y+53,26,6,INK,2)
    h.line(x+w*.7+16,y+48,x+w*.7+16,y+28,"b9434d",4)
    h.box(x+w*.7+16,y+27,12,9,"f66048")
   elif ending==1:
    v+=27
    h.oval(x+424,y+205,44,16,"e88d95")
    h.dot(x+424,y+192,18,MILK)
    h.dot(x+428,y+185,6,"ffffff")
  if i==1:
   if ending==0:
    u=x+w*.42
    h.box(x+w*.57,y+98,120,64,"ebaf72")
    h.box(x+w*.57-10,y+94,140,12,"965a67",5)
    h.box(x+w*.57+55,y+120,25,41,INK,3)
    h.dot(x+w*.57+45,y+99,14,MILK)
   if ending==1:
    for j in 20:
     var cx=x+14+j*40
     var top=y+74+27*sin(j*1.7)
     h.box(cx,top,34,y+164-top,"594269",3)
     for k in 6:h.box(cx+6+k%2*13,top+7+k/2*14,9,10,GOLD if sin(t+j*k)>-.5 else MILK,2)
  if i==2:
   var boat=x+127
   var tide=y+168+3*sin(t)
   h.poly([Vector2(boat-46,tide),Vector2(boat+48,tide),Vector2(boat+32,tide+15),Vector2(boat-31,tide+15)],"934734")
   h.line(boat,tide,boat,tide-56,MILK,4)
   h.poly([Vector2(boat+3,tide-50),Vector2(boat+3,tide-7),Vector2(boat+35,tide-7)],"fff0b2")
   if ending==1:
    h.dot(boat-13,tide-10,18,"ffd25656")
    h.dot(boat-13,tide-10,8,GOLD)
   if ending>=0:
    for k in 3:
     var tail=x+465+k*112
     var at=y+199+7*sin(t+k)
     h.poly([Vector2(tail,at),Vector2(tail-27,at-24),Vector2(tail,at-15),Vector2(tail+27,at-24)],"20455a")
     h.oval(tail,at,21,3,MINT)
 if i==0:
  h.oval(u,v,52,11,MILK)
  h.poly([Vector2(u-51,v),Vector2(u-51,v-30),Vector2(u-25,v)],"af3648")
  h.poly([Vector2(u+16,v),Vector2(u-30,v+33),Vector2(u-10,v)],"bd4857")
  for j in 4:h.dot(u+8+j*8,v-3,3,INK)
 elif i==1:
  v=y+b*.67
  h.box(x,v,w,9,"2f2333")
  for j in 6:h.box(x+15+j*(w-39)/5.,v,10,b*.33,"2f2333")
  for j in 3:
   h.box(u-71+j*49,v-31,47,28,"9f4045",5)
   for k in 3:h.box(u-63+j*49+k*12,v-25,7,10,GOLD,2)
  h.dot(u+73,v-14,5,MILK)
 else:
  v+=b*.17
  h.oval(u,v,54,27,"224c69")
  h.oval(u+9,v+13,42,11,"a8d9da")
  h.poly([Vector2(u-40,v),Vector2(u-70,v-29),Vector2(u-68,v-6)],"224c69")
  h.dot(u+32,v-6,4,INK)
  for side in [-1,1]:
   for j in 10:h.dot(u+side*2*j,v-26-19*sin(j*.25+t*.15),3-j*.18,MILK)
