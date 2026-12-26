extends SceneTree
# Run with --headless --audio-driver Dummy -s tools/lights_architecture_test.gd -- --smoke --coast
const Build=preload("res://scripts/features/lights/build.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Stage=preload("res://scripts/features/lights/hearth_stage.gd")
const Room=Build.Workshop.Rooms
const P=Build.Plan
const A=Build.Art
var h=Desk.new()
var checks=0
var failures=0
var visual=false

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 run.call_deferred()

func verify(draft,base,level,title):
 check(draft.issue=="",title+" "+draft.issue)
 check(draft.rows[P.ENTRY][1]==0,title+" clear stairs")
 check(Room.access(draft.rows).size()==54,title+" routes")
 var copy=base.duplicate(true)
 for i in 54:copy.cells[level*54+i]=draft.rows[i]
 check(P.valid(JSON.parse_string(JSON.stringify(copy)),{"day":1}),title+" valid")
 for i in 54:
  if draft.rows[i][1]!=0:
   check(not P.route(copy.cells,level,P.ENTRY,i).is_empty(),title+" can use fixture "+str(i))

func blueprints():
 var spec=Room.new()
 for site in 8:
  spec.defaults(site)
  var base=P.create(site)
  var before=base.duplicate(true)
  for level in 3:
   spec.yard=false
   spec.fit=1
   spec.kind=Room.BUILD
   spec.room=(site+level)%5
   var whole=spec.propose(base.cells,level,0,53,{})
   verify(whole,base,level,"room %d/%d"%[site,level])
   check(whole.placed==Room.SUITES[spec.room].size() and whole.rows[53].size()==6,"suite and outside corner")
   spec.yard=true
   spec.fence=level
   var yard=spec.propose(base.cells,level,53,0,{})
   verify(yard,base,level,"yard %d/%d"%[site,level])
   check(yard.rows[0][0]==Room.SITE_PATH[site],"lot finish")
  check(base==before,"preview isolation")
 var simple=P.create(0)
 for i in 54:simple.cells[i]=[0,0,0,0]
 for preset in 8:
  spec.yard=true
  spec.garden=preset
  spec.fence=preset%3
  spec.surface=8+preset%4
  var yard=spec.propose(simple.cells,0,12,35,{})
  verify(yard,simple,0,"garden "+str(preset))
  check(yard.placed==Room.PLANTS[preset].size(),"yard furnishings "+str(preset))
 spec.yard=false
 spec.fit=0
 for d in 4:
  spec.side=d
  spec.finish=d
  var add=spec.propose(simple.cells,0,10,30,{})
  verify(add,simple,0,"entrance %d"%d)
  var i=[38,19,11,22][d]
  check(add.doors==1 and add.rows[i][2+d%2]==2,"preferred door "+str(d))
  spec.kind=Room.EXTEND
  var larger=spec.propose(simple.cells,0,10,30,{})
  check(larger.rows[i][2+d%2]==0,"extend on side "+str(d))
  spec.kind=Room.BUILD
 var plot=P.create(0)
 spec.kind=Room.CLEAR
 var plain=spec.propose(plot.cells,0,53,0,{})
 check(plain.rows==simple.cells.slice(0,54),"full demolition")
 spec.kind=Room.JOIN
 var open=spec.propose(plot.cells,0,0,53,{})
 check(open.rows[4][3]==0 and open.rows[20][2]==0 and open.rows[1][1]==1,"remove partitions and keep furnishings")
 var old=P.create(0)
 for row in [[11,0,0,0,1,0],[12,0,0,0],[0,0,0,0,0,0],[0,0,0,0,2,0],[0,0,0,0,1],[3,0,0,0,0,1.5]]:
  old.cells[10]=row
  check(not P.valid(old,{"day":1}),"reject invalid interior "+str(row))
 old.cells[10]=[0,0,0,0]
 for row in [[0,0,0,0,0,2],[0,0,0,0,1,8],[0,0,0,0,0,-1],[0,0,0,0,true,0]]:
  old.cells[53]=row
  check(not P.valid(old,{"day":1}),"reject invalid perimeter "+str(row))
 var hearth={"actors":{"me":{"cell":21}},"locks":{}}
 var unsafe=simple.cells.slice(0,54,1,true)
 unsafe[21][1]=20
 check(Room.safe(unsafe,0,hearth)!="","no furniture on occupant")
 unsafe[21][1]=0
 for d in 4:Room.edge(unsafe,21,d,1)
 check(Room.safe(unsafe,0,hearth)!="","do not wall in a person")
 Room.edge(unsafe,21,2,2)
 hearth.locks["21"]="p1"
 check(Room.safe(unsafe,0,hearth)!="","check private keys")
 hearth.locks["21"]="me"
 check(Room.safe(unsafe,0,hearth)=="","owner may exit")
 unsafe[21][1]=1
 for d in 4:Room.edge(unsafe,21,d,1)
 check(Room.safe(unsafe,0,{})!="","avoid stranded bed")

func tap(p):
 h.event("down",p)
 h.event("up",p)

func drag(i,j):
 h.event("down",A.pos(i))
 h.event("move",A.pos(j))
 h.event("up",A.pos(j))

func screen(name):
 var canvas=Node2D.new()
 root.add_child(canvas)
 canvas.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
 canvas.draw.connect(func():
  h.ui=canvas
  h.game.draw(h)
  h.ui=null)
 await process_frame
 if visual:
  RenderingServer.force_draw(false)
  var path="user://renovation_"+name+".png"
  check(root.get_texture().get_image().save_png(path)==OK,"snapshot "+name)
  print(ProjectSettings.globalize_path(path))
 canvas.queue_free()
 await process_frame

func run():
 blueprints()
 print("Blueprints: ",checks," checks, failures=",failures)
 var sim=load("res://scripts/life.gd").new(false)
 sim.choose_start("solo")
 h.open(sim,"build",Build)
 var b=h.game
 tap(Vector2(613,423))
 var w=b.workshop
 if not check(w!=null,"workshop entry"):
  quit(1)
  return
 h.event("down",A.pos(0))
 h.event("move",A.pos(53))
 check(b.painting and h.data.is_empty(),"isolate unsaved drag")
 h.event("cancel",Vector2.ZERO)
 check(not b.painting and w.draft.is_empty() and h.data.is_empty(),"cancel gesture")
 h.event("down",A.pos(0))
 h.event("up",Vector2(-1,-1))
 check(w.draft.is_empty() and h.data.is_empty(),"outside release")
 drag(0,53)
 tap(w.option(7).get_center())
 check(w.draft.placed==5 and h.data.is_empty(),"change preview")
 await screen("rooms")
 tap(w.DISCARD.get_center())
 check(w.draft.is_empty() and h.data.is_empty(),"discard")
 drag(53,0)
 tap(w.APPLY.get_center())
 var room=h.data.cells.duplicate(true)
 check(room[53].size()==6 and sim.valid(sim.s),"save full suite")
 tap(w.UNDO.get_center())
 check(h.data.cells==P.create(0).cells and b.edits.is_empty(),"single undo")
 drag(10,30)
 check(w.draft.issue=="" and w.draft.placed>0,"new suite inside existing home")
 tap(w.APPLY.get_center())
 check(not b.edits.is_empty() and Room.safe(h.data.cells.slice(0,54),0,{})=="","partial suite accessible")
 tap(w.UNDO.get_center())
 tap(w.SECOND.get_center())
 tap(w.option(1).get_center())
 tap(w.option(9).get_center())
 drag(0,53)
 await screen("garden")
 tap(w.APPLY.get_center())
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"whole save")
 var stage=Stage.new()
 stage.start(root)
 for i in 4:
  w.spec.surface=8+i
  drag(0,53)
  tap(w.APPLY.get_center())
  stage.sync(h.data.cells,0,[],{"theme":1},680.,0.)
  check(stage.world.mesh.get_surface_count()>0,"3D ground "+str(i))
  check(stage.furniture.size()==5,"3D garden with usable fixtures")
 stage.clear()
 await process_frame
 tap(w.EXIT.get_center())
 check(b.workshop==null,"tile editor")
 tap(Vector2(872,414))
 tap(Vector2(630,305))
 check(h.data.owned and not b.design,"purchase custom home")
 var saved=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(saved),"saved home")
 sim.s.extensions.lights.build=saved.extensions.lights.build
 h.open(sim,"build",Build)
 check(not h.game.design and h.data.cells[53][4]==4 and h.data.cells[53][0]==11,"reload garden")
 print("Lights architecture: ",checks," checks, failures=",failures)
 quit(1 if failures else 0)
