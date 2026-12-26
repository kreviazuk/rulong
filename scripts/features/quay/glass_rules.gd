extends RefCounted

# Studio gauges are fictional, normalised values. Art and the order card
# share the ideal silhouettes in Globe, Pear, Bell order.
const HEAT=[0.66,0.74,0.70]
const AIR=[0.77,0.66,0.59]
const PINCH=[0.42,0.73,0.56]
const STEPS=["heat","blow","shape"]
const BANDS=[0.065,0.06,0.07]
const PACE_MARGIN=.32
const LIGHT_TIME=.54
const BELOW=["Too cool","Needs more air","Neck too wide"]
const ABOVE=["Too hot","Too much air","Neck too narrow"]

var heat=0.
var air=0.
var pinch=0.
var value=0.
var target=0.
var tolerance=0.
var quality=0
var hint=""

var _shape=0
var _step=-1
var _locked=false
var _grades=[0,0,0]

func reset(shape_id:int):
 _shape=clampi(shape_id,0,2)
 _step=-1
 _grades.fill(0)
 _locked=false
 heat=0.
 air=0.
 pinch=0.
 value=0.
 target=0.
 tolerance=0.
 quality=0
 hint=""

func begin(phase:String):
 _step=STEPS.find(phase)
 if _step<0:return
 target=[HEAT,AIR,PINCH][_step][_shape]
 tolerance=BANDS[_step]
 cancel()

func ideal_seconds()->float:
 match _step:
  0:return target/0.36
  # Warmer glass fills faster, but every starting heat can reach the mark.
  1:return target/lerpf(0.24,0.38,heat)
  2:return target/0.54
 return 0.

func _show(amount:float):
 value=amount
 match _step:
  0:heat=value
  1:air=value
  2:pinch=value

# Touch positions and elapsed time may land a fraction past an inclusive edge.
func _outside(offset,margin):
 var excess=absf(offset)-margin
 return excess if excess>.000001 else 0.

func in_band():
 return _outside(value-target,tolerance)==0.

# Total gesture time and travel keep the result independent of frame rate.
func update(seconds:float,drag:float):
 if _step<0 or _locked or not is_finite(seconds) or not is_finite(drag):return
 var duration=clampf(seconds,0.,60.)
 var ideal=ideal_seconds()
 _show(clampf(drag if _step==2 else target*duration/ideal,0.,1.))
 var miss=_outside(value-target,tolerance)
 var fit=clampf(1.-miss/0.34,0.,1.)
 hint="Right on target"
 if miss>0.:hint=BELOW[_step] if value<target else ABOVE[_step]
 if _step==2:
  # Closing the neck takes a steady sweep. A snap or a long stall
  # costs finesse points even if the final opening is the right size.
  var pace=duration/ideal
  var timing_error=_outside(pace-1.,PACE_MARGIN)
  var penalty=0.48 if pace<1. else 0.34
  fit*=1.-penalty*clampf(timing_error/(1.-PACE_MARGIN),0.,1.)
  if miss==0. and timing_error>0.:
   hint="Too fast" if pace<1. else "Too slow"
 quality=100 if fit==1. else mini(99,roundi(100.*fit))

func commit():
 if _step<0 or _locked:return
 _grades[_step]=quality
 _locked=true

# A cancelled press or one beginner retry only rewinds the current step.
func cancel():
 if _step<0:return
 _locked=false
 _grades[_step]=0
 _show(0.)
 quality=0
 hint=""

func points(color_ok:bool,base_ok:bool)->int:
 var craft=2*_grades[0]+roundi(2.5*_grades[1])+3*_grades[2]
 return craft+(150 if color_ok else 0)+(100 if base_ok else 0)
