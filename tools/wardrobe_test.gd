extends SceneTree
var g
var f
const C="screen/wardrobe/"
var errors=0
var checks=0
var taps=0
var visual=false
var slot=""

func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note," ",g.room," / ",g.page)
 errors+=1
 if errors>=6:quit(1)
func draw_frame():
 g._process(.05)
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func touch(p,pressed):
 var e=InputEventScreenTouch.new()
 e.index=1
 e.position=p
 e.pressed=pressed
 g._input(e)
func tap(cmd):
 await draw_frame()
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+cmd)
  touch(p,true)
  touch(p,false)
  taps+=1
  return
 check(false,"button missing "+cmd)
func snap(key):
 if not visual:return
 for step in 9:g._process(.05)
 for step in 3:await draw_frame()
 check(root.get_texture().get_image().save_png("res://output/wardrobe_"+key+".png")==OK,"capture "+key)
func buttons():
 return g.hitboxes.map(func(entry):return entry[1])
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-wardrobe-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.sim.path=slot
 g.sim.local=true
 g._process(.033)
 await tour()
 if "--all" in opts and errors==0:await campaign()
 g.sim.local=false
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 check(checks>=30,"tour completed")
 print("Wardrobe tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

func turn():
 for k in 11:f.tick(g,.05)
func tour():
 f=g.venues.wardrobe
 g.display("settings")
 var hero=g.hero
 var old=g.s.duplicate(true)
 var original=hero.wardrobe_original[0][1]
 await tap("wardrobe")
 check(g.page==f.PAGE and f.read(g.s)==f.DEFAULT,"settings to fitting room")
 await snap("default")
 await tap(C+"choose:0:3")
 await tap(C+"choose:1:2")
 await tap(C+"choose:2:1")
 await tap(C+"choose:3:1")
 await tap(C+"walk")
 turn()
 await snap("curly")
 check(f.picked==[3,2,1,1] and f.walking,"preview")
 await tap(C+"right")
 turn()
 await snap("side")
 g.activate(C+"choose:-1:5")
 g.activate(C+"choose:4:1")
 g.activate(C+"choose:0:6")
 check(f.picked==[3,2,1,1] and hero.wardrobe_style==f.DEFAULT,"reject invalid picks")
 check(old==g.s and hero.wardrobe_original[0][0].mesh==original,"preview leaves hero alone")
 await tap("back")
 check(not is_instance_valid(f.viewport) and g.page=="settings" and g.s==old,"cancel")
 await tap("wardrobe")
 await tap(C+"choose:0:1")
 await tap(C+"choose:1:3")
 await tap(C+"choose:2:2")
 await tap(C+"choose:3:2")
 turn()
 await snap("pony")
 await tap(C+"left")
 turn()
 await snap("pack")
 await tap(C+"choose:3:3")
 turn()
 await snap("scarf")
 await tap(C+"save")
 check(g.page=="settings" and hero.wardrobe_style==[1,3,2,3],"commit immediate")
 var reload_sim=g.Life.new(true,slot)
 check(not reload_sim.fallback and f.read(reload_sim.s)==[1,3,2,3] and g.sim.valid(g.s),"reload")
 var actor=g.person(0,g)
 check(actor.wardrobe_style==hero.wardrobe_style and actor.wardrobe_original[0][0].mesh==hero.wardrobe_original[0][0].mesh,"new actors use chosen clothing")
 actor.node.queue_free()
 var neighbor=g.visitors[0]
 f.apply(g,neighbor)
 check(not neighbor.has("wardrobe_style"),"does not change NPC")
 await tap("wardrobe")
 check(f.picked==[1,3,2,3],"reopen")
 await tap(C+"choose:1:1")
 await tap(C+"choose:3:4")
 turn()
 await snap("shades")
 await tap(C+"reset")
 check(f.picked==f.DEFAULT and hero.wardrobe_style==[1,3,2,3],"reset preview")
 await tap(C+"save")
 check(hero.wardrobe_style==f.DEFAULT and hero.wardrobe_original[0][0].mesh==original,"reset committed")
 for bad in [0,{"style":{}},{"style":[1,1]},{"style":[-1,1,0,0]},{"style":[0,4,1,0]},{"style":[0,0,1.2,0]},{"style":[1,1,0,5]},{"style":[1,true,0,0]}]:
  check(not f.valid(bad,1),"invalid wardrobe state")
func campaign():
 f.open(g)
 var actor=f.model
 var base=actor.wardrobe_original[0][1]
 var before=base.surface_get_arrays(0)
 for outfit in 6:
  for hair in 4:
   for tone in 4:
    for item in 5:
     var pick=[outfit,hair,tone,item]
     f.Style.put(actor,pick)
     check(actor.wardrobe_style==pick and f.valid({"style":pick},1),"style "+str(pick))
    var mesh=actor.wardrobe_original[0][0].mesh
    var arrays=mesh.surface_get_arrays(0)
    var ok=true
    for j in arrays[0].size():
     var swatch=before[Mesh.ARRAY_COLOR][j].to_rgba32()>>8
     if swatch in [0xff9853,0x051f31,0x040206,0xf85e3a,0x892f1a,0x2e0b0d]:
      if before[0][j].distance_to(arrays[0][j])>.0003 or arrays[Mesh.ARRAY_COLOR][j]!=before[Mesh.ARRAY_COLOR][j]:ok=false
    check(ok,"skin, freckles and eyes unchanged")
 check(base.surface_get_arrays(0)[Mesh.ARRAY_COLOR]==before[Mesh.ARRAY_COLOR],"unchanged imported mesh")
 check(actor.parts[0].get_child(0).get_node_or_null("Accessory")!=null and actor.parts[0].get_child(0).get_node_or_null("HairStyle")!=null,"no duplicated items")
 f.back(g)
