extends RefCounted

const Rules=preload("res://scripts/features/quay/rings_rules.gd")
const INK="173445"
const CREAM="fff6da"
const GOLD="ffd358"
const AQUA="72e5ce"
const CORAL="ff8e78"
const LANES=[CORAL,AQUA,GOLD]
const NAMES=["Crab","Penguin","Turtle","Octopus","Sailor Seal","Pufferfish","Sea Otter","Crown Whale","Crown Orca"]
const MISSES={"graze":"Grazed the rim!","bounce":"Bounced off!","miss":"Wide of the mark","repeat":"Already caught"}
var shadow
var guide
var path_dots

# Keep both the chalk guide and the travelling shadow on the table, behind
# the toys. A flat canvas ellipse would cut across faces in the next row.
func _hoop(room,inside,outside,tone):
 var shape=TorusMesh.new()
 shape.inner_radius=inside
 shape.outer_radius=outside
 shape.rings=64
 shape.ring_segments=6
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color=Color(tone)
 shape.material=mat
 var mark=MeshInstance3D.new()
 mark.mesh=shape
 mark.scale.y=.018
 mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(mark)
 return mark

func sync(game):
 if not is_instance_valid(shadow):
  shadow=_hoop(game.stage.room,Rules.INNER-.065,Rules.OUTER+.045,"23192980")
  guide=_hoop(game.stage.room,Rules.INNER,Rules.OUTER,"fffbb9ec")
  guide.mesh.material.render_priority=1
  path_dots=_beads(game.stage.room)
 var aiming=game.phase=="aim" and (game.armed or game.from_ring)
 var in_air=game.phase=="air"
 var p=game.ring_position()
 shadow.visible=game.phase in ["ready","aim","air"]
 shadow.position=Vector3(p.x,.119 if p.z>3.77 else .032,p.z)
 guide.visible=aiming or in_air
 path_dots.visible=aiming
 if aiming:_trajectory(game)
 if guide.visible:
  guide.position=Vector3(game.goal.x,.038,game.goal.y)
  if aiming:shadow.position=guide.position-Vector3.UP*.006
  guide.mesh.material.albedo_color=Color("fffbe4e9" if game.armed else "fffbc786")

func release():
 # The meshes belong to the private viewport.
 shadow=null
 guide=null
 path_dots=null

func _star(h,x,y,r,tone):
 if r<.5:return
 var path=[]
 for i in 10:
  path.append(Vector2(x,y)+Vector2.from_angle(i*TAU/10.-PI*.5)*r*(1. if i%2==0 else .54))
 h.poly(path,tone)

func _panel(h,x,y,w,height,radius=16):
 h.box(x,y+3,w,height,"101a2f56",radius)
 h.box(x,y,w,height,INK,radius)

func _scoreboard(h,game):
 _panel(h,12,9,171,42)
 _star(h,34,30,12,GOLD)
 h.text("Score",78,30,18,CREAM,55)
 h.text(game.score,142,30,23,GOLD,66)
 _panel(h,756,9,232,42)
 h.text("%d ring%s"%[game.left,"" if game.left==1 else "s"],802,30,18,CREAM,78)
 for i in Rules.COUNT:
  var x=852+i*23
  var used=i<Rules.COUNT-game.left
  h.dot(x,30,9,"46616a" if used else game.stage.COLORS[i])
  h.dot(x,30,5,INK)
  if not used:h.dot(x-4,25,1.6,CREAM)
 for lane in 3:
  var anchor=Rules.spot([0,4,7][lane],0.)
  var y=Rules.screen(Rules.contact(anchor)).y-19
  var tone=LANES[lane]
  _panel(h,12,y-18,83,36,12)
  if lane==2:
   h.poly([Vector2(23,y+5),Vector2(20,y-6),Vector2(27,y-2),Vector2(31,y-9),
    Vector2(35,y-2),Vector2(42,y-6),Vector2(39,y+5)],tone)
   h.line(24,y+8,38,y+8,tone,2)
  elif lane==1:
   h.line(21,y,41,y,tone,2.6)
   for side in [-1,1]:
    for end in [-1,1]:h.line(31+10*side,y,31+4*side,y+6*end,tone,2.6)
  else:
   h.oval(31,y,11,7,tone)
   h.oval(31,y,7,4,INK)
  h.text(Rules.VALUE[lane],67,y,21,tone,49)

# Draw the whole arc as a single batch. Descending beads disappear behind
# the prize instead of tracking over its face on the last part of the arc.
func _beads(room):
 var ball=SphereMesh.new()
 ball.radial_segments=12
 ball.rings=6
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 ball.material=mat
 var rim=StandardMaterial3D.new()
 rim.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 rim.albedo_color=Color(INK)
 rim.cull_mode=BaseMaterial3D.CULL_FRONT
 rim.grow=true
 rim.grow_amount=.15
 mat.next_pass=rim
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.mesh=ball
 batch.instance_count=ceili(15*Rules.travel(Rules.FAR_LEFT))
 var dots=MultiMeshInstance3D.new()
 dots.multimesh=batch
 dots.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(dots)
 return dots

func _trajectory(game):
 var batch=path_dots.multimesh
 var count=roundi(15*game.duration)
 batch.visible_instance_count=count-1
 var flash=fmod(game.clock*1.4,1.)
 for i in range(1,count):
  var u=float(i)/count
  var point=Rules.position_at(game.goal,u*game.duration)
  var pulse=maxf(0.,1.-absf(flash-u)*8.)
  var diameter=2.*(3.2+1.8*pulse)/Rules.SCALE
  batch.set_instance_transform(i-1,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*diameter),point))
  batch.set_instance_color(i-1,Color(CREAM).lerp(Color(GOLD),pulse))

func _landing(h,game):
 var pixel=Rules.screen(Rules.contact(game.goal))
 var t=clampf(game.elapsed/Rules.REST,0.,1.)
 var hit=game.outcome=="hit"
 var tone=GOLD if hit else (AQUA if game.outcome=="graze" else CORAL)
 if hit:
  for i in 10:
   var a=i*TAU/10.
   var q=pixel+Vector2(cos(a),sin(a)*.72)*(48.+50.*sqrt(t))
   q.y-=22.+16.*t
   _star(h,q.x,q.y,9.*sin(PI*t),GOLD if i%2 else CREAM)
 # The top gap is clear even while a crowned prize hops in celebration.
 var x=500.
 var y=32.-9.*sqrt(t)
 var label=NAMES[game.winner]+"  +%d"%game.earned if hit else MISSES[game.outcome]
 var w=204 if hit else 188
 _panel(h,x-w*.5,y-17,w,34,14)
 h.text(label,x,y,21,tone,w-16)

func _tips(h,game):
 var left="Hold and drag up to aim"
 var right="Release to toss"
 if game.phase=="aim":
  left="Slide down to cancel" if game.armed else "Drag up to aim"
  right="Release to toss" if game.armed else "Release to cancel"
 elif game.phase=="air":
  left="Catch each toy once"
  right="Lead the moving row"
 elif game.phase=="rest":
  left="%d of 9 caught"%game.rings.size()
  right={"hit":"Nice catch!","graze":"A little closer","bounce":"Aim for the center",
   "miss":"Try the front row","repeat":"Try a new toy"}[game.outcome]
 elif game.done:
  left="%d of 9 caught"%game.rings.size()
  right="Six rings thrown"
 elif game.left<Rules.COUNT:
  right="Catch each toy once"
 if game.streak and game.left and game.phase in ["ready","rest"]:
  right="Next hit   +%d bonus"%Rules.BONUS if game.streak==1 else "%d in a row   +%d next"%[game.streak,game.streak*Rules.BONUS]
 _panel(h,116,384,280,47)
 _panel(h,604,384,280,47)
 h.text(left,256,407,19,CREAM,260)
 h.text(right,744,407,19,GOLD,260)
 if game.phase=="aim" and game.armed:
  var power=Rules.velocity(game.goal).length()/Rules.velocity(Rules.FAR_LEFT).length()
  h.box(635,421,218,4,"385362",2)
  h.box(635,421,218*power,4,GOLD,2)
 elif game.phase=="ready" or (game.phase=="aim" and not game.armed):
  var y=Rules.screen(Rules.START).y
  for dy in [0,9]:
   for side in [-1,1]:h.line(500,y-10+dy,500+side*10,y-2+dy,CREAM,3)

func draw(h,game):
 _scoreboard(h,game)
 if game.phase=="rest":_landing(h,game)
 _tips(h,game)
