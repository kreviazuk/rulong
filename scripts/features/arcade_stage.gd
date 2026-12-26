extends Node3D

const Art=preload("res://scripts/features/claw_art.gd")
const Round=preload("res://scripts/features/claw_round.gd")
const Pool=preload("res://scripts/features/pool_furniture.gd")
const INK="233451"
const PLUM="773453"
const TEAL="128d91"
const MINT="6be8cd"
const CREAM="fff2cf"
const RED="cd4756"
const PINK="ff9d90"
const GOLD="ffc047"
const FONT=preload("res://assets/maple.ttf")
const CABINET=AABB(Vector3(-2.32,.04,-1.24),Vector3(4.64,3.94,2.48))
var toys=[]
var gantry=Node3D.new()
var head=Node3D.new()
var cord
var fingers=[]
var pointer=MeshInstance3D.new()
var slider
var table

func part(parent,mesh,pos=Vector3.ZERO):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.position=pos
 parent.add_child(node)
 return node

func sign_text(word,pos,width,tone):
 var label=Label3D.new()
 label.text=word
 label.font=FONT
 label.font_size=84
 label.pixel_size=width/FONT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,84).x
 label.outline_size=0
 label.modulate=Color(tone)
 label.position=pos
 add_child(label)

func compose():
 var p=Art.Painter.new()
 p._primitives()
 room(p)
 cabinet(p)
 part(self,p._mesh())
 Pool.build(p)
 table=part(self,p._mesh(),Vector3(Pool.CENTER.x,0,Pool.CENTER.z))
 var fox=Art.fox()
 var prize_mesh=fox.mesh
 for i in Round.TOYS.size():
  var item=fox if i==0 else MeshInstance3D.new()
  item.mesh=prize_mesh
  item.scale=Vector3.ONE*.76
  toys.append(item)
  add_child(item)
 claw(p)
 p.camera.free()
 p.free()
 var light=OmniLight3D.new()
 light.position=Vector3(.1,2.84,1.54)
 light.light_color=Color("fffaff")
 light.omni_range=5.8
 light.light_energy=.79
 add_child(light)
 reset()

func room(p):
 # A small boardwalk arcade. Keep the foreground clear for walking.
 p.b(0,-.13,2.8,13.,.36,10.,INK)
 for z in 13:
  for x in 17:
   var c=["f6cc9f","ffdfb4"][(x+z)%2]
   p.b((x-8)*.76,.047,z*.76-1.68,.753,.027,.753,c)
 p.b(0,2.44,-1.73,13.,4.9,.24,TEAL)
 for i in 33:
  p.b((i-16)*.4,2.65,-1.576,.182,4.21,.034,"219c9a")
 for y in [.21,1.18,4.75]:
  p.b(0,y,-1.53,13.,.14,.16,GOLD)
 p.b(0,.69,-1.55,13.,.92,.12,INK)
 for k in [-1,1]:
  p.b(k*6.39,1.97,2.4,.23,3.91,8.6,INK)
  for z in 14:
   p.b(k*6.23,1.98,z*.57-1.28,.11,3.74,.5,TEAL)
  for y in [.22,1.26,3.8]:
   p.b(k*6.14,y,2.4,.17,.09,8.6,GOLD)
  # Display cabinets flank the playable machine.
  var x=k*4.02
  var tone=RED if k<0 else "7766bc"
  p.b(x,.24,-.32,1.9,.39,1.84,INK)
  p.b(x,1.54,-.4,1.84,2.65,1.61,tone)
  p.b(x,1.94,.434,1.65,1.55,.12,INK)
  p.b(x,1.96,.509,1.48,1.26,.04,"2f556e")
  p.oval(x+.2,2.17,.55,.39,.39,.025,GOLD)
  for j in 5:
   p.b(x-.54+.26*j,1.59,.56,.27,.18+.14*(j%3),.035,"35b7ad")
  for j in 2:
   p.b(x-.26+j*.44,1.88,.60,.135,.135,.04,CREAM,45)
  p.b(x,2.91,-.19,1.96,.52,1.83,INK)
  p.b(x,2.91,.738,1.78,.41,.055,tone)
  sign_text("MOON" if k<0 else "SURF",Vector3(x,2.92,.791),1.06,CREAM)
  p.b(x,1.17,.65,1.96,.22,.68,GOLD)
  p.tube(x-.45,1.41,.71,.044,.31,INK)
  p.oval(x-.45,1.58,.71,.138,.138,.138,RED)
  for j in 3:p.tube(x+.12+j*.235,1.31,.78,.085,.08,[RED,TEAL,INK][j])
  p.b(x,.73,.42,.54,.5,.12,INK)
  p.b(x,.77,.492,.28,.064,.03,GOLD)
  for j in 7:
   var xx=k*(2.43+j*.55)
   var yy=4.29-.43*sin(j*.53)
   p.b(xx,yy,-1.28,.54,.043,.056,INK,(-21+j*7)*k)
   p.oval(xx,yy-.13,-1.27,.103,.139,.103,[CREAM,GOLD,PINK][j%3])
  p.tapered(5.61*k,.508,.4,.466,.9,"e08452")
  p.tube(5.61*k,.94,.4,.445,.126,GOLD)
  for j in 9:
   p.oval(5.61*k+.28*cos(j*2.4),1.36+.23*cos(j*1.5),.4+.23*sin(j*2.4),.17,.67,.167,["6aa95a","a8d255","2f9066"][j%3],-42*cos(j*2.4),0,26*sin(j*2.4))
 for i in 3:
  p.b(0,.065+i*.005,3.34,5.55-i*.23,.008,3.87-i*.22,[INK,GOLD,TEAL][i])
 for k in [-1,1]:
  for j in 6:p.b(k*2.23,.083,2.04+j*.51,.174,.009,.174,CREAM,0,45)

func cabinet(p):
 p.b(0,1.94,-1.28,4.65,3.8,.17,INK)
 p.b(0,2.24,-1.173,4.3,2.65,.04,"64c6d4")
 # White clouds and hills behind the moving carriage.
 for k in [-1.,1.]:
  for i in 3:
   var r=.21 if i!=1 else .33
   p.oval((.97+i*.29)*k,2.76-.12*k,-1.11,r,r,.037,CREAM)
  for j in 4:
   var x=(.37+.49*j)*k
   var y=2.13+.14*cos(4*j+k)
   p.b(x,y,-1.072,.109,.109,.02,GOLD if j%2==0 else CREAM,45)
   p.b(x,y,-1.067,.03,.203,.02,GOLD if j%2==0 else CREAM)
  p.oval(1.31*k,.853,-1.085,1.73,.75,.06,"68d5b4")
  p.oval(1.64*k,.82,-1.02,1.84,.52,.05,TEAL)
  for z in [-1.13,1.17]:
   p.b(2.24*k,1.96,z,.21,3.67,.217,RED)
   p.b(2.24*k,2.18,z+.12,.06,2.74,.035,CREAM)
  p.b(k*2.17,.537,0,.16,.915,2.34,RED)
  p.b(k*2.17,2.15,-.05,.034,2.61,2.19,"a1dedc")
  p.b(k*2.16,3.61,0,.15,.18,2.4,GOLD)
 p.b(0,3.785,0,4.78,.57,2.63,RED)
 p.b(0,4.09,0,4.66,.085,2.53,GOLD)
 p.b(0,3.476,0,4.67,.091,2.53,CREAM)
 p.b(0,3.787,1.329,3.18,.458,.047,PLUM)
 sign_text("MAPLE   CLAW",Vector3(0,3.8,1.371),2.61,CREAM)
 for k in [-1.,1.]:
  for j in 3:p.oval(k*(1.77+j*.201),3.79,1.336,.072,.072,.038,CREAM)
 # The front left corner is a real shaft, open from the deck to the tray.
 p.b(0,.112,0,4.66,.115,2.51,INK)
 p.b(.539,.51,0,3.31,.77,2.39,RED)
 p.b(.539,.922,0,3.31,.076,2.39,PINK)
 p.b(-1.657,.52,-.636,1.08,.874,1.11,PLUM)
 p.b(-1.64,.95,-.63,1.04,.02,1.11,PINK)
 p.b(-1.587,.18,.51,.99,.024,1.33,TEAL)
 p.b(-1.6,.206,1.22,1.06,.076,.09,GOLD)
 for x in [-2.12,-1.086]:p.b(x,.625,1.203,.078,.98,.096,GOLD)
 p.b(-1.6,1.102,1.203,1.06,.082,.096,GOLD)
 p.b(.54,.912,1.229,3.26,.164,.19,CREAM)
 p.b(.54,.517,1.224,3.19,.557,.08,PLUM)
 sign_text("PRIZE",Vector3(-.544,.52,1.29),.69,GOLD)
 for i in 2:
  p.b(-.98,.52+.07*i,1.29,.136,.042,.04,GOLD,-45+i*90)
 for j in 3:
  p.b(.90+j*.37,.52,1.289,.193,.193,.045,[PINK,GOLD,MINT][j],45)
 # Two bars run from front to back. The cross beam travels with the claw.
 for x in [-2.04,2.04]:p.b(x,3.407,0,.115,.132,2.39,INK)

func claw(p):
 add_child(gantry)
 p.b(0,3.374,0,4.14,.092,.122,INK)
 p.b(0,3.378,.067,4.12,.038,.024,MINT)
 part(gantry,p._mesh())
 p.b(0,3.315,0,.37,.14,.23,PLUM)
 for k in [-1.,1.]:p.oval(.095*k,3.331,.122,.045,.045,.019,GOLD)
 slider=part(gantry,p._mesh())
 gantry.add_child(head)
 p.tube(0,0,0,.196,.156,RED)
 p.tube(0,.086,0,.16,.044,GOLD)
 p.tube(0,-.079,0,.21,.059,CREAM)
 p.oval(0,-.015,.185,.061,.061,.023,GOLD)
 part(head,p._mesh())
 p.tube(0,-.5,0,.031,1.,INK)
 cord=part(gantry,p._mesh())
 for j in 3:
  var pivot=Node3D.new()
  head.add_child(pivot)
  pivot.rotation.y=TAU*j/3.+PI*.5
  p.b(.215,-.172,0,.083,.286,.084,"d6e4ed",49)
  p.b(.325,-.389,0,.085,.304,.084,"adc9d9")
  p.b(.26,-.591,0,.083,.192,.085,GOLD,-47)
  p.oval(.196,-.652,0,.061,.052,.056,PLUM)
  fingers.append(part(pivot,p._mesh()))
 var circle=TorusMesh.new()
 circle.inner_radius=.299
 circle.outer_radius=.338
 circle.rings=24
 circle.ring_segments=6
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("fff7a7")
 circle.material=mat
 pointer.mesh=circle
 add_child(pointer)

func reset():
 for i in toys.size():
  var a=Round.TOYS[i]
  toys[i].visible=true
  toys[i].position=Vector3(a.x,Round.DECK,a.y)
  toys[i].rotation=Vector3(0.,[.24,-.22,-.32,.14,-.15][i],0.)
 pose(Round.new())

func pose(r):
 gantry.position.z=r.carriage.y
 slider.position.x=r.carriage.x
 head.position=Vector3(r.carriage.x,r.height,0)
 cord.position=Vector3(r.carriage.x,3.38,0)
 cord.scale.y=3.38-r.height
 for f in fingers:f.rotation.z=lerpf(.42,-.086,r.grip)
 pointer.visible=r.phase=="aim"
 pointer.position=Vector3(r.aim.x,1.002,r.aim.y)
 if r.toy>=0:
  toys[r.toy].position=r.feet
  toys[r.toy].rotation.z=r.roll
