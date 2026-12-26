extends "res://scripts/features/lights/ties_book.gd"

const A=preload("res://scripts/features/lights/visit_art.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const TABS=["Secrets","Jealousy","Best Friends","Rivals","Reunion","Surprises"]
const PALETTE=["ffcc87","fbaF9e","acdcca","a9dce5","f3c4bd","c4c6ee"]
const SEA="183f50"
const SOFT="f7ead4"
var who=1
var tab=0
var hot=[]
var picker=""
var pending=-1
var guest=2
var meal=0
var game=0
var separate=false
var scene=0
var shop=0
var cooldown=0.
var phase=1.4
var letter={}
var stage

func mount(_h,g):
 release()
 stage=preload("res://scripts/features/lights/ties_stage.gd").new()
 stage.mount(g)

func release():
 if stage:stage.release()
 stage=null

func start(h):
 if h.data.is_empty():h.data.merge(fresh())
 var s=h.s
 var children=Kids.profiles(s)
 if children:guest=21
 for i in children.size():
  if children[i].get("away",false):guest=i+21
 letter=Weekend.offer(h.sim)
 var shops=Counter.stores(s)
 if shops:shop=int(shops.keys()[0])
 # Return first to an unfinished race or an unopened reply.
 for id in IDS:
  if profile(s,id).mode:
   tab=3
   who=id
   if guest==who:guest=witness(who)
   letter={}
   return
 var d=h.data.dinner
 if d and d.day<s.day and not d.read:
  tab=4
  who=int(d.a)
  guest=int(d.b)
  letter={}
  return
 who=best_contact(h)
 if who==guest:guest=witness(who)

func best_contact(h):
 var id=1
 for i in IDS:
  if profile(h.s,i).invite and not profile(h.s,i).since:return i
  if h.sim.greet(i)>h.sim.greet(id):id=i
 return id

func tick(h,dt):
 cooldown=maxf(0.,cooldown-dt)
 if tab==3 and picker=="" and profile(h.s,who).mode:
  phase=fposmod(phase+dt*2.6,TAU)

func back(_h):
 hot.clear()
 if letter:
  letter={}
  return true
 if pending>0:
  pending=-1
  return true
 if picker!="":
  picker=""
  return true
 return false

func input(h,kind,p):
 if kind!="down" or cooldown>0:return
 for btn in hot:
  if not btn[0].has_point(p):continue
  var op=btn[1]
  var v=btn[2]
  hot.clear()
  cooldown=.13
  match op:
   "weekend":
    if not Weekend.answer(h,letter,v):
     h.toast("Check your other plans first.")
     letter=Weekend.offer(h.sim)
    elif v!="go":
     letter=Weekend.offer(h.sim)
     if v=="wait" and not letter:h.toast("Something came up. Check your plans.")
   "later":letter={}
   "read":letter=Weekend.offer(h.sim)
   "tab":tab=v
   "picker":picker=v
   "cancel":
    picker=""
    pending=-1
   "select":
    if picker=="who":
     who=v
     if who==guest:guest=witness(who)
    if picker=="guest":guest=v
    if picker=="tell":pending=v
    picker=""
   "tell":
    secret(h,who,"tell",pending)
    pending=-1
   "chat":chat(h,who)
   "secret":secret(h,who,v)
   "rumor":rumor(h,who,v)
   "repair":h.toast(B.repair(h.sim,who))
   "friend":friendship(h,who,v)
   "help":
    if v!=[0,2,1][request(h.s,who)]:h.toast("Look at the request and try again.")
    else:friendship(h,who,"help",v)
   "race":
    if race(h,who,v):phase=1.4
   "stroke":
    if stroke(h,who,absf(sin(phase))<zone(h)):phase=1.4
   "seat":separate=not separate
   "meal":meal=(meal+1)%3
   "game":game=(game+1)%3
   "host":dinner(h,who,guest,separate,meal,game)
   "mail":mail(h)
   "scene":scene=v
   "shop":
    var shops=Counter.stores(h.s).keys()
    if shops:shop=int(shops[(shops.find(str(shop))+1)%shops.size()])
   "event":
    if not incident(h,who,scene,v,shop) and h.time>=h.until:h.toast("Check the move or the shop first.")
  return

func button(h,x,y,w,height,text,op,v=null,c=A.MINT):
 h.btn(x,y,w,height,text,c,SEA,18)
 hot.append([Rect2(x,y,w,height),op,v])

func choices(h,items,y=359):
 var width=646/items.size()
 for i in items.size():
  var it=items[i]
  button(h,321+i*width,y,width-10,55,it[0],it[1],it[2],it[3] if it.size()>3 else (A.GOLD if i==0 else A.MINT))

func title(h,heading,subtitle):
 h.text(heading,639,111,27,SEA,620)
 h.text(subtitle,639,148,18,A.TEAL,622)

func caption(h,label,y=318):
 h.text(label,639,y,17,"655649",624)

func note(h,id,line,detail,y=184):
 h.box(320,y,638,99,SOFT,15)
 h.dot(381,y+49,40,A.PAPER)
 if id>=21:Art.actor(h,381,y+80,id,.59)
 else:h.face(id,381,y+49,83)
 h.text(line,685,y+32,21,SEA,490)
 h.text(detail,685,y+68,17,A.RUST,490)

func draw(h):
 hot.clear()
 if stage and stage.view:
  var racing=tab==3 and profile(h.s,who).mode!=0
  var hosting=tab==4 and (not h.data.dinner or h.data.dinner.read)
  if letter or picker!="" or pending>0 or not (racing or hosting):stage.clear()
 h.box(0,0,1000,450,SEA)
 if letter:return Weekend.draw(h,self,letter)
 if picker!="":return draw_picker(h)
 var r=profile(h.s,who)
 for i in TABS.size():
  var x=13+i*163
  if pending>0:
   h.box(x,8,154,49,"406270",12)
   h.text(TABS[i],x+77,32,18,"d3e7df",146)
  else:button(h,x,8,154,49,TABS[i],"tab",i,PALETTE[i] if tab==i else "d3e7df")
  if i==tab:h.box(x+44,62,66,4,PALETTE[i],2)
  if i==4 and h.data.dinner and not h.data.dinner.read and h.s.day>h.data.dinner.day:h.dot(x+140,17,6,"c54a37")
 A.card(h,14,75,264,362,A.PAPER)
 A.card(h,291,75,695,362,A.PAPER)
 postcard(h,r)
 if pending>0:
  title(h,"Tell "+person(h.sim,pending)+"?",R.SECRETS[V.personality(h.s,who)]+".")
  note(h,pending,"I can help, if it's all right.", "Permission given" if r.secret==2 else "No permission. You risk losing 6 trust.")
  caption(h,"Only one other person can learn this secret.")
  choices(h,[["Keep it private","cancel",null],["Tell them  ·  5 min","tell",null,A.PEACH]])
  return
 match tab:
  0:secrets_page(h,r)
  1:rumor_page(h,r)
  2:friends_page(h,r)
  3:race_page(h,r)
  4:dinner_page(h)
  5:event_page(h)

func postcard(h,r):
 var night=h.s.time>=1080
 var sky="506081" if night else "ffd196"
 h.box(22,83,248,173,sky,14)
 h.dot(217,117,21,"fffae3")
 if night:h.dot(225,111,18,sky)
 for i in 8:
  var x=40+i*30
  var y=90+sin(i*PI/7)*15
  h.dot(x,y,5,A.PAPER)
  if i:h.line(x-30,90+sin((i-1)*PI/7)*15,x,y,"915f43",1.5)
 for i in 5:h.oval(57+i*44,169,32,21+10*sin(i*3.8),"497589" if night else "74b89c")
 h.box(22,170,248,66,"30617e" if night else "55afba")
 for i in 13:h.oval(37+fposmod(i*59+h.time*6,212.),176+i%6*7,10,1.5,"fffbea6d")
 h.box(22,219,248,38,"d39c73",9)
 for i in 3:h.line(24,225+i*12,267,225+i*12,"bb805f",1.4)
 A.person(h,who,143,205,["da664e","286a7e","9c658c"][who%3],h.time)
 A.potted(h,57,226)
 match tab:
  0,1:A.letter(h,220,223+sin(h.time*2)*2)
  3:
   h.line(215,198,215,229,SEA,3)
   h.poly([Vector2(218,198),Vector2(218,226),Vector2(238,226)],"f06744")
   h.poly([Vector2(212,205),Vector2(212,226),Vector2(195,226)],A.PAPER)
   h.poly([Vector2(191,229),Vector2(240,229),Vector2(230,241),Vector2(199,241)],SEA)
  4:A.gift(h,219,222,3)
  5:A.gift(h,219,222,2)
  _:A.gift(h,219,222,0)
 h.text(person(h.sim,who)+("  ·  Best friend" if r.since else ""),146,282,22,SEA,229)
 h.text("Bond %d    Trust %d"%[h.sim.greet(who),V.profile(h.s,who).trust],146,313,17,A.TEAL,222)
 if pending>0:return
 button(h,27,338,238,44,"Choose a neighbor","picker","who",A.BLUE)
 if Weekend.offer(h.sim):
  if r.chat!=h.s.day:button(h,27,386,117,43,"Chat  ·  10m","chat")
  button(h,149,386,116,43,"Love letter","read",null,A.PEACH)
 elif r.chat!=h.s.day:button(h,27,386,238,43,"Chat  ·  10 min","chat")
 else:h.text("Caught up today",146,409,16,A.TEAL)

func draw_picker(h):
 var options=IDS.duplicate()
 if picker!="who":options.erase(who)
 if picker=="guest":
  for i in Kids.profiles(h.s).size():options.append(i+21)
 var msg={"who":"Choose a neighbor","tell":"Who can help?","guest":"Invite a second guest"}[picker]
 h.text(msg,270,26,24,A.PAPER,490)
 button(h,805,4,174,44,"Cancel","cancel")
 for i in options.size():
  var id=options[i]
  var x=11+i%6*164
  var y=55+i/6*98
  var selected=id==(guest if picker=="guest" else who)
  A.card(h,x,y,154,89,A.GOLD if selected else A.PAPER)
  if id<21:h.face(id,x+77,y+32,62)
  else:Art.actor(h,x+77,y+57,id,.48)
  var name=person(h.sim,id)
  if id>=21 and Kids.profiles(h.s)[id-21].get("away",false):name+="  ·  Away"
  h.text(name,x+77,y+73,17,SEA,145)
  hot.append([Rect2(x,y,154,89),"select",id])

func secrets_page(h,r):
 title(h,"Between us","Friends can ask for help. Let them decide who gets to know.")
 var ready=V.profile(h.s,who).trust>=3 or h.sim.greet(who)>=4
 var status=["Just between us, all right?" if ready else "Reach 3 trust or 4 friendship","Can I count on you?","You can tell one friend.","Please don't tell anyone.","You kept my secret.","Thanks for asking me first.","I trusted you to keep this private."]
 note(h,who,"May I tell you something?" if not r.secret else R.SECRETS[V.personality(h.s,who)]+".",status[r.secret])
 if not r.secret:
  caption(h,"Tap Listen to hear what is on my mind." if ready else "Tap Chat to get to know me first.")
  choices(h,[["Listen  ·  10 min","secret","listen"]])
  return
 var list="You and "+person(h.sim,who)
 if r.helper:list+=" and "+person(h.sim,r.helper)
 caption(h,"In the know    ·    "+list)
 if r.secret>=4:
  if r.secret==6 and B.person(h.s,who).grudge>0:choices(h,[["Apologize for telling  ·  20 min","repair",null]])
  else:choices(h,[["Choose another friend","picker","who"]])
  return
 var items=[["Keep it  ·  5 min","secret","keep"]]
 if r.secret==1:items.append(["Ask first  ·  5 min","secret","ask"])
 items.append(["Get help" if r.secret==2 else "Tell anyway","picker","tell",A.MINT if r.secret==2 else A.PEACH])
 choices(h,items)

func rumor_page(h,r):
 var name=person(h.sim,who)
 var by=witness(who)
 var to=recipient(who)
 if B.person(h.s,who).envy:
  title(h,"The letter you wrote","This time "+name+" read the love note.")
  note(h,who,"I need to know where we stand.","An honest conversation will help.")
  caption(h,"Your partner saw the note. This isn't hearsay.")
  choices(h,[["Talk about boundaries  ·  20 min","repair",null]])
  return
 title(h,"An envelope on the pier",name+" heard you gave "+person(h.sim,to)+" a note. Was it an invitation?")
 match int(r.rumor):
  0:
   note(h,who,"I thought we'd spend the day together.","Did you invite someone else?")
   caption(h,person(h.sim,by)+" was there. Find out what they saw.")
   choices(h,[["Ask "+person(h.sim,by)+"  ·  5 min","rumor","hear"]])
  1:
   note(h,by,"I saw you pass an envelope.","I didn't see what was in it.")
   caption(h,"Only "+person(h.sim,to)+" can confirm what was inside.")
   choices(h,[["Check with "+person(h.sim,to)+"  ·  10 min","rumor","check"],["Brush it off  ·  5 min","rumor","blame",A.PEACH]])
  2:
   note(h,to,"It was "+NOTE[who%3]+"!","Tell "+name+" what it was for.")
   caption(h,WHY[who%3])
   choices(h,[["Explain  ·  15 min","rumor","explain"],["Brush it off  ·  5 min","rumor","blame",A.PEACH]])
  3:
   note(h,who,"I wanted you to listen.","Show up for me another day.")
   if h.s.day<=r.hurt:caption(h,"Come back tomorrow to keep your promise.")
   else:choices(h,[["Spend time together  ·  30 min","rumor","mend"]])
  4:
   note(h,who,"I'm glad we talked.","I know I can count on you.")
   choices(h,[["Choose another friend","picker","who"]])

func friends_page(h,r):
 var score=B.affection(h.sim,who)
 if not r.since:
  title(h,"A promise between friends","Affection %d / 6    ·    Chat or spend time together to grow closer."%score)
  if B.unresolved(h.s,who):
   note(h,who,"Let's make up first.","Check Heart to Heart or Visits & Memories.")
  elif r.declined==h.s.day:note(h,who,"Friends it is.","No hard feelings. Let's catch up tomorrow.")
  elif r.invite:
   note(h,who,"I'd love to be your best friend.","Shall we make today our friend day?")
   caption(h,"Saying no won't hurt your friendship.")
   choices(h,[["Yes, let's!","friend","accept"],["Stay friends","friend","pass"]])
  else:
   note(h,who,"It's good to have you around.","A best friend can ask for a favor each day.")
   if score>=6:choices(h,[["Ask to be best friends  ·  5 min","friend","invite"]])
   else:caption(h,"Try a chat or a race with this friend.")
  return
 var week=(int(h.s.day)-int(r.since))/7
 title(h,"Best friends since Day %d"%r.since,"Next friend day    ·    Day %d"%(r.since+7*(r.week+1)))
 if B.unresolved(h.s,who):
  note(h,who,"Can we clear the air?","Check Heart to Heart or Visits & Memories.")
  return
 var task=FAVORS[request(h.s,who)]
 if r.favor!=h.s.day:
  note(h,who,task[0],"A favor takes 20 minutes.",169)
  var items=[]
  for i in 3:items.append([task[1+i],"help",i,A.BLUE])
  choices(h,items,282)
 else:note(h,who,"You saved my day!","Come back tomorrow for another favor.")
 if week>r.week:choices(h,[["Celebrate together  ·  Paint the bay  ·  35 min  ·  $5","friend","week"]])
 else:caption(h,"Every seven days, celebrate by painting the bay.",389)

func zone(h):return .41 if profile(h.s,who).mode==2 else .31
func race_page(h,r):
 title(h,"The harbor cup" if not r.mode or r.mode==1 else "Rescue the mail boat","You %d      %s %d      Team runs %d"%[r.won,person(h.sim,who),r.lost,r.teams])
 if not r.mode:
  var truce="We're at peace. Fancy a friendly race?"
  note(h,who,truce if r.truce else ("Same time tomorrow?" if r.played==h.s.day else "Last one in buys the lemonade!"),"After two races, team up or call a truce.")
  if r.played==h.s.day:return caption(h,"One challenge per friend each day.")
  caption(h,"Tap when the boat enters the gold band. Hit it twice in three tries.")
  var items=[["Race  ·  20 min","race","solo"]]
  if r.won+r.lost>=2:
   items.append(["Team up  ·  20 min","race","team"])
   if not r.truce:items.append(["Make peace  ·  15 min","race","peace",A.BLUE])
  choices(h,items)
  return
 hot.append([Rect2(322,179,634,119),"stroke",null])
 if stage:stage.harbor(h,phase,zone(h))
 else:
  h.box(322,179,634,119,"8ed6db",14)
  h.box(639-270*zone(h),179,540*zone(h),119,"ffe39a",10)
  for i in 24:h.oval(343+i*25,247+sin(i*2+h.time)*14,7,2,"fff6d699")
  var x=639+sin(phase)*270
  h.oval(x,265,39,6,"23486456")
  h.poly([Vector2(x-40,242),Vector2(x+40,242),Vector2(x+26,260),Vector2(x-23,260)],SEA)
  h.line(x,242,x,191,SEA,4)
  h.poly([Vector2(x+4,195),Vector2(x+4,237),Vector2(x+35,237)],"ee6946")
  h.poly([Vector2(x-4,197),Vector2(x-4,237),Vector2(x-33,237)],A.PAPER)
 caption(h,"Stroke %d of 3     ·     %d hits     ·     Two hits win!"%[r.tries+1,r.hits],327)
 choices(h,[["Row in the gold band","stroke",null]])

func dinner_page(h):
 var d=h.data.dinner
 if d and not d.read:
  var a=person(h.sim,d.a)
  var b=person(h.sim,d.b)
  title(h,"A letter from home" if d.day<h.s.day else "After dinner",a+" and "+b+"  ·  Day %d"%d.day+("  ·  Homecoming" if d.away else ""))
  if d.day==h.s.day:
   note(h,int(d.a),"Thanks for inviting us!","Look for our message tomorrow.")
  else:
   var lines=feedback(d)
   note(h,int(d.a),lines[0],b+"  ·  "+lines[1])
   caption(h,"You matched %d of 3 wishes. Both guests gain %d bond."%[d.score,d.score+1])
   choices(h,[["Read their notes and thank them","mail",null]])
  return
 title(h,"Dinner for three","Invite friends or welcome a child back home. Tap a setting to change it.")
 var first=person(h.sim,who)
 var second=person(h.sim,guest)
 var seats=[who,0,guest] if separate else [0,who,guest]
 if stage:stage.reunion(h,seats,meal,game)
 else:h.oval(640,246,275,30,"c68558")
 for i in 3:
  var x=481+158*i
  var id=seats[i]
  if id<21:h.face(id,x,198,62)
  else:Art.actor(h,x,226,id,.51)
  h.box(x-67,248,134,24,A.PAPER,10)
  h.text(person(h.sim,id),x,260,16,SEA,126)
 var hint="Sit between them" if needs_space(h.s,who,guest) else "Seat them together"
 caption(h,hint+"    ·    "+first+" wants "+MEALS[who%3].to_lower()+"    ·    "+second+" likes "+PLAY[guest%3].to_lower(),287)
 choices(h,[[("Host between" if separate else "Side by side"),"seat",null,A.BLUE],[MEALS[meal],"meal",null,A.MINT],[PLAY[game],"game",null,A.MINT]],309)
 choices(h,[["Invite someone else","picker","guest",A.BLUE],["Host  ·  60 min  ·  $%d"%(8+meal*2),"host",null,A.GOLD]],372)

func event_page(h):
 var e=h.data.event
 if e.get("day")==h.s.day:
  title(h,"After the surprise","One unexpected turn each day. Check back tomorrow.")
  note(h,int(e.who),RESULTS[e.scene][int(e.option!=0)],["A neighbor helped","Paid in cash","Used the family fund"][e.option])
  return
 var fund=Fund.read(h.s).get("pot",0)
 title(h,"A change of plans","Choose one event today. Your wallet holds $%d. Family fund $%d."%[h.s.cash,fund])
 var items=[]
 for i in 3:items.append([["Home","Shop","Moving van"][i],"scene",i,A.GOLD if i==scene else A.BLUE])
 choices(h,items,172)
 match scene:
  0:
   h.text("The freezer broke! Save a frozen dinner.",639,261,21,SEA,615)
   caption(h,"Ask "+person(h.sim,who)+" to help, or pay a mechanic.",308)
  1:
   if not Counter.stores(h.s):return caption(h,"Start a business in Jobs & Shops first.",286)
   button(h,321,243,636,45,"Loose sign  ·  "+Counter.B.SHOPS[shop][0]+"  ·  Switch shop","shop",null,SOFT)
   caption(h,"A squall hit. Help uses 1 stock. The crew adds 1 stock.",313)
  2:
   var offer=M.read(h.s).get("offer",{})
   if not R.active(h.s) or not offer:return caption(h,"Open Moving Day and find an active move first.",286)
   var mover=person(h.sim,offer.who)
   h.text("A leaking van! "+mover+" needs dry boxes.",639,259,21,SEA,610)
   caption(h,"Help saves them $8. Paying finishes the move now, even if partly packed.",306)
 var price=FEES[scene][1]
 var t=MINUTES[scene][1]
 caption(h,"Take no action to leave things as they are.",337)
 choices(h,[["Help  ·  %d min  ·  Free"%MINUTES[scene][0],"event",0],["Cash  ·  %d min  ·  $%d"%[t,price],"event",1],["Fund  ·  %d min  ·  $%d"%[t,price],"event",2,A.BLUE]])
