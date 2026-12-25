extends "res://tools/first_day_test.gd"

const W="screen/wardrobe/"
const OUT_DIR="res://output/coast_wardrobe/"
var coast
var wardrobe

func shots(name):
 if not visual:return
 for i in 3:await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png(OUT_DIR+name+".png")==OK,"capture "+name)

func buttons(seq):
 for id in seq:
  if not await tap(id):return false
 return true

func landscape(name,orbit):
 var stage=coast.stage
 stage.zoom=2.74
 stage.elevation=.12
 stage.orbit=orbit
 stage.update(0.,coast.point,coast.heading,false,true)
 await shots(name)

func test_clothes():
 var dress=["screen/daily/profile","screen/daily/next","screen/daily/wardrobe"]
 if not await buttons([H+"menu",H+"daily"]+dress):return false
 if not check(g.page==wardrobe.PAGE,"wardrobe opened from daily"):return false
 var before=g.s.duplicate(true)
 if not await buttons([W+"choose:0:5","back"]):return false
 check(g.page==g.venues.daily.PAGE and g.s==before,"cancel retains style")
 check(g.venues.daily.mode=="profile" and g.venues.daily.draft.name=="Sam","keep unsaved nickname on cancel")
 if not await tap("screen/daily/wardrobe"):return false
 if not await buttons([W+"choose:0:3",W+"choose:1:3",W+"choose:2:1",W+"choose:3:1"]):return false
 await shots("studio")
 if not await tap(W+"save"):return false
 check(g.page==g.venues.daily.PAGE and wardrobe.read(g.s)==[3,3,1,1],"save to daily")
 var sim=Life.new(true,slot,true)
 check(sim.valid(sim.s) and wardrobe.read(sim.s)==wardrobe.read(g.s),"reload palette")
 check(g.venues.daily.mode=="profile" and g.venues.daily.draft.name=="Sam","keep unsaved nickname on outfit change")
 if not await buttons(["back","back"]):return false
 var stage=coast.stage
 var skin=stage.mats.get("wardrobe")
 if not check(skin!=null and skin!=stage.mat(7) and skin.get_shader_parameter("dress_alex"),"isolated player material"):return false
 var rig=stage.family.family[0].rig
 check(rig.get_node("Hair").visible and rig.get_node("Eyewear").visible,"attached to head")
 check(stage.mia.body.find_children("*","MeshInstance3D",true,false)[0].material_override!=skin,"resident unaffected")
 # Use the open beach so the greeter cannot block close portrait shots.
 coast.point=stage.district.BEACH
 coast.heading=.0
 await landscape("glasses",PI-.38)
 await landscape("back",.48)
 for i in 6:
  g.s.extensions.wardrobe.style=[i,i%4,2,i%5]
  wardrobe.apply_coast(g,stage)
  check(skin.get_shader_parameter("dress_alex")==bool(i),"palette "+str(i))
  check(skin.get_shader_parameter("alex_cut")==i%4,"haircut "+str(i))
  if i==2:await landscape("headphones",PI-.48)
  if i==3:await landscape("scarf",PI-.38)
  if i==4:await landscape("sunglasses",PI-.12)
 if "--all" in OS.get_cmdline_user_args():
  var total=rig.get_child_count()
  for suit in 6:
   for cut in 4:
    for dye in 4:
     for extra in 5:
      g.s.extensions.wardrobe.style=[suit,cut,dye,extra]
      wardrobe.apply_coast(g,stage)
      check(rig.get_child_count()==total and rig.get_node("Hair").visible==(cut>=2)
       and rig.get_node("Eyewear").visible==(extra in [1,2,4])
       and rig.get_node("Scarf").visible==(extra==3),"reused attachments")
 g.s.extensions.wardrobe.style=[1,0,0,0]
 Life.Daily.state(g.sim)
 var original=g.s.day
 g.s.day=original+112
 wardrobe.apply_coast(g,stage)
 var locks=skin.get_shader_parameter("alex_locks")
 check(locks.w==1. and locks.x>.5,"grey hair")
 await landscape("silver",PI-.46)
 g.s.day=original
 wardrobe.apply_coast(g,stage)
 check(skin.get_shader_parameter("alex_locks").w==0. and not rig.get_node("Hair").visible and not rig.get_node("Eyewear").visible,"default hair reset")
 coast.enter_home(g)
 await frame()
 var room=coast.home.stage
 var outfit=room.mats.get("wardrobe")
 if not check(outfit!=null and outfit.get_shader_parameter("dress_alex"),"same outfit at home"):return false
 await shots("home")
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
 launch()
 coast=g.venues.coast
 wardrobe=g.venues.wardrobe
 g.s.pace=false
 await frame()
 check(await test_clothes(),"wear, save and walk")
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Coast wardrobe: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
