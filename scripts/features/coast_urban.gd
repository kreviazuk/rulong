extends RefCounted

# Keep the hand-painted lower floor. The shops above it use the waterfront
# shader's amber windows, neon swatches and shared time-of-day uniforms.
const INK="354550"
const BONE="ffedcf"
const LIGHTS=["ffe2a0","4afff2","ff427d"]
const WALLS=["dc8a72","99bcb7","f8daaa","c48179","b7b0bd","e7b472"]
const TILES=["734151","256c70","993844","425578","7c544d","326268"]
const WORDS=["月见座","星光馆","花火","银星剧场","城市夜话","海风社","花间","日和","春风堂","夜空","金秋","朝月","影画馆","松风","青空","夏夜物语"]
var letters={}
var batch=preload("res://scripts/features/coast_bridges.gd").new()

func _box(x,y,z,w,h,d,tint):
 batch._piece(Vector3(x,y,z),Vector3(w,h,d),tint)

func dress(s,model,index):
 var skin=posmod(index*7+floori(index/5.),WALLS.size())
 var wall=WALLS[skin]
 var trim=TILES[skin]
 var glow=LIGHTS[posmod(index+floori(index/3.),3)]
 var floors=[2,3,2,4,3,2,2][posmod(index*3,7)]
 var bounds=model.mesh.get_aabb()
 var half=minf(3.66,bounds.size.x*.5+.035)
 var width=half*2.
 var roof=3.+floors*2.14
 _box(0.,(roof+2.85)*.5,-.07,width,roof-2.85,5.02,wall)
 _box(0.,2.90,-.07,width+.09,.21,5.23,trim)
 _box(0.,2.80,2.55,width,.04,.08,glow)
 for level in floors:
  var y=4.+level*2.14
  _box(0.,y+.92,-.07,width+.08,.11,5.15,BONE)
  for face in [-1.,1.]:
   var z=face*2.54-.07
   _box(0.,y,z,6.5,1.54,.085,trim)
   for col in 4:
    var x=(col-1.5)*1.58
    var warm=posmod(index+col*3+level*2,7)<4
    _box(x,y,z+face*.055,1.44,1.28,.05,"f1b473" if warm else "366176")
    _box(x,y,z+face*.094,.052,1.28,.04,BONE)
   _box(0.,y+.38,z+face*.11,6.4,.05,.05,INK)
   _box(0.,y-.78,z+face*.10,6.65,.1,.28,trim)
   # End walls face the narrow cross streets.
   _box(face*(half+.018),y,0.,.05,1.42,3.98,trim)
   for col in [-1.,0.,1.]:
    _box(face*(half+.05),y,col*1.3,.045,1.23,1.17,"ffe2a8" if level%2==0 else "224358")
   _box(face*(half+.08),y+.22,0.,.04,.06,3.92,BONE)
  if (index+level)%3==1:
   for bar in 4:_box(0.,y+.77-.12*bar,2.62,6.54,.065,.16,BONE)
  elif level==0:
   _box(0.,y+.84,2.56,6.94,.067,.1,glow)
 _box(0.,roof,-.07,width+.12,.30,5.25,trim)
 _box(0.,roof+.17,-.07,width+.14,.08,5.27,BONE)
 var side=1. if index%2==0 else -1.
 _box(-side*1.61,roof+.74,-.97,2.32,1.26,2.15,wall)
 _box(-side*1.61,roof+1.41,-.97,2.51,.13,2.3,INK)
 for j in 4:_box(-side*1.61,roof+.54+j*.14,.14,1.55,.075,.07,trim)
 var title=WORDS[posmod(index*5,WORDS.size())]
 var height=title.length()*.68+.5
 var x=side*(half-.73)
 var y=3.15+height*.5
 _box(x,y,2.67,1.08,height+.13,.44,INK)
 _box(x,y,2.91,1.02,height+.08,.075,glow)
 _box(x,y,2.96,.91,height-.04,.06,trim)
 if not letters.has(title):
  var glyphs=TextMesh.new()
  glyphs.text="\n".join(title.split(""))
  glyphs.font=preload("res://assets/maple.ttf")
  glyphs.font_size=48
  glyphs.pixel_size=.010
  glyphs.depth=.016
  letters[title]=glyphs
 var words=MeshInstance3D.new()
 words.mesh=letters[title]
 words.position=Vector3(x,y,3.01)
 words.material_override=s.pigment("fff7da",1.24)
 words.layers=4
 words.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 words.visibility_range_end=[19.,31.,46.][s.quality]
 model.add_child(words)
 var upper=MultiMeshInstance3D.new()
 upper.name="ShopFloors"
 upper.multimesh=batch._mesh(batch.cube)
 upper.material_override=s.mat(2)
 upper.visibility_range_end=model.visibility_range_end
 upper.layers=model.layers
 if s.quality<2:upper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 model.add_child(upper)
 var row=s.district.buildings.back()
 var box=row[0]
 box.size.y=maxf(box.size.y,(roof+1.5)*model.scale.y+.15)
 row[0]=box
