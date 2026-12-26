extends RefCounted

# Simulation and projection share the same 1000 x 450 coordinate system.
const MIN_X=64.0
const MAX_X=936.0
const RIM_Y=365.0
const HALF_WIDTH=55.0
const SPEED=1450.0
const DURATION=30.0
const RUSH_AT=22.0

const LAST_LANE=8
const STEP=(MAX_X-MIN_X)/LAST_LANE
const START_Y=-24.0
const WAVES=[
 {"start":0.0, "flight":2.25, "gap":1.08, "beats":8, "gold_every":4},
 {"start":8.95, "flight":1.80, "gap":0.80, "beats":15, "gold_every":5},
 {"start":RUSH_AT, "flight":1.30, "gap":0.58, "beats":12, "gold_every":4},
]

static func points(kind:String)->int:
 match kind:
  "star":return 10
  "gold":return 30
  _:return 0

static func move(start_x:float,target_x:float,dt:float)->float:
 var goal=clampf(target_x,MIN_X,MAX_X)
 return move_toward(clampf(start_x,MIN_X,MAX_X),goal,SPEED*maxf(0.0,dt))

static func y_at(item,t:float)->float:
 # A slight acceleration, with no clipping at the rim. A miss keeps falling.
 var f:float=(t-item.birth)/(item.hit-item.birth)
 return lerpf(START_Y,RIM_Y,f*(0.85+0.15*f))

static func caught(item,from_t:float,to_t:float,start_x:float,target_x:float)->bool:
 # Half-open interval: adjacent frames never score the same crossing twice.
 # The basket may reach its target before this frame ends.
 if item.hit<=from_t or item.hit>to_t:return false
 var at_rim=move(start_x,target_x,item.hit-from_t)
 return absf(at_rim-item.x)<=HALF_WIDTH

static func _add(out:Array,kind:String,lane:int,birth:float,hit:float):
 out.append({"id":out.size(),"kind":kind,"x":MIN_X+STEP*lane,"birth":birth,"hit":hit})

static func schedule(round_seed:int)->Array:
 var rng=RandomNumberGenerator.new()
 rng.seed=round_seed
 var out=[]
 # Teach both limits with a mirrored sweep, then vary the steps each round.
 var opening=[4,2,0,2,4,6,8,6]
 var mirror=rng.randi_range(0,1)==1
 var lane=4
 for wave in WAVES.size():
  var timing=WAVES[wave]
  for beat in timing.beats:
   var previous=lane
   if wave==0:
    lane=LAST_LANE-opening[beat] if mirror else opening[beat]
   else:
    # The fastest phrase gives 0.58 - 3*109/1450 > 0.35s to react.
    var stride=rng.randi_range(1,4 if wave==1 else 3)
    var direction=1 if rng.randi_range(0,1) else -1
    var next_lane=lane+direction*stride
    if next_lane<0 or next_lane>LAST_LANE:direction=-direction
    lane+=direction*stride
   var birth:float=timing.start+beat*timing.gap
   var hit:float=birth+timing.flight
   var kind="gold" if (beat+1)%timing.gold_every==0 else "star"
   if (wave==0 and (beat<3 or beat%2==0)) or (wave==1 and beat%3==0):
    _add(out,kind,lane,birth,hit)
    continue
   # Draw a companion lane every time so changing the chase rhythm never
   # changes the seeded star path. Simultaneous moons stay two lanes away.
   var moon=previous
   if abs(moon-lane)<2 or rng.randi_range(0,1):
    var offset=rng.randi_range(2,4)
    moon=lane+offset if lane<4 else lane-offset
   # A trailing moon crosses the previous lane 0.50s (rush: 0.46s) after
   # its star. Even after a 0.35s reaction there is time to clear the rim.
   var lead=0.0
   if wave==1 and beat%3==1:lead=0.30
   if wave==2 and beat%2==1:lead=0.12
   if lead>0.0:_add(out,"moon",previous,birth-lead,hit-lead)
   _add(out,kind,lane,birth,hit)
   if lead==0.0:_add(out,"moon",moon,birth,hit)
 return out
