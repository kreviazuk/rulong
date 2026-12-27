extends "res://scripts/features/bay32/pets/art/pelt.gd"

# The family pet keeps its face, skeleton, coat and markings. At the basin it
# leaves the walking harness and lead outside, freeing the back for brushing.
func trunk():
 loft(BODY,Vector3.ZERO,[
  Vector4(-.293,.001,.001,.005),Vector4(-.271,.091,.089,.008),
  Vector4(-.219,.148,.135,.004),Vector4(-.147,.17,.167,-.003),Vector4(-.077,.165,.171,0),
  Vector4(.005,.165,.163,0),Vector4(.086,.177,.168,-.007),Vector4(.156,.178,.178,-.019),
  Vector4(.228,.144,.157,-.038),Vector4(.285,.091,.119,-.054),Vector4(.312,.001,.001,-.064)],
  fur,32+detail*4,Basis(Vector3.RIGHT,PI*.5),"body")
 for side in [-1.,1.]:
  if cat:
   for i in 3:
    bean(BODY,Vector3(.133*side,.074,-.167+.079*i),Vector3(.033,.076,.023),shade,.45*side,-.25)
  # Two rows of soft tapered curls around the bib.
  for i in 4:
   bean(BODY,Vector3(side*(.055+i*.028),.032,.26-i*.029),
    Vector3(.057,.098-i*.009,.05),CREAM,side*(.33+.11*i),.2,2)

func face():
 super.face()
 for side in [-1.,1.]:
  for i in 2:
   bean(HEAD,Vector3((.201-.024*i)*side,-.057-.044*i,.035),
    Vector3(.06,.045,.088),fur if not i else CREAM,side*(-.3+i*.15),-.2)
  bean(HEAD,Vector3(.151*side,-.045,.155),Vector3(.037,.014,.013),"f99c81",-.2*side,.1,2)
  # The camera can approach much closer here than in the street.
  bean(EYES,Vector3(.098*side,.006,.194),Vector3(.024,.031,.011),"2b1724",0.,0.,6)
  bean(EYES,Vector3(.098*side-.011,.018,.205),Vector3.ONE*.009,"ffffff")
  bean(EYES,Vector3(.098*side+.009,-.01,.204),Vector3.ONE*.004,"fff3c2")

func feet():
 super.feet()
 for i in 4:
  var toe:=LEGS+i*3+2
  bean(toe,Vector3(0,-.042,0),Vector3(.033,.007,.026),"ae6857")
  for j in [-1,0,1]:
   bean(toe,Vector3(j*.028,-.037,.05),Vector3(.011,.006,.014),"ea957d")

func tail_and_lead():
 super.tail_and_lead()
 # Remove the lead sections and their triangles before uploading the skin.
 var end:=bones.find(LEAD)/4
 points.resize(end)
 normals.resize(end)
 tints.resize(end)
 weights.resize(end*4)
 bones.resize(end*4)
 while triangles[-1]>=end:triangles.resize(triangles.size()-3)

func bake(profile:Dictionary,q:int)->ArrayMesh:
 var data:=make(profile,clampi(q+1,1,3)).surface_get_arrays(0)
 var regions:=PackedVector2Array()
 for i in points.size():
  var j:=bones[4*i]
  var mask:=Vector2.ZERO
  if j==BODY:mask=Vector2(1.,smoothstep(.05,.14,points[i].y))
  elif j>=TAIL:mask=Vector2(3.,0.)
  elif j>=LEGS:mask=Vector2(2.,0.)
  regions.append(mask)
 data[Mesh.ARRAY_TEX_UV]=regions
 var surface:=ArrayMesh.new()
 surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return surface
