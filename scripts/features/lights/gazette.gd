extends "res://scripts/features/lights/gazette_book.gd"

const Dispatch=preload("res://scripts/features/harbor/dispatch.gd")
const Ink=preload("res://scripts/features/lights/gazette_art.gd")
const A=Ink.A
const TABS=["Front page","On the street","Weddings","Park vote","Lights out"]
const GREEN="277769"
const RED="a14838"
const SKY="c4e6ef"
const OAT="f5e8d4"
const REASONS=["","Give lost pets a safe place.","Let local performers take the stage.","Light the paths after dark."]
const BUSHES=["oak","hedge","bench"]
const SCENTS=["Round and bouncy","Five points of gold","It has fins and a tail"]
const COLORS=["Cream","Coral","Lavender"]
var art=Ink.new()
var tab=0
var view=""
var at=[]
var invitation=[]
var sheet=0
var choice=1
var flash=-1
var time_left=0.
var pulse=0.
var note=""
var receipt=[]
var night=false

var diorama=preload("res://scripts/features/lights/town_stage.gd").new()
func mount(_h,g):diorama.mount(g)
func release():diorama.release()

func start(h):
 begin(h)
 choice=leader(h.s)
 invitation=pair(h.s,true)

func arrive(h,site):
 if site<0 or site!=nearby(h.s):return false
 at=story(h.s)
 if not at:return false
 tab=[1,1,1,2,4][at[0]]
 view="live"
 flash=-1
 pulse=0.
 hot.clear()
 return true

func back(_h):
 hot.clear()
 if view=="" or view=="result":return false
 view=""
 flash=-1
 return true

func tick(_h,dt):
 time_left=maxf(0,time_left-dt)
 if view=="live" and at and at[0]==1:pulse=fposmod(pulse+1.8*dt,TAU)

func next_page(h,index):
 view=""
 tab=index
 sheet=0
 if index==2:invitation=pair(h.s,true)

func act(h,op,v):
 match op:
  "tab":next_page(h,v)
  "guide":
   if v!=nearby(h.s) or v<0:return h.toast("Check the latest edition first.")
   if Walk.route(h.s):return h.toast("Finish your walk first.")
   if h.action.is_valid():h.action.call("guide",v)
  "open":
   if v=="archive":next_page(h,0)
   view=v
  "close":
   sheet=0
   view=""
  "page":sheet=maxi(0,sheet+v)
  "pick":choice=v
  "pitch":
   if pitch(h,choice,v):view=""
  "confirm":
   if cast(h,choice):view=""
  "attend":
   if accept(h,invitation,v):
    invitation=[]
    if not v:h.toast("Your congratulations are on the way.")
   else:h.toast("The party meets between 08:00 and 19:00.")
  "clue":
   flash=hint(grid_for(h.s))
   time_left=4.
  "move":
   if not at or at!=story(h.s):
    view=""
    return h.toast("The scene has changed.")
   if at[0]==1 and absf(sin(pulse))>.44:
    h.toast("Watch the gold band and try again.")
    return
   var rows=h.data.log
   var previous=rows.front() if rows else []
   if not play(h,at,v):return
   flash=-1
   if rows and rows.front()!=previous:
    receipt=at
    at=[]
    view="result"
    note=rows.front()[1]
   elif at[0]==1:pulse=1.35

func headline(h,title,sub=""):
 h.text(title,704,115,26,INK,495)
 h.text(sub,704,149,17,GREEN,487)

func actions(h,items,y=359):
 var width=509/items.size()
 for i in items.size():
  var b=items[i]
  button(h,454+i*width,y,width-8,55,b[0],b[1],b[2],b[3] if b.size()>3 else (GOLD if i==0 else MINT))

func caption(h,line,y=323):
 h.text(line,704,y,17,RED,492)

func cover(h,event=[],built=0,link=false):
 if diorama.host:
  var ids=[0]
  if built:ids=[]
  elif event:
   match event[0]:
    0:ids=[event[1]]
    1:ids=[event[1],0]
    2,3:ids=[event[1],event[2]]
    4:ids=[]
  diorama.story(h,"paper",event[0] if event else -1,view,Rect2(32,90,367,213),ids,built)
 else:art.scene(h,event,built)
 var title="A day in Maple Bay"
 var text="News from the waterfront"
 if built:
  title=PROJECTS[built]
  text="Maple Park"
 elif event:
  title=HEADLINES[event[0]]
  text=WHERE[event[0]]
 h.text(title,215,335,23,INK,348)
 h.text(text,215,361 if link else 368,18,GREEN,345)
 if link:return
 for i in 2:h.line(58+i*206,399,167+i*206,399,"b99864",1.5)
 h.text("Day %d"%h.s.day,216,399,16,RED,93)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,INK)
 for i in 5:
  var x=16+i*195
  button(h,x,8,186,48,TABS[i],"tab",i,GOLD if tab==i else MINT)
  if (i==2 and (booked(h.s) or invitation)) or (i==4 and blackout(h.s)):h.dot(x+169,19,6,"db5f50")
 A.card(h,16,69,398,365)
 A.card(h,431,69,553,365)
 if view=="result":
  cover(h,receipt)
  headline(h,"In tomorrow's paper","Saved in your local edition")
  h.box(454,180,501,107,OAT,14)
  var lines=[""]
  for word in note.split(" "):
   if lines[-1].length()+word.length()>36:lines.append("")
   lines[-1]+=word+" "
  for i in lines.size():h.text(lines[i],704,230+(i-(lines.size()-1)*.5)*29,19,INK,478)
  caption(h,"You spent %d minutes here."%MINUTES[receipt[0]])
  actions(h,[["Read the paper","tab",0]])
  return
 if view=="live" and at and at==story(h.s):
  cover(h,at)
  live(h,at)
  return
 match tab:
  0:paper(h)
  1:street(h)
  2:weddings(h)
  3:ballot(h)
  4:outage(h)

func paper(h):
 var event=story(h.s)
 cover(h,event,0,not event.is_empty())
 var local=view=="archive"
 var rows=Dispatch.editions(h.s,h.data.log if local else R.world(h.s).get("news",[]),local)
 h.line(454,88,956,88,INK,2)
 h.text("Your clippings" if local else "The Bay Gazette",704,117,28,INK,465)
 h.line(454,143,956,143,INK,2)
 if not rows:
  h.text("Take part in an event to save a clipping.",704,242,19,GREEN,485)
 for i in 3:
  var index=sheet*3+i
  if index>=rows.size():break
  var entry=rows[index]
  var text=entry[1] if local else entry.get_slice("    ",1)
  var label="Day %d"%entry[0] if local else entry.get_slice("    ",0)
  if text.is_empty():text=entry
  var y=154+i*61
  h.box(448,y,515,56,OAT if i%2==0 else "fdf3df",7)
  h.text(label,498,y+28,16,RED,88)
  var parts=[""]
  for word in text.split(" "):
   if parts[-1].length()+word.length()>39 and parts.size()==1:parts.append("")
   parts[-1]+=word+" "
  for j in parts.size():h.text(parts[j],749,y+28+(j-(parts.size()-1)*.5)*23,17,INK,391)
 var items=[["Town news","close",null] if local else ["Clippings","open","archive"]]
 if sheet:items.append(["Earlier","page",-1,SKY])
 if (sheet+1)*3<rows.size():items.append(["More","page",1,SKY])
 actions(h,items)
 if event:button(h,48,375,334,47,"Find this story","tab",[1,1,1,2,4][event[0]],GOLD)

func street(h):
 var e=story(h.s)
 cover(h,e)
 if not e:
  headline(h,"Between editions","Street stories run from 08:00 to 19:00.")
  var line="Come back for tomorrow's story."
  if Walk.route(h.s):line="Finish your walk first."
  elif not R.active(h.s):line="Turn schedules on in Neighbors."
  elif h.s.time<480 or h.s.time>=1140:line="Try a morning stroll in town."
  h.text(line,704,242,20,INK,480)
  actions(h,[["Check the news","tab",0]])
  return
 var k=e[0]
 headline(h,HEADLINES[k],WHERE[k]+"   ·   %d min"%MINUTES[k])
 var people="Maple Bay"
 var prompt="Help the crew relight the neighborhood."
 if k==0:
  people=h.sim.PEOPLE[e[1]]
  prompt="Have you seen my "+["","cat","dog"][animal(h.s,e[1])[1]]+"? Look for "+animal(h.s,e[1])[0]+"."
 elif k==1:
  people=h.sim.PEOPLE[e[1]]
  prompt="Can you follow my moves for four beats?"
 elif k in [2,3]:
  people=Love.names(h.sim,e[1],e[2])
  prompt="Can you hear us both out?" if k==2 else "Save us a dance!"
 h.box(455,181,500,104,OAT,13)
 h.text(people,704,210,22,INK,484)
 h.text(prompt,704,251,18,GREEN,480)
 caption(h,"Meet in person or follow the guide.")
 if at==e:actions(h,[["Continue","open","live"]])
 else:actions(h,[["Guide me to "+WHERE[k],"guide",SITES[k]]])

func weddings(h):
 var s=h.s
 if booked(s):
  var r=h.data.rsvp
  cover(h,[3,int(r.a),int(r.b)])
  headline(h,"You're on the guest list",Love.names(h.sim,r.a,r.b))
  h.text("Flower Island Park   ·   40 min",704,221,22,INK,478)
  caption(h,"Join the reception before 19:00.")
  if nearby(s)==17:
   actions(h,[["Continue","open","live"]] if at==story(s) else [["Guide me to the wedding","guide",17]])
  return
 if not invitation:
  var team=[]
  for i in 9:
   var w=R.world(s)
   var link=w.links[i]
   var a=int(w.order[i*2])
   var b=int(w.order[i*2+1])
   if link.phase and not R.protected(s,a) and not R.protected(s,b):team.append(Love.names(h.sim,a,b)+"  ·  "+R.status(s,a))
  cover(h)
  headline(h,"Love around the bay","Couples send an invitation after they marry.")
  for i in mini(4,team.size()):h.text(team[i],704,196+i*39,19,INK,488)
  if not team:h.text("Try matchmaking in Neighbors.",704,243,20,GREEN,460)
  actions(h,[["Clippings   ·   %d replies"%h.data.weddings.size(),"open","archive"]])
  return
 var a=invitation[0]
 var b=invitation[1]
 cover(h,[3,a,b])
 headline(h,"Come celebrate with us!",Love.names(h.sim,a,b))
 A.letter(h,704,212+3*sin(h.time*1.7))
 h.text("A small reception at Flower Island Park",704,262,20,INK,490)
 caption(h,"Today until 19:00   ·   40 min   ·   No gift needed")
 actions(h,[["I'll come","attend",true],["Send wishes","attend",false]])

func ballot(h):
 var d=h.data
 var v=d.vote
 var proposal=int(v.winner) if v else choice
 cover(h,[],proposal)
 if view=="pitch":
  headline(h,"Make your case",PROJECTS[choice]+"   ·   10 min")
  h.text("What should we tell the undecided voter?",704,194,19,INK,483)
  for i in 3:
   var n=1+(leader(h.s)+i)%3
   button(h,457,218+65*i,493,55,REASONS[n],"pitch",n,MINT)
  return
 var totals=v.counts if v else count(h.s,choice,int(d.canvass))
 var top=int(v.winner) if v else winner(totals,choice)
 if view=="review" and not v:
  headline(h,"Confirm your ballot","You voted for the "+PROJECTS[choice]+".")
  h.text("The "+PROJECTS[top]+" wins.",704,212,23,INK,490)
  h.text(BENEFITS[top],704,257,19,GREEN,475)
  caption(h,"This change to Maple Park is permanent.")
  actions(h,[["Go back","close",null,SKY],["Cast vote  ·  10 min","confirm",null,GOLD]])
  return
 headline(h,"Built in Maple Park" if v else "Your vote counts","Day %d   ·   19 votes counted"%v.day if v else "Preview includes your vote. You break ties.")
 for i in 3:
  var id=i+1
  var y=174+i*48
  var selected=v.choice==id if v else choice==id
  h.box(457,y,493,43,GOLD if selected else OAT,9)
  h.text(PROJECTS[id],565,y+22,18,INK,191)
  for j in int(totals[id]):h.dot(681+j*25,y+22,8,Ink.PAINT[i])
  h.text("%d"%totals[id],921,y+22,18,INK)
  if not v:hot.append([Rect2(457,y,493,43),"pick",id])
 caption(h,BENEFITS[proposal],337)
 if v:
  h.text("Permanent   ·   "+PROJECTS[proposal],704,390,21,GREEN,493)
 else:
  var buttons=[["Review ballot","open","review"]]
  if not d.canvass and choice!=leader(h.s):buttons.append(["Canvass","open","pitch"])
  actions(h,buttons)

func outage(h):
 var d=h.data
 cover(h,[4,0,0])
 var active=blackout(h.s)
 var day=int(h.s.day)
 var next=day+posmod(int(d.started)-day,7)
 var end_time=1260 if project(h.s)==3 else 1320
 if next==day and not active and (d.fixed==day or h.s.time>=end_time):next+=7
 headline(h,"A dark night" if active else "Power notice","Cafe relay   ·   Day %d   ·   19:00 to %02d:00"%[next,end_time/60])
 h.text("Match the nine windows on the light board.",704,219,19,INK,490)
 h.text("The crew will restore power if you are away.",704,258,18,GREEN,486)
 if active:
  caption(h,"Help at the cafe   ·   15 min")
  actions(h,[["Continue","open","live"]] if at==story(h.s) else [["Guide me to the cafe","guide",0]])
 else:
  caption(h,"All lights are on." if d.fixed==day else "Come back after dark.")
  actions(h,[["Read the paper","tab",0]])

func live(h,e):
 var k=e[0]
 var n=step(h.s,e)
 if k==4:return grid(h)
 var answer=cue(h.s,e,n)
 var items=[]
 if k==0:
  var pet=animal(h.s,e[1])
  headline(h,"Find "+pet[0],h.sim.PEOPLE[e[1]]+" lost a "+COATS[pet[2]]+" "+("cat." if pet[1]==1 else "dog."))
  if n==0:
   h.text(["Paw prints lead to a tall tree.","A little tail sticks out of a bush.","Something stirred under the seat."][answer],704,217,22,INK,485)
   for i in 3:items.append([BUSHES[i].capitalize(),"move",i,MINT])
   caption(h,"Where should we look?")
  else:
   h.text("Here, "+pet[0]+"! What would you like?",704,217,22,INK,490)
   caption(h,SCENTS[answer]+"   ·   20 min to walk home")
   for i in 3:items.append([TOYS[i].capitalize(),"move",i,SKY])
 elif k==1:
  headline(h,"Copy my dance","Tap when the marker is inside the gold band.")
  h.text(BEATS[answer],704,199,27,GREEN)
  h.box(496,244,416,24,"cce0da",10)
  h.box(616,239,176,34,GOLD,10)
  h.dot(704+sin(pulse)*200,256,17,INK)
  caption(h,"Beat %d of 4    ·    25 min    ·    $%d in tips"%[n+1,5+6*int(project(h.s)==2)])
  for i in 3:items.append([BEATS[i],"move",i,MINT])
 elif k==2:
  var a=h.sim.PEOPLE[e[1]]
  var b=h.sim.PEOPLE[e[2]]
  var bills=Love.record(h.sim,e[1],e[2]).why=="bills"
  headline(h,"A word at the station","Listen to both sides before giving advice.")
  if n:
   h.text(a+"   ·   "+("We have to save." if bills else "I felt left out."),704,210,19,INK,478)
  if n==2:
   h.text(b+"   ·   "+("I needed that ticket." if bills else "I thought we were joking."),704,259,19,INK,480)
   items=[["Talk it through","move",0],["Give them space","move",1,SKY]]
  else:items=[["Listen to "+(a if n==0 else b),"move",n]]
  caption(h,"One intervention per day   ·   25 min")
 elif k==3:
  headline(h,"An island wedding",Love.names(h.sim,e[1],e[2])+"   ·   40 min")
  for i in 3:
   h.dot(561+i*143,237,44,OAT)
   if i<n:Ink.flower(h,561+i*143,228,cue(h.s,e,i),1.55)
   else:h.text(str(i+1),561+i*143,237,23,INK)
  if n<3:
   caption(h,"Add a "+COLORS[answer].to_lower()+" flower to the wedding arch.")
   for i in 3:items.append([FLOWERS[i],"move",i,Ink.FLOWER[i] if i==0 else [GOLD,"ffb6a0","cfc8f5"][i]])
  else:
   caption(h,"How would you like to celebrate?")
   items=[["Toast","move",0],["Dance","move",1],["Portrait","move",2,SKY]]
 actions(h,items)

func grid(h):
 var mask=grid_for(h.s)
 headline(h,"Light up all nine windows","Tap a window to flip it and its direct neighbors.")
 for i in 9:
  var x=479+i%3*83
  var y=178+i/3*78
  var lit=mask&(1<<i)
  h.box(x-4,y-4,80,75,RED if i==flash and time_left>0 else INK,10)
  h.box(x+3,y+3,66,61,GOLD if lit else "41647a",6)
  h.line(x+36,y+3,x+36,y+64,INK,4)
  h.line(x+3,y+33,x+69,y+33,INK,4)
  hot.append([Rect2(x-4,y-4,80,75),"move",i])
 h.text("Up, down, left, right",846,218,17,INK,214)
 h.text("No diagonals",846,255,17,GREEN,212)
 h.text("15 min  ·  Free",846,308,18,INK,211)
 button(h,750,352,191,55,"Hint","clue",null,SKY)
