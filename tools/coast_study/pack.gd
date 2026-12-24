extends SceneTree
# Bake only the resources used on the walking route. Run from project root using
# godot --headless -s tools/coast_study/pack.gd, then godot --headless --import.
const OUT="res://assets/coast/"
const HERE="res://tools/coast_study/"

func _init():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT+"mesh"))
 var models="bench coastal_bush coupe gulls hotel hydrant jetty mast palm_a palm_b shore signal steelwork suv tower_a tower_b tower_c".split(" ")
 if not copy_models(HERE,models) or not copy_models("res://tools/cafe_film/",["accents","flowers","tea"]) or not copy_models("res://tools/cafe_study/",["bistro","menu","planter","shop","tree_a","verge"]):
  quit(1)
  return
 var grain=Image.create_from_data(512,512,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes("res://tools/cafe_study/grain.rgb"))
 var ok=bake("grain",grain,512)
 var sources=["kloofendal_48d_partly_cloudy_puresky","industrial_sunset_puresky","qwantani_dusk_2_puresky"]
 for i in sources.size():
  var im=Image.load_from_file(HERE+sources[i]+".hdr")
  im.convert(Image.FORMAT_RGBAH)
  ok=bake("sky"+str(i),im,1536,false) and ok
 for id in ["diff","nor_gl"]:
  var im=Image.load_from_file(HERE+"asphalt_02_"+id+"_2k.jpg")
  ok=bake(id,im,1024) and ok
 quit(0 if ok else 1)

func copy_models(base,keys):
 for key in keys:
  var file=key+".glb"
  if DirAccess.copy_absolute(ProjectSettings.globalize_path(base+file),ProjectSettings.globalize_path(OUT+"mesh/"+file))!=OK:
   push_error(file)
   return false
 return true

func bake(key,im,w,mips=true):
 if im.get_width()!=w:im.resize(w,int(im.get_height()*w/im.get_width()),Image.INTERPOLATE_LANCZOS)
 if mips:im.generate_mipmaps()
 print(key," ",im.get_size())
 return ResourceSaver.save(ImageTexture.create_from_image(im),OUT+key+".res",ResourceSaver.FLAG_COMPRESS)==OK
