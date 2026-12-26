extends RefCounted

# Each diagram is one attempt, using the same cloth and pocket numbering
# as a regular eight-ball game. Never write these practice racks to disk.
const Table=preload("res://scripts/features/pool_table.gd")
const TARGETS=[1,3,8]
const POCKETS=[2,3,5]
const LAYOUTS=[
 {0:Vector2(644,274),1:Vector2(736,204),4:Vector2(225,160),10:Vector2(355,368),14:Vector2(860,386)},
 {0:Vector2(299,221),3:Vector2(170,258),6:Vector2(531,354),9:Vector2(701,145),12:Vector2(839,341)},
 {0:Vector2(660,186),8:Vector2(680,102),2:Vector2(206,360),5:Vector2(327,108),11:Vector2(494,293),15:Vector2(815,349)}]
const CALLS=[
 ["Pot the one in the top right corner.","Pot · top · corner"],
 ["Cut the three into the bottom left corner.","Cut · three · corner"],
 ["Bank the eight off the top rail into the bottom right corner.","Bank · eight · corner"]]
const HINTS=[
 ["Aim straight at the center of the one.","Aim · straight · center"],
 ["Clip the upper right side of the three.","Clip · upper · three"],
 ["Send the eight up and right. Let it bounce once.","Send · eight · once"]]
const NOTES={
 "rolling":["Watch where the cue ball stops.","Watch · cue · stops"],
 "scratch":["The cue ball went in. Try a softer stroke.","Cue · ball · stroke"],
 "wrong":["You hit a different ball first.","Hit · different · first"],
 "miss":["The ball stayed out. Try a new angle or more power.","Ball · stayed · power"],
 "pocket":["Right ball, wrong pocket.","Right · ball · pocket"],
 "rail":["The eight needs one bounce off the top rail.","Eight · needs · rail"],
 "win":["Right on the money!","Right on the money!"]}

var table=Table.new()
var level=0
var target
var pocket
var instruction
var hint
var start_dir
var start_power
var turn=0
var hand=false
var opening=false
var winner=-1
var shots=0
var reason="ready"

func _init(index):
 level=clampi(index,0,LAYOUTS.size()-1)
 target=TARGETS[level]
 pocket=POCKETS[level]
 instruction=CALLS[level]
 hint=HINTS[level]
 table.sunk.fill(true)
 for id in LAYOUTS[level]:
  table.pos[id]=LAYOUTS[level][id]
  table.sunk[id]=false
 start_dir=table.pos[0].direction_to(table.pos[target]).rotated(.08 if level==0 else 0.)
 start_power=.5

func legal_targets():
 return [target] if winner<0 else []

func note():
 return instruction if reason=="ready" else NOTES[reason]

func recommended():
 var point=table.pos[target]
 var margin=Vector2.ONE*Table.R
 var aim=Table.POCKETS[pocket].clamp(margin,Table.SIZE-margin)
 if level==2:
  # Mirror the pocket across the upper cushion at y=R. The normal
  # component loses speed on impact, so stretch the reflected distance.
  aim.y=Table.R-(aim.y-Table.R)/Table.CUSHION
 var ghost=point-point.direction_to(aim)*(2.*Table.R)
 return {"dir":table.pos[0].direction_to(ghost),"power":[.45,.61,.59][level]}

func shoot(dir,power):
 if shots>0 or not table.shoot(dir,power):return false
 shots=1
 reason="rolling"
 return true

func tick(dt):
 if not table.moving:return
 table.tick(dt)
 if table.moving:return
 reason=_result()
 winner=0 if reason=="win" else 1

func _result():
 if table.sunk[0]:return "scratch"
 if table.first<0:return "miss"
 if table.first!=target:return "wrong"
 if not table.sunk[target]:return "miss"
 # A sunk ball stays where it first crossed the pocket lip.
 if table.pos[target].distance_to(Table.POCKETS[pocket])>Table.POCKET_R+.1:return "pocket"
 if level==2:
  var contacts=[]
  for hit in table.rails:
   if hit[0]==target:contacts.append(hit[1])
  if contacts!=[Vector2.UP]:return "rail"
 return "win"
