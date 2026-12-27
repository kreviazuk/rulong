extends RefCounted
# One vertex-colour surface per rigid part. UV.x identifies glass, reflectors
# and instrument lamps. UV.y stores the level at which a fuel segment lights.
const Rules = preload("../rules/drive.gd")
const CREAM := "fff0cb"
const CHROME := "b2c7c5"
const INK := "193648"
const PETROL := "126274"
const SEA := "21abac"
const MINT := "7afde0"
const VERMILION := "db5034"
const BUTTER := "ffbe48"
const BULB := "ffefa1"
enum { ENAMEL, LIGHT, EDGE, GAUGE, STEEL }

var cube: Array
var cylinder: Array
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var channels := PackedVector2Array()
var indices := PackedInt32Array()

func _init():
    var b := BoxMesh.new()
    b.size = Vector3.ONE
    cube = b.surface_get_arrays(0)
    var c := CylinderMesh.new()
    c.radial_segments = 16
    c.rings = 0
    c.top_radius = 1.
    c.bottom_radius = 1.
    c.height = 1.
    cylinder = c.surface_get_arrays(0)

func _add(shape: Array, center: Vector3, size: Vector3, tint: String, basis: Basis, code: int, value: float = 0.):
    var offset := vertices.size()
    var color := Color(tint)
    var normal_basis := basis.scaled_local(Vector3.ONE / size)
    var matrix := Transform3D(basis.scaled_local(size), center)
    vertices.append_array(matrix * shape[Mesh.ARRAY_VERTEX])
    for n in shape[Mesh.ARRAY_NORMAL]:
        normals.append((normal_basis * n).normalized())
        colors.append(color)
        channels.append(Vector2(code, value))
    for i in shape[Mesh.ARRAY_INDEX]:
        indices.append(i + offset)

func _finish() -> ArrayMesh:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_TEX_UV] = channels
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    vertices.clear()
    normals.clear()
    colors.clear()
    channels.clear()
    indices.clear()
    return mesh

func _box(p: Vector3, w: float, h: float, d: float, tone: String, tag := ENAMEL, basis := Basis.IDENTITY):
    _add(cube, p, Vector3(w,h,d), tone, basis, tag)

func _rim(p: Vector3, r: float, length: float, tone: String, tag := ENAMEL, axis := Vector3.UP):
    _add(cylinder, p, Vector3(r,length,r), tone, Basis(Quaternion(Vector3.UP,axis)), tag)

# A lozenge in plan, with the long edge parallel to the kerb.
func _oval(p: Vector3, width: float, h: float, depth: float, tone: String, tag := ENAMEL):
    var r := width * .5
    _box(p, width, h, depth - width, tone, tag)
    for s in [-1.,1.]:
        _rim(p + Vector3.BACK * ((depth - width) * .5 * s), r, h, tone, tag)

func _pump():
    var p := Rules.PUMP - Rules.BAY
    var base := Vector3(p.x, 0., p.y)
    _oval(base + Vector3.UP*.108, Rules.PUMP_HALF.x*2., .216, Rules.PUMP_HALF.y*2., INK)
    _oval(base + Vector3.UP*.218, .69, .038, 1.34, CHROME, STEEL)
    _oval(base + Vector3.UP*.55, .55, .65, 1.11, VERMILION)
    _oval(base + Vector3.UP*.325, .57, .06, 1.12, CREAM)
    _oval(base + Vector3.UP*.866, .59, .065, 1.16, INK)
    _oval(base + Vector3.UP*.918, .605, .039, 1.18, CHROME, STEEL)
    _oval(base + Vector3.UP*1.27, .58, .68, 1.15, CREAM)
    _oval(base + Vector3.UP*1.61, .62, .06, 1.19, PETROL)
    _oval(base + Vector3.UP*1.66, .64, .05, 1.22, BULB, LIGHT)
    _oval(base + Vector3.UP*1.724, .66, .086, 1.26, VERMILION)
    _oval(base + Vector3.UP*1.777, .57, .036, 1.18, BUTTER)
    for s in [-1.,1.]:
        for i in 5:
            _box(base + Vector3(.278*s,.51+i*.052,0), .013,.023,.35, INK)
        for i in 3:
            _rim(base + Vector3(0.,1.189+i*.096,.573*s),.031,.018,[VERMILION,BUTTER,SEA][i], LIGHT, Vector3.BACK)
    # Brass gauge surround, twelve ticks and a bar of individually lit cells.
    var face := base + Vector3(-.305,1.335,0.)
    _box(face - Vector3.UP*.052, .042,.536,.585, INK)
    _rim(face, .202,.065, BUTTER, STEEL, Vector3.RIGHT)
    _rim(face, .179,.069, CREAM, ENAMEL, Vector3.RIGHT)
    for i in 13:
        var angle := (float(i)-6.)*.29
        _box(face + Vector3(-.037,cos(angle)*.147,sin(angle)*.147), .01,.031,.012,
            VERMILION if i>9 else INK, ENAMEL, Basis(Vector3.RIGHT,angle))
    for i in 10:
        _add(cube,face + Vector3(-.027,-.253,(i-4.5)*.052),Vector3(.019,.046,.041),
            MINT,Basis.IDENTITY,GAUGE,(i+.5)/10.)
    for s in [-1.,1.]:
        _rim(base + Vector3(-.299,.992,.186*s),.042,.038,
            BUTTER if s>0. else SEA,LIGHT,Vector3.RIGHT)
    # Art-deco globe. A double-sided illuminated pump pictogram faces traffic.
    _rim(base + Vector3.UP*2.075,.063,.57, CHROME, STEEL)
    var globe := base + Vector3.UP*2.56
    _rim(globe,.468,.159, INK, ENAMEL, Vector3.BACK)
    _rim(globe,.437,.176, BUTTER, LIGHT, Vector3.BACK)
    _rim(globe,.39,.193, PETROL, ENAMEL, Vector3.BACK)
    for s in [-1.,1.]:
        var icon: Vector3 = globe + Vector3.BACK*(s*.101)
        _box(icon - Vector3.RIGHT*.048,.241,.407,.024, CREAM, LIGHT)
        _box(icon + Vector3(-.048,.089,.02*s),.17,.119,.026, SEA)
        _box(icon + Vector3(-.048,-.208,0.),.32,.049,.028, CREAM, LIGHT)
        _box(icon + Vector3(.138,-.067,0.),.167,.039,.025, CREAM, LIGHT)
        _box(icon + Vector3(.202,.001,0.),.039,.162,.025, CREAM, LIGHT)
        _box(icon + Vector3(.167,.12,0.),.041,.126,.025, CREAM, LIGHT, Basis(Vector3.BACK,.71))
        _rim(icon + Vector3(.179,.11,0.),.021,.038, BUTTER, LIGHT, Vector3.BACK)
    # Hose outlet and cradle on the south end.
    _rim(base+Vector3(0.,.88,.561),.068,.119,INK,ENAMEL,Vector3.BACK)
    _box(base+Vector3(-.15,1.14,.51),.115,.17,.095,INK)

func _bollard(p: Vector2):
    var r := Rules.POST_RADIUS
    var base := Vector3(p.x, 0., p.y)
    _rim(base+Vector3.UP*.043,r,.086,INK)
    _rim(base+Vector3.UP*.369,r*.706,.59,BUTTER)
    for y in [.217,.413]:
        _rim(base+Vector3.UP*y,r*.734,.084,INK)
    _rim(base+Vector3.UP*.644,r*.76,.041,CHROME,STEEL)
    _rim(base+Vector3.UP*.699,r*.717,.07,BULB,LIGHT)
    _rim(base+Vector3.UP*.764,r*.726,.065,PETROL)

func foundation() -> ArrayMesh:
    _pump()
    for post in Rules.POSTS:
        _bollard(post - Rules.BAY)
    return _finish()

func inlay() -> ArrayMesh:
    # Recessed rubber mat, raised corner reflectors and chevrons indicating
    # the reversing direction. Mat stays below the original tyre shadow.
    var w := Rules.HALF.x
    var l := Rules.HALF.y
    _box(Vector3(0,.002,0),2.*w,.006,2.*l,"34505a")
    for side in [-1.,1.]:
        _box(Vector3(side*w,.01,0),.072,.018,2.*l,CREAM,EDGE)
        _box(Vector3(0,.01,side*l),2.*w,.018,.072,CREAM,EDGE)
        for j in 7:
            var at := Vector3(side*(w-.072),.015,(j-3)*.847)
            _box(at,.095,.026,.316,INK)
            _box(at + Vector3.UP*.016,.064,.012,.238,MINT,EDGE)
        for sign_z in [-1.,1.]:
            _box(Vector3(side*(w-.188),.016,sign_z*(l-.09)),.376,.014,.105,BUTTER,LIGHT)
        for z in [-1.77,-1.35,1.02,1.44]:
            _box(Vector3(side*.276,.008,z),.663,.005,.089,SEA,EDGE,Basis(Vector3.UP,side*.49))
    return _finish()

func needle() -> ArrayMesh:
    _box(Vector3(0.,.061,0.),.014,.169,.019, VERMILION)
    _rim(Vector3.ZERO,.028,.028, INK, ENAMEL, Vector3.RIGHT)
    return _finish()

func nozzle() -> ArrayMesh:
    # Origin is at the filler socket on the right rear quarter.
    _rim(Vector3(.078,0.,0.),.026,.185, CHROME,STEEL,Vector3.RIGHT)
    _rim(Vector3(.108,0.,0.),.073,.034, INK,ENAMEL,Vector3.RIGHT)
    _box(Vector3(.217,0.,0.),.161,.112,.095,SEA)
    _box(Vector3(.261,-.103,0.),.074,.198,.074,INK,ENAMEL,Basis(Vector3.BACK,.17))
    _box(Vector3(.192,-.15,0.),.099,.028,.061,BUTTER)
    _box(Vector3(.148,-.098,0.),.023,.121,.04,BUTTER)
    _rim(Vector3(.271,-.2,0.),.046,.059, CHROME,STEEL)
    return _finish()

func carrier() -> ArrayMesh:
    _box(Vector3.ZERO,2.095,.12,.203, PETROL)
    _box(Vector3(0.,.061,0.),1.62,.035,.209, CREAM)
    _rim(Vector3(0.,.086,0.),.133,.056, INK)
    for s in [-1.,1.]:
        _box(Vector3(1.01*s,-.162,0.),.099,.43,.191, CHROME,STEEL)
        _box(Vector3(1.01*s,-.024,0.),.176,.168,.246, VERMILION)
        _rim(Vector3(1.01*s,.092,0.),.059,.083, BULB,LIGHT)
        _rim(Vector3(1.01*s,-.354,0.),.098,.183, INK,ENAMEL,Vector3.RIGHT)
        for z in [-.272,.272]:
            _box(Vector3(.803*s,-.051,z*.5),.052,.066,.322, INK)
            _rim(Vector3(.803*s,-.12,z),.049,.113, SEA)
    return _finish()

func roller() -> ArrayMesh:
    _rim(Vector3.ZERO,.11,1.969,CHROME,STEEL,Vector3.RIGHT)
    # Overlapping flexible cloth vanes twisted into a helix around the axle.
    for i in 21:
        var x := (i-10.)*.087
        var radius := .306 - .029*cos(i*.56)
        for j in 12:
            var a := TAU*j/12.+i*.23
            var tone: String = [PETROL,SEA,"62dadd",CREAM,SEA,"46cbd9"][posmod(j+i/4,6)]
            var spin := Basis(Vector3.RIGHT,a)
            _box(spin*Vector3(x,radius*.61,.026),.089,radius*.87,.072,tone,ENAMEL,
                spin*Basis(Vector3.RIGHT,-.23))
    return _finish()
