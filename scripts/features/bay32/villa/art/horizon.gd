extends RefCounted

# All scenery is beyond the railing. No bodies, lights, or navigation data.
# Each headland is made of nested irregular contours. Bake aerial perspective
# and the dusk palette into one unshaded mesh, even on the lowest setting.
const SEA=-1.547
const HAZE=["bbd7df","e7af9e","5a6993"]
const DISTANT=["7199ae","a17482","384469"]
const RIDGE=["526f79","755f74","263654"]
const GRASS=["58886a","807565","223d4b"]
const STONE=["bbad98","ad8168","434963"]
const ROOFS=["bd5541","b76b46","407d92","a64e38"]

static func _shore(s,p,angle,j):
 # Broad, pale ledges at the waterline hide the bases of the darker cliffs.
 var width=1.42+.85*cos(j*4.19)
 s._box(p.x,SEA+.033,p.z,width*2.7,.08,1.19,"96d4cd",s.PAINT,.01,angle)
 s._box(p.x,SEA+.12,p.z,width*1.83,.53,1.15,"b8a48e",s.PAINT,.12,angle)
 s._box(p.x+.51,SEA+.42,p.z+.2,width,.86,1.13,"998a79",s.PAINT,-.14,angle+.36)

static func _hill(st,s,x,z,w,d,h,seed_id,nearby=false):
 var n=14+3*s.quality
 var angle=atan2(x,z)
 var previous=[]
 var tint=Color(HAZE[s.hour])
 var depth=clampf((Vector2(x,z).length()-27.)/125.,.095,.76)
 for tier in 4:
  var next=[]
  var f=[1.,.83,.59,.12][tier]
  var height=[-.21,.35,.79,1.][tier]
  for j in n:
   var a=j*TAU/n
   var wave=sin(3.*a+seed_id)+.54*cos(5.*a+seed_id*1.9)
   var radius=f*(1.+.146*wave)
   var p=Vector3(w*(cos(a)*radius+.27*height*sin(seed_id)),0.,d*sin(a)*radius)
   p=p.rotated(Vector3.UP,angle)
   p+=Vector3(x,SEA+h*(height+wave*.053),z)
   next.append(p)
  if tier>0:
   for j in n:
    var c=Color(RIDGE[s.hour] if depth<.43 else DISTANT[s.hour])
    if nearby:c=Color(STONE[s.hour] if tier==1 else GRASS[s.hour])
    c=c.darkened(.048*maxf(0.,sin(j*12.1+seed_id))+.026*(3-tier)).lerp(tint,depth)
    var bottom=c.lerp(tint,[.0,.55,.26,.085][tier]) if not nearby else c.darkened(.16)
    var crest=c.lerp(tint,[.0,.26,.085,.0][tier]) if not nearby else c.lightened(.085)
    for k in [0,1,2,2,3,0]:
     st.set_color(crest if k==1 or k==2 else bottom)
     st.add_vertex([previous[j-1],next[j-1],next[j],previous[j]][k])
    if not nearby or j<n/2:continue
    var p=previous[j].lerp(next[j],.36)
    if tier==1 and j%2==0:_shore(s,p,angle,j)
    if tier==2 and (j%2==1 or s.quality>0):
     var height_m=1.65+.89*sin(j*7.8)
     s._tube(p.x,p.y+.29,p.z,1.1,height_m,"497460" if j%2 else "376859",s.PAINT,0.,0.,true)
     s._box(p.x-.65,p.y-.2,p.z,1.36,1.12,.92,"789058",s.PAINT,.16,angle)
  previous=next
 for j in range(2,n):
  for v in [previous[0],previous[j-1],previous[j]]:st.add_vertex(v)

static func _finish(st,parent):
 var view=MeshInstance3D.new()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 view.mesh=st.commit()
 view.material_override=mat
 view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(view)

static func _beacon(s,x,z):
 # Stone breakwater, painted masonry rings, keeper's lodge and lantern room.
 s._tube(x,-.57,z,6.4,2.77,"938980")
 s._tube(x,.89,z,6.64,.25,"e0c8a6")
 var step=.63 if z<0 else .88
 for i in 5:
  s._tube(x,1.+(.5+i)*step,z,1.82-i*.145,step+.01,"fff2d6" if i%2==0 else "c04e3e")
  s._box(x,1.+(.5+i)*step,z+.89-.072*i,.26,.38,.12,"334357")
 var top=1.+5.*step
 s._tube(x,top+.06,z,1.87,.29,"234355")
 s._tube(x,top+.56,z,.92,.77,"ffdf85",s.LAMP)
 for i in 6:
  var a=i*TAU/6.
  s._box(x+.55*sin(a),top+.59,z+.55*cos(a),.085,.87,.085,"344653")
 s._tube(x,top+1.24,z,1.72,.61,"c54531",s.PAINT,0.,0.,true)
 s._tube(x,top+1.72,z,.1,.47,"334357")
 s._halo(x,top+.58,z,5.41,1.46,1.)
 for j in 9:
  var a=j*TAU/9.
  _shore(s,Vector3(x+3.36*sin(a),SEA,z+3.36*cos(a)),a,j)
 s._box(x-1.86,1.92,z,2.19,1.83,2.9,"fff0ca")
 s._box(x-1.86,2.95,z,2.5,.37,3.21,"c56443")

static func _village(s,x,z):
 # Three narrow lanes stepping uphill. The houses face the terrace.
 for i in 13+s.quality*4:
  var row=i/7
  var col=i%7
  var px=x+(col-3)*2.6+.52*sin(i*3.2)
  var pz=z-2.39*row
  var y=2.36+row*.95+.22*sin(i*1.33)
  s._box(px,y-1.46,pz,2.36,4.81,2.43,["f7e6c6","f2c795","ffedd7"][i%3])
  for side in [-1,1]:
   s._box(px+side*.66,y+1.22,pz,1.62,.22,2.79,ROOFS[i%4],s.PAINT,-side*.411)
   s._box(px+side*.54,y+.28,pz+1.24,.39,.53,.09,"ffd483" if s.hour else "3f6874",s.LAMP if s.hour else s.PAINT)
  if i%2==1:
   s._tube(px-1.31,y+.07,pz+.49,.83,4.5,"306459",s.PAINT,0.,0.,true)

static func _boat(s):
 s.boat=Node3D.new()
 s.boat.position=Vector3(9.,-1.43,40.)
 s.add_child(s.boat)
 s._ball(0.,.09,0.,4.44,.78,1.33,"203e57")
 s._box(0.,.35,0.,3.39,.18,1.18,"ffefce")
 s._box(-.25,2.58,0.,.077,4.59,.077,"643f33")
 s._box(.55,.87,0.,1.87,.076,.076,"774e42")
 s._flush(s.boat,false)
 # Cambered sails with a narrow band of colour at the foot.
 var cloth=SurfaceTool.new()
 cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in [-1,1]:
  var top=Vector3(-.25+side*.096,4.75 if side>0 else 4.12,0)
  var foot=Vector3(top.x,.95,0)
  var tip=Vector3(1.65 if side>0 else -1.94,.95,0)
  var arc=(top+foot+tip)/3.+Vector3.BACK*.31
  var hue=Color(["fff7da","ffe294","91accc"][s.hour])
  cloth.set_color(hue)
  for v in [top,foot,arc,tip,top,arc]:cloth.add_vertex(v)
  cloth.set_color(hue.darkened(.14))
  for v in [foot,tip,arc]:cloth.add_vertex(v)
  cloth.set_color(Color("eb6746" if side>0 else "34a5a3"))
  for v in [top,top+Vector3.UP*.052,top+Vector3(side*.65,-.31,0)]:cloth.add_vertex(v)
 # Two gulls glide just above the rigging, banking with the swell.
 for bird in 2:
  var p=Vector3(-6.+bird*2.1,6.82+bird*.68,1.+bird*4.2)
  cloth.set_color(Color("37556a" if s.hour==0 else "573f4b"))
  for side in [-1,1]:
   var shoulder=p+Vector3(side*.26,.16+side*.031,0)
   var tip=p+Vector3(side*.61,.069+side*.058,-.11)
   var bend=shoulder+Vector3(0,-.085,-.143)
   for v in [p,shoulder,bend,bend,shoulder,tip]:cloth.add_vertex(v)
 _finish(cloth,s.boat)

static func build(s):
 var terrain=SurfaceTool.new()
 terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Leave a channel to the setting sun at the southern end of the bay.
 for i in 22:
  var a=i*TAU/22.
  if i>=20 or i==0:continue
  var r=116.+sin(i*2.15)*12.
  _hill(terrain,s,r*sin(a),r*cos(a),30.+6.*sin(i*5.),17.,8.+5.7*sin(i*3.9),i+1.)
 for row in [[-62,-51,26,12,8],[38,-58,19,14,9],[-76,17,33,9,6],[58,26,21,11,7],
  [36,77,28,16,6],[-58,71,24,13,5],[-32,-30,12,9,3],[21,-27,15,9,3.7],
  [-24,55,8,6,2.2],[27,48,12,7,2.4]]:
  _hill(terrain,s,row[0],row[1],row[2],row[3],row[4],row[0]*.41,row[4]<=4.)
 _finish(terrain,s)
 _village(s,20.,-24.)
 _beacon(s,-38.,-24.)
 _beacon(s,24.,47.)
 if s.hour!=0:
  var x=-25.
  var y=7.42 if s.hour==1 else 15.
  s._ball(x,y,122.,10.,10.,10.,"ffe0a1" if s.hour==1 else "f8f8ee",s.LAMP if s.hour==1 else s.PAINT)
  if s.hour==1:s._halo(x,y,122.,39.,1.48,5.5)
 s._flush(s,false)
 _boat(s)
