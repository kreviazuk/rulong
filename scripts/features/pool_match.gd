extends RefCounted

# Neighbourhood eight-ball. Resolve one shot only after the whole table rests.
# A player must be on the black BEFORE striking, even on a combination shot.
const Table=preload("res://scripts/features/pool_table.gd")
const AI=preload("res://scripts/features/pool_ai.gd")
const NOTES={
 "break":"Your break.",
 "rolling":"Balls in motion.",
 "placed":"Cue ball in position.",
 "rerack":"Eight on the break. Break again.",
 "scratch":"Scratch. Ball in hand.",
 "miss":"No contact. Ball in hand.",
 "wrong":"Wrong ball first. Ball in hand.",
 "no_rail":"No rail or pocket. Ball in hand.",
 "switch":"Change of turn.",
 "assigned":"Groups set. Shoot again.",
 "continue":"Nice shot! Shoot again.",
 "black":"The eight is in. Game over!",
 "early_black":"The eight went in too soon.",
 "foul_black":"Foul on the eight."}

var table=Table.new()
var turn=0
var groups=[0,0]
var winner=-1
var hand=false
var shots=0
var previous_games=0
var level=0
var reason="break"
var status=NOTES.break
var opening=true
var _targets=[]

func _init(difficulty=0,played=0):
 previous_games=played
 level=clampi(difficulty,0,2)

func _note(code):
 reason=code
 status=NOTES[code]

func legal_targets():
 if winner>=0:return []
 if table.moving:return _targets.duplicate()
 var targets=[]
 for i in range(1,16):
  if i==8 or table.sunk[i]:continue
  if groups[turn]==0 or groups[turn]==_group(i):targets.append(i)
 if targets.is_empty():targets.append(8)
 return targets

func _group(i):return 1 if i<8 else 2

func place(p):
 if winner>=0 or not hand or table.moving or not table.place(p):return false
 hand=false
 _note("placed")
 return true

func shoot(dir,power):
 if winner>=0 or hand or table.moving:return false
 var targets=legal_targets()
 if not table.shoot(dir,power):return false
 _targets=targets
 shots+=1
 _note("rolling")
 return true

func tick(dt):
 if not table.moving:return
 table.tick(dt)
 if not table.moving:_settle()

func _foul():
 if 0 in table.potted:return "scratch"
 if table.first<1:return "miss"
 if table.first not in _targets:return "wrong"
 if table.potted.is_empty() and not table.rail:return "no_rail"
 return ""

func _settle():
 var foul=_foul()
 if 8 in table.potted:
  if opening:
   if foul!="":turn=1-turn
   table.rack()
   _note("rerack")
   return
  var result="black"
  if 8 not in _targets:result="early_black"
  elif foul!="":result="foul_black"
  winner=turn if result=="black" else 1-turn
  _note(result)
  return

 var was_break=opening
 opening=false
 if foul!="":
  turn=1-turn
  hand=true
  _note(foul)
  return
 # The break never chooses groups. A foul never awards a group either.
 if not was_break and groups[turn]==0 and not table.potted.is_empty():
  groups[turn]=_group(table.potted[0])
  groups[1-turn]=3-groups[turn]
  _note("assigned")
  return
 for i in table.potted:
  if i in _targets:
   _note("continue")
   return
 turn=1-turn
 _note("switch")

func free_position():
 return AI.placement(table,legal_targets())

# No automatic strokes. The controller can show the same planned shot before
# executing it. Repeated previews don't consume gameplay random numbers.
func ai_shot(skill=level):
 if winner>=0 or hand or table.moving:return {}
 return AI.shot(table,legal_targets(),opening,skill,shots,previous_games)
