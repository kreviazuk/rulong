extends RefCounted

# Stable town project index -> destination in the walking guide. All additions
# are off the walking surface, or fitted to existing walls and posts.
const DESTINATIONS=[17,16,1,14,9,2]
const Art=preload("res://scripts/features/lights/landmarks_art.gd")
const EMPTY=[0,0,0,0,0,0]
const NAMES=["WindGarden","SailingPier","MoonTerrace","GullClock","PineLibrary","LanternMarket"]
var stage
var levels=EMPTY.duplicate()
var plots=[null,null,null,null,null,null]
var lamps=[null,null,null,null,null,null]
var watch=[]
var boats=[]
var minute=-1

func clear():
 for i in 6:_remove(i)
 stage=null

func _remove(i):
 if is_instance_valid(plots[i]):plots[i].free()
 plots[i]=null
 lamps[i]=null
 levels[i]=0
 if i==3:
  watch.clear()
  minute=-1
 if i==1:boats.clear()

func sync(g,c):
 if not is_instance_valid(c.stage):
  clear()
  return
 if stage!=c.stage:
  clear()
  stage=c.stage
 var projects=g.s.extensions.get("lights",{}).get("town",{}).get("projects",EMPTY)
 for i in 6:
  var level=int(projects[i])
  if levels[i]!=level:
   _remove(i)
   if level:_install(i,level)
  if levels[i]:
   # Individual fixtures share the daylight shader. Only nearby lamps
   # actually cast warm pools of light on visitors and the street.
   var lamp=lamps[i]
   lamp.visible=stage.hours>0 and c.point.distance_squared_to(Vector2(lamp.global_position.x,lamp.global_position.z))<289.
   if lamp.visible:lamp.light_energy=.92 if stage.hours==1 else 2.6
 if not watch.is_empty() and minute!=int(g.s.time):
  minute=int(g.s.time)
  watch[0].rotation.z=-TAU*(minute%720)/720.
  watch[1].rotation.z=-TAU*(minute%60)/60.
 if not boats.is_empty() and c.point.distance_squared_to(Vector2(-43.,-48.))<2601.:
  for j in boats.size():
   var t=1.21*stage.seconds+2.2*j
   boats[j].position.y=-.81+.062*sin(t)
   boats[j].rotation.z=.044*cos(t)

func _install(i,level):
 var parent=stage
 if i>=2:
  # A facade child follows its building's existing line-of-sight culling,
  # including when the camera rotates through the shop from behind.
  var anchor=stage.district.door(DESTINATIONS[i])
  for row in stage.district.buildings:
   var p=row[1].position
   if absf(p.x-anchor.x)<.01 and absf(absf(p.z-anchor.y)-4.15)<.01:
    parent=row[1]
    break
  if parent==stage:return
 var root=Node3D.new()
 root.name=NAMES[i]
 parent.add_child(root)
 var art=Art.new()
 art.start(stage,i==1)
 var glow=Vector3.ZERO
 match i:
  0:
   root.position=Vector3(-63,.15,-62.8)
   art.garden(level)
   glow=Vector3(0,3.5,.43)
  1:
   root.position=Vector3(-39.3,.09,-47.9)
   root.rotation.y=PI*.5
   art.pier(level)
   art.commit(root)
   for j in level:
    var skiff=Node3D.new()
    root.add_child(skiff)
    skiff.position=Vector3(-2.69 if j==0 else 2.45,-.81,-3.53 if j==0 else -4.68)
    skiff.rotation.y=1.25 if j==0 else -1.28
    art.boat(j)
    art.commit(skiff)
    boats.append(skiff)
   glow=Vector3(0,2.63,-3.52)
  2:
   art.terrace(level)
   glow=Vector3(0,4.12,3.69)
  3:
   art.clocktower(level)
   watch=art.hands(root)
   glow=Vector3(0,4.1,3.24)
  4:
   art.bookshop(level)
   glow=Vector3(0,2.91,3.21)
  5:
   art.market(level)
   glow=Vector3(.04,3.02,3.35)
 art.commit(root)
 var lamp=OmniLight3D.new()
 lamp.light_color=Color("ffbd7c")
 lamp.omni_range=5.4
 lamp.omni_attenuation=1.7
 lamp.light_specular=.035
 lamp.position=glow
 root.add_child(lamp)
 lamps[i]=lamp
 plots[i]=root
 levels[i]=level
