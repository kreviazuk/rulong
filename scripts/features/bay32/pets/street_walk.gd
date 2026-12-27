extends RefCounted

# Installed only for the lifetime of one coast stage. Pastimes still calls
# update once and owns log_steps. A cat or a young pet cannot walk the dog.
var original
var stage
var selected=false
var pup:
 get:return original.pup
var pos:
 get:return original.pos
var last:
 get:return original.last

func _init(walk,street):
 original=walk
 stage=street

func update(f,p,dt):
 if f.stage!=stage:return original.update(f,p,dt)
 if selected and f.stage.travel!="bike" and f.mode=="walk":
  return original.update(f,p,dt)
 original.last=Vector2.INF
 if is_instance_valid(pup) and pup.get_parent()==stage:pup.visible=false
 return 0.

func indoors(home,p,dt):
 original.indoors(home,p,dt)
