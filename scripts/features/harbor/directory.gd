extends RefCounted

# Physical doors are local walking targets, not new Life sites or transit IDs.
# Street plots use unbent (x, cross street, bank), just like CoastDistrict.
const PREFIX="harbor:"
const PLOTS={
 Vector3(44,-78,1):"ranch", Vector3(56,-78,1):"drive",
 Vector3(116,-48,-1):"metro", Vector3(128,-18,1):"cinema",
 Vector3(44,12,-1):"cases", Vector3(56,12,1):"hearth",
 Vector3(80,12,-1):"build", Vector3(92,12,1):"journal"}
const PIER={
 "festival":Vector2(25,39),"foodtruck":Vector2(42,39),"grooming":Vector2(55,39),
 "camp":Vector2(79,39),"craft":Vector2(92,39),"islet":Vector2(111,39),
 "league":Vector2(32,42),"forecast":Vector2(68,42),"marina":Vector2(104,42)}
const LABELS={
 "ranch":"Pony Club","drive":"Coast Motors","metro":"Metro Market","cinema":"Star Cinema",
 "cases":"Detective agency","hearth":"Home kitchen","build":"Home studio","journal":"Travel journal",
 "festival":"Bay Festival","foodtruck":"Night food truck","grooming":"Pet salon","camp":"Island Camping",
 "craft":"Pier Workshop","islet":"Pearl Island","league":"Bay League","forecast":"Bay Weather","marina":"Offshore Club"}
const LINKS=[32.,68.,104.]
const WALK=Rect2(20.5,32.5,95.,12.)
const NAME="South Pier"
var paths=[WALK]
var doors=PIER.duplicate()
var points:PackedVector2Array
var reverse=["league","forecast","marina"]

func _init():
 for x in LINKS:paths.append(Rect2(x-2.5,16.,5.,18.))
 for a in PLOTS:
  var key=PLOTS[a]
  doors[key]=preload("res://scripts/features/coast_bay.gd").along(Vector2(a.x,a.y+4.5*a.z))
  if a.z>0:reverse.append(key)
 points=PackedVector2Array(doors.values())

func lift(p):
 if p.x<18. or p.x>136.:return 0.
 var nearest=49.
 for door in points:nearest=minf(nearest,p.distance_squared_to(door))
 return 1.-smoothstep(2.,7.,sqrt(nearest))

func contains(p):
 if p.y<16. or p.y>=45.:return false
 for path in paths:
  if path.has_point(p):return true
 return false

func nearby(p):
 if p.x<22. or p.x>131.:return ""
 for key in doors:
  var gap=p-doors[key]
  if absf(gap.x)<2.18 and absf(gap.y)<1.83:return key
 return ""

func available(g,f):
 return f.integrated and f.active and g.page==f.PAGE and g.room<0 and g.sim.is_solo() \
  and not f.commons.on_site and not f.stroll.active() and not g.venues.lights.opened \
  and f.guide.destination<0 and not f.companions.aiming and not f.companions.lens.portrait

func offer(g,f):
 if not available(g,f):return {}
 var key=nearby(f.point)
 if key=="":return {}
 return {"id":PREFIX+key,"label":LABELS[key],"icon":"compass"}

func frame(f,key):
 var yaw=PI if key in reverse else 0.
 f.heading=yaw
 f.stage.orbit=yaw
 f.stage.elevation=.135 if key in PIER else .19
 f.stage.zoom=8.5

func enter(g,f,key):
 if f.mode!="walk" or not doors.has(key) or not available(g,f) or f.action(g)!=PREFIX+key:return
 f.guide.clear()
 f.next_point=null
 g.clear_inputs()
 g.dragged=false
 g.pressed_on=""
 match key:
  "festival","camp":
   f.show(g,"menu")
   if key=="festival":g.venues.festival.open(g)
   else:g.venues.camp.open(g)
  "foodtruck":g.workshop.open(g,f,key,true)
  "grooming":
   # The salon cannot accept a pet while riding. Park at the counter
   # only when the player chooses to enter, never just for passing by.
   if g.cycling():
    g.s.ride_on=false
    g.sim.dirty=true
    f._travel(g)
   g.quest.open(g,f,key,true)
  "journal":g.venues.social33.open(g,f,key)
  _:g.venues.lights.from_shop(g,key)
 # Blend the frozen last street frame over the newly mounted scene without
 # blocking input, copying pixels to the CPU or keeping a second camera live.
 if f.reduced_motion or g.page==f.PAGE or f.stage.viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED:return
 var veil=TextureRect.new()
 veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
 veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 veil.texture=f.stage.viewport.get_texture()
 g.ui.add_child(veil)
 veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var fade=veil.create_tween()
 fade.tween_property(veil,"modulate:a",0.,.29).set_trans(Tween.TRANS_SINE)
 fade.tween_callback(veil.queue_free)
