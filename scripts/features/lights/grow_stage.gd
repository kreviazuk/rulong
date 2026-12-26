extends "res://scripts/features/lights/live_stage.gd"

# The orthographic camera uses the same units and origin as Days.option().
# Only the visible prompts leave this stage. The sequence lives in Days.
const INK="254754"
const OAK="945334"
const CREAM="fff6d9"
const HONEY="ffbc38"
const RED="e86246"
const TEAL="218e8a"
const PEACH="ffc48f"
const BROWN="643c32"
const FIELD=Rect2(0,0,1000,450)
var last=-1
var errors=0
var changed=-1.
var shake=-1.

func at(x,y,z):
 return Vector3(x-500,225-y,z)

func baby(p,walking):
 p.oval(0,-23,0,43,53,34,TEAL)
 p.oval(0,-22,19,31,32,19,CREAM)
 for s in [-1,1]:
  p.oval(42*s,-13,2,12,30,12,TEAL,s*38)
  p.oval(58*s,5,4,12,12,12,PEACH)
  p.oval(55*s,43,0,12,13,11,PEACH)
  if not walking:p.oval(20*s,-62,16,16,18,18,HONEY)
 p.oval(0,48,-5,59,55,47,BROWN)
 p.oval(0,39,6,55,49,49,PEACH)
 for s in [-1,1]:
  p.oval(s*21,42,51,5,8,5,"352838")
  p.oval(s*21-1,45,56,1.9,2.,1.5,CREAM)
  p.oval(s*31,29,46,8,4,3,"ef8265")
  p.oval(s*6,20,51,7,2,2,BROWN,s*24)
 p.oval(0,31,55,4,3,3,"e98158")
 for j in 5:p.oval(-36+j*18,81+sin(j)*4,29,15,11,11,BROWN,j*10)
 p.oval(6,102,0,12,16,8,BROWN,-48)
 p.oval(0,0,30,14,8,6,HONEY)
 put("child",p)
 if walking:
  for s in [-1,1]:
   p.oval(0,-8,0,12,28,11,INK)
   p.oval(s*4,-30,3,19,11,16,RED)
   p.oval(s*4,-35,3,20,7,17,CREAM)
   put("shoe"+str(s),p,Vector3(s*20,-55,0),nodes.child)

func tool(p,i):
 if i==0:
  p.tube(0,-4,0,10,25,CREAM)
  p.tube(0,9,0,11,6,TEAL)
  p.oval(0,13,0,6,7,6,HONEY)
  for j in 3:p.b(-4,-4*j,10,6,2,1,RED)
 elif i==1:
  p.oval(0,0,0,22,15,13,"ee8054")
  p.oval(0,5,3,20,9,12,CREAM)
  for s in [-1,1]:p.b(s*11,-13,0,4,8,5,OAK)
  p.oval(0,-17,0,25,3,7,OAK)
  p.oval(-10,8,8,7,7,7,PEACH)
 else:
  p.b(0,0,0,40,24,15,CREAM)
  p.oval(0,-10,0,15,9,7,CREAM)
  for s in [-1,1]:p.b(s*15,3,8,10,6,3,"42b0ba")
  p.oval(0,-3,8,5,5,2,HONEY)

func print_tile(p,on):
 p.tube(0,-2,-6,34,9,"c48e49" if on else "81aca5",0,90)
 p.tube(0,0,0,34,7,HONEY if on else "d1eadc",0,90)
 p.oval(0,-5,4,9,15,5,BROWN if on else INK,10)
 for j in 4:p.oval(-10+j*6,13-abs(j-1)*2,5,3,4,3,BROWN if on else INK)

func build(h,a):
 ortho(450.,Vector3(0,0,1000))
 last=-1
 errors=0
 shake=-1.
 var p=painter()
 # Framed playroom overlooking the bay, with a miniature wooden floor.
 p.b(0,0,-32,452,320,12,OAK)
 p.b(0,10,-22,440,290,10,"8ddae3")
 p.tube(152,79,-15,32,6,"ffe588",0,90)
 for i in 6:p.oval(-175+i*68,-12,-9,60,45+15*sin(i),10,"509d88")
 p.b(0,-37,6,440,72,8,"379cb4")
 for i in 10:p.oval(-196+i*43,-20-i%3*15,12,12,2,2,"99dcdc")
 for i in 4:p.b(0,-83-i*20,15+i*6,440,20,14,"e4a462" if i%2 else "ca804a")
 for s in [-1,1]:
  p.b(137*s,60,10,86,5,6,CREAM)
  for j in 3:p.oval(137*s+j*18-15,66+j%2*6,9,18,9,7,CREAM)
 put("room",p,at(243,175,-230))
 p.b(0,-3,-8,477,340,9,"e2c399")
 p.b(0,0,0,477,340,8,"fff9eb")
 put("table",p,at(725,256,-96))
 for n in [3,5,4,3][a.stage]:
  var r=a.option(n)
  var center=r.get_center()
  if a.stage==1:
   if n<2:
    print_tile(p,n==1)
    put("print"+str(n),p).visible=false
   copy(n,"print0",at(center.x,center.y,0))
   continue
  var w=r.size.x-6.
  p.b(0,-4,-9,w,69,14,"985734")
  p.b(0,0,0,w,68,10,[TEAL,TEAL,a.COLOR[n%4],TEAL][a.stage])
  p.b(0,0,6,w-5,63,4,a.COLOR[n] if a.stage==2 else "bae7ce")
  if a.stage==0:
   put(n,p,at(center.x,center.y,0))
   tool(p,n)
   put("tool"+str(n),p,Vector3(0,11,29),nodes[n])
  else:
   if a.stage==2:
    p.b(0,13,12,28,21,13,a.COLOR[n],0,-23,18)
    p.b(0,13,22,8,8,3,CREAM,45)
   else:
    for s in [-1,1]:p.tube(s*50,20,9,4,3,"59afa2",0,90)
   put(n,p,at(center.x,center.y,0))
 match a.stage:
  0:
   p.oval(0,0,0,162,57,37,"8e4739")
   p.oval(0,9,8,157,52,36,"ff9d70")
   p.oval(0,12,24,136,47,34,CREAM)
   put("cushion",p,at(227,245,-114))
   baby(p,false)
   for j in 3:
    tool(p,j)
    put("care"+str(j),p,at(361,200,97))
  1:
   baby(p,true)
   for i in 3:
    p.oval(0,0,0,54,9,24,"945335")
    p.oval(0,4,0,50,9,23,"69c4a3")
    put("spot"+str(i),p,at(105+i*138,283,-49))
  2:
   p.tube(0,0,0,85,20,"a05134")
   p.tube(0,11,0,80,9,"76b589")
   put("island",p,at(238,287,0)).rotation.x=.22
   for j in 4:
    var w=121-j*13
    p.b(0,0,0,w,35,w*.65,a.COLOR[a.sequence[j]])
    p.b(0,-14,0,w+3,6,w*.66,CREAM)
    p.b(0,1,w*.325,24,20,4,CREAM)
    p.b(0,1,w*.325+3,15,14,4,INK)
    put("block"+str(j),p)
   p.tube(0,0,0,44,9,RED)
   p.tube(0,21,0,24,34,"ffdf65")
   for s in [-1,1]:p.b(s*19,21,14,4,34,5,INK)
   p.tube(0,39,0,35,10,RED)
   p.tube(0,49,0,23,10,RED)
   p.oval(0,57,0,9,9,9,HONEY)
   put("beacon",p,at(238,125,0))
  3:
   for s in [-1,1]:
    p.b(s*165,0,0,20,177,30,OAK)
    p.b(0,s*87,0,360,22,36,"da8653")
    p.b(0,s*87+3,18,354,5,3,HONEY)
   for j in 3:p.b(0,50-50*j,0,325,7,7,INK)
   put("abacus",p,at(243,186,0)).rotation.y=-.13
   for j in 3:
    p.oval(0,0,0,10,19,19,[RED,HONEY,TEAL][j])
    p.oval(-1,4,17,4,4,3,CREAM)
    put("bead"+str(j),p).visible=false
    for k in 10:copy("b"+str(j*10+k),"bead"+str(j),Vector3.ZERO,nodes.abacus)
 for j in 7:
  for r in 3:p.b(0,0,0,19,6,6,HONEY,r*60)
  put("star"+str(j),p)
 finish(p)

func render(h,a):
 if begin(a.stage,FIELD,"f9edd4"):build(h,a)
 if a.phase!=last:
  last=a.phase
  changed=h.time if last else -1.
 if errors!=a.misses:
  errors=a.misses
  shake=h.time
 var t=clampf((h.time-changed)/.45,0.,1.)
 var hop=sin(PI*t)
 var ease=smoothstep(0.,1.,t)
 var done=a.result!=""
 var wrong=clampf(1.-(h.time-shake)*3.5,0.,1.)
 for i in [3,5,4,3][a.stage]:
  var obj=nodes[i]
  obj.visible=not done
  if done:continue
  obj.rotation.x=-.11
  if a.stage==1:
   var on=i==a.sequence[last]
   obj.mesh=meshes["print1" if on else "print0"]
   obj.rotation.z=.17 if i%2 else -.17
   obj.scale=Vector3.ONE*(1.+.05*sin(h.time*6) if on else .9)
  if a.stage==0:nodes["tool"+str(i)].rotation.y=.27*sin(h.time*3+i)
 var wave=sin(h.time*3)
 var wiggle=wrong*sin(h.time*60)*9
 match a.stage:
  0:
   nodes.child.position=at(211+wiggle,185-hop*13+wave*3,0)
   nodes.child.rotation.z=.08*wave+.16*hop
   nodes.child.rotation.y=.13+wave*.12
   for i in 3:
    var toy=nodes["care"+str(i)]
    toy.visible=last>0 and a.sequence[last-1]==i
    toy.position=at(343-hop*87,201-hop*43,94)
    toy.rotation.z=.55+.24*wave
    toy.scale=Vector3.ONE*2.35
  1:
   nodes.child.position=at(105+138*(maxi(0,last-1)+ease*int(last>0))*(2./3.)+wiggle,178-hop*30+wave*2,39)
   nodes.child.scale=Vector3.ONE*1.04
   nodes.child.rotation.y=wave*.18
   nodes.child.rotation.z=.1*hop
   for s in [-1,1]:nodes["shoe"+str(s)].rotation.x=s*hop*.85
   for j in 3:nodes["spot"+str(j)].position.x=105+92*(j+1)-500
  2:
   for j in 4:
    var block=nodes["block"+str(j)]
    block.visible=j<last or (j==last and not done)
    var next=j==last
    var drop=1.-ease if j==last-1 else 0.
    block.position=at(238+(115+wiggle if next else drop*115),250-35*j-(30+wave*5 if next else drop*30+hop*23),0)
    block.rotation=Vector3(.1,-.27+(.24*wave if next else drop*.2),0)
   nodes.beacon.visible=done
   nodes.beacon.position.y=225-125+60*(1.-ease)
   nodes.beacon.rotation.y=h.time
  3:
   nodes.abacus.position.x=243-500+wiggle
   for j in 3:
    var slide=ease if j==last-1 else float(j<last)
    for k in 10:
     var bead=nodes["b"+str(j*10+k)]
     var x=lerpf(-142.,-56.,smoothstep(.028*k,.72+.028*k,slide))
     bead.position=Vector3(x+k*22,50-j*50,0)
     bead.rotation.x=slide*PI
 for j in 7:
  var star=nodes["star"+str(j)]
  star.visible=done or (last>0 and hop>.1)
  star.position=at(73+j*56,78+16*sin(j*2+h.time*4)-hop*9,170)
  star.rotation=Vector3(0,h.time+j,h.time*2+j)
 paint(h)
 h.box(115,31,256,32,INK,14)
 h.text(a.LABEL[a.stage],243,47,18,CREAM)
 if a.stage==3:
  for j in last:
   h.box(217,123+j*50,52,26,INK,9)
   h.text(a.solutions[j][a.sequence[j]],243,136+j*50,18,CREAM)
