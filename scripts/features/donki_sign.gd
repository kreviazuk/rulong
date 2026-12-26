extends MeshInstance3D

# The wall and the street use the illustrated edges of the same shop poster.
# The header and welcome mat use just the English store name.
const FONT=preload("res://assets/maple.ttf")
const POSTER=preload("res://assets/venues/donki/posters/mural.png")
const GOLD=Color("ffbc00")

func _ink(tint):
 var mat=StandardMaterial3D.new()
 mat.albedo_color=tint
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 return mat

func _part(label,shape,mat,at):
 var part=MeshInstance3D.new()
 part.name=label
 part.layers=layers
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.mesh=shape
 part.material_override=mat
 part.position=at
 add_child(part)
 return part

func _title(label,words,y,w,h,color):
 var text=TextMesh.new()
 text.font=FONT
 text.font_size=72
 text.pixel_size=1.0/72
 text.depth=0
 text.text=words
 var bounds=text.get_aabb()
 var fit=Vector3(w/bounds.size.x,h/bounds.size.y,1)
 var center=Vector3(0,y,mesh.size.y*.005)
 var part=_part(label,text,_ink(color),center-bounds.get_center()*fit)
 part.scale=fit

func _ready():
 material_override=_ink(Color.BLACK)
 var w=mesh.size.x
 var h=mesh.size.y
 if w/h>4:
  _title("Name","DONKI",0,w*.88,h*.78,GOLD)
  return
 for side in [-1,1]:
  var art=QuadMesh.new()
  art.size=Vector2(w*.25,h)
  var mat=_ink(Color.WHITE)
  mat.albedo_texture=POSTER
  mat.uv1_scale=Vector3(.25,1,1)
  mat.uv1_offset=Vector3(.75 if side>0 else 0.,0,0)
  mat.texture_repeat=false
  _part("Right" if side>0 else "Left",art,mat,Vector3(w*.375*side,0,h*.003))
  var rule=QuadMesh.new()
  rule.size=Vector2(w*.445,h*.036)
  _part("Top" if side>0 else "Bottom",rule,_ink(GOLD),Vector3(0,h*.34*side,h*.003))
 _title("Slogan","DAILY DEALS",h*.17,w*.38,h*.13,Color.WHITE)
 _title("Name","DONKI",-h*.1,w*.41,h*.25,GOLD)
