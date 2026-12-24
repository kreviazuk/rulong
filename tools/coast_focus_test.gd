extends "res://tools/terrace_test.gd"

# Requires a graphics device. Freeze each pose while comparing the raw scene
# with the same shader running against a simulated failed depth copy.
var sheet:MeshInstance3D

func gradient():
 await process_frame
 RenderingServer.force_draw(false)
 var im:Image=f.stage.viewport.get_texture().get_image()
 var total=0.
 # Sample the subject, excluding the HUD and deliberately soft outer corners.
 for y in range(int(im.get_height()*.25),int(im.get_height()*.8),4):
  for x in range(int(im.get_width()*.38),int(im.get_width()*.66),4):
   var l=im.get_pixel(x,y).get_luminance()
   total+=pow(l-im.get_pixel(x+1,y).get_luminance(),2)+pow(l-im.get_pixel(x,y+1).get_luminance(),2)
 return total

func take(label):
 await frame()
 sheet.visible=false
 var raw=await gradient()
 sheet.visible=true
 check(raw>0.,label+" reference")
 for depth in [0.,1.,.5]:
  f.stage.lens_filter.set_shader_parameter("probe_depth",depth)
  var ratio=(await gradient())/maxf(raw,.00001)
  print("%s depth=%.1f gradient=%.3f"%[label,depth,ratio])
  check(ratio>.60,label+" sharp at "+str(depth))

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or DisplayServer.get_name()=="headless":
  printerr("Run on a graphics device with -- --smoke --coast")
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.quality=1
 f.open(g)
 var lens:ShaderMaterial=f.stage.lens_filter
 for child in f.stage.cam.get_children():
  if child is MeshInstance3D and child.material_override==lens:sheet=child
 var hook="#define READ_DEPTH(uv) textureLod(depth_map,uv,0.).r"
 check(sheet!=null and hook in lens.shader.code,"depth hook")
 if not failed:
  var injected=Shader.new()
  injected.code=lens.shader.code.replace(hook,"uniform float probe_depth;\n#define READ_DEPTH(uv) probe_depth")
  lens.shader=injected
  lens.set_shader_parameter("handheld",true)
  await take("street")
  await inspect(f.stage.family.family[0].body.position+Vector3.UP*1.37,false,"portrait")
  await inspect(f.stage.tables[1].to_global(Vector3(.02,.82,.09)),true,"brunch")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast focus tests: ",checks," checks, failures=",failed)
 quit(0 if failed==0 else 1)
