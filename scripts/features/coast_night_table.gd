extends RefCounted

const Batch=preload("res://scripts/features/coast_batch.gd")
const IDS=["night-rolls","night-flowers","night-sign","night-lamp"]
const OAK="975236"
const TEAL="176763"
const MILK="fff2cd"
const GLOW="ffe2a0"
var boxes=Batch.new()
var rounds=Batch.new()
var globe=SphereMesh.new()
var table:Node3D
var stage_id=0
var last=-1

func _init():
 globe.radius=.5
 globe.height=1.
 globe.radial_segments=8
 globe.rings=4

func update(stage,state):
 if stage_id!=stage.get_instance_id():
  stage_id=stage.get_instance_id()
  table=null
  last=-1
 if state.time<1020:
  if is_instance_valid(table):table.visible=false
  return
 var data=state.extensions.get("night_walk")
 var key=0
 for id in IDS:
  key=key*3+(int(data[id].pick)+1 if data!=null and data.has(id) else 0)
 if is_instance_valid(table):
  table.visible=true
  if key==last:return
  table.visible=false
  table.queue_free()
 last=key
 var diner=stage.district.evening.shops[11].model
 # Local coordinates beneath the pancake counter. The outer edge at 2.82
 # stays inside the existing 2.55 + 0.33 / 1.19 collision envelope.
 table=Node3D.new()
 table.name="NightShiftTable"
 table.position=Vector3(1.63,0.,2.636)
 diner.add_child(table)
 _bench()
 _rolls(key/27-1)
 _flowers((key/9)%3-1)
 var sign_pick=(key/3)%3-1
 _sign(sign_pick)
 _lamp(key%3-1)
 var frame=_batch(stage,boxes,boxes.cube)
 _batch(stage,rounds,globe)
 if sign_pick>=0:
  boxes._words(stage,frame,"FREE" if sign_pick==0 else "THANKS",Vector3(0,.437,.198),.628,.156)

func _batch(stage,batch,mesh):
 var part=MultiMeshInstance3D.new()
 part.multimesh=batch._mesh(mesh)
 part.layers=4
 part.material_override=stage.mat(2)
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.visibility_range_end=[17.,27.,37.][stage.quality]
 table.add_child(part)
 return part

func _oval(x,y,z,w,h,d,color,angle=0.):
 rounds._piece(Vector3(x,y,z),Vector3(w,h,d),color,Basis(Vector3.BACK,angle))

func _bench():
 boxes._box(0,.685,0,1.54,.072,.366,OAK)
 boxes._box(0,.725,0,1.55,.022,.367,"f6ba71")
 boxes._box(0,.575,.102,1.442,.147,.101,TEAL)
 for side in [-1.,1.]:
  boxes._box(side*.677,.333,0,.09,.666,.242,OAK)
  boxes._box(side*.677,.056,0,.115,.075,.276,TEAL)
  for i in 5:
   boxes._box(side*(i+.5)*.144,.562,.158,.135,.128,.026,MILK if i%2 else "db4a43")

func _rolls(pick):
 boxes._box(0,.758,.01,.761,.042,.297,MILK)
 boxes._box(0,.777,.01,.72,.015,.264,"cc7136")
 for i in 3:
  var x=(i-1)*.233
  _oval(x,.813,.02,.217,.082,.206,"ca7130")
  if pick==0:boxes._box(x,.853,.023,.202,.029,.218,"ffca39")
  elif pick==1:_oval(x,.853,.034,.221,.046,.219,"cf164b")
  _oval(x,.89,.022,.224,.109,.213,"f5a140")
  for j in 2:_oval(x-.039+j*.077,.919,.094,.021,.055,.016,"ffe0a1",-.52)
  if pick==0:
   _oval(x,.899,.123,.054,.053,.014,MILK)
   _oval(x+.012,.906,.13,.045,.046,.012,"ef9d3c")

func _flowers(pick):
 _oval(-.553,.837,0,.201,.211,.204,"249b94")
 boxes._box(-.553,.948,0,.1,.071,.1,TEAL)
 boxes._box(-.553,.98,0,.123,.024,.12,"f5c05b")
 for side in [-1.,1.]:
  _oval(-.553+side*.066,1.014,.029,.145,.058,.049,"72b141",side*.52)
 if pick<0:return
 for i in [-1,0,1]:
  var x=-.553+i*.123
  var y=1.148-absf(i)*.075+i*.015
  var scale_by=1. if pick==0 else .73
  boxes._piece(Vector3((x-.553)*.5,(y+.972)*.5,0),Vector3(.016,Vector2(x+.553,y-.972).length(),.018),"5d9637",Basis(Vector3.BACK,-atan2(x+.553,y-.972)))
  for k in 8:
   var angle=k*TAU/8.
   _oval(x+.061*cos(angle)*scale_by,y+.061*sin(angle)*scale_by,.054,.081*scale_by,.044*scale_by,.038,"ffbe24" if pick==0 else MILK,angle)
  _oval(x,y,.075,.095*scale_by,.095*scale_by,.04,"874026" if pick==0 else "ffa72e")

func _sign(pick):
 if pick<0:return
 for side in [-1.,1.]:boxes._box(side*.31,.548,.163,.025,.119,.025,"efa94e")
 boxes._box(0,.437,.158,.838,.255,.043,"ecab56")
 boxes._box(0,.437,.182,.787,.207,.014,TEAL if pick==0 else "a73449")

func _lamp(pick):
 # Use the same emissive swatches as the street lamps, even after closing.
 var tint="cb4031" if pick!=1 else "278ca5"
 boxes._box(.565,.76,0,.22,.047,.216,TEAL)
 boxes._box(.565,.858,0,.036,.184,.038,OAK)
 _oval(.565,.966,0,.202,.232,.202,"fff3ce" if pick<0 else GLOW)
 _oval(.565,1.062,0,.294,.129,.265,tint)
 _oval(.565,1.136,0,.054,.05,.053,"e6aa4f")
 if pick==0:
  for side in [-1.,1.]:_oval(.565+side*.134,1.105,.043,.081,.022,.024,GLOW,side*.89)
 elif pick==1:
  # A little waving pennant beside the blue lamp.
  boxes._box(.415,.977,.082,.018,.466,.018,OAK)
  for i in 4:boxes._box(.384-i*.043,1.156-.008*i,.082,.044,.099-i*.02,.017,"fe5951")
