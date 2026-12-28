extends "res://scripts/features/coast_stage.gd"

# Reuse the coast's model cache, shopfront dressing, sky and character
# materials. No outdoor player, traffic system, reflection viewport or save.
const Bay = preload("res://scripts/features/coast_bay.gd")
const District = preload("res://scripts/features/coast_district.gd")
var pavement := ShaderMaterial.new()
var late := false
var sightlines = []
var lamp_nodes = []
var lamp_levels = []

func layout(line,level):
 late = line.night
 quality = level
 texture("grain")
 setup_sky()
 _lighting()
 _road()
 _district()
 _promenade()
 _planting()
 if late:
  drizzle()
  shower.multimesh.mesh.size = Vector3(.006,.193,.006)
 for material in mats.values():material.set_shader_parameter("hour",hours)
 for pair in lightmats:pair[0].emission_energy_multiplier = pair[1]*(.6 if late else .025)

func _road():
 pavement.shader = preload("road.gdshader")
 pavement.set_shader_parameter("grain",texture("grain"))
 pavement.set_shader_parameter("asphalt",texture("diff"))
 pavement.set_shader_parameter("bump",texture("nor_gl"))
 pavement.set_shader_parameter("wet",late)
 var plane := PlaneMesh.new()
 plane.size = Vector2(390,360)
 var road := MeshInstance3D.new()
 road.name = "Boulevard"
 road.mesh = plane
 road.material_override = pavement
 road.position = Vector3(76,0,-33)
 road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(road)

func _lighting():
 hours = 2 if late else 0
 sky_mat.set_shader_parameter("clouds",load(HERE+"sky"+str(hours)+".res"))
 sky_mat.set_shader_parameter("azimuth",-.86 if late else -2.22)
 sky_mat.set_shader_parameter("hour",hours)
 sun.look_at(Vector3(-.53,-.86,-.46),Vector3.UP)
 sun.light_color = Color("abbeff" if late else "ffeaca")
 sun.light_energy = .33 if late else 1.34
 sun.shadow_enabled = quality>0
 sun.shadow_opacity = .66
 sun.directional_shadow_max_distance = 26 if quality==1 else 42
 bounce.visible = true
 bounce.light_energy = .095 if late else .182
 bounce.light_color = Color("78afeb" if late else "fff1ce")
 env.ambient_light_color = Color("abadd6" if late else "e0e8ff")
 env.ambient_light_energy = .254 if late else .352
 env.ambient_light_sky_contribution = .0
 env.tonemap_exposure = 1.02 if late else .73
 env.fog_light_color = Color("464e8a" if late else "b9d9e5")
 env.fog_light_energy = .5 if late else .898
 env.fog_density = .023 if late else .015

func _district():
 var addresses = {}
 for id in District.ENTRIES:
  var lot = District.ENTRIES[id]
  addresses[Vector3(lot[0],lot[1],lot[2])] = id
 var n := 0
 for z in [-48.,-18.]:
  for x in District.LOTS:
   var row = z+Bay.bend(x)
   for direction in [-1.,1.]:
    if absf(x-86.)<10. and absf(z+direction*8.5+33.)<13.:continue
    n += 1
    var id = addresses.get(Vector3(x,z,direction),-1)
    var kind = "cottage"+str(n%6)
    if id==District.DONKI:kind="donki"
    elif id==District.ARCADE:kind="arcade"
    elif id>=0:kind=District.Life.KEY[id]
    var facing = 0. if direction<0 else PI
    var spot = Vector2(x,row+direction*8.65)
    district.house(self,kind,spot,facing,1.19 if id>=0 else 1.078,id)
    var house = district.buildings[-1][1]
    house.position.y = .05
    house.visibility_range_end = [34.,52.,71.][quality]
    if quality==0:house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if id>=0:
     var planter = model("shop_garden",Vector3(x,.016,spot.y-direction*2.47),facing,1.,5)
     planter.visibility_range_end = 24.
     district.buildings[-1].append(planter)
     if late:_lantern(Vector3(x,2.18,row+direction*4.52))
    for j in [-1.,1.]:
     var p = Vector3(x+j*4.87,.012,z+Bay.bend(x+j*4.87)+direction*6.29)
     if absf(p.x-86.)<4.2:continue
     var tree = model("tree_a",p,n+j,1.04+.16*(n%3),3)
     tree.visibility_range_end = [31.,44.,58.][quality]
     var bed = model("far_coastal_bush",p,n,.82,3)
     bed.visibility_range_end = 32.
     sightlines.append([tree,p+Vector3.UP*3.78,5.2])
 # Hang festoons over the pedestrian approaches to the fountain.
 # Their two end poles must clear both north-south driving lanes.
 for path_z in [-38.5,-27.5]:
  var flag = model("bunting",Vector3(86,0,path_z),0.,1.,5)
  flag.visibility_range_end = 34.
  sightlines.append([flag,flag.position+Vector3.UP*4.39,3.7])
 for x in [68.,104.]:
  for d in [-1.,1.]:
   for j in 3:
    var p = Vector3(x+5.*d,.0,-38.+j*5.4)
    var tree = model("tree_a",p,j,1.23,3)
    tree.visibility_range_end = 38.
    sightlines.append([tree,p+Vector3.UP*3.73,5.2])
    var plot = model("far_planter",p,PI*.5,1.,3)
    plot.visibility_range_end = 27.
    if late and j==1:_lantern(p+Vector3.UP*2.66)
 model("fountain",Vector3(86,0,-33),0.,1.36,2)
 for x in [20.,44.,70.,94.,124.,147.]:
  for z in [-78.,10.]:
   var tower = model("far_tower_a" if x<70. else "far_tower_b",Vector3(x,0,z),x,.72,2)
   tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for z in range(-70,14,13):
  model("far_palm_a",Vector3(10,0,z),z,1.35,3)
  model("cottage"+str(posmod(z,6)),Vector3(149,0,z),-PI*.5,1.28,2,2.)

func _lantern(p):
 var lamp = bulb(p,"ffb462",6.76,1.6)
 lamp.light_energy = 2.42
 lamp.omni_attenuation = 1.35
 lamp.light_specular = .185

func track(shift,eye,target):
 pavement.set_shader_parameter("centre",shift.pos)
 pavement.set_shader_parameter("across",Vector2(cos(shift.yaw),-sin(shift.yaw)))
 if shower:shower.position = eye+eye.direction_to(target)*9.
 district.sight(eye,target)
 for entry in sightlines:
  var p = entry[1]
  var nearest = Geometry3D.get_closest_point_to_segment(p,eye,target)
  entry[0].visible = p.distance_squared_to(nearest)>entry[2]
 # Check the full height of each post, including its cap, on a tight turn.
 for post in lamp_nodes:
  var bounds = AABB(post.position-Vector3(.91,0,.91),Vector3(1.82,3.63,1.82))
  post.visible = bounds.intersects_segment(eye,target)==null
 if late:
  # Keep a halo linked to its own lamp when the camera rounds a corner.
  # A single MultiMesh carries all glows, including each pool at the base.
  for i in lamp_nodes.size():
   var lamp = lamp_nodes[i]
   var level = 1.-smoothstep(25.,43.,lamp.position.distance_to(eye)) if lamp.visible else 0.
   if absf(lamp_levels[i]-level)<.024:continue
   lamp_levels[i] = level
   garden.halos.multimesh.set_instance_custom_data(i*2,Color(1.61,.26,.89*level,1.))
   garden.halos.multimesh.set_instance_custom_data(i*2+1,Color(2.94,2.11,.18*level,0.))
 for pair in lights:
  var p = pair[0].position
  pair[0].visible = p.distance_squared_to(target)<223.
 for item in distant:
  var desired = item[1] if item[0].position.distance_squared_to(eye)<item[3]*item[3] else item[2]
  if item[0].mesh!=desired:item[0].mesh=desired

# The same wrought-iron lanterns and soft additive falloff as the coast café.
func _promenade():
 var lamps = []
 var lantern := ShaderMaterial.new()
 lantern.shader = garden.SURFACE
 lantern.set_shader_parameter("lantern",true)
 lantern.set_shader_parameter("warmth",1. if late else .0)
 for row in [-18.,-48.]:
  for x in range(15,144,12):
   for d in [-1.,1.]:
    if x==87 and d<0:continue
    var p = Vector3(x,.015,row+Bay.bend(x)+d*4.14)
    var lamp = model("lamp",p,.04*x,1.,5)
    lamp.visibility_range_end = 45.
    lamp.material_override = lantern
    lamp_nodes.append(lamp)
    if late:
     lamp_levels.append(1.)
     lamps.append([p+Vector3.UP*2.525,1.61,.26,.89])
     lamps.append([p,2.94,2.11,.18,0.])
 if late:
  garden.glow = ShaderMaterial.new()
  garden.glow.shader = garden.GLOW
  garden.glow.set_shader_parameter("warmth",1.2)
  garden._halos(self,lamps,116.)

func _patch(key,locations,scale_by=1.0,role=3):
 var group := MultiMesh.new()
 group.transform_format = MultiMesh.TRANSFORM_3D
 group.mesh = mesh_for(key)
 group.instance_count = locations.size()
 for j in locations.size():
  var p = locations[j]
  var spin = 1.715*j if key in ["far_tree_a","far_coastal_bush","far_palm_a"] else 0.
  group.set_instance_transform(j,Transform3D(Basis(Vector3.UP,spin).scaled(Vector3.ONE*scale_by),p))
 var node := MultiMeshInstance3D.new()
 node.name = key
 node.multimesh = group
 node.material_override = mat(role)
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)

func _planting():
 # Enclose the ends of the two streets and soften the far clip with a
 # second row of lean palms. The approach remains clear on both park gates.
 var far = []
 var palms = []
 var beds = []
 var trees = []
 var boxes = []
 var hedges = []
 for x in range(-28,173,6):
  for z in [-68.,-1.]:
   far.append(Vector3(x,0,z+Bay.bend(x)+sin(x*2.)*1.65))
   if x%4==0:palms.append(Vector3(x,0,z+Bay.bend(x)+3.))
 for z in range(-81,21,5):
  far.append(Vector3(-6.+sin(z),0,z))
  far.append(Vector3(153.,0,z))
  palms.append(Vector3(-13.,0,z))
 for j in [-1.,1.]:
  for x in [74.,78.,82.,90.,94.,98.]:
   beds.append(Vector3(x,0,-33.+j*9.51))
   boxes.append(Vector3(x,0,-33.+j*10.62))
   if x in [74.,78.,94.,98.]:
    trees.append(Vector3(x,.006,-33.+j*7.84))
  for z in [-36.,-30.]:
   trees.append(Vector3(86.+j*8.26,0,z))
   beds.append(Vector3(86.+j*9.19,0,z))
  for z in [-39.,-37.,-35.,-31.,-29.,-27.]:
   hedges.append(Vector3(86.+j*12.16,0,z))
  for z in [-48.,-18.]:
   for x in District.LOTS:
    if absf(x-86.)<10.:continue
    boxes.append(Vector3(x+3.04,0,z+Bay.bend(x+3.04)+j*5.025))
    beds.append(Vector3(x-4.91,0,z+Bay.bend(x-4.91)+j*4.79))
 for x in [24.,39.,47.,54.,61.,111.,119.,125.,134.]:
  for z in [-35.,-31.]:
   trees.append(Vector3(x,0,z+Bay.bend(x)))
   hedges.append(Vector3(x,0,z+Bay.bend(x)))
 _patch("far_tree_a",far,2.42)
 _patch("far_palm_a",palms,1.54)
 _patch("far_tree_a",trees,1.46)
 _patch("far_coastal_bush",beds,1.16)
 _patch("far_planter",boxes,1.12)
 _patch("far_verge",hedges,.93)
