extends "res://tools/coast_test.gd"
const Atlas=preload("res://tools/atlas_helper.gd")

func mouse(p,button,pressed=true):
 var e=InputEventMouseButton.new()
 e.button_index=button
 e.device=0
 e.position=p
 e.pressed=pressed
 e.factor=1.
 g._input(e)

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 root.size=Vector2i(1544,696)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 await frame()
 await tap(C+"menu")
 await tap(C+"guide")
 await frame()
 var atlas=f.guide.atlas
 var v=atlas.view
 var start=f.point
 var lens=Vector2(f.stage.orbit,f.stage.zoom)
 check(atlas.directory.places.size()==53 and atlas.directory.regions.size()==7,"complete world index")
 for data in atlas.directory.places.values():
  var p=v.screen(data.at)
  check(v.bounds.has_point(p) and v.world(p).distance_to(data.at)<.001,"project "+data.op)
 for span in f.guide.quay(f.stage.district).SPANS:
  for point in [span[0],span[1]]:
   check(v.bounds.has_point(v.screen(point)),"bridge and land share an overview")
 g.activate(C+"route:25")
 check(f.mode=="guide" and f.guide.destination<0,"hidden command rejected")
 var pin=Atlas.find(g,"route:16")
 check(pin.has_area(),"beach visible on overview")
 var p=pin.get_center()
 var before=v.center
 touch(7,p,true)
 drag(7,p+Vector2(48,20))
 drag(7,p)
 touch(7,p,false)
 check(f.mode=="guide" and v.center.is_equal_approx(before),"returning to a dragged label cannot navigate")
 var mid=v.bounds.get_center()+Vector2(41,18)
 var anchor=v.world(mid)
 touch(4,mid-Vector2(50,0),true)
 touch(5,mid+Vector2(50,0),true)
 drag(4,mid-Vector2(90,0))
 drag(5,mid+Vector2(90,0))
 check(is_equal_approx(v.scale,1.8*v.minimum) and v.world(mid).distance_to(anchor)<.001,"two fingers keep the anchor")
 touch(4,mid-Vector2(90,0),false)
 drag(5,mid+Vector2(101,14))
 touch(5,mid+Vector2(101,14),false)
 check(v.screen(anchor).distance_to(mid+Vector2(11,14))<.01 and f.mode=="guide","lift either finger then continue")
 anchor=v.world(mid)
 var z=v.scale
 mouse(mid,MOUSE_BUTTON_WHEEL_UP)
 check(v.scale>z and v.world(mid).distance_to(anchor)<.001,"wheel anchor")
 mouse(mid,MOUSE_BUTTON_LEFT)
 var motion=InputEventMouseMotion.new()
 motion.position=mid+Vector2(20,-16)
 g._input(motion)
 mouse(motion.position,MOUSE_BUTTON_LEFT,false)
 check(v.screen(anchor).distance_to(motion.position)<.01,"mouse pan")
 await tap(C+"atlas_fit")
 check(v.center==v.WORLD.get_center() and v.scale==v.minimum,"reset full map")
 await tap(C+"atlas_in")
 check(v.scale>v.minimum,"zoom in")
 await tap(C+"atlas_out")
 check(is_equal_approx(v.scale,v.minimum),"zoom out")
 await tap(C+"atlas_locate")
 check(v.center==start and v.scale>=4.6,"locate player")
 await tap(C+"atlas_fit")
 await tap(C+"area:town")
 await frame()
 before=v.center
 p=atlas.list_rect.get_center()
 touch(2,p,true)
 drag(2,p-Vector2(0,105))
 touch(2,p-Vector2(0,105),false)
 await frame()
 check(atlas.first()>0 and v.center==before and f.mode=="guide","scroll list without moving map")
 p=atlas.list_rect.get_center()
 touch(2,p,true)
 var cancel=InputEventScreenTouch.new()
 cancel.position=p
 cancel.index=2
 cancel.canceled=true
 g._input(cancel)
 touch(2,p,false)
 check(f.mode=="guide" and atlas.gestures._contacts.is_empty(),"cancel does not walk")
 touch(1,mid,true)
 f.suspend(g)
 f.resume()
 touch(1,mid,false)
 check(atlas.gestures._contacts.is_empty() and f.mode=="guide","interrupted gesture forgotten")
 await tap(C+"atlas_fit")
 for size in [Vector2i(1544,696),Vector2i(1024,768),Vector2i(1000,500)]:
  root.size=size
  for lang in 2:
   g.toggle_language()
   await frame()
   await frame()
   Atlas.check_hits(self)
   for key in atlas.directory.regions.keys():
    await tap(C+atlas.directory.command(key))
    await frame()
    check(atlas.area==key,"selected "+key)
    Atlas.check_hits(self)
    await tap(C+"atlas_fit")
 check(f.point==start and lens==Vector2(f.stage.orbit,f.stage.zoom) and f.guide.destination<0,"no street camera or walking input leaks")
 await tap(C+"quay_map")
 await frame()
 var quay_center=v.bounds.get_center()
 for i in 9:mouse(quay_center,MOUSE_BUTTON_WHEEL_DOWN)
 await frame()
 check(atlas.area=="quay" and v.scale==v.minimum,"zoom out without losing quay directory")
 check(Atlas.find(g,"quay_map").has_area(),"overview labels after manual zoom")
 await tap(C+"quay_map")
 await frame()
 var marker=Atlas.find(g,"route:25")
 check(marker.has_area() and v.bounds.has_point(marker.get_center()),"touchable quay pin")
 await tap(C+"route:25")
 check(f.mode=="walk" and f.guide.destination==25 and f.point==start,"map pin begins walking without teleport")
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("World map: ",checks," checks, failures=",failed)
 quit(mini(1,failed))
