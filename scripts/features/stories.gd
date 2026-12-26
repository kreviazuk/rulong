extends RefCounted
const HUB="screen/stories"
const PAGE="screen/story"
const CABINET="screen/keepsakes"
const CMD=PAGE+"/"
var book=preload("res://scripts/features/story_book.gd").new()
var stage=preload("res://scripts/features/story_stage.gd").new()
var table=preload("res://scripts/features/story_table.gd").new()
var shelf=preload("res://scripts/features/keepsakes.gd").new()
var id=""
var branch=""
var mode=""
var origin=""
var from_home=false
var walking=-1
var chosen=[]
var tiles=[]
var hidden=false
var cn=true
var mute_text=false
var mistake=false
var hint=false
var clean=true
var replay=false
var fresh=false

func register(v):
 v.install(table)
 shelf.labeler=table.label
 v.add_app("stories","Town Stories","stories",open)
 v.add_screen("stories",draw_hub,close,hub_command)
 v.add_screen("story",draw,back,command)
 v.add_screen("keepsakes",draw_shelf,back_shelf,shelf_command)
 for place in v.keys:
  v.add_action(place,"stories","Town Stories  ·  Meet Friends",meet,available.bind(place))
  v.add_greeting(place,"stories",book.greeting.bind(place))
 v.add_action("home","keepsakes","My Keepsakes",home_shelf)
 v.occurred.connect(observe)

func world_draw(g):
 if g.s.get("compact",true):return
 if g.auto_id>=0:return
 var current=book.active(g)
 var label="Town Stories"
 if current!="":label="Story  ·  "+g.Life.ZH[g.Life.KEY.find(book.target(g,current))]
 g.button(g.view.x-g.margin-195,138,195,46,label,"quick:stories",Color("ffdeab"),"stories",17)

func tick(g,dt):
 if walking>=0 and g.auto_id!=walking:walking=-1
 if g.page in [HUB,PAGE]:stage.tick(g,dt)

func observe(g,place,event,details):
 if event=="household_changed":book.configure(details.parent)
 if event!="entered" or walking<0:return
 var expected=walking
 walking=-1
 if g.room!=expected or place!=book.target(g,id):return
 origin="site"
 arrive(g)

func local_story(g,place):
 var current=book.active(g)
 if current!="" and book.target(g,current)==place:return current
 for key in book.stories:
  if not book.pending(g,key).is_empty() and book.target(g,key)==place:return key
 for key in book.stories:
  if book.stories[key].start==place and book.pending(g,key).is_empty():return key
 return ""
func available(g,place):return local_story(g,place)!=""
func meet(g):
 from_home=false
 origin="site"
 id=local_story(g,g.venues.key_at(g.room))
 if id!="":arrive(g)
func open(g):
 origin=g.page
 id=book.active(g)
 if id=="":
  id=book.stories.keys().front()
  for key in book.stories:
   if book.count(g,key)<book.stories[key].routes.size():
    id=key
    break
 hub(g)

func close(g):
 stage.release()
 g.display(origin)
func back(g):
 if replay:open_shelf(g,book.code(id,branch))
 else:hub(g)
func current_route():return book.stories[id].routes[branch]
func hub(g):
 from_home=false
 replay=false
 mode="hub"
 var s=book.stories[id]
 stage.compose(g,s.start,int(s.who))
 g.display(HUB)
func depart(g):
 var place=g.Life.KEY.find(book.target(g,id))
 if place<0:return
 if not book.pending(g,id).is_empty() and book.state(g).get("current")!=id:
  book.state(g).current=id
  g.sim.save()
 if g.room==place:
  arrive(g)
  return
 stage.release()
 walking=place
 g.navigate(place)
func arrive(g):
 if g.venues.key_at(g.room)!=book.target(g,id):return
 replay=false
 var record=book.pending(g,id)
 if record.is_empty():
  branch=""
  mode="choice"
  mute_text=false
  cn=g.s.cn
  var s=book.stories[id]
  stage.compose(g,s.start,int(s.who))
  g.display(PAGE)
 else:
  branch=record.branch
  if book.state(g).get("current")!=id:
   book.state(g).current=id
   g.sim.save()
  if record.found:assemble(g)
  else:
   mode="table"
   stage.release()
   table.start(g,current_route(),from_table.bind(id,branch))
func from_table(g,ok,chapter,path):
 if mode!="table" or id!=chapter or branch!=path:return
 if ok and book.collect(g,id,branch):travel(g)
 else:hub(g)
func travel(g):
 mode="travel"
 var r=current_route()
 var found=book.pending(g,id).found
 stage.release()
 var place=book.target(g,id)
 stage.compose(g,place,int(r.to) if found else g.Life.KEY.find(place)+1,r.items[0] if found else "")
 g.display(PAGE)
func assemble(g):
 var r=current_route()
 mode="speak"
 chosen=[]
 tiles=range(r.say.size())
 tiles.shuffle()
 if tiles==range(r.say.size()):tiles.reverse()
 hidden=g.s.recall or replay
 clean=true
 mistake=false
 hint=false
 mute_text=false
 cn=g.s.cn
 stage.compose(g,r.end,int(r.to),r.items[0])
 g.display(PAGE)
func outcome(g):
 var key=book.code(id,branch)
 if replay:
  fresh=false
  book.rehearse(g,key,clean)
 else:
  var result=book.deliver(g,id,branch,clean)
  if result==null:
   hub(g)
   return
  fresh=result
 if mute_text:cn=false
 mute_text=false
 mode="result"
 var r=current_route()
 stage.compose(g,r.end,int(r.to),r.items[0],true)
 g.display(PAGE)
func home_shelf(g):
 from_home=true
 origin="site"
 id=book.stories.keys().front()
 open_shelf(g)
func open_shelf(g,key=""):
 stage.release()
 mode="shelf"
 shelf.open(g,book,key)
 g.display(CABINET)
func back_shelf(g):
 shelf.release()
 if from_home:
  from_home=false
  g.display("site")
 else:hub(g)
func draw_shelf(g):shelf.draw(g,book)
func shelf_command(g,op):
 var pair=shelf.command(g,book,op)
 if pair.is_empty():return
 id=pair[0]
 branch=pair[1]
 shelf.release()
 if op=="review":
  replay=true
  assemble(g)
 else:hub(g)

func hub_command(g,op):
 var ids=book.stories.keys()
 var active=ids.find(id)
 if op in ["browse:-1","browse:1"]:
  var pages=ceili(ids.size()/3.)
  var n=posmod(active/3+(1 if op=="browse:1" else -1),pages)
  id=ids[n*3]
  hub(g)
 elif op.begins_with("select:"):
  var key=op.trim_prefix("select:")
  if book.stories.has(key) and key!=id:
   id=key
   hub(g)
 elif op=="listen":g.speak(book.stories[id].intro[0])
 elif op=="shelf":open_shelf(g)
 elif op=="go":depart(g)

func command(g,op):
 var story=book.stories[id]
 if op=="listen":
  if mode=="choice":g.speak(story.intro[0])
  elif mode=="travel":g.speak("Let's go to "+g.sim.spoken_place(g.Life.KEY.find(book.target(g,id)))+".")
  elif mode=="speak":g.speak(current_route().ask[0])
  elif mode=="result":g.speak(current_route().reaction[0])
  return
 if op=="cn":
  cn=mute_text or not cn
  mute_text=false
  return
 if op=="audio" and mode in ["choice","speak"]:
  mute_text=not mute_text
  if mute_text:command(g,"listen")
  return
 match mode:
  "choice":
   var path=op.get_slice(":",1)
   if not story.routes.has(path):return
   if op.begins_with("hear:"):g.speak(story.routes[path].choice[0])
   elif op.begins_with("choose:") and book.choose(g,id,path):
    branch=path
    travel(g)
  "travel":
   if op=="go":depart(g)
   elif op=="hub":hub(g)
  "speak":edit(g,op)
  "result":
   if op=="mine":g.speak(" ".join(current_route().say))
   if op=="shelf":open_shelf(g,book.code(id,branch))
   if op=="hub" and replay:hub(g)
   if op=="town" and not replay:
    stage.release()
    g.display("site" if g.room>=0 else "")

func trim_wrong():
 for i in chosen.size():
  if chosen[i]!=i:
   chosen.resize(i)
   break
func edit(g,op):
 if hidden:
  if op=="show":
   hidden=false
   if g.focus>=0:g.focus=4
  return
 if op.begins_with("tile:"):
  var value=op.trim_prefix("tile:")
  if not value.is_valid_int():return
  var i=int(value)
  if i in tiles and i not in chosen:
   chosen.append(i)
   mistake=false
   hint=false
 elif op=="undo":
  if not chosen.is_empty():chosen.pop_back()
  mistake=false
  hint=false
 elif op=="hint":
  trim_wrong()
  if chosen.size()<tiles.size():
   clean=false
   hint=true
   mistake=false
 elif op=="submit" and chosen.size()==tiles.size():
  trim_wrong()
  if chosen.size()==tiles.size():outcome(g)
  else:
   clean=false
   hint=false
   mistake=true
 if g.focus>=0 and mode=="speak":
  # Close, listening mode, translation, and the prompt precede the available tiles.
  var remaining=tiles.size()-chosen.size()
  g.focus=6 if remaining==0 else clampi(g.focus,4,3+remaining)

func picture(g,person,place):
 g.card(g.rect(18,70,354,378),g.PAPER,17,2)
 stage.draw(g,25,77,340,327)
 g.txt(person+"    ·    "+g.Life.ZH[g.Life.KEY.find(place)],195,426,18,g.INK,1,317)

# Split naturally at spaces. The English prompt can use a full second line.
func english(g,line,x,y,width,size,color):
 if g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width:
  g.txt(line,x,y,size,color,0,width)
  return
 var split=0
 for i in line.length():
  if line[i]==" " and abs(i-line.length()/2)<abs(split-line.length()/2):split=i
 if split==0:
  g.txt(line,x,y,size,color,0,width)
  return
 g.txt(line.left(split),x,y-12,size,color,0,width)
 g.txt(line.substr(split+1),x,y+12,size,color,0,width)

func draw_hub(g):
 var story=book.stories[id]
 var ids=book.stories.keys()
 var n=ids.find(id)/3
 var pages=ceili(ids.size()/3.)
 var loc=g.Life.KEY.find(book.target(g,id))
 var s=book.pending(g,id)
 var cont=not s.is_empty()
 var tag="Continue to " if cont else "Go to "
 if g.room==loc:tag="Resume" if cont else "Start story"
 g.panel(902,466,"Maple Bay Stories","stories")
 g.button(583,12,242,46,"Keepsakes     %d / %d"%[book.count(g),book.routes.size()],HUB+"/shelf",g.MINT,"keyring",18)
 picture(g,g.Life.PEOPLE[int(story.who)],story.start)
 for i in mini(3,ids.size()-n*3):
  var index=n*3+i
  var key=ids[index]
  var chapter=book.stories[key]
  var active=id==key
  var y=70+i*87
  var opened=book.count(g,key)
  var total=chapter.routes.size()
  var progress="In progress" if not book.pending(g,key).is_empty() else ("Complete" if opened==total else "%d / %d"%[opened,total])
  g.button(388,y,494,78,"",HUB+"/select:"+key,g.NAVY if active else g.PAPER)
  g.card(g.rect(401,y+13,52,52),g.GOLD if active else g.PALE,13,0)
  g.txt("%02d"%(index+1),427,y+39,21,g.NAVY,1)
  g.txt(chapter.title,470,y+25,20,g.WHITE if active else g.INK,0,287)
  g.txt(chapter.en,470,y+54,16,g.MINT if active else g.SLATE,0,285)
  g.txt(progress,859,y+39,16,g.GOLD if active else g.TEAL,2,97)
 if pages>1:g.draw_page_buttons(388,337,494,HUB+"/browse",n,pages)
 g.button(388,393,494,55,tag+"   ·   "+g.Life.ZH[loc],HUB+"/go",g.GOLD,"compass",20)

func draw(g):
 var s=book.stories[id]
 var speaker=int(s.who)
 var loc=s.start
 if mode!="choice":
  var route=current_route()
  loc=book.target(g,id) if mode=="travel" else route.end
  speaker=int(route.to) if loc==route.end else g.Life.KEY.find(loc)+1
 g.panel(902,466,"","stories")
 g.txt(s.title+"    ·    "+("Recall" if replay else s.en),68,34,23,g.INK,0,510)
 picture(g,g.Life.PEOPLE[speaker],loc)
 if mode in ["choice","speak"]:
  g.button(595,12,116,45,"Show text" if mute_text else "Audio only",CMD+"audio",g.PAPER,"",16)
 if mode!="travel":g.button(720,12,105,45,"Hints "+("On" if cn and not mute_text else "Off"),CMD+"cn",g.MINT,"",16)
 match mode:
  "choice":draw_choice(g,s)
  "travel":draw_travel(g)
  "speak":draw_reply(g)
  "result":draw_result(g)

func bubble(g,line):
 g.card(g.rect(388,70,494,110),g.NAVY,17,2)
 if mute_text:g.txt("Tap the speaker to replay. Try a reply.",407,125,18,g.WHITE)
 else:
  english(g,line[0],406,111 if cn else 125,396,20,g.WHITE)
  if cn:g.txt(line[1],406,156,16,g.MINT,0,394)
 g.button(811,97,56,54,"",CMD+"listen",g.GOLD,"sound")

func draw_choice(g,s):
 bubble(g,s.intro)
 g.txt("What will you do? Each choice leads to a different ending.",392,211,17,g.TEAL,0,482)
 var i=0
 for key in s.routes:
  var line=s.routes[key].choice
  var y=238+i*109
  var done=not book.saved(g,book.code(id,key)).is_empty()
  g.button(388,y,426,98,"",CMD+"choose:"+key,g.MINT if done else g.PAPER)
  english(g,line[0],404,y+36,394,18,g.INK)
  g.txt((line[1] if cn and not mute_text else "Take this route")+("    ✓ Done" if done else ""),404,y+75,16,g.TEAL,0,392)
  g.button(825,y+18,57,60,"",CMD+"hear:"+key,g.PAPER,"sound")
  i+=1

func draw_travel(g):
 var r=current_route()
 var loc=g.Life.KEY.find(book.target(g,id))
 var found=book.pending(g,id).found
 g.card(g.rect(388,70,494,133),g.NAVY,18,2)
 g.txt("Next stop     3 / 3" if found else "Next stop     2 / 3",410,97,16,g.GOLD)
 g.txt(g.Life.ZH[loc],410,137,25,g.WHITE)
 g.txt("Let's go to "+g.sim.spoken_place(loc)+".",410,177,18,g.MINT,0,388)
 g.button(810,107,56,56,"",CMD+"listen",g.GOLD,"sound")
 g.card(g.rect(388,218,494,147),g.PAPER,16,2)
 g.txt("Bring the item to "+g.Life.PEOPLE[int(r.to)]+" and talk." if found else "Listen to the clerk's clue and find the item.",407,249,19,g.INK,0,448)
 for i in 3:
  var stop=[book.stories[id].start,r.find,r.end][i]
  var x=406+i*156
  var active=(i==2 if found else i==1)
  g.card(g.rect(x,282,143,60),g.GOLD if active else g.MINT if i<1+int(found) else g.PALE,12,0)
  g.txt(g.Life.ZH[g.Life.KEY.find(stop)],x+71,312,17,g.INK,1,130)
 g.button(388,383,169,64,"Resume later",CMD+"hub",g.PAPER)
 g.button(569,383,313,64,"Guide me",CMD+"go",g.GOLD,"compass",20)

func draw_reply(g):
 var r=current_route()
 bubble(g,r.ask)
 g.txt(r.zh if cn and not mute_text else "Say your answer, then put the sentence together.",391,205,17,g.TEAL,0,488)
 if hidden:
  g.card(g.rect(388,232,494,130),g.PAPER,17,2)
  g.txt("Say it yourself first",635,273,23,g.INK,1)
  g.txt("You can also pass the screen to your child to reply." if g.sim.has_child() else "Say your answer, then tap the words.",635,322,16,g.SLATE,1)
  g.button(388,388,494,59,"Show phrases",CMD+"show",g.GOLD)
  return
 var text=[]
 for j in chosen:text.append(r.say[j])
 var label=" ".join(text)
 g.card(g.rect(388,226,494,51),Color("ffdbcb") if mistake else g.PAPER,12,1)
 if label=="":label="Tap the phrases below to build your reply."
 if mistake:label="Check the order and continue from here." if chosen.is_empty() else label+"    …"
 g.txt(label,634,251,18,g.CORAL if mistake else g.INK,1,467)
 for j in tiles.size():
  var tile=tiles[j]
  var used=tile in chosen
  var color=g.PALE if used else (g.GOLD if hint and tile==chosen.size() else g.MINT)
  var x=388+j%2*251
  var w=494 if j==2 and tiles.size()==3 else 243
  var y=288+j/2*51
  g.button(x,y,w,45,"" if used else r.say[tile],"" if used else CMD+"tile:"+str(tile),color,"",17)
  if used:g.txt("✓ "+str(chosen.find(tile)+1),x+w*.5,y+22,16,g.SLATE,1)
 g.button(388,397,106,50,"Undo",CMD+"undo",g.PAPER,"",17)
 g.button(502,397,105,50,"Hint",CMD+"hint",g.PAPER,"",17)
 var ready=chosen.size()==tiles.size()
 g.button(615,397,267,50,"Say it" if ready else "Phrases left · %d"%(tiles.size()-chosen.size()),CMD+"submit" if ready else "",g.GOLD if ready else g.PALE,"",18)

func draw_result(g):
 var r=current_route()
 g.card(g.rect(388,70,494,119),g.PAPER,17,2)
 g.txt("ALEX",405,90,14,g.TEAL)
 english(g," ".join(r.say),405,124,395,18,g.INK)
 if cn:g.txt(r.zh,405,166,16,g.SLATE,0,392)
 g.button(811,102,55,53,"",CMD+"mine",g.MINT,"sound")
 g.card(g.rect(388,200,494,125),g.NAVY,17,2)
 g.txt(g.Life.PEOPLE[int(r.to)].to_upper(),405,222,14,g.GOLD)
 english(g,r.reaction[0],405,259,394,18,g.WHITE)
 if cn:g.txt(r.reaction[1],405,302,16,g.MINT,0,447)
 g.button(811,232,55,53,"",CMD+"listen",g.GOLD,"sound")
 var status="You got it without help!" if clean else "Practice complete. Come back anytime."
 if not replay:
  status="Keepsake saved    XP +20    "+g.Life.PEOPLE[int(r.to)]+" Bond +3" if fresh else "Story completed again."
 g.txt(status,635,358,17,g.TEAL,1,488)
 g.button(388,388,198,59,"Back to keepsakes" if replay else "Keepsakes",CMD+"shelf",g.MINT,"keyring",17)
 g.button(597,388,285,59,"Storybook" if replay else "Back to scene",CMD+"hub" if replay else CMD+"town",g.GOLD,"",19)
