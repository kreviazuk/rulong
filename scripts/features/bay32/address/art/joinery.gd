extends "res://scripts/features/coast_batch.gd"

# All dimensions in cottage-local metres, measured from the front of the
# old mail slot. The six cottages share the same threshold and lamp sockets.
const PAINT=["874732","23647b","4a6550","356e6a"]
const RECESS=["693423","15465e","2c473e","225451"]
const ACCENT=["b26b43","4b94a2","81904f","588e77"]
const IVORY="ffedc8"
const BRASS="dda14c"
const INK="163e45"
const DARK="41291f"
const LAMP="ffe2a0"
const HINGE=Vector3(-.646,.135,.157)
const BELL_X=1.746
var frames={}
var panels={}

# A new household gets one enamel button regardless of surname count.
static func rows(people):
 var units={}
 for person in people:
  var names=units.get_or_add(person.unit,[])
  names.append(person.name)
 return units

static func bell_y(count,row):
 return 1.405+(.5*(count-1)-row)*.301

func _inlay(x,y,z,w,h,angle,colour):
 _piece(Vector3(x,y,z),Vector3(w,h,.018),colour,Basis(Vector3.BACK,angle))

func _disc(x,y,z,size,colour):
 _inlay(x,y,z,size,size,0.,colour)
 _inlay(x,y,z+.001,size,size,PI*.25,colour)

func _lantern(x):
 # Wall brackets, rolled brass rims, warm glass panes and a finial.
 _box(x,2.03,.062,.25,.46,.35,DARK)
 _box(x,2.034,.253,.223,.28,.148,LAMP)
 for side in [-1.,1.]:
  _box(x+side*.108,2.034,.33,.022,.299,.023,"654633")
  _box(x,2.034+side*.148,.223,.286,.041,.248,BRASS)
  _box(x+side*.077,2.251,.213,.234,.058,.234,DARK) # cap
  _inlay(x+side*.077,2.28,.33,.207,.05,-side*.56,BRASS)
 _disc(x,2.358,.255,.063,BRASS)

func _mailbox():
 # Red enamel post box with a tilted letter and a folding flag. The brass
 # street number sits above it, leaving the adjacent sill flowers visible.
 var x=-1.438
 _box(x,.53,.36,.144,1.06,.142,"824025")
 _box(x,.13,.36,.19,.26,.2,INK)
 _box(x,.278,.36,.21,.044,.211,BRASS)
 _box(x,.815,.358,.734,.55,.348,"b03831")
 _box(x,.85,.537,.643,.385,.028,"de543a")
 _box(x,.944,.56,.51,.096,.04,DARK)
 _box(x,.947,.58,.425,.047,.036,"401d1a")
 _box(x,1.101,.416,.808,.073,.53,"ee693f",.152)
 _inlay(x+.063,1.034,.603,.341,.166,-.136,IVORY)
 _inlay(x+.184,1.053,.618,.069,.051,-.136,"48877b")
 _box(x,.735,.57,.26,.09,.032,IVORY)
 _box(x-.407,1.03,.374,.042,.412,.055,INK)
 _box(x-.492,1.175,.372,.167,.107,.054,"f7af37")
 _disc(x-.388,.848,.486,.114,BRASS)
 for side in [-1.,1.]:
  _box(x+side*.27,1.253,.393,.044,.36,.095,INK)
 _box(x,1.519,.359,.939,.484,.155,INK)
 _box(x,1.519,.45,.882,.45,.06,BRASS)
 _box(x,1.519,.492,.839,.405,.038,INK)
 for side in [-1.,1.]:
  _disc(x+side*.362,1.519,.516,.045,BRASS)

func _directory(count):
 var h=.301*count+.092
 _box(1.428,1.405,.19,1.238,h,.32,"503b2b")
 _box(1.428,1.405,.36,1.226,h-.026,.066,BRASS)
 _box(1.428,1.405,.404,1.189,h-.062,.044,INK)
 _box(1.428,1.434+h*.5,.245,1.308,.059,.537,INK,.083)
 for i in count:
  var y=bell_y(count,i)
  if i>0:_box(1.43,y+.15,.437,1.091,.012,.012,BRASS)
  _disc(BELL_X,y,.436,.181,BRASS)
  _disc(BELL_X,y,.45,.135,DARK)
  _disc(BELL_X,y,.477,.108,LAMP)
  _box(1.226,y,.436,.012,.18,.018,BRASS)

func _parcel():
 # A cardboard box, crossed tape, an address slip and two up arrows.
 _box(2.09,.197,.371,.549,.394,.387,"be8050")
 _box(2.09,.402,.371,.564,.036,.401,"e4ab6d")
 _box(2.09,.413,.371,.106,.025,.417,"fbd195")
 _box(2.09,.356,.579,.106,.122,.019,"fbd195")
 _box(2.21,.157,.574,.193,.132,.019,IVORY)
 for x in [1.905,1.993]:
  _box(x,.18,.57,.014,.153,.019,INK)
  for side in [-1.,1.]:_inlay(x+.016*side,.239,.573,.012,.058,side*.62,INK)

func frame(home,count,parcel):
 var key=Vector3i(home,count,int(parcel))
 if frames.has(key):return frames[key]
 # Keep the original stepped stone, flower boxes, eaves and shutters.
 # The reveal conceals the original fixed door when the new one swings.
 _box(0.,1.259,.053,1.326,2.251,.049,"3f2927")
 _box(0.,1.312,.087,1.201,2.06,.02,"764535")
 _box(0.,.309,.098,1.182,.304,.019,"ac623d")
 for side in [-1.,1.]:
  _box(side*.682,1.26,.081,.089,2.272,.218,RECESS[home])
  _box(side*.671,1.259,.196,.036,2.27,.023,BRASS)
  _box(side*.53,1.245,.105,.1,2.166,.018,"9b5035")
  _lantern(side*.956)
 _box(0.,2.425,.137,1.573,.144,.219,PAINT[home])
 _box(0.,2.417,.256,1.433,.026,.013,BRASS)
 _box(0.,2.073,.11,.018,.501,.021,BRASS)
 _box(0.,1.935,.115,.321,.176,.028,LAMP)
 _box(0.,1.854,.127,.362,.027,.032,BRASS)
 # The landing extends beyond the old step to support the host's toes.
 _box(0.,.061,.647,1.705,.122,.594,"a48d72")
 _box(0.,.121,.64,1.769,.023,.626,"dec8a0")
 _box(0.,.138,.534,1.228,.012,.731,"a97548")
 for side in [-1.,1.]:
  _box(side*.568,.144,.534,.025,.002,.684,INK)
  _box(0.,.144,.534+side*.322,1.134,.002,.024,INK)
 _mailbox()
 _directory(count)
 if parcel:_parcel()
 frames[key]=_mesh(cube)
 return frames[key]

func panel(home):
 if panels.has(home):return panels[home]
 # Independent hinge origin. Recessed sea glass and a pinwheel of brass
 # glazing bars catch the light before the resident opens the door.
 var x=.646
 _box(x,1.104,0.,1.284,2.204,.065,PAINT[home])
 _box(x,1.604,.036,1.026,.94,.043,RECESS[home])
 _box(x,1.602,.059,.931,.856,.028,"294b5f")
 for i in 3:
  _box(x,1.309+i*.261,.075,.872,.248,.016,["6eb4ad","4a8892","315f70"][i])
 for side in [-1.,1.]:
  _inlay(x+.215*side,1.6,.092,.034,.613,side*.81,IVORY)
  _inlay(x-.215*side,1.6,.092,.034,.613,side*.81,IVORY)
  _box(x+.22*side,.455,.041,.375,.473,.04,RECESS[home])
  _box(x+.22*side,.455,.066,.318,.396,.036,ACCENT[home])
  _box(x+.55*side,.985,.041,.033,1.811,.028,ACCENT[home])
 _disc(x,1.603,.115,.121,BRASS)
 _box(x,.871,.056,.466,.123,.053,BRASS)
 _box(x,.876,.09,.372,.049,.034,DARK)
 _box(1.152,.986,.058,.108,.323,.057,DARK)
 _disc(1.152,1.031,.095,.136,BRASS)
 _disc(1.152,1.031,.119,.095,"ffe491")
 for y in [.344,1.973]:
  _box(.071,y,.042,.152,.068,.051,BRASS)
 panels[home]=_mesh(cube)
 return panels[home]

func _text(builder,text,pos,w,h):
 var layout=_layout(text,pos,w,h,0.)
 if not layout.is_empty():builder.append_from(layout[0],0,layout[1])

# One surface per building for every raised character including co-residents.
func lettering(key,units):
 var builder=SurfaceTool.new()
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 _text(builder,key,Vector3(-1.438,1.519,.526),.555,.292)
 var i=0
 for unit in units:
  var y=bell_y(units.size(),i)
  _text(builder,unit,Vector3(1.035,y,.45),.299,.159)
  var names=units[unit]
  for j in names.size():
   _text(builder,names[j],Vector3(1.435,y+(.5*(names.size()-1)-j)*.116,.45),.368,.144 if names.size()==1 else .093)
  i+=1
 return builder.commit()
