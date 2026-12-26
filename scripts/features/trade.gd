extends RefCounted

const Phrases=preload("res://scripts/features/trade_phrases.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const Parser=preload("res://scripts/features/trade_parser.gd")
const Coach=preload("res://scripts/features/trade_coach.gd")
const English=preload("res://scripts/features/trade_english.gd")
const Directory=preload("res://scripts/features/trade_directory.gd")
const Practice=preload("res://scripts/features/trade_drill_ui.gd")
const Art=preload("res://scripts/features/trade_art.gd")
const C="screen/learning/"

var coast_origin=false
var shopping=false
var return_to_card=false
var suggested=""
var queue=[]
var cursor=0
var row={}
var npc=-1
var choices=[]
var wrong=-1
var hinted=false
var spoken=false
var assisted=false
var due_day=0
var example=0
var score=0
var due_count=0
var roster={}

func _init():
 for i in Phrases.ROWS:
  for entry in Phrases.ROWS[i]:roster[entry.id]=[i,entry]

func shop_name():return Catalog.MENU[npc][0]
func directory_title(g):return "Shop with Ruby" if g.sim.with_ruby() else "Explore town"
func practice_title(g):return "Ruby's Wish" if g.sim.with_ruby() else "Shopping List"

func open(g,f,coast=false):
 coast_origin=coast
 shopping=false
 return_to_card=false
 f.cn=g.s.cn
 if coast:
  f.origin=g.page
  f.jumped=false
  f.suspended={}
 directory(g,f)

func directory(g,f):
 f.show(g,"shops")
 if coast_origin and not g.venues.coast.active:
  g.venues.coast.open(g)
  f.show(g,"shops")

func paint(g,f):
 if f.mode not in ["shops","drill","encouraged","round_done"]:return false
 if coast_origin and g.venues.coast.active:
  g.ui.draw_texture_rect(g.venues.coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 if f.mode=="shops":Directory.draw(g,f)
 elif f.mode=="round_done":_summary(g)
 else:Practice.draw(g,f)
 return true

func _summary(g):
 g.panel(594,302,directory_title(g),"ruby" if g.sim.with_ruby() else "planner")
 Art.draw(g.ui,15,g.origin+Vector2(92,154),56.)
 g.txt("Unaided  %d / %d"%[score,queue.size()],181,104,25,g.TEAL)
 g.txt("Try %d lines again this round."%(queue.size()-score) if score<queue.size() else "All correct! Try saying them at the shop.",182,150,18)
 g.txt("Learned %d / %d    ·    Due today %d"%[Coach.stats(g.s).learned,roster.size(),due_count],182,188,16,g.SLATE)
 g.button(24,230,262,49,"Shop",C+"shops",g.PAPER)
 g.button(296,230,274,49,"Review tricky lines" if due_count else "Another round",C+"drill",g.GOLD)

func visit(g,f,i):
 if i not in Catalog.SHOPS:return
 f.close_input()
 f.voice.cancel()
 f.stage.release()
 if coast_origin:g.venues.coast.close(g)
 if g.room!=i:g.enter(i)
 # Same room and actions as walking in from the town. No wallet change on entry.
 shopping=true
 f.begin_chat(g,i)
 if not f.chat.coached():f.chat.menu(g,false)

func back(g,f):
 if f.mode in ["drill","encouraged","round_done"]:
  directory(g,f)
  return true
 if f.mode=="shops":
  if coast_origin:
   coast_origin=false
   f.leave(g)
  else:f.hub(g)
  return true
 if f.mode=="chat" and not f.chat.order.is_empty():
  f.chat.settle(g,false)
  f.make_input(g)
  return true
 if f.mode=="chat" and shopping:
  shopping=false
  f.voice.cancel()
  f.close_input()
  f.stage.release()
  if coast_origin:
   g.leave_room()
  elif g.room>=0:
   f.origin="site"
   f.place=g.room
  directory(g,f)
  if return_to_card:
   return_to_card=false
   due_day=Coach.info(g.s,row.id).due
   f.show(g,"encouraged")
  return true
 return false

func _start(g,f):
 queue=Coach.plan(g.s,5)
 if queue.is_empty():
  # Even when nothing is due, allow an optional practice round.
  queue=roster.keys()
  queue.shuffle()
  queue=queue.slice(0,5)
 cursor=0
 score=0
 _question(g,f)

func _question(g,f):
 var pair=roster[queue[cursor]]
 npc=pair[0]
 row=Phrases.for_trip(pair[1],g.sim.with_ruby())
 choices=[row.say,row.other,row.other2]
 choices.shuffle()
 assisted=false
 hinted=false
 wrong=-1
 f.show(g,"drill")
 g.speak(row.cue)

func _miss(g,f):
 if not assisted:
  due_day=Coach.mark(g.sim,row.id,false)
  g.sim.save()
 assisted=true
 f.message="Listen again for the items and quantities Ruby wants." if g.sim.with_ruby() else "Listen for the items and quantities on the list."

func _finish(g,f):
 if f.mode!="drill":return
 if not assisted:
  score+=1
  due_day=Coach.mark(g.sim,row.id,true)
 # Only the vetted learning card is saved. The player's raw speech is transient.
 f.earn(g,"shop-"+row.id,row.say,row.zh)
 g.sim.save()
 f.show(g,"encouraged")
 g.speak(row.say)

func spoken_answer(g,f,text):
 if f.mode!="drill" or not spoken:return
 if matches(npc,row,text):
  _finish(g,f)
 else:_miss(g,f)

static func matches(i,card,text):
 # Explicit paraphrases can include a family occasion. A free order must
 # otherwise identify the same quantity, item and every cafe preference.
 for phr in [card.say]+card.variants:
  if English.equivalent(phr,text):return true
 if text==card.other or text==card.other2:return false
 var said=Parser.parse(i,text)
 if said.kind!="buy":return false
 var ref=Parser.parse(i,card.say)
 var goal=Catalog.quote(i,ref)
 return ref.kind=="buy" and not goal.is_empty() and Catalog.quote(i,said)==goal

func paid(g,i,text,receipt):
 # A final "I'll take them" or "Iced, please" only makes sense in context.
 # Compare every field of the confirmed order, never just the product name.
 var target={}
 for entry in Phrases.ROWS.get(i,[]):
  var item=Phrases.for_trip(entry,g.sim.with_ruby())
  if Catalog.quote(i,Parser.parse(i,item.say))!=receipt:continue
  # Prefer the precise wording when two cards describe the same purchase.
  if ([item.say]+item.variants).any(func(phrase):return English.equivalent(phrase,text)):
   target=item
   break
  if target.is_empty() and i in g.venues.learning.Progress.SHOPS:target=item
 if target.is_empty():return
 Coach.mark(g.sim,target.id,true)
 g.venues.learning.earn(g,"shop-"+target.id,target.say,target.zh)

func command(g,f,op):
 if f.mode=="hub" and op=="shops":
  open(g,f)
  return true
 if f.mode=="shops":
  if op=="exit_trade":back(g,f)
  elif op=="drill":_start(g,f)
  elif op.begins_with("shop:") and op.substr(5).is_valid_int():visit(g,f,int(op.substr(5)))
  return true
 if f.mode=="round_done":
  if op=="drill":_start(g,f)
  elif op=="shops":directory(g,f)
  return true
 if f.mode in ["drill","encouraged"]:
  if op=="listen":g.speak(row.cue)
  elif op=="cn":f.cn=not f.cn
  elif f.mode=="encouraged":
   if op=="in_store":
    return_to_card=true
    visit(g,f,npc)
    suggested=row.say
    if f.chat.coached():f.chat.help_at(3)
    f.input.text=suggested
    f.chat.status="Example added. Edit it before sending."
   elif op=="model":g.speak(row.say)
   elif op=="continue":
    cursor+=1
    if cursor<queue.size():_question(g,f)
    else:
     due_count=Coach.stats(g.s).due
     f.show(g,"round_done")
  elif op=="method":
   spoken=not spoken
   f.show(g,"drill")
  elif op=="hint":
   _miss(g,f)
   hinted=true
   g.speak(row.say)
  elif op in ["send","mic"] and spoken:return false
  elif op in ["decide:0","decide:1","decide:2"] and not spoken:
   var i=int(op.right(1))
   if choices[i]==row.say:_finish(g,f)
   else:
    wrong=i
    _miss(g,f)
  return true
 if f.mode!="chat" or f.chat.npc not in Catalog.SHOPS:return false
 var c=f.chat
 if c.coached() and c.order.is_empty() and f.voice.pending=="":
  match op:
   "cn":
    c.help_at(1 if c.help_level==0 else 0)
    return true
   "keywords":
    f.message=""
    c.help_at(0 if c.help_level==2 else 2)
    return true
   "hear_sample":
    if c.help_level==3 and suggested!="":g.speak(suggested)
    return true
   "example":
    f.message=""
    if is_instance_valid(f.input):c.help_at(3)
 if op=="revise" and not c.order.is_empty() and f.voice.pending=="":
  c.revise(g)
  if c.order.is_empty():f.make_input(g)
  return true
 if op=="photos" and c.npc==0 and g.room==0 and c.order.is_empty() and f.voice.pending=="":
  g.venues.cafe.menu.preview(g,f)
  return true
 if op=="menu" and c.order.is_empty() and f.voice.pending=="":
  suggested=""
  f.message=""
  c.menu(g,true)
  return true
 if op=="arrive" and not c.order.is_empty() and g.room!=c.npc:
  # Reading a quote elsewhere is free. An explicit visit always needs a
  # separate confirmation afterwards, even when the item was already picked.
  f.voice.cancel()
  g.enter(c.npc)
  f.origin="site"
  f.jumped=true
  f.show(g,"chat")
  return true
 if op=="example" and c.order.is_empty() and f.voice.pending=="" and is_instance_valid(f.input):
  if not c.suggestions.is_empty():
   suggested=c.suggestions[c.sample_index]
   f.input.text=suggested
   c.sample_index=(c.sample_index+1)%c.suggestions.size()
   return true
  var rows=Phrases.ROWS[c.npc]
  f.input.text=c.sample(g) if example==0 else Phrases.for_trip(rows[example-1],g.sim.with_ruby()).say
  suggested=f.input.text
  example=(example+1)%(rows.size()+1)
  return true
 return false
