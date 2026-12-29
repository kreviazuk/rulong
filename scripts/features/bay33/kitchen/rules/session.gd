extends RefCounted

# A manual checkpoint on the active Hearth job. Only Hearth owns minutes,
# ingredients, appliance wear and rewards. Never put a variant ID in its queue.
const A=preload("res://scripts/features/lights/hearth_actions.gd")
# seconds measures one face on the griddle or half the simmer / bake time.
const RECIPES={
 "3":{"base":"3","food":1,"name":"Garden soup","ingredient":"carrot","cuts":4,"turns":2,"seconds":2.4,"grace":1.6},
 "bake":{"base":"bake","food":1,"name":"Sea salt cake","ingredient":"strawberries","cuts":3,"turns":1,"seconds":3.0,"grace":1.2},
 "31":{"base":"31","food":1,"name":"Butter cookies","ingredient":"cookie dough","cuts":5,"turns":1,"seconds":2.6,"grace":1.0},
 "party":{"base":"party","food":2,"name":"Family stew","ingredient":"zucchini","cuts":6,"turns":3,"seconds":3.4,"grace":1.8},
 "steak":{"base":"3","food":1,"name":"Pan-seared steak","ingredient":"mushroom","cuts":4,"turns":1,"seconds":3.2,"grace":1.0},
 "breakfast":{"base":"3","food":1,"name":"Sunny breakfast","ingredient":"tomato","cuts":3,"turns":2,"seconds":2.2,"grace":1.1}
}
const TARGET=0.60
const MAX_TARGET=0.90
const POWER=[0.,0.56,1.,1.55]
const OVEN=[20.,150.,180.,210.]
const POT=[20.,90.,100.,100.]
const SIMMER=84.
const PREP=0.32
const PLATE=0.88
var dish=""
var recipe={}
var phase=""
var cuts=0
var heat=0
var side=0
var sides=[0.,0.]
var turns=0
var elapsed=0.
var progress=0.
var temperature=20.
var cooked=0.
var boil=0.

# One turn can trigger a disk write. If it fails restore heat, stirring
# and the recipe step together with the queue in main._move().
func checkpoint():
 return [phase,cuts,side,sides.duplicate(),turns,heat,progress,temperature,cooked,boil]

func restore(old):
 phase=old[0]
 cuts=old[1]
 side=old[2]
 sides=old[3]
 turns=old[4]
 heat=old[5]
 progress=old[6]
 temperature=old[7]
 cooked=old[8]
 boil=old[9]

# Check the live plan, not a site template or a cached station index. Support
# re-entering the current job without reserving another portion for it.
static func check(h,home,chef,at,dish_id)->String:
 if not RECIPES.has(dish_id):return "dish"
 var w=home.world
 if not w.plan.get("owned",false):return "home"
 if not w.members.has(chef) or not h.data.actors.has(chef):return "chef"
 var item=RECIPES[dish_id]
 var info=A.info(item.base)
 var actor=h.data.actors[chef]
 if w.members[chef].age<info[7]:return "age"
 if at<0 or at>=w.plan.cells.size():return "stove"
 var furniture=int(w.plan.cells[at][1])
 if furniture not in info[0]:return "stove"
 var queued=not actor.queue.is_empty()
 if queued:
  var first=actor.queue[0]
  if int(first[0])!=at or first[1]!=item.base:return "busy"
 elif furniture not in [3,31]:return "stove"
 if h.s.meals<item.food:return "food"
 if w.wear(at) and w.plan.wear[w.wear(at)]>=4:return "broken"
 if w.reason(h,chef,[at,item.base,""])!="":return "energy"
 if w.path(h,chef,at).is_empty():return "path"
 var remaining=A.cost(item.base,int(actor.trait))-int(actor.progress)
 if int(h.s.time)+maxi(1,remaining)+(0 if queued else 4)>1439:return "late"
 return ""

# Reconstruct only from the elapsed fraction of the queue head. The last
# 12% of the task is reserved for plating, even after a failed attempt.
func begin(dish_id:String,fraction:float=0.)->bool:
 if not RECIPES.has(dish_id) or not is_finite(fraction):return false
 dish=dish_id
 recipe=RECIPES[dish]
 elapsed=0.
 progress=clampf(fraction,0.,0.999)
 cuts=mini(recipe.cuts,floori(progress*recipe.cuts/PREP+0.00001))
 _reset_heat()
 heat=0
 phase="prep"
 if cuts==recipe.cuts:
  phase="pan"
  _reset_heat()
  # Resume in a safe temperature band. Loaded minutes are a checkpoint,
  # never a second chance to spend the same minutes or repeat a payout.
  var warm=clampf((progress-PREP)/(PLATE-PREP),0.,1.)
  if pot() or oven():
   cooked=TARGET*warm
   if warm>0.:
    temperature=90. if pot() else OVEN[ideal()]
    heat=ideal()
    if pot():turns=mini(recipe.turns,floori(warm*(recipe.turns+1)))
  else:sides=[TARGET*warm,TARGET*warm]
  if progress>=PLATE:
   turns=recipe.turns
   phase="plate"
   heat=0
 return true

func pot()->bool:
 return dish in ["3","party"]

func oven()->bool:
 return dish in ["31","bake"]

func ideal()->int:
 return 1 if pot() or dish=="31" else 2

func _reset_heat():
 side=0
 sides=[0.,0.]
 turns=0
 temperature=20.
 cooked=0.
 boil=0.
 heat=0 if oven() else 2

func next_stir()->float:
 return TARGET*(turns+1.)/(recipe.turns+1.)

func can_stir()->bool:
 return turns<recipe.turns and cooked>=next_stir()

func turn_action()->String:
 if pot():return "stir"
 if oven():return "remove"
 return "flip" if dish=="steak" else "toss"

func act(command:String,value=0)->bool:
 match command:
  "cut":
   if phase!="prep":return false
   cuts+=1
   progress=maxf(progress,PREP*cuts/recipe.cuts)
   if cuts==recipe.cuts:
    phase="pan"
    _reset_heat()
  "heat":
   if phase!="pan" or value not in [0,1,2,3]:return false
   heat=int(value)
  "stir":
   if phase!="pan" or not pot() or not can_stir():return false
   turns+=1
   boil=maxf(0.,boil-.36)
   temperature=maxf(20.,temperature-3.)
   _check_pot()
  "remove":
   if phase!="pan" or not oven() or cooked<TARGET:return false
   turns=1
   _plate()
  "flip","toss":
   if phase!="pan" or command!=turn_action():return false
   turns+=1
   side=1-side
   _check_pan()
  "retry":
   if phase!="burnt":return false
   phase="pan"
   _reset_heat()
  "plate":
   if phase!="plate":return false
   progress=1.
   phase="ready"
  _:return false
 return true

func tick(dt:float):
 if dt<=0. or not is_finite(dt):return
 elapsed+=dt
 if phase!="pan":return
 if pot() or oven():
  # Resolve crossings in the same order on slow and fast devices.
  var left=minf(dt,60.)
  while left>0. and phase=="pan":
   var step=minf(left,.05)
   if pot():_simmer(step)
   else:_bake(step)
   left-=step
  return
 if heat==0:return
 # Keep exposure on each face through a turn. 0.90..1.00 is a brief
 # rescue window. Turning the heat down stretches it, off stops it.
 var work=dt*POWER[heat]
 if sides[side]<MAX_TARGET:
  var used=minf(work,(MAX_TARGET-sides[side])*recipe.seconds/TARGET)
  sides[side]=minf(MAX_TARGET,sides[side]+used*TARGET/recipe.seconds)
  work-=used
 sides[side]=minf(1.,sides[side]+work*(1.-MAX_TARGET)/recipe.grace)
 _check_pan()

func _plate():
 phase="plate"
 heat=0
 progress=maxf(progress,PLATE)

func _burn():
 phase="burnt"
 heat=0

func _checkpoint_cook():
 var fraction=minf(1.,cooked/TARGET)
 if pot():fraction=fraction*.8+.2*turns/recipe.turns
 progress=maxf(progress,PREP+fraction*(PLATE-PREP-.06))

func _simmer(dt):
 temperature=move_toward(temperature,POT[heat],dt*[23.,32.,47.,64.][heat])
 # A rolling boil raises foam rather than the liquid's temperature.
 # Lower heat collapses the foam; a spoon buys time, but cannot make
 # food cook faster or unlock another stir in the same instant.
 var rolling=temperature>=98. and heat>=2
 if rolling:boil=minf(1.,boil+dt*(1. if heat==3 else .40)/recipe.grace)
 else:boil=maxf(0.,boil-dt*.68)
 if temperature>=SIMMER and heat>0:
  cooked=minf(next_stir(),cooked+dt*TARGET/(2.*recipe.seconds))
 _check_pot()

func _check_pot():
 _checkpoint_cook()
 if boil>=1.:_burn()
 elif cooked>=TARGET and turns==recipe.turns and boil<.5:_plate()

func _bake(dt):
 temperature=move_toward(temperature,OVEN[heat],dt*(65. if heat else 40.))
 if temperature<130.:return
 # Residual heat continues to brown the crust after switching off.
 # A hot oven narrows the time available to pull the tray out.
 var ratio=temperature/OVEN[ideal()]
 var speed=ratio*ratio
 var rate=TARGET/(2.*recipe.seconds) if cooked<MAX_TARGET else (1.-MAX_TARGET)/recipe.grace
 cooked=minf(1.,cooked+dt*speed*rate)
 _checkpoint_cook()
 if cooked>=1.:_burn()

func _check_pan():
 if sides.max()>=1.:
  _burn()
 elif sides.min()>=TARGET and turns>=recipe.turns:
  _plate()
 else:
  # Turning early cannot substitute for cooking both sides. The high
  # water mark survives a retry so resuming the job never rewinds time.
  var seared=(minf(sides[0],TARGET)+minf(sides[1],TARGET))/(TARGET*2.)
  progress=maxf(progress,PREP+seared*(PLATE-PREP-0.06))

func view()->Dictionary:
 if recipe.is_empty():return {}
 var state="raw"
 if phase=="burnt":state="burnt"
 elif phase in ["plate","ready"]:state="good"
 var grace=recipe.grace*minf(1.,(1.-sides[side])/(1.-MAX_TARGET))
 if heat>0:grace/=POWER[heat]
 return {"dish":dish,"phase":phase,"ingredient":recipe.ingredient,"cuts":cuts,"need":recipe.cuts,
  "heat":heat,"side":side,"sides":sides.duplicate(),"turns":turns,"turn_need":recipe.turns,
  "turn":turn_action(),"turn_action":turn_action(),"target":TARGET,"max_target":MAX_TARGET,
  "grace":grace,"limit":recipe.grace,"doneness":state,"progress":progress,
  "temp":temperature,"cooked":cooked,"boil":boil,"ideal":ideal(),"oven":OVEN,
  "stir_at":next_stir(),"can_stir":pot() and can_stir(),"simmer":SIMMER,
  "beat":0.5-0.5*cos(TAU*elapsed*1.1)}
