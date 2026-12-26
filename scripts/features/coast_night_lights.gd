extends "res://scripts/features/coast_batch.gd"

# Centre and width of the two bays, trim, coloured glass and switch-on
# offset for the four shops on the first block of Commercial Street.
const Night=preload("res://scripts/features/coast_night.gd")
const SHOPS={
 10:[1.978,1.859,"883e58","ffb77b",0],
 4:[1.945,1.798,"763851","ffca72",8],
 2:[1.981,1.936,"255646","ffe095",16],
 11:[1.999,2.054,"216865","ffac56",24]
}
var shops={}
var outage=false
var minute=-1
var hour=-1
var globe=SphereMesh.new()
var dark_glass
var dark_stock

func _init():
 globe.radius=.5
 globe.height=1.
 globe.radial_segments=8
 globe.rings=4

func _batch(parent,label,mesh,mat,distance):
 var node=MultiMeshInstance3D.new()
 node.name=label
 node.layers=4
 node.multimesh=_mesh(mesh)
 node.material_override=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=distance
 parent.add_child(node)
 return node

func install(s,model,id,lamp):
 if not SHOPS.has(id):return
 var style=SHOPS[id]
 var distance=[18.,31.,44.][s.quality]
 # The façade shader normally lights every window at night. Closed
 # storefronts use a separate unlit-hour copy, never the shared resource.
 if not dark_glass:
  dark_glass=s.mat(2,1.).duplicate()
  dark_stock=s.mat(2).duplicate()
  dark_glass.set_shader_parameter("hour",0)
  dark_stock.set_shader_parameter("hour",0)
 var stock=[]
 for item in model.get_children():
  if item is MultiMeshInstance3D and item.layers==4:stock.append(item)
 var bulbs=[]
 var z=2.868 if id==11 else 2.727
 for side in [-1.,1.]:
  var last=Vector3.ZERO
  for i in 9:
   var u=i/8.
   var p=Vector3(style[0]*side+(u-.5)*(style[1]+.283),2.47-.15*4.*u*(1.-u),z)
   if i>0:
    var delta=p-last
    _piece((p+last)*.5,Vector3(delta.length()+.009,.018,.018),"594235",Basis(Vector3.BACK,atan2(delta.y,delta.x)))
   if i in [0,8]:_box(p.x,p.y,z-.087,.043,.047,.198,"ae7646")
   _box(p.x,p.y-.032,z,.047,.069,.047,"b08450")
   bulbs.append(p+Vector3.DOWN*.105)
   last=p
 # A brass-edged reversible plaque hangs from the door glass.
 for side in [-1.,1.]:
  _piece(Vector3(.148*side,1.789,2.325),Vector3(.019,.37,.017),"cf9d61",Basis(Vector3.BACK,side*.94))
 _box(0,1.539,2.33,1.057,.395,.067,"f2bf74")
 _box(0,1.539,2.368,.997,.338,.015,style[2])
 var frame=_batch(model,"Festoon",cube,s.mat(2),distance)
 for word in ["OPEN","CLOSED"]:
  var count=frame.get_child_count()
  _words(s,frame,word,Vector3(0,1.539,2.391),.84,.194)
  if frame.get_child_count()>count:
   frame.get_child(count).name=word
   frame.get_child(count).visible=word=="OPEN"
 var light=StandardMaterial3D.new()
 light.albedo_color=Color("fff2cd")
 light.emission_enabled=true
 light.emission=Color(style[3])
 light.emission_energy_multiplier=0.
 for p in bulbs:_piece(p,Vector3(.106,.133,.106),"ffffff")
 _batch(model,"FestoonGlass",globe,light,distance)
 # Folded blinds sit behind the window frames and the display shelves.
 for side in [-1.,1.]:
  var x=style[0]*side
  for j in 12:
   var span=style[1]-.252
   if id==4 and j>9:span-=.10*(j-9)*(j-9)
   _box(x,.814+j*.124,2.053,span,.127,.006,style[2] if j%2 else "4b4555")
  _box(x,.742,2.055,style[1]-.233,.037,.01,"b28c68")
 var blinds=_batch(model,"Blinds",cube,s.mat(2),distance)
 blinds.visible=false
 shops[id]={"model":model,"lamp":lamp,"stock":stock,"frame":frame,"light":light,"blinds":blinds,"open":true,"level":0.}

func update(s,minutes):
 if minute==int(minutes) and hour==s.hours and outage==s.blackout:return
 outage=s.blackout
 minute=int(minutes)
 hour=s.hours
 for id in shops:
  var row=shops[id]
  var opened=Night.is_open(id,minute)
  if opened!=row.open:
   row.open=opened
   row.model.material_override=s.mat(2,1.) if opened else dark_glass
   for item in row.stock:item.material_override=s.mat(2) if opened else dark_stock
   row.blinds.visible=not opened
   for plaque in row.frame.get_children():plaque.visible=opened==(plaque.name=="OPEN")
  var start=1020.+SHOPS[id][4]
  var dusk=.65
  if minute>=1020 and minute<1170:dusk=smoothstep(start,start+62.,minute)
  elif minute>=360 and minute<405:dusk=1.-smoothstep(360.,405.,minute)
  row.level=[0.,dusk,1.][maxi(0,hour)]
  if outage:row.level=0.
  row.light.emission_energy_multiplier=row.level*(3.8 if opened else .075)
  # Reuse the existing doorway pool and the stage's distance culling.
  row.lamp.light_energy=5.6*row.level*(.244 if s.advanced else .48)*(1. if opened else .13)

func fill(id,base):
 if not shops.has(id):return base
 var row=shops[id]
 return base*(1. if row.open else .16)*(.65+.35*row.level if hour>0 else 1.)
