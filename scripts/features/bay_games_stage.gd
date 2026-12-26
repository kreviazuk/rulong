extends "res://scripts/features/lights/live_stage.gd"

# All table coordinates are the same logical pixels as the touch regions.
# Keep the overhead lens fixed, including during a flip or a tile claim.
const IVORY="fff8e6"
const BLACK="182535"
const GOLD="ffbe3c"
const OAK="b4683c"
const S=.01
var live=[]

func clear():
 live.clear()
 super.clear()

func present(g):
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.ui.draw_texture_rect(view.get_texture(),Rect2(g.origin+rect.position,rect.size),false)

func lighting():
 for child in room.get_children():
  if child is DirectionalLight3D:
   child.light_energy=.59
   child.shadow_enabled=true
   child.shadow_opacity=.47
   child.rotation_degrees=Vector3(-47,-25,0)
   child.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
   child.directional_shadow_max_distance=12.

func grid(g,f,base,dx):
 if not host:mount(g)
 var rev=f.kind=="reversi"
 var b=f.board
 if begin(f.kind,Rect2(10,53,402,404),"78472e"):
  ortho(4.04,Vector3(0,9.,0))
  camera.look_at(Vector3.ZERO,Vector3.FORWARD)
  lighting()
  var p=painter()
  p.b(0,-.149,0,3.989,.09,3.99,"7d4428")
  p.b(0,-.092,0,3.944,.068,3.944,OAK)
  p.b(0,-.076,0,3.88,.071,3.88,"ffc577")
  p.b(0,-.03,0,3.836,.06,3.836,"19735e" if rev else "e9af60")
  var span=3.68 if rev else 3.5
  var ink="0b403b" if rev else "8b5232"
  for j in (9 if rev else 15):
   var pos=-span*.5+j*dx*S
   p.b(pos,.004,0,.013,.009,span,ink)
   p.b(0,.005,pos,span,.011,.013,ink)
  if not rev:
   for x in [-1.,0.,1.]:
    for z in [-1.,0.,1.]:p.tube(x,.011,z,.035,.009,ink)
  put("board",p)
  var cylinder=CylinderMesh.new()
  cylinder.top_radius=1.
  cylinder.bottom_radius=1.
  cylinder.radial_segments=30
  cylinder.rings=0
  cylinder.height=1.
  p.shapes[1]=cylinder.surface_get_arrays(0)
  var radius=dx*.00432
  for side in [-1.,1.]:
   var tone=BLACK if side>0. else IVORY
   var edge="36465b" if side>0. else "e3d7bb"
   if rev:
    p.tube(0,.018*side,0,radius,.036,edge)
    p.tube(0,.04*side,0,radius*.948,.017,tone)
    p.tube(0,.051*side,0,radius*.76,.009,edge)
    p.tube(0,.057*side,0,radius*.724,.009,tone)
   else:
    p.oval(0,.049*side,0,radius,.052,radius,tone)
  put("disc",p).visible=false
  finish(p)
  for id in b.cells.size():copy(id,"disc")
 for n in b.cells.size():
  var col=b.cells[n]
  var preview=not col and f.selected==n and f.mode=="play"
  var piece=nodes[n]
  piece.visible=col>0 or preview
  if not piece.visible:continue
  if preview:col=f.player
  var at=base+Vector2(n%b.size,n/b.size)*dx-rect.get_center()
  var frac=f.anim/.26 if n in b.flips else 0.
  var raise=sin(frac*PI)*dx*.0044
  if b.last==n:raise+=.149*pow(f.anim/.26,2)
  piece.position=Vector3(at.x*S,(.07 if rev else .025)+raise,at.y*S)
  piece.rotation.z=PI*((col-1)+frac)
  piece.scale=Vector3.ONE*(.86 if preview else 1.)
 present(g)

func _tile_mesh(p,key):
 var back=key=="reverse"
 var highlight=key=="lit"
 var rim=GOLD if highlight else "d5bb85"
 var top="228478" if back else ("ffe994" if highlight else IVORY)
 # Separate front chamfer, ivory body and a lower band of coloured resin.
 p.b(0,-.011,-.083,.931,.92,.125,"16685c" if not highlight else "a46b2e")
 p.b(0,-.028,-.015,.957,.915,.139,rim)
 p.b(0,.018,.054,.971,.883,.069,rim)
 p.b(0,.032,.09,.925,.83,.036,top)
 p.b(0,.032,.111,.89,.847,.011,top)
 if back:
  p.b(0,.034,.131,.12,.671,.023,"62b49d")
  for side in [-1.,1.]:
   p.b(.368*side,.038,.129,.048,.697,.018,"7bbfac")
 put(key,p).visible=false

func table(g,m):
 if not host:mount(g)
 if begin("mahjong",Rect2(14,62,898,390),"693722"):
  ortho(3.9,Vector3(0,0,9.))
  lighting()
  var p=painter()
  p.b(0,0,-.32,8.96,3.887,.17,"b66f44")
  p.b(0,.016,-.225,8.908,3.81,.091,"f0b16d")
  p.b(0,.011,-.171,8.82,3.73,.091,"12514f")
  p.b(0,-.53,-.084,8.69,.615,.084,"0b3c42")
  p.b(0,-1.773,-.093,8.58,.085,.081,"083a3d")
  for row in 4:
   var y=(257.-97.5-row*50)*S
   p.b(0,y,-.104,8.723,.472,.048,"17605a")
   p.b(1.84,y,-.053,4.92,.433,.064,"0c4543")
  put("mahjong",p)
  p.b(0,0,0,8.726,.479,.023,"73bc8d")
  p.b(0,0,.014,8.668,.44,.014,"257965")
  p.b(1.84,0,.024,4.92,.394,.01,"105853")
  put("active",p)
  for key in ["lit","ivory","reverse"]:_tile_mesh(p,key)
  finish(p)
 for obj in live:obj.visible=false
 live.clear()
 var turn=m.winner if m.phase=="end" else (0 if m.phase=="claim" else m.turn)
 nodes.active.visible=turn>=0
 nodes.active.position=Vector3(0,(257.-97.5-posmod(turn-1,4)*50)*S,-.05)
 present(g)

func tile(x,y,w,h,key):
 var i=live.size()
 var node=nodes[i] if nodes.has(i) else copy(i,key)
 node.mesh=meshes[key]
 node.visible=true
 var centre=Vector2(x+w*.5,y+h*.5)-rect.get_center()
 node.position=Vector3(centre.x*S,-centre.y*S,.112 if key=="lit" else .073)
 node.rotation.x=-.103
 node.scale=Vector3(w*S,h*S,minf(.72,w*.016))
 live.append(node)
