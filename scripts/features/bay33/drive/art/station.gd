extends RefCounted

const Rules = preload("../rules/drive.gd")
const Workshop = preload("workshop.gd")
const Enamel = preload("res://assets/coast/bay33/drive/art/enamel.gdshader")
const Touring = preload("res://assets/coast/bay33/drive/art/touring.gdshader")
const TOP = Vector3.UP
const SEGMENTS = 16

var root: Node3D
var _pump: Vector3
var _light: OmniLight3D
var _reverse: SpotLight3D
var _needle: MeshInstance3D
var _nozzle: MeshInstance3D
var _hose: MultiMesh
var _bridge: Node3D
var _drum: MeshInstance3D
var _arm: MeshInstance3D
var _drops: MultiMesh
var _station: ShaderMaterial
var _car: Node3D
var _finish: Shader
var _spin := 0.
var _progress := 0.
var _hose_ratio := -1.
var _level := .64

func _part(parent: Node3D, label: String, mesh: Mesh, shadow := true) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.mesh = mesh
    part.name = label
    part.material_override = _station
    if not shadow:
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        part.layers = 4
    parent.add_child(part)
    return part

func _batch(label: String, parent: Node3D, mesh: Mesh, count: int) -> MultiMesh:
    var part := MultiMeshInstance3D.new()
    part.name = label
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    part.layers = 4
    part.multimesh = MultiMesh.new()
    part.multimesh.transform_format = MultiMesh.TRANSFORM_3D
    part.multimesh.mesh = mesh
    part.multimesh.instance_count = count
    parent.add_child(part)
    return part.multimesh

func _contact(stage):
    var shadows := _batch("Contact", root, stage.traffic.contact, 3)
    shadows.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(1.28,1.,1.99)), _pump+TOP*.023))
    for i in Rules.POSTS.size():
        var p: Vector2 = Rules.POSTS[i] - Rules.BAY
        shadows.set_instance_transform(i+1, Transform3D(Basis.from_scale(Vector3(.56,1.,.6)),Vector3(p.x,.009,p.y)))

func _rubber() -> CylinderMesh:
    var tube := CylinderMesh.new()
    tube.height = 1.
    tube.top_radius = .024
    tube.bottom_radius = .024
    tube.rings = 0
    tube.radial_segments = 8
    var rubber := StandardMaterial3D.new()
    rubber.albedo_color = Color("14222a")
    rubber.roughness = .48
    tube.material = rubber
    return tube

func _spray(quality: int):
    var drop := SphereMesh.new()
    drop.radial_segments = 6
    drop.rings = 2
    drop.radius = 1.
    drop.height = 2.
    var water := StandardMaterial3D.new()
    water.albedo_color = Color("91ddf4")
    water.roughness = .13
    water.emission_enabled = true
    water.emission = Color("bffaff")
    water.emission_energy_multiplier = .78
    drop.material = water
    _drops = _batch("Spray", _bridge, drop, [64,128,176][quality])

func mount(f, m):
    release()
    if not is_instance_valid(f.stage) or not is_instance_valid(m.car):
        return
    var model := Workshop.new()
    root = Node3D.new()
    root.name = "TideService"
    root.position = Vector3(Rules.BAY.x,0.,Rules.BAY.y)
    f.stage.add_child(root)
    _pump = Vector3(Rules.PUMP.x,0.,Rules.PUMP.y)-root.position
    _station = ShaderMaterial.new()
    _station.shader = Enamel
    _part(root,"FillingStation",model.foundation())
    _part(root,"Approach",model.inlay(),false)
    _contact(f.stage)
    _needle = _part(root,"Needle",model.needle(),false)
    _needle.position = _pump+Vector3(-.355,1.335,0)
    _nozzle = _part(root,"Nozzle",model.nozzle())
    _hose = _batch("Hose", root, _rubber(), SEGMENTS)
    _bridge = Node3D.new()
    _bridge.name = "WashHead"
    root.add_child(_bridge)
    _part(_bridge,"Frame",model.carrier())
    _drum = _part(_bridge,"Brush",model.roller(),false)
    _drum.position.y = -.354
    var rod := CylinderMesh.new()
    rod.radial_segments = 10
    rod.rings = 0
    rod.height = 1.
    rod.top_radius = .048
    rod.bottom_radius = .092
    _arm = _part(root,"Plunger",rod)
    _arm.material_override = StandardMaterial3D.new()
    _arm.material_override.albedo_color = Color("78959f")
    _arm.material_override.metallic = .68
    _arm.material_override.roughness = .24
    _spray(f.stage.quality)
    _light = OmniLight3D.new()
    _light.name = "PumpLantern"
    _light.position = _pump+Vector3(-.746,1.86,0.)
    _light.omni_range = 4.09
    _light.light_color = Color("ffdea2")
    _light.light_energy = 1.28
    _light.light_specular = .45
    root.add_child(_light)
    # Swap the shader on this car's own finish. Shared meshes and traffic
    # materials are never mutated, and the stock brake/light inputs still work.
    _car = m.car
    _finish = _car.coating.shader
    _car.coating.shader = Touring
    _car.coating.set_shader_parameter("grain",f.stage.texture("grain"))
    _car.coating.set_shader_parameter("paint",Color(_car.PAINTS[_car.paint]))
    _reverse = SpotLight3D.new()
    _reverse.name = "ReverseLight"
    _reverse.position = Vector3(0.,.62,2.44)
    _reverse.rotation = Vector3(-.45,PI,0.)
    _reverse.light_color = Color("d3edff")
    _reverse.spot_range = 3.9
    _reverse.spot_angle = 53.
    _reverse.light_energy = 1.38
    _reverse.visible = false
    _car.add_child(_reverse)
    _supply(0.)
    _wash(0.)
    daylight(f.stage)

func daylight(stage):
    if not is_instance_valid(root):
        return
    var night: float = [0.,.49,1.][maxi(0,stage.hours)]
    _light.visible = night > 0. and not stage.blackout
    _station.set_shader_parameter("night",night)

func _rod(a: Vector3, b: Vector3) -> Transform3D:
    var line := b-a
    var axis := Basis(Quaternion(TOP,line.normalized()))
    return Transform3D(axis.scaled_local(Vector3(1.,line.length()+.008,1.)),(a+b)*.5)

func _supply(t: float):
    if is_equal_approx(_hose_ratio,t):
        return
    _hose_ratio = t
    var extended := smoothstep(.0,.25,t)*(1.-smoothstep(.78,1.,t))
    var cradle := _pump+Vector3(-.231,1.154,.581)
    var socket: Vector3 = _car.transform * Vector3(.952,.728,1.549) - root.position
    _nozzle.position = cradle.lerp(socket,extended)+Vector3(-.17,.24,.08)*sin(PI*extended)
    _nozzle.rotation.y = lerpf(-.28,_car.rotation.y,extended)
    var feed := _pump+Vector3(0.,.88,.62)
    var handle := _nozzle.transform * Vector3(.272,-.226,0.)
    var from_pump := feed+Vector3(.1,-.86,.556)
    var to_grip := handle+Vector3(-.09,-.863,.09)
    from_pump.y = maxf(.07,from_pump.y)
    to_grip.y = maxf(.07,to_grip.y)
    var previous := feed
    for i in SEGMENTS:
        var u := float(i+1)/SEGMENTS
        var p := feed.bezier_interpolate(from_pump,to_grip,handle,u)
        _hose.set_instance_transform(i,_rod(previous,p))
        previous = p

func _gauge(level: float):
    _level = level
    _needle.rotation.x = lerpf(-1.74,1.74,level)
    _station.set_shader_parameter("level",level)

func _sprinkle(t: float):
    # All droplets share one mesh and one draw call. Advancing only from the
    # service clock keeps spray, cloth and paint in sync through a pause.
    for i in _drops.instance_count:
        var u := fposmod(t*8.4+i*.618034,1.)
        var side := -1. if i%2 else 1.
        var front := -1. if i%4 < 2 else 1.
        var x := side*(.803+u*(.165+.32*sin(i*2.39)))
        var z := front*(.272+u*(.28+.32*cos(i*1.13)))
        var y := -.17-u*.47-.86*u*u
        var r := (.027+.012*sin(3.85*i))*(1.-smoothstep(.77,1.,u))
        var stretch := 2.16
        if i%8 < 4:
            # Foam kicked up from the wet cloth across both faces of the drum.
            x = .87*sin(i*1.93)+side*u*.22
            y = -.52+u*(1.26+.27*sin(i*1.11))-1.52*u*u
            z = front*(.263+u*(.33+.29*absf(cos(i*1.18))))
            stretch = 1.18
            r *= 1.23
        _drops.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(r,stretch*r,r)),Vector3(x,y,z)))

func _wash(t: float):
    _bridge.visible = t>0. and t<1.
    _arm.visible = _bridge.visible
    if not _bridge.visible:
        return
    var deploy := smoothstep(0.,.18,t)*(1.-smoothstep(.82,1.,t))
    var distance := lerpf(-1.89,1.89,_progress)
    var height := 1.314+.328*(1.-smoothstep(.24,1.23,absf(distance-.106)))
    var hinge := _pump+Vector3(-.24,1.765,0.)
    var car_space := Transform3D(Basis(Vector3.UP,_car.rotation.y),_car.position-root.position)
    _bridge.position = hinge.lerp(car_space * Vector3(0.,height,distance),deploy) + TOP*(.38*sin(deploy*PI))
    _bridge.basis = car_space.basis.scaled(Vector3.ONE*maxf(.001,deploy))
    _arm.transform = _rod(hinge, _bridge.position+TOP*.116)
    _drum.rotation.x = 21.*TAU*t
    _sprinkle(t)

func tick(f, m, state: Dictionary, dt: float):
    if not is_instance_valid(f.stage) or not is_instance_valid(m.car):
        release()
        return
    if not is_instance_valid(root) or root.get_parent()!=f.stage or m.car!=_car:
        mount(f,m)
    daylight(f.stage)
    var fuel: float = state.get("fuel",64.)*.01
    var filling: float = state.ratio if state.service=="fuel" else 0.
    var washing: float = state.ratio if state.service=="wash" else 0.
    _progress = smoothstep(.18,.82,washing)
    _gauge(lerpf(fuel,1.,smoothstep(.22,.8,filling)))
    _station.set_shader_parameter("docked",state.docked)
    _supply(filling)
    _wash(washing)
    _spin = fposmod(_spin+m.speed*dt/(.342*Rules.Roads.SIZE),TAU)
    _reverse.visible = state.gear<0 and f.stage.hours>0
    var coat: ShaderMaterial = _car.coating
    coat.set_shader_parameter("spin",_spin)
    coat.set_shader_parameter("steer",m.steer)
    coat.set_shader_parameter("reversing",state.gear<0)
    coat.set_shader_parameter("dirt",state.dirt)
    coat.set_shader_parameter("sweep",_progress)
    coat.set_shader_parameter("rinse",1.-smoothstep(.82,1.,washing))

# Keep only the roadside fixture if the player steps out here.
func park():
    if is_instance_valid(root) and is_instance_valid(_car):
        _supply(0.)
        _wash(0.)
    if is_instance_valid(_reverse):
        _reverse.free()
    _reverse = null
    if is_instance_valid(_car) and _car.coating.shader == Touring:
        _car.coating.shader = _finish
        _car.coating.set_shader_parameter("paint",Color(_car.PAINTS[_car.paint]))
    _finish = null
    _car = null
    _spin = 0.

func release():
    park()
    if is_instance_valid(root):
        root.free()
    root = null
    _hose = null
    _drops = null
    _station = null
    _hose_ratio = -1.
