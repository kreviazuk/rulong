extends "res://scripts/features/street_dialogue.gd"

const Book=preload("res://scripts/features/coast_night.gd")
const Lines=Book.Lines
const Menu=preload("res://scripts/features/coast_night_ui.gd")
var active=-1
var waiting=-1
var scene_index=-1
var answer=-1
var fresh=false
var memory=false

func open(g,c):
 if not g.sim.is_solo():return
 waiting=-1
 c.show(g,"night")

func near(c):
 if active<0:return false
 var scene=Lines.ROWS[active]
 var walker=c.neighbors.paths.get(scene.who)
 return walker!=null and walker.pos.distance_squared_to(c.point)<7.84 and c.point.distance_squared_to(c.stage.district.door(scene.place))<49.

func _here(g,c,i):
 return i>=0 and i==Book.current(g.s.time) and (g.nearest()==Lines.ROWS[i].place or (active==i and near(c)))

func cancel(g,c):
 if waiting>=0:waiting=-1
 else:c.menu(g)

func plan(g,c,op):
 if not g.sim.is_solo():return
 var now=Book.current(g.s.time)
 if waiting>=0:
  if op=="cancel_wait":waiting=-1
  elif op=="confirm_wait" and waiting>now:
   var start=Lines.ROWS[waiting].from_min
   waiting=-1
   # The confirmation advances only today's clock. No purchases or sleep.
   g.sim.advance(start-g.s.time)
   g.sim.save()
   c.preview=-1
   c.sync_light(g)
   g.venues.update_clock(g)
   c.neighbors.update(g,c,0.)
   go(g,c)
  return
 if op=="table" and now>=0:
  c.guide.start(g,c,11)
  return
 if op=="go_night" and now>=0:
  go(g,c)
  return
 var key=op.get_slice(":",0)
 var arg=op.get_slice(":",1)
 if not arg.is_valid_int():return
 var i=int(arg)
 if i<0 or i>=Lines.ROWS.size():return
 if key=="wait_night" and i>now:waiting=i
 elif key=="memory" and Book.read(g.s).has(Lines.ROWS[i].id):_begin(g,c,i,true)

func go(g,c):
 var i=Book.current(g.s.time)
 if i<0:return
 if _here(g,c,i):meet(g,c,i)
 else:c.guide.start(g,c,Lines.ROWS[i].place,false,"night:"+str(i))

func meet(g,c,i):
 if not g.sim.is_solo() or not c.active or g.page!=c.PAGE:return
 if not _here(g,c,i):
  open(g,c)
  g.notice("The shift has changed. See who's outside now.")
  return
 c.guide.clear()
 c.show(g,"walk")
 _begin(g,c,i,false)

func _begin(g,c,i,recall):
 var f=g.venues.learning
 f.origin=c.PAGE
 f.suspended={}
 f.cn=g.s.cn
 scene_index=i
 speaking=true
 memory=recall
 fresh=false
 var row=Lines.ROWS[i]
 if recall:
  _response(g,f,int(Book.read(g.s)[row.id].pick))
 else:
  line=row
  present(g,f,row.who,row.place,false,"Up All Night    ·    "+row.title,"What would you say to "+g.Life.PEOPLE[row.who]+"?")

func _match_reply(text):return Lines.match_reply(scene_index,text)

func _choose(g,f,index):
 if memory or g.time<block_until or f.voice.pending!="" or not line.has("options"):return
 if index not in [0,1] or not _here(g,g.venues.coast,scene_index):return
 fresh=Book.finish(g,scene_index,index,speaking and not helped)
 _response(g,f,index)

func _response(g,f,index):
 var row=Lines.ROWS[scene_index]
 answer=index
 var option=row.options[index]
 line={"en":option.reply,"zh":option.translation}
 present(g,f,row.who,row.place,true,"Up All Night    ·    "+row.title,"")

func _result_command(g,f,op):
 var row=Lines.ROWS[scene_index]
 match op:
  "question":g.speak(row.en)
  "phrase":g.speak(row.options[answer].en)
  "planner":
   close(g,f)
   open(g,g.venues.coast)
  _:super._result_command(g,f,op)

func _ending(g,_f):
 var row=Lines.ROWS[scene_index]
 var option=row.options[answer]
 var kept=Book.read(g.s)
 var count=kept.size()
 var note="Memory from Day %d"%int(kept[row.id].day) if memory else "Practice again  ·  Your first choice stays"
 if fresh:note=("On your own" if kept[row.id].solo else "With a hint")+"    ·    Bond +2"
 g.txt(note,245,213,19,g.TEAL,0,630)
 var tip="All four tasks complete! Check the table by the diner." if count==4 else "Night table  %d / 4    ·    Come back at another hour to help."%count
 g.txt(tip,245,246,17,g.SLATE,0,645)
 g.button(22,277,177,89,"Hear question",C+"question",g.MINT,"sound",17)
 g.card(g.rect(211,277,693,89),g.PAPER,13,2)
 g.pic("sound",244,322,29)
 g.txt(option.en,273,304,21,g.INK,0,606)
 g.txt(option.zh,273,342,17,g.TEAL,0,606)
 g.hit(g.rect(211,277,693,89),C+"phrase")
 if memory:
  g.button(22,388,882,55,"Journal",C+"done",g.TEAL)
 else:
  g.button(22,388,424,55,"Night Journal",C+"planner",g.GOLD,"book")
  g.button(457,388,447,55,"Keep walking",C+"done",g.TEAL)
