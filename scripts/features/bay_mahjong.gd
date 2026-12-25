extends RefCounted

const Rules=preload("res://scripts/features/bay_mahjong_rules.gd")
const UI=preload("res://scripts/features/bay_mahjong_ui.gd")
const C="screen/bay_games/mj:"
const NAMES=["你","南家","西家","北家"]
const CALLS={"chi":"吃","pon":"碰","kan":"杠","hidden":"暗杠","add":"加杠","win":"胡"}
const PRIORITY={"win":3,"kan":2,"pon":2,"chi":1}

var hands=[]
var melds=[]
var rivers=[]
var wall=[]
var turn=0
var phase="idle"
var selected=-1
var drawn=-1
var last=-1
var source=-1
var options=[]
var pending={}
var can_win=false
var hint=""
var message=""
var delay=0.
var fast=false
var result=""
var winner=-1

func start():
 hands=[[],[],[],[]]
 melds=[[],[],[],[]]
 rivers=[[],[],[],[]]
 wall=[]
 for i in 136:wall.append(i%34)
 wall.shuffle()
 for i in 13:
  for p in 4:hands[p].append(wall.pop_back())
 for hand in hands:hand.sort()
 last=-1
 source=-1
 winner=-1
 result=""
 message="你坐东家，先出牌"
 _take(0)

func draw(g):UI.draw(g,self)
func outcome():return result
func summary():return message if result!="" else ""

func _clear():
 selected=-1
 drawn=-1
 options=[]
 pending={}
 can_win=false
 hint=""

func _take(p,supplement=false):
 if wall.is_empty():
  _clear()
  phase="end"
  result="draw"
  message="牌墙摸完，本局流局"
  return
 var t=wall.pop_front() if supplement else wall.pop_back()
 hands[p].append(t)
 _play(p,t)

func _play(p,t=-1):
 _clear()
 turn=p
 drawn=t
 phase="play"
 delay=.49
 if t>=0:
  can_win=Rules.winning(hands[p],melds[p].size())!=""
  if not wall.is_empty():options=Rules.kongs(hands[p],melds[p])

func _discard(index):
 source=turn
 last=hands[turn].pop_at(index)
 hands[turn].sort()
 rivers[turn].append(last)
 _clear()
 phase="discard"
 delay=.46
 message=NAMES[turn]+"打出"+Rules.label(last)

func _win(p,from_seat):
 var self_draw=from_seat<0
 var tile=drawn if self_draw else rivers[from_seat].pop_back()
 if not self_draw:hands[p].append(tile)
 var style=Rules.winning(hands[p],melds[p].size())
 message=NAMES[p]+"自摸"+Rules.label(tile) if self_draw else NAMES[from_seat]+"点炮，"+NAMES[p]+"胡"+Rules.label(tile)
 if style!="胡牌":message+=" · "+style
 _clear()
 winner=p
 phase="end"
 result="win" if p==0 else "loss"

# One winner. Within a priority class, the next player clockwise has first
# refusal. A player declining a claim must not cancel another seat's claim.
func _priority(p,op):
 return 4*PRIORITY[op.kind]-posmod(p-source,4)

func _react():
 var score=0
 var mine=[]
 for offset in range(1,4):
  var p=(source+offset)%4
  var legal=Rules.choices(hands[p],melds[p].size(),last,offset==1,not wall.is_empty())
  if p==0:
   mine=legal
   continue
  var op=Rules.ai_claim(legal,hands[p],melds[p].size(),last)
  if not op.is_empty() and _priority(p,op)>score:
   pending=op
   pending.who=p
   score=_priority(p,op)
 for op in mine:
  if _priority(0,op)>score:
   op.who=0
   options.append(op)
 if options.is_empty():
  _claim(pending)
  return
 phase="claim"
 var advice=Rules.ai_claim(options,hands[0],melds[0].size(),last)
 hint="建议"+("过" if advice.is_empty() else CALLS[advice.kind])
 if advice.get("kind")=="chi":hint+=" %d%d%d"%[advice.tiles[0]%9+1,advice.tiles[1]%9+1,advice.tiles[2]%9+1]

func _claim(op):
 if op.is_empty():
  _take((source+1)%4)
  return
 var p=op.who
 if op.kind=="win":
  _win(p,source)
  return
 rivers[source].pop_back()
 hands[p]=Rules.after_claim(hands[p],op.tiles,last)
 melds[p].append({"kind":op.kind,"tiles":op.tiles,"source":source})
 message=NAMES[p]+CALLS[op.kind]+"了"+Rules.label(last)
 source=-1
 last=-1
 if op.kind=="kan":_take(p,true)
 else:_play(p)

func _kong(op):
 var t=op.tile
 hands[turn].erase(t)
 if op.kind=="add":
  var m=melds[turn][op.index]
  m.kind="add"
  m.tiles.append(t)
 else:
  for i in 3:hands[turn].erase(t)
  melds[turn].append({"kind":"hidden","tiles":[t,t,t,t],"source":turn})
 hands[turn].sort()
 message=NAMES[turn]+CALLS[op.kind]+Rules.label(t)
 _take(turn,true)

func visible(p):
 var n=Rules.counts(hands[p])
 for seat in 4:
  for t in rivers[seat]:n[t]+=1
  for m in melds[seat]:
   for t in m.tiles:n[t]+=1
 return n

func suggestion(p):
 return Rules.best_discard(hands[p],melds[p].size(),visible(p))

func _select(i,advice={}):
 selected=i
 var left=hands[0].duplicate()
 var t=left.pop_at(i)
 var seen=visible(0)
 var waits=advice.get("waits",[])
 if advice.is_empty():waits=Rules.waits(left,melds[0].size(),seen)
 hint=("建议打" if not advice.is_empty() else "已选")+Rules.label(t)
 if not waits.is_empty():
  var copies=0
  var names=[]
  for u in waits:
   copies+=4-seen[u]
   if names.size()<4:names.append(Rules.label(u))
  hint+="  ·  听"+("、".join(names) if waits.size()<=4 else "%d 种牌"%waits.size())+"，未见 %d 张"%copies
 elif not advice.is_empty():
  hint+="  ·  还差 %d 步听牌"%advice.distance if advice.distance>0 else "  ·  所听的牌已出完"

func command(op:String):
 if phase in ["idle","end"]:return
 if op=="speed":
  fast=not fast
  return
 if phase=="claim":
  if op=="pass":_claim(pending)
  elif op=="win" and options[0].kind=="win":_claim(options[0])
  elif op.begins_with("claim:") and op.substr(6).is_valid_int():
   var i=int(op.substr(6))
   if i>=0 and i<options.size():_claim(options[i])
  return
 if phase!="play" or turn!=0:return
 if op=="win" and can_win:_win(0,-1)
 elif op=="hint":
  if can_win:hint="可以自摸，点「自摸」胡牌"
  else:
   var advice=suggestion(0)
   _select(advice.index,advice)
 elif op=="discard" and selected>=0:_discard(selected)
 elif op.begins_with("tile:") and op.substr(5).is_valid_int():
  var i=int(op.substr(5))
  if i<0 or i>=hands[0].size():return
  if selected==i:_discard(i)
  else:_select(i)
 elif op.begins_with("kong:") and op.substr(5).is_valid_int():
  var i=int(op.substr(5))
  if i>=0 and i<options.size():_kong(options[i])

func tick(dt):
 if phase!="discard" and (phase!="play" or turn==0):return
 delay-=dt*(3 if fast else 1)
 if delay>0:return
 if phase=="discard":_react()
 elif can_win:_win(turn,-1)
 elif not options.is_empty():_kong(options[0])
 else:_discard(suggestion(turn).index)
