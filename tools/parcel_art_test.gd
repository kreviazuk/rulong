extends SceneTree
const Artist=preload("res://scripts/features/parcel_art.gd")
const Life=preload("res://scripts/life.gd")
var ui=Control.new()
var origin=Vector2(12,11)
var art=Artist.new()
var icon
var checks=0
var failures=0
var mode=0
func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL ",label)
func paint():
 ui.draw_rect(Rect2(0,0,1100,550),Color("245152"))
 for j in 15:
  var place=Life.KEY[j]
  if mode==0:
   art.stamp(self,j%5*197,j/5*160,187,129,place)
   ui.draw_string(ThemeDB.fallback_font,origin+Vector2(j%5*197+6,j/5*160+147),place,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("ffffff"))
  else:
   art.stamp(self,j%5*141,j/5*99,132,90,place,j%2==0)
 if mode==1:
  art.stamp(self,713,4,260,174,"school")
  art.stamp(self,713,184,260,174,"cafe",false)
  if icon!=null:ui.draw_texture_rect(icon,Rect2(784,377,90,90),false)
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var started=Time.get_ticks_usec()
 var image=Image.new()
 check(image.load_svg_from_string(FileAccess.get_file_as_string("res://assets/parcel.svg"))==OK,"delivery icon")
 if not image.is_empty():icon=ImageTexture.create_from_image(image)
 check(art.paper()!=null,"perforated frame")
 var posters={}
 for key in Life.KEY:
  posters[art._scene(key)]=true
  check(art.picture(key,true)!=null,key)
  check(art.picture(key,false)!=null,key+" muted")
  check(art.picture(key,true)==art.picture(key,true),key+" cached")
  check(art.picture(key,true)!=art.picture(key,false),key+" colours")
 check(art.prints.size()==30,"30 cached illustrations")
 check(posters.size()==15,"distinct destinations")
 print("Generated all stamps in ",(Time.get_ticks_usec()-started)/1000,"ms")
 if "--visual" in OS.get_cmdline_user_args():
  ui.draw.connect(paint)
  root.add_child(ui)
  for index in 2:
   mode=index
   ui.queue_redraw()
   await process_frame
   RenderingServer.force_draw(false)
   var img=root.get_texture().get_image()
   check(img.save_png("res://output/parcel_"+str(index)+".png")==OK,"stamp preview")
 else:ui.free()
 print("Parcel art: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
