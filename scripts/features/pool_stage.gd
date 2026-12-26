extends "res://scripts/features/lights/live_stage.gd"

const Table=preload("res://scripts/features/pool_table.gd")
const S=.01
const IVORY="fff8dc"
const GREEN="0e755e"
const BALL="""
shader_type spatial;
uniform vec3 paint : source_color;
uniform bool striped;
varying vec3 local;
void vertex(){local=normalize(VERTEX);}
void fragment(){
 float edge=abs(local.x);
 ALBEDO=striped?mix(paint,vec3(1.,.948,.804),smoothstep(.54,.60,edge)):paint;
 METALLIC=.042;
 ROUGHNESS=.19;
 CLEARCOAT=.83;
 CLEARCOAT_ROUGHNESS=.19;
 float light=pow(max(0.,dot(NORMAL,normalize(vec3(-.47,.54,.68)))),24.);
 EMISSION=vec3(.85,.91,1.)*light*.66;
}
"""
var previous=PackedVector2Array()

static func place(p,y=.0):
 return Vector3((p.x-500.)*S,y,(p.y-250.)*S)

func build(box,palette):
 ortho(rect.size.y*10./box.size.x,Vector3(0,10,0))
 camera.look_at(Vector3.ZERO,Vector3.FORWARD)
 var p=painter()
 p.b(0,-.27,0,10.64,.43,5.64,"482934")
 p.b(0,-.14,0,10.62,.25,5.62,"a95635")
 p.b(0,-.067,0,10.,.134,5.,GREEN)
 p.b(-2.5,.004,0,.014,.008,5.,"5ca883")
 for side in [-1.,1.]:
  p.tube(2.5*side,.011,0,.029,.011,"cedeb6")
  for horizontal in [true,false]:
   var x=0. if horizontal else 5.13*side
   var z=2.63*side if horizontal else 0.
   for band in [[.27,.045,"763d33"],[.24,.081,"b6703e"],[.17,.092,"d68950"]]:
    p.b(x,0,z,10.36 if horizontal else band[0],band[1]*2.,band[0] if horizontal else 5.22,band[2])
   p.b(x*.988,.102,z*.977,10.19 if horizontal else .13,.076,.13 if horizontal else 5.1,"1b9571")
   p.b(x*1.026,.059,z*1.051,10.53 if horizontal else .034,.038,.034 if horizontal else 5.32,"eeb763")
  for i in 3:
   p.tube(side*5.19,.155,(i-1)*1.25,.029,.021,IVORY)
   for half in [-1.,1.]:p.tube(half*(i+1)*1.25,.155,side*2.68,.029,.021,IVORY)
 for pocket in Table.POCKETS:
  var pos=place(pocket)
  for band in [[.35,.143,"e9a655"],[.32,.15,"4e2628"],[.28,.159,"0b1121"]]:
   p.tube(pos.x,band[1],pos.z,band[0],.012,band[2])
 put("felt",p)
 var ball=SphereMesh.new()
 ball.radius=Table.R*S
 ball.height=ball.radius*2.
 ball.rings=14
 ball.radial_segments=26
 var coat=Shader.new()
 coat.code=BALL
 p.oval(0,0,0,.168,.013,.171,"044838")
 put("shadow0",p)
 previous.resize(16)
 for i in 16:
  if i:copy("shadow"+str(i),"shadow0")
  var obj=MeshInstance3D.new()
  obj.mesh=ball
  var material=ShaderMaterial.new()
  material.shader=coat
  material.set_shader_parameter("paint",palette[i if i<=8 else i-8])
  material.set_shader_parameter("striped",i>8)
  obj.material_override=material
  room.add_child(obj)
  nodes[i]=obj
  previous[i]=Vector2.INF
 p.tube(-.49,0,0,.033,.98,"efb969",90)
 p.tube(-.868,0,0,.051,.264,"733739",90)
 p.tube(-.742,0,0,.054,.028,"ffd072",90)
 p.tube(-.055,0,0,.035,.09,IVORY,90)
 p.tube(-.01,0,0,.037,.02,"77deec",90)
 put("cue",p)
 finish(p)
 for child in room.get_children():
  if child is DirectionalLight3D:
   child.light_energy=.5
   child.shadow_enabled=true
   child.shadow_opacity=.39
   child.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
   child.directional_shadow_max_distance=14.

func draw(g,f,box,art):
 if not host:mount(g)
 var frame=box.grow(31.)
 if begin(str(box.size),frame,"122738"):build(box,art.PAINT)
 var t=f.game.table
 for i in 16:
  var obj=nodes[i]
  var shadow=nodes["shadow"+str(i)]
  var preview=i==0 and f.game.hand
  obj.visible=t.can_place(f.spot) if preview else not t.sunk[i]
  shadow.visible=obj.visible
  if not obj.visible:
   previous[i]=Vector2.INF
   continue
  var pos=f.spot if preview else t.pos[i]
  obj.position=place(pos,Table.R*S)
  shadow.position=place(pos+Vector2(1.2,2.6),.01)
  var travel=pos-previous[i]
  if previous[i].is_finite() and t.moving and travel.length()>.001:
   var axis=Vector3(travel.y,0,-travel.x).normalized()
   obj.basis=(Basis(axis,travel.length()/Table.R)*obj.basis).orthonormalized()
  elif not t.moving:obj.basis=Basis.IDENTITY
  previous[i]=pos
 var cue=nodes.cue
 cue.visible=not t.moving and not f.game.hand
 if cue.visible:
  var pull=f.power*14.
  if f.game.turn==1:pull*=sin(clampf(f.wait/.8,0.,1.)*PI)
  var scale=box.size.x/Table.SIZE.x
  var pos=box.position+t.pos[0]*scale
  var tip=pos-f.aim*(Table.R*scale+5.+pull)
  var butt=art.ray_end(frame,pos,-f.aim,241.)
  cue.visible=(tip-butt).dot(f.aim)>12.
  cue.rotation.y=-f.aim.angle()
  cue.scale.x=maxf(.001,tip.distance_to(butt)*S/scale)
  cue.position=place((tip-box.position)/scale,.241)
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.ui.draw_texture_rect(view.get_texture(),frame,false)
