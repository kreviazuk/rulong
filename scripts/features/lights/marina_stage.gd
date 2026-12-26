extends "res://scripts/features/lights/live_stage.gd"
const Art=preload("res://scripts/features/lights/models/marina.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
var team
var hero

func prepare(h,g,spot):
 var p=painter()
 ortho(5.72,Vector3(0,5,13),Vector3(0,.65,0))
 p.b(0,-.24,1,20,.22,12,g.SPOTS[spot][1])
 p.b(0,-.23,4,20,.26,4.35,g.SPOTS[spot][2])
 for j in 96:
  p.oval(fposmod(j*1.863,10.)-5,-.093,.41+(j%12)*.72-4.5,.1+.013*(j%12),.021,.059,"95d9d7" if spot==0 else "76adb9")
 p.oval(.26,.98,-5.44,.53,.53,.31,"ffd68c")
 put("sky",p)
 Art.island(p)
 put("island",p,Vector3(-2.68,-.19,-4.37)).scale=Vector3.ONE*.92
 Art.boat(p)
 var hull=put("boat",p)
 team=Family.new()
 hero=team._new_actor(hull,{"key":"angler","id":0,"age":h.sim.Daily.age(h.s)},Family.Wardrobe.read(h.s))
 hero.yaw=-2.
 hero.scale=.85
 p.tube(0,0,0,.025,1.,"704134")
 put("rod",p)
 p.tube(0,0,0,.009,1.,"fff7e0")
 put("line",p)
 p.oval(0,0,0,.087,.17,.087,"fa5d4a")
 p.oval(0,.089,0,.089,.093,.089,"fff7e9")
 put("float",p)
 Art.buoy(p)
 put("wake",p)
 for id in g.FISH.size():
  Art.fish(p,g.FISH[id][5],g.FISH[id][6])
  put(id,p).visible=false
 finish(p)

func rod(key,a,b):
 var delta=b-a
 var obj=nodes[key]
 obj.position=(a+b)*.5
 obj.scale.y=maxf(.0001,delta.length())
 obj.quaternion=Quaternion(Vector3.UP,delta.normalized())

func show(h,g):
 var spot=int(h.data.spot)
 if begin(spot,Rect2(0,0,1000,450),"bce6ea"):prepare(h,g,spot)
 var t=h.time
 var st=g.st
 var hooked=st.m=="reel"
 var landed=st.m=="result" and g.won
 var bite=st.m=="bite"
 var bob=sin(t*2.)*.043
 var hull=nodes.boat
 hull.position=Vector3(-3.26,bob,1.19)
 hull.rotation.z=sin(t*2.4)*.039
 team.animation.clock=t
 team._move(hero,{"pose":"work" if hooked or bite else "idle","x":4.34,"y":2.64,"target":-1},{},12,.03)
 var base=hull.transform*Vector3(.97,1.02,.49)
 var tip=Vector3(-.84,2.24+bob,1.45)
 if hooked:tip.y-=st.ten*.01+sin(14*t)*.086
 if bite:tip.y-=.41+sin(23*t)*.09
 var end=Vector3(-.04,-.015+sin(t*4.)*.053,1.96)
 if bite:end.y+=sin(t*22.)*.082
 if hooked:end=Vector3(-.7+st.d*.019,.13+absf(sin(t*4.))*.13,2.18)
 if landed:end=Vector3(-.44,1.38+sin(3*t)*.07,1.64)
 rod("rod",base,tip)
 rod("line",tip,end)
 nodes["float"].position=end
 nodes["float"].visible=not (hooked or landed)
 nodes.wake.visible=not landed
 nodes.wake.position=Vector3(end.x,-.039,end.z)
 nodes.wake.scale=Vector3.ONE*((1.28+sin(t*14.)*.2) if bite else .72)
 for id in g.FISH.size():
  var fish=nodes[id]
  fish.visible=(hooked or landed) and id==st.id
  if not fish.visible:continue
  fish.position=end+Vector3.RIGHT*.47
  fish.rotation.z=sin(t*11.)*.26
  fish.rotation.y=sin(t*7.)*.37
  fish.scale=Vector3.ONE*(.96 if landed else .67)
 paint(h)
 if bite:
  h.box(410,214,168,36,g.CORAL,10)
  h.text("BITE! HOOK IT!",494,232,16,g.INK,160)
 h.box(16,16,356,42,g.INK,12)
 h.text("%s  |  %d/9 Species"%[g.SPOTS[spot][0],g.seen(h)],194,37,16,g.MILK,340)
