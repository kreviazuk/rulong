extends RefCounted
# Screen owner handles invitations, rewards and navigation. A round is local
# until both third darts have landed.
const Art=preload("res://scripts/features/dart_art.gd")
const SECTORS=[20,1,18,4,13,6,10,15,2,17,3,19,7,16,8,11,14,9,12,5]
const SIZE=Vector2(926,466)
const PAD=Rect2(530,236,376,211)
const AIR_TIME=.28
const HOLD=.39
enum {READY,PLAYER,AIM_RIVAL,RIVAL,DONE}

var finished:bool=false
var score:int=0
var rival_score:int=0
var throws:Array[int]=[]
var rival_throws:Array[int]=[]
var rival:String
var skill:int
var art=Art.new(SECTORS)
var rng=RandomNumberGenerator.new()
var phase=READY
var clock=0.
var pointer=-1
var start=Vector2.ZERO
var delta=Vector2.ZERO
var target=Vector2.ZERO
var hits=[]
var labels=["",""]

func reset(opponent_name:String,level:int):
 rival=opponent_name
 skill=clampi(level,0,2)
 score=0
 rival_score=0
 throws.clear()
 rival_throws.clear()
 hits.clear()
 labels=["",""]
 finished=false
 phase=READY
 clock=0.
 pointer=-1
 delta=Vector2.ZERO

# Board-space distances are in mm. Both the wire mesh and the score use
# the same radii, with angle zero at twelve o'clock and clockwise numbers.
static func points(p:Vector2)->int:
 var r=p.length()
 if r>Art.OUTER:return 0
 if r<=Art.BULL:return 50
 if r<=Art.GREEN:return 25
 var sector=posmod(roundi(atan2(p.x,-p.y)*20./TAU),20)
 var value=SECTORS[sector]
 if r>=Art.DOUBLE:return value*2
 if r>=Art.TRIPLE and r<=Art.TRIPLE_OUT:return value*3
 return value

func _aim():
 # The touch pad is relative, so either thumb can start at its lower edge.
 # A mild hand movement shows up in the sight and is frozen on release.
 var hand=Vector2(sin(clock*4.8)*4.3,cos(clock*3.4)*3.8)
 return (Vector2(0.,154.)+delta*1.95+hand).limit_length(192.)

func _rival_target():
 var mark=[18,16,20,19][rng.randi_range(0,3)]
 var center=Vector2.UP.rotated(SECTORS.find(mark)*TAU/20.)*103.
 if rng.randf()<.20:center=Vector2.ZERO
 var spread=[56.,34.,19.][skill]
 return (center+Vector2(rng.randfn(0.,spread),rng.randfn(0.,spread))).limit_length(192.)

func handle(g,e)->bool:
 if phase!=READY:return false
 var mouse=e is InputEventMouseButton or e is InputEventMouseMotion
 if mouse and e.device==-1:return false
 if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag):return false
 var id=99 if mouse else e.index
 if pointer!=-1 and pointer!=id:return true
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if pointer!=id:return false
  delta=e.position-start
  return true
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return false
 if e.pressed:
  if not PAD.has_point(e.position-((g.view-SIZE)*.5).round()):return false
  pointer=id
  start=e.position
  delta=Vector2.ZERO
  clock=0.
  g.focus=-1
  return true
 if pointer!=id:return false
 pointer=-1
 delta=e.position-start
 if not e.canceled and delta.y<=-8.:
  target=_aim()
  phase=PLAYER
  clock=0.
 return true

func _land(mine:bool):
 var hit=points(target)
 hits.append(target)
 var label="+"+str(hit) if hit>0 else "Miss"
 if hit==50:label="Bullseye!  +50"
 elif hit==25:label="Outer bull  +25"
 elif hit>0 and target.length()>=Art.DOUBLE:label="Double  "+label
 elif hit>0 and target.length()>=Art.TRIPLE and target.length()<=Art.TRIPLE_OUT:label="Triple  "+label
 if mine:
  score+=hit
  throws.append(hit)
  labels[0]=label
  phase=AIM_RIVAL
 else:
  rival_score+=hit
  rival_throws.append(hit)
  labels[1]=label
  finished=rival_throws.size()==3
  phase=DONE if finished else READY
 clock=0.

func tick(dt):
 clock+=dt
 if phase==AIM_RIVAL and clock>=HOLD:
  target=_rival_target()
  phase=RIVAL
  clock=0.
 elif phase in [PLAYER,RIVAL] and clock>=AIR_TIME:_land(phase==PLAYER)

func paint(g):
 g.panel(926,466,"After work    ·    Darts")
 g.txt("Outer ring ×2     Inner ring ×3     Bull 25 / 50",842,35,16,g.SLATE,2,500)
 art.board(g)
 var center=g.origin+Art.CENTER
 for i in hits.size():
  var tip=center+hits[i]*Art.SCALE
  var mine=i%2==0
  var recent=i==hits.size()-1 and phase in [READY,AIM_RIVAL,DONE]
  if recent and clock<.43:art.pulse(g,tip,clock/.43,mine)
  art.pin(g,tip,mine,recent and pointer==-1 and clock<.8)
 if phase in [PLAYER,RIVAL]:
  art.flight(g,center+target*Art.SCALE,clock/AIR_TIME,phase==PLAYER)
 elif pointer!=-1:
  var pos=_aim()
  art.sight(g,center+pos*Art.SCALE,pos.length()<=Art.OUTER)
 art.scores(g,rival,throws,rival_throws,score,rival_score)
 if finished:
  var title="You won!" if score>rival_score else "Draw!" if score==rival_score else rival+" won"
  g.card(g.rect(530,236,376,121),g.NAVY,17,2)
  g.txt(title,718,273,27,g.GOLD,1,344)
  g.txt("You  "+labels[0]+"    ·    "+rival+"  "+labels[1],718,321,17,g.PAPER,1,344)
  return
 var heading="Dart %d   /   3"%(throws.size()+1) if phase==READY else "In flight" if phase==PLAYER else rival+" 's turn"
 var tip="Hold below, swipe up to aim, release to throw"
 if pointer!=-1:tip="Adjust sideways. Release to throw." if delta.y<=-8. else "Swipe up to aim at the board on the left"
 elif phase==PLAYER:tip="Watch the landing…"
 elif phase in [AIM_RIVAL,RIVAL]:tip="You  "+labels[0]
 elif not rival_throws.is_empty():tip="You  "+labels[0]+"    ·    "+rival+"  "+labels[1]
 art.pad(g,PAD,heading,tip,clock,pointer!=-1,phase==READY)
