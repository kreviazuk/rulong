extends "res://scripts/features/coast_batch.gd"

# Names, enamel, canvas, accent. All pieces are local to the original house.
# Keep the door, lanterns, window boxes and the upper storey's balconies.
const SHOPS={
 "cases":["BAY DETECTIVES","203e47","306164","edb55a"],
 "build":["HOME STUDIO","345543","62825a","eba45a"],
 "hearth":["COOKERY SCHOOL","9d4131","d26340","f2b85f"],
 "cinema":["STAR CINEMA","49283f","a8394a","ff427d"],
 "metro":["METRO MARKET","1c3a5a","196e81","4afff2"],
 "ranch":["PONY TRAILS","583d2b","885738","afcd76"],
 "drive":["COAST MOTORS","263e53","b43e2d","f5683a"],
 "journal":["BAY PHOTO","244962","408692","f8ba62"]}
const CREAM="fff0c9"
const GOLD="e6ad61"
const INK="26313a"
# Emissive swatches of the existing town shader follow dusk and blackouts.
const LAMP="ffe2a0"
const SIDES=[-1.,1.]

func decorate(s,model,key):
 if not SHOPS.has(key):return
 var style=SHOPS[key]
 var fascia=MultiMeshInstance3D.new()
 fascia.name="Shopfront_"+key
 fascia.layers=model.layers
 fascia.material_override=s.mat(2)
 fascia.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fascia.visibility_range_end=[27.,42.,55.][s.quality]
 model.add_child(fascia)
 s.bulb(model.to_global(Vector3(0,2.21,3.28)),"ffbd7c",5.43,4.48)
 _sign(key,style)
 for side in SIDES:
  _window(key,style,side)
 fascia.multimesh=_mesh(cube)
 _words(s,fascia,style[0],Vector3(0,3.04,2.97),3.78,.417,0.,CREAM)

func _sign(key,style):
 var formal=key in ["cinema","metro","drive"]
 var width=5.64 if formal else 5.08
 var edge=width*.5
 # The deep cornice clears the cottage's existing rails and porch.
 _box(0,3.04,2.77,width,.81,.26,style[1])
 for side in SIDES:
  _box(1.66*side,2.98,2.4,.098,.25,.68,INK)
  _box(0,3.04+side*.383,2.81,width+.08,.064,.248,GOLD if not formal else style[2])
  _box((edge-.043)*side,3.04,2.915,.067,.73,.045,GOLD)
  if key=="cinema":
   for i in 19:_box((i-9)*.286,3.04+side*.319,2.934,.079,.079,.064,LAMP)
   _spark(2.26*side,3.04,2.956,.385,style[3])
  elif formal:
   _box(0,3.04+side*.307,2.921,width-.24,.038,.025,style[3])
   for j in 2:_bar(side*(2.17+.192*j),3.04,2.937,.325,.068,side*.85,CREAM)
  else:
   _bar(side*(edge-.306),3.04,2.933,.181,.181,PI*.25,LAMP)
   _box(0,3.04+side*.315,2.924,width-.24,.021,.026,GOLD)

func _window(key,style,side):
 var x=side*2.04
 # Shallow striped canvas and a folded valance above the display.
 for j in 7:
  var paint=style[2] if j%2==0 else CREAM
  if key in ["metro","cinema"]:paint=style[1] if j%2 else style[2]
  var at=x+(j-3)*.249
  _box(at,2.44,2.404,.25,.066,.848,paint,.265)
  _box(at,2.281,2.804,.244,.126 if j%2 else .172,.047,paint)
 _box(x,1.59,2.179,1.256,1.134,.081,GOLD)
 _box(x,1.59,2.231,1.173,1.052,.039,style[1])
 _box(x,2.072,2.272,1.012,.027,.019,LAMP)
 match key:
  "cases":
   if side<0:
    _ring(x-.091,1.69,.26,.064,GOLD)
    _bar(x+.206,1.395,2.323,.43,.113,-PI*.25,"bc6a35")
    _bar(x-.175,1.767,2.313,.156,.045,.79,CREAM)
   else:
    for j in 3:
     var u=x+(j-1)*.307
     var y=1.427 if j==1 else 1.746
     _bar(u,y,2.297,.293,.381,(j-1)*.164,CREAM)
     _box(u,y+.123,2.339,.077,.069,.035,"bd4739")
     _box(u,y-.044,2.338,.172,.041,.022,"9c784f")
  "build":
   if side<0:
    _box(x,1.453,2.293,.55,.423,.074,CREAM)
    for i in SIDES:_bar(x+i*.18,1.783,2.34,.481,.084,-i*.659,style[3])
    _box(x,1.396,2.337,.156,.29,.045,style[1])
   else:
    for j in 4:
     _bar(x+(j-1.5)*.237,1.56,2.299,.206,.612,.146,["e48f45","c95145","76b8a3",CREAM][j])
  "hearth":
   _box(x,1.451,2.304,.591,.298,.119,CREAM)
   _box(x,1.627,2.314,.709,.061,.124,GOLD)
   _box(x,1.706,2.319,.141,.091,.087,INK)
   for i in SIDES:
    _box(x+i*.344,1.538,2.302,.152,.076,.069,INK)
    _bar(x+i*.13,1.877,2.31,.188,.046,PI*.41,CREAM)
  "cinema","journal":
   if side<0 and key=="journal":
    _box(x,1.54,2.313,.878,.482,.094,CREAM)
    _box(x-.207,1.82,2.319,.227,.122,.069,GOLD)
    _box(x,1.54,2.38,.329,.329,.061,INK)
    _ring(x,1.54,.201,.073,style[2],2.424)
    _spark(x+.283,1.718,2.417,.152,LAMP)
   else:_poster(x,key,side,style)
  "metro":
   if side<0:
    _box(x,1.623,2.301,.638,.626,.134,CREAM)
    _box(x,1.706,2.381,.514,.282,.083,style[2])
    for i in SIDES:
     _box(x+.185*i,1.432,2.388,.09,.082,.065,LAMP)
     _bar(x+.216*i,1.27,2.335,.21,.051,-i*.96,CREAM)
   else:
    _bar(x,1.59,2.31,.875,.089,.652,style[3])
    for i in range(-1,2):
     _box(x+i*.327,1.59+i*.248,2.35,.16,.16,.053,CREAM)
  "ranch":
   if side<0:
    for j in range(9):
     var a=j*PI/8.
     _bar(x+.299*cos(a),1.628-.299*sin(a),2.313,.138,.112,PI*.5-a,GOLD)
    for i in SIDES:
     _box(x+.299*i,1.786,2.313,.104,.335,.045,GOLD)
     _box(x+.299*i,1.933,2.323,.151,.069,.053,CREAM)
   else:
    for i in SIDES:
     _ring(x+.31*i,1.435,.205,.048,CREAM)
     _bar(x+.16*i,1.607,2.341,.473,.05,-i*.86,style[3])
    _bar(x,1.799,2.329,.477,.054,0.,style[3])
    _box(x-.18,1.857,2.333,.214,.074,.061,CREAM)
  "drive":
   if side<0:
    _ring(x,1.559,.317,.137,INK)
    _ring(x,1.559,.199,.041,GOLD)
    for j in 3:_bar(x,1.559,2.347,.394,.044,PI*j/3.,CREAM)
   else:
    for j in 4:
     for i in 3:_box(x+(j-1.5)*.234,1.556+(i-1)*.235,2.312,.234,.235,.065,CREAM if (i+j)%2 else style[2])

func _poster(x,key,side,style):
 # Printed hills, sea and a raised sun in the frame.
 var film=key=="cinema"
 _box(x,1.561,2.285,.746,.904,.052,CREAM)
 _box(x,1.582,2.324,.669,.782,.032,style[2] if side<0 else "367381")
 _spark(x+.119*side,1.808,2.375,.199,LAMP)
 _bar(x-.112,1.483,2.366,.42,.31,.687,style[1])
 _bar(x+.113,1.405,2.388,.36,.269,-.463,style[3])
 _box(x,1.287,2.425,.66,.174,.04,INK)
 _box(x,1.283,2.454,.434,.046,.022,GOLD)
 if film:
  for i in SIDES:
   for j in 5:_box(x+.466*i,1.228+j*.168,2.327,.079,.088,.027,CREAM)

func _bar(x,y,z,width,height,angle,tint):
 _piece(Vector3(x,y,z),Vector3(width,height,.041),tint,Basis(Vector3.BACK,angle))

func _ring(x,y,r,width,tint,z=2.306):
 for j in 12:
  var a=TAU*j/12.
  _bar(x+r*cos(a),y+r*sin(a),z,(r+width*.48)*.537,width,a+PI*.5,tint)

func _spark(x,y,z,size,tint):
 for i in 3:_bar(x,y,z+i*.003,size,size*.206,PI*i/3.,tint)
