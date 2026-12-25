extends "res://scripts/features/decor_room.gd"

# All furniture uses the same wood and lacquer as the small decoration studio.
# One mesh per unit, shared by the live room and the one-shot catalogue.
const Layout=preload("res://scripts/features/coast_home_layout.gd")
const ClawArt=preload("res://scripts/features/claw_art.gd")
const IVORY="fff2d4"
const IRON="334552"
const SAGE="78bba6"
const TOMATO="ec5844"
const BRASS="eda850"
const PIXELS=112
var symbols={}
var pages=[]

func setup(s):
 _primitives()
 c=PALETTES[Layout.theme(s)]
 pages=Layout.catalogue(s)
 atlas=_viewport(self,Vector2i(5,7)*PIXELS)
 _world(atlas)
 atlas.add_child(camera)
 camera.set_orthogonal(7.,.05,24.)
 camera.position=Vector3(0,0,9)
 camera.current=true
 var index=0
 for group in pages:
  for id in group:
   var item
   if id==Layout.FOX:
    item=ClawArt.fox()
    item.scale=Vector3.ONE*.9
   else:
    if id in Layout.KITCHEN:_unit(id)
    elif id in Layout.EXTRA:_appliance(id)
    else:_furniture(id)
    item=MeshInstance3D.new()
    item.mesh=_mesh()
    item.scale=Vector3.ONE*.60
   pieces[id]=item
   add_child(item)
   if id in Plan.FURNITURE:_contact_shadow(item,id)
   var bounds=item.mesh.get_aabb()
   var holder=Node3D.new()
   atlas.add_child(holder)
   var pos=Vector2(index%5,floori(index/5.))
   symbols[id]=Rect2(pos*PIXELS,Vector2.ONE*PIXELS)
   holder.position=Vector3(pos.x-2.,3.-pos.y,0)
   holder.rotation_degrees=Vector3(25,-24,0)
   var icon=MeshInstance3D.new()
   icon.mesh=item.mesh
   holder.add_child(icon)
   var factor=.90/maxf(bounds.size.x+.40*bounds.size.z,bounds.size.y+.46*bounds.size.z)
   icon.scale=Vector3.ONE*factor
   icon.position=-bounds.get_center()*factor
   index+=1
 atlas.render_target_update_mode=SubViewport.UPDATE_ONCE

func display_items(items,id="",cursor=[]):
 for key in pieces:
  var item=pieces[key]
  item.visible=key==id or key in items
  if not item.visible:continue
  var p=cursor if key==id else items[key]
  var center=Layout.center(key,p)
  item.position=Vector3(center.x,.004 if key=="rug" else .014,center.y)
  item.rotation.y=-int(p[2])*PI*.5

func pick_item(cam,pixel):
 var ray=cam.project_ray_origin(pixel)
 var normal=cam.project_ray_normal(pixel)
 var best=INF
 var found=""
 for key in pieces:
  var item=pieces[key]
  if not item.visible:continue
  var box=item.global_transform*item.get_aabb()
  var hit=box.intersects_ray(ray,normal)
  if hit!=null and ray.distance_to(hit)<best:
   found=key
   best=ray.distance_to(hit)
 return found

func _appliance(id):
 match id:
  "bath":
   for x in [-1.04,1.04]:
    for z in [-.46,.46]:tube(x,.135,z,.09,.25,BRASS)
   b(0,.40,0,2.66,.44,1.22,SAGE)
   b(0,.63,0,2.82,.20,1.36,WHITE)
   b(0,.739,0,2.55,.033,1.09,SKY)
   for x in [-1.338,1.338]:b(x,.765,0,.14,.108,1.29,IVORY)
   for z in [-.634,.634]:b(0,.765,z,2.75,.108,.126,IVORY)
   b(-.67,.716,.702,.64,.115,.20,"ffd296")
   b(-.67,.477,.808,.64,.564,.041,"ff9767")
   b(-.67,.30,.833,.644,.075,.024,WHITE)
   tube(1.253,1.007,-.55,.056,.55,BRASS)
   b(1.253,1.274,-.377,.117,.112,.46,BRASS)
   tube(1.253,1.205,-.17,.066,.196,BRASS)
   for i in 9:oval(-.95+i*.087,.796,-.31+.1*(i%3),.104,.08,.103,WHITE)
  "toilet":
   b(0,.28,-.09,.73,.53,.94,WHITE)
   oval(0,.47,.102,.533,.321,.588,IVORY)
   oval(0,.711,.145,.508,.11,.532,WHITE)
   oval(0,.774,.156,.348,.074,.381,SKY)
   b(0,.873,-.5,.991,.723,.359,IVORY)
   b(0,1.266,-.5,1.022,.091,.406,WHITE)
   tube(0,1.331,-.5,.103,.049,BRASS)
   oval(0,1.134,-.294,.451,.46,.077,WHITE)
   oval(0,1.134,-.23,.394,.382,.034,"dddccf")
  "computer":
   for x in [-1.02,1.02]:
    for z in [-.54,.54]:b(x,.595,z,.12,1.198,.11,WOOD)
   b(0,1.208,0,2.41,.131,1.41,OAK)
   b(0,1.29,0,2.433,.047,1.424,"ffd695")
   b(0,1.37,-.33,.67,.08,.416,IRON)
   b(0,1.651,-.37,.145,.54,.122,IRON)
   b(0,2.13,-.32,1.726,1.104,.112,NAVY)
   b(0,2.13,-.257,1.607,.954,.017,BLUE)
   b(0,2.491,-.244,1.595,.166,.018,IRON)
   for i in 3:oval(-.719+i*.103,2.494,-.225,.039,.039,.008,[CORAL,GOLD,SAGE][i])
   for i in 5:
    var w=.41+.133*((i+1)%4)
    b(-.61+w*.5+.23*(i%2),2.29-i*.128,-.236,w,.05,.028,[WHITE,GOLD,SAGE][i%3])
   b(0,1.373,.319,1.426,.078,.481,IRON)
   for i in 11:
    for j in 3:b((i-5)*.124,1.427,.173+.137*j,.10,.045,.111,IVORY)
   oval(.988,1.389,.36,.128,.078,.175,WHITE)
  "runner":
   b(0,.135,0,1.398,.23,2.93,IRON)
   b(0,.269,0,1.102,.062,2.673,"526874")
   for i in 10:b(0,.302,-1.08+i*.238,.979,.021,.029,"607783")
   for x in [-.638,.638]:
    b(x,.247,0,.107,.112,2.86,BRASS)
    b(x,1.04,-.92,.098,1.703,.121,WHITE,0,0,10)
    b(x,1.834,-.387,.128,.11,.862,IRON)
    b(x,1.835,-.19,.139,.126,.51,TOMATO)
   b(0,1.816,-.779,1.403,.156,.382,NAVY)
   b(0,2.013,-.755,1.18,.414,.131,IRON,0,0,-13)
   b(0,2.061,-.669,.65,.164,.052,SKY)
   for x in [-.483,.483]:tube(x,2.023,-.657,.062,.029,TOMATO,0,90)

func _unit(id):
 # Oak worktops align precisely when several carts form a kitchen island.
 b(0,.075,0,1.29,.15,.78,IRON)
 b(0,.705,0,1.44,1.16,.905,"668f85")
 for s in [-1,1]:
  b(s*.353,.569,.456,.694,.825,.054,SAGE)
  b(s*.353,.55,.49,.555,.669,.022,"9acbbb")
  oval(s*.103,.866,.526,.04,.041,.039,BRASS)
 b(0,1.128,.46,1.396,.262,.057,"a5ccaf")
 b(0,1.12,.529,.37,.045,.048,BRASS)
 b(0,1.306,0,1.492,.095,.981,WOOD)
 b(0,1.375,0,1.498,.052,.991,"f8d699")
 match id:
  "pot","pan":
   b(0,1.442,0,1.183,.072,.826,IRON)
   tube(-.107,1.487,0,.316,.033,TOMATO)
   tube(-.107,1.508,0,.28,.033,IRON)
   for x in [.36,.46]:tube(x,1.49,.294,.036,.024,BRASS)
   if id=="pot":
    tube(-.106,1.731,0,.35,.424,TOMATO)
    tube(-.106,1.93,0,.364,.044,IVORY)
    oval(-.106,1.95,0,.36,.13,.36,"f47544")
    tube(-.106,2.095,0,.08,.076,IRON)
    for s in [-1,1]:b(-.106+s*.403,1.858,0,.19,.068,.196,IRON)
   else:
    tube(-.106,1.606,0,.383,.166,IRON)
    tube(-.106,1.69,0,.345,.012,"795450")
    oval(-.115,1.709,0,.251,.026,.216,WHITE)
    oval(-.148,1.73,0,.102,.061,.102,GOLD)
    b(.442,1.692,0,.507,.065,.115,WOOD,10)
  "kettle":
   tube(0,1.446,0,.363,.075,IRON)
   oval(0,1.706,0,.392,.303,.355,"368a92")
   tube(0,1.80,0,.368,.039,IVORY)
   tube(0,1.988,0,.211,.054,BRASS)
   oval(0,2.041,0,.068,.054,.068,IRON)
   tube(-.399,1.836,0,.088,.369,"368a92",48)
   tube(-.541,1.962,0,.096,.042,BRASS,48)
   for s in [-1,1]:b(s*.265,2.056,0,.049,.495,.091,IRON,s*8)
   b(0,2.299,0,.497,.077,.102,WOOD)
  "toaster":
   b(0,1.462,0,.898,.105,.612,IRON)
   b(0,1.747,0,.943,.498,.626,"fa8471")
   b(0,2.,0,.902,.039,.613,IVORY)
   for s in [-1,1]:
    b(0,2.025,.142*s,.741,.025,.155,IRON)
    b(.023*s,2.115,.142*s,.595,.243,.107,WOOD,s*7)
    b(.023*s,2.127,.142*s+.057,.514,.194,.015,"ffcc77",s*7)
   b(.534,1.8,0,.171,.058,.16,IRON)
   tube(.25,1.709,.331,.091,.051,BRASS,0,90)
  "oven":
   b(0,1.787,0,1.27,.769,.792,"cc6747")
   b(-.13,1.76,.41,.937,.55,.046,IRON)
   b(-.13,1.732,.437,.784,.336,.015,"4e6876")
   b(-.13,1.967,.489,.78,.046,.055,IVORY)
   for y in [1.623,1.898]:tube(.488,y,.42,.092,.073,BRASS,0,90)
  "coffee":
   b(0,1.489,0,.895,.144,.717,IRON)
   b(0,1.913,-.241,.888,.825,.214,"327881")
   b(0,2.3,0,.956,.309,.736,SAGE)
   for x in [-.345,.0,.345]:tube(x,2.317,.38,.065,.06,BRASS,0,90)
   tube(0,2.112,.119,.13,.135,IRON)
   tube(0,1.714,.137,.166,.296,IVORY)
   tube(0,1.864,.137,.14,.015,"673522")
   oval(.189,1.733,.126,.105,.098,.042,IVORY)
  "rice":
   oval(0,1.667,0,.462,.347,.402,IVORY)
   tube(0,1.834,0,.424,.069,IRON)
   oval(0,1.914,0,.441,.146,.401,SAGE)
   b(0,2.061,0,.43,.093,.102,IRON)
   b(0,1.694,.394,.251,.148,.048,IRON)
   b(0,1.707,.419,.139,.054,.008,BRASS)
  "blender":
   tapered(0,1.599,0,.323,.389,"58a894")
   tube(0,1.806,0,.219,.073,IRON)
   tube(0,2.141,0,.259,.6,"ffe4b6")
   tube(0,2.012,0,.269,.358,"f79c44")
   tube(0,2.474,0,.297,.093,IRON)
   b(.341,2.15,0,.065,.48,.102,IVORY)
   for y in [1.938,2.35]:b(.314,y,0,.16,.069,.098,IVORY)
   tube(0,1.584,.291,.078,.059,BRASS,0,90)
  "board":
   b(0,1.459,0,1.138,.11,.739,WOOD,0,-6)
   for i in 3:
    var x=-.357+.241*i
    oval(x,1.619,.092,.131,.124,.135,TOMATO)
    oval(x,1.736,.092,.073,.027,.055,LEAF)
   b(.356,1.543,-.063,.159,.058,.494,"bbd8de",0,23)
   b(.531,1.571,.313,.097,.07,.343,IRON,0,23)
