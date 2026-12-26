extends RefCounted
const Book=preload("res://scripts/features/growth_book.gd")
const Look=preload("res://scripts/features/ruby_look.gd")
const PAGE="screen/growing"
const GUIDES=[
 ["Light the candle on the left.","Light · candle · left"],
 ["Light the one in the middle.","Light · middle"],
 ["Light the one on the right.","Light · right"],
 ["Make a wish and blow out the candles!","Wish · blow · candles"]]
const RIDDLES=[
 ["Which candle is closest to Dad?","Candle · closest"],
 ["Can you light the tallest candle?","Light · tallest · candle"],
 ["Light the candle closest to Ruby.","Light · candle · ruby"]]
const COLORS=[["red","Red"],["yellow","Yellow"],["purple","Purple"],["green","Green"],["blue","Blue"]]
var stage=preload("res://scripts/features/birthday_stage.gd").new()
var ui=preload("res://scripts/features/growing_ui.gd").new()
var origin=""
var mode=""
var year=4
var cn=true
var speech=[]
var n=0
var pieces=[]
var picked=[]
var wrong=-1
var hint=false
var clean=true
var hidden=false
var fresh=false
var memories=[]
var echo_index=0
var previous=4
var photo=false
var prompt=false

func register(v):
 v.growing=self
 v.add_screen("growing",paint,back,command)
 for place in ["home","inn"]:v.add_action(place,"growing","Ruby Grows Up",open,func(g):return g.sim.has_child())
func paint(g):ui.paint(g,self)
func tick(g,dt):
 if g.page==PAGE:stage.tick(g,dt)
func show(g,next):
 mode=next
 g.display(PAGE)
func open(g):
 origin=g.page
 if origin=="screen/ruby":
  var ruby=g.venues.people.ruby
  ruby.stage.release()
  ruby.ui.release()
 cn=g.s.cn
 album(g,Book.age(g.s))
func entry():return Book.chapter(year)
func episode():return entry().episodes[n]
func portrait(g):
 var actual=mini(year,Book.age(g.s))
 stage.compose(g,actual,Book.wish(g.s,actual),0,true)
 Look.pin(stage.ruby,Book.favorite(g.s,actual))
func album(g,age):
 year=age
 memories=Book.yesterday(g.s)
 photo=false
 portrait(g)
 show(g,"album")
func back(g):
 if photo:
  photo=false
  show(g,mode)
 elif mode=="album":
  stage.release()
  mode=""
  if origin=="screen/ruby":
   var ruby=g.venues.people.ruby
   if ruby.mode=="album":ruby.album(g)
   else:ruby.hub(g,ruby.index)
  else:g.display(origin)
 elif mode=="echo":album(g,previous)
 elif mode=="party":album(g,Book.age(g.s))
 else:album(g,year)
func clue(p):
 prompt=year==4
 if p.lit==3:return GUIDES[3]
 var i=stage.order[int(p.lit)]
 if year>=7 and (int(p.lit)+year)%3==0:return RIDDLES[i]
 if year>=6 and (int(p.lit)+year)%3==1:
  var color=COLORS[([3,1,4] if p.choice==1 else [0,1,2])[i]]
  return ["Can you light the %s candle?"%color[0],"Can you light the %s candle?"%color[1]]
 return GUIDES[i]
func begin(g):
 if not Book.ready(g.s):return
 if not Book.begin_party(g.sim):
  g.notice("Too late. Celebrate tomorrow.")
  return
 var p=Book.party(g.s)
 year=int(p.age)
 stage.compose(g,year,int(p.choice),int(p.lit))
 Look.pin(stage.ruby,Book.favorite(g.s) if p.choice<0 else entry().wishes[int(p.choice)].tag)
 speech=entry().opening if p.choice<0 else clue(p)
 show(g,"party")
 g.speak(speech[0])
func choose(g,i):
 if not Book.choose(g.sim,i):return
 stage.compose(g,year,i,0)
 Look.pin(stage.ruby,entry().wishes[i].tag)
 speech=clue(Book.party(g.s))
 show(g,"party")
 g.speak(entry().wishes[i].en)
func light(g,i):
 if not Book.light(g.sim,stage.order.find(i)):
  prompt=true
  if not speech.is_empty():g.speak(speech[0])
  return
 stage.add_flame()
 speech=clue(Book.party(g.s))
 show(g,"party")
 g.speak(speech[0])
func blow(g):
 if not Book.finish(g.sim):return
 stage.blow()
 g.refresh_ruby()
 var choice=Book.wish(g.s,year)
 speech=Book.birthday_reply(g.s,year)
 show(g,"celebrate")
 g.venues.emit_event(g,"birthday_celebrated",{"age":year,"wish":choice,"tag":entry().wishes[choice].tag})
 g.speak(speech[0])
func remember(g):
 var choice=Book.wish(g.s,year)
 if choice<0:return
 stage.compose(g,year,choice,3)
 Look.pin(stage.ruby,entry().wishes[choice].tag)
 speech=Book.birthday_reply(g.s,year)
 show(g,"memory")
 g.speak(speech[0])
func start(g,i):
 if i not in [0,1] or not Book.unlocked(g.s,year):return
 n=i
 fresh=not Book.lessons(g.s).has(Book.key(year,n))
 if fresh and g.s.time+Book.LESSON_TIME>1439:
  g.notice("Hear this story tomorrow.")
  return
 picked=[]
 pieces=range(episode().say.size())
 pieces.shuffle()
 if pieces==range(pieces.size()):pieces.reverse()
 hidden=g.s.recall
 wrong=-1
 hint=false
 clean=true
 speech=episode().ask
 if mode!="album":portrait(g)
 show(g,"story")
 g.speak(speech[0])
func piece(g,i):
 if hidden or i not in pieces or i in picked:return
 if episode().say[i]!=episode().say[picked.size()]:
  clean=false
  wrong=i
 else:
  picked.append(i)
  wrong=-1
 hint=false
 show(g,"story")
func answer():
 var out=[]
 for i in picked:out.append(episode().say[i])
 return out
func respond(g):
 if hidden or not Book.complete(g.sim,year,n,answer(),clean):return
 speech=Book.reply(g.s,episode())
 if fresh:
  g.refresh_ruby()
  g.venues.emit_event(g,"growth_story_completed",{"age":year,"story":n,"tag":episode().tag,"clean":clean})
 show(g,"reply")
 g.speak(speech[0])
func echo(g,index):
 if index<0 or index>=memories.size():return
 if mode!="echo":previous=year
 echo_index=index
 var fields=memories[index].split("-")
 year=int(fields[0])
 n=int(fields[1])
 portrait(g)
 speech=episode().tomorrow
 show(g,"echo")
 g.speak(speech[0])

func command(g,op):
 if op=="photo" and mode in ["celebrate","memory"]:
  photo=not photo
  show(g,mode)
  return
 if photo:return
 if op=="cn":
  cn=not cn
  return
 if op=="listen" and mode not in ["album","stats"]:
  g.speak(speech[0])
  return
 var cmd=op.get_slice(":",0)
 var field=op.get_slice(":",1)
 var i=int(field) if field.is_valid_int() else -1
 match mode:
  "album":
   if cmd=="year" and i>=4 and i<=12:album(g,i)
   elif op=="begin":begin(g)
   elif op=="stats":show(g,"stats")
   elif op=="memory":remember(g)
   elif op=="echo":echo(g,0)
   elif cmd=="story":start(g,i)
  "party":
   if cmd=="sample" and i in [0,1]:g.speak(entry().wishes[i].en)
   elif cmd=="choose" and i in [0,1]:choose(g,i)
   elif cmd=="light" and i in [0,1,2]:light(g,i)
   elif op=="blow":blow(g)
  "celebrate","memory":
   if op=="wish":g.speak(entry().wishes[Book.wish(g.s,year)].en)
   elif op=="opening":g.speak(entry().opening[0])
   elif op=="story":start(g,Book.wish(g.s,year))
  "echo":
   if op=="next":echo(g,echo_index+1)
   elif op=="answer":g.speak(" ".join(episode().say))
  "story":
   if op=="reveal":
    hidden=false
    show(g,"story")
   elif cmd=="piece":piece(g,i)
   elif op=="undo" and not picked.is_empty():
    picked.pop_back()
    wrong=-1
    hint=false
    show(g,"story")
   elif op=="hint" and not hidden and picked.size()<pieces.size():
    clean=false
    hint=true
    wrong=-1
    g.speak(episode().say[picked.size()])
   elif op=="answer" and picked.size()==pieces.size():g.speak(" ".join(episode().say))
   elif op=="respond":respond(g)
  "reply":
   if op=="answer":g.speak(" ".join(episode().say))
   elif op=="again":start(g,n)
   elif op=="other":start(g,1-n)
