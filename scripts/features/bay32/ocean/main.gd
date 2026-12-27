extends RefCounted

# Ambient traffic only. Distances are in metres along closed curves, never
# indices into the town navigation graph. Nothing here owns game or save data.
const Routes=preload("res://scripts/features/bay32/ocean/rules/routes.gd")
const Vessel=preload("res://scripts/features/bay32/ocean/art/vessel.gd")
const Wildlife=preload("res://scripts/features/bay32/ocean/feedback/wildlife.gd")
# Speed multipliers in CoastStage day / twilight / night order.
const HOURS={
 "fishing":[1.,1.09,.62],
 "cargo":[.92,.86,1.],
 "ferry":[1.,.93,.69]
}
const PERIOD={"fishing":47.,"cargo":53.,"ferry":61.}
const EXTRA_RANGE={"fishing":0.,"cargo":10.,"ferry":32.}
# The animal corridors are inshore of the traffic lanes. Keep both ends
# submerged before resetting the pose or sending the pool to another site.
const VIEWS={
 "west":{"eye":Vector2(-124.5,-41.2),"target":Vector2(-143,-41.),"ship":"fishing","cue":-5.,
         "animal":Vector2(-137,-34.15),"dir":Vector2.DOWN,"species":"dolphin"},
 "island":{"eye":Vector2(-64.5,-4.4),"target":Vector2(-90,14),"ship":"ferry","cue":-5.,
           "animal":Vector2(-87,19.5),"dir":Vector2(.8,.6),"species":"whale"},
 "south":{"eye":Vector2(-63,52),"target":Vector2(-63,78),"ship":"cargo","cue":-1.5,
          "animal":Vector2(-69.5,67),"dir":Vector2.RIGHT,"species":"dolphin"}
}
const OFFSHORE={"animal":Vector2(-170,-16),"dir":Vector2(.6,.8),"species":"whale"}
const DURATION={"dolphin":4.8,"whale":8.}
const STREET=["walk","wait","cross","motor","photo"]
var root:Node3D
var routes
var ships={}
var wildlife
var elapsed=0.
var _distances={}
var _fleet={}
var _suspended=false
var _encounter={}
var _age=0.
var _next=0.
var _last_pose=-1.
var _cycle=0

func attach(g,f):
 release()
 if not is_instance_valid(f.stage):return
 root=Node3D.new()
 root.name="BayOcean"
 f.stage.add_child(root)
 routes=Routes.new()
 var ribbons={}
 # Start at a reproducible phase without touching the player's RNG.
 for kind in HOURS:
  var vessel=Vessel.new()
  vessel.name=kind.capitalize()
  vessel.visible=false
  root.add_child(vessel)
  vessel.setup(kind,ribbons)
  ships[kind]=vessel
  var phase=(g.s.day-1)*.17+(g.s.time-480.)/PERIOD[kind]
  _place(kind,phase*routes.length_of(kind))
 wildlife=Wildlife.new()
 wildlife.name="Wildlife"
 root.add_child(wildlife)
 wildlife.setup()
 _cycle=int(g.s.day)-1
 _next=2.
 tick(g,f,0.)

func release():
 if is_instance_valid(root):root.free()
 root=null
 wildlife=null
 routes=null
 ships.clear()
 _distances.clear()
 _fleet.clear()
 _encounter={}
 _suspended=false
 elapsed=0.
 _age=0.
 _last_pose=-1.

func suspend():
 _suspended=true

func resume():
 _suspended=false

func tick(g,f,dt:float):
 if not is_instance_valid(root):return
 if not is_instance_valid(f.stage) or root.get_parent()!=f.stage:
  release()
  return
 if _suspended or g.get_tree().paused or not f.active or g.page!=f.PAGE:return
 if f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED:return
 # Shield the entire sketching walk and Tide Pier, including an instant
 # jump into conversation. The original moored boats belong to CoastStage.
 var outside=smoothstep(31.,42.,f.point.distance_to(Routes.PIER))
 root.visible=outside>0.
 if not root.visible:
  for ship in ships.values():ship.visible=false
  if not _encounter.is_empty():_finish(f.stage.hours)
 if f.mode not in STREET or dt<0.:return
 elapsed+=dt
 var hour=clampi(f.stage.hours,0,2)
 if dt>0.:_advance(dt,hour)
 if not root.visible:return
 _draw_ships(f,dt,hour,outside)
 _watch(f,dt,hour)

func _place(kind:String,d:float):
 _distances[kind]=fposmod(d,routes.length_of(kind))
 var info=routes.sample(kind,d)
 info.kind=kind
 _fleet[kind]=info

func _advance(dt:float,hour:int):
 # All helms see the same snapshot, independent of iteration order.
 var next={}
 for kind in ships:
  var others=_fleet.values()
  others.erase(_fleet[kind])
  next[kind]=routes.advance(kind,_distances[kind],dt*HOURS[kind][hour],others)
 for kind in ships:
  var travel=fposmod(next[kind]-_distances[kind],routes.length_of(kind))
  _place(kind,next[kind])
  _fleet[kind].speed=travel/dt

func _draw_ships(f,dt:float,hour:int,outside:float):
 var quality:int=f.stage.quality
 var reach:float=[71.,94.,119.][quality]
 if f.stage.front in [1,2]:reach*=.86
 for kind in ships:
  var ship=ships[kind]
  var info=_fleet[kind]
  var distance=f.point.distance_to(info.pos)
  var end=reach+EXTRA_RANGE[kind]
  var amount=outside*(1.-smoothstep(end-19.,end,distance))
  var fresh=not ship.visible
  ship.visible=amount>.001
  if not ship.visible:continue
  ship.set_fade(amount)
  ship.sail(info.pos,info.dir,info.speed,elapsed,0. if fresh else dt,quality,hour>0)

func _begin(view:Dictionary):
 _encounter=view
 _age=0.
 _last_pose=-1.

func _finish(hour:int):
 wildlife.dive()
 _encounter={}
 # Quiet water between surfacings, with longer breaks after dark.
 _cycle+=1
 _next=elapsed+[13.,18.,33.][clampi(hour,0,2)]+float((_cycle*7)%11)

func _watch(f,dt:float,hour:int):
 if _encounter.is_empty():
  if elapsed<_next:return
  var nearest={}
  var radius=42.
  for view in VIEWS.values():
   var d=f.point.distance_to(view.eye)
   if d<radius:
    nearest=view
    radius=d
  if nearest.is_empty():return
  # An occasional more distant spout in the channel off the airstrip.
  if nearest==VIEWS.west and _cycle%3==2:nearest=OFFSHORE
  _begin(nearest)
 _age+=dt
 if _age>=DURATION[_encounter.species] or f.point.distance_to(_encounter.animal)>94.:
  _finish(hour)
  return
 var quality:int=f.stage.quality
 if quality==0 and _age-_last_pose<1./15.-.00001:return
 _last_pose=_age
 wildlife.pose(_encounter.species,_encounter.animal,_encounter.dir,_age,quality)

# The independent tour can cue a pass. Only its host moves the player or
# camera. Ordinary street play never needs to call this method.
func showcase(site:String)->Dictionary:
 if not is_instance_valid(root) or not VIEWS.has(site):return {}
 var view=VIEWS[site]
 _place(view.ship,view.cue)
 ships[view.ship].visible=false
 wildlife.dive()
 _begin(view)
 return view
