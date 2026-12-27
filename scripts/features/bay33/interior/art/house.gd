extends "res://scripts/features/bay33/interior/art/furniture.gd"

const FLOOR=preload("res://assets/coast/bay33/interior/art/floor.gdshader")
const GLASS=preload("res://assets/coast/bay32/villa/glass.gdshader")
const WALL=["ffe5bf","9ed8cf","e69879","476384"]
const PANEL=["c88149","507e73","a85343","334653"]
const FLOORING=["da9863","94543d","d0e4d7","edd6b4"]
var plaster
var rail
var enamel
var panes=[]

func _finish_batch(parts):
 if not vertices.is_empty():parts.append(_attach(_mesh()))
 shift=Vector3.ZERO
 turn=0.

func island(water):
 # Beaded oak plinth, steps at the courtyard return and a ledge of flowers.
 b(0,-.412,0,18.09,.56,12.09,"834b3a")
 b(0,-.111,0,18.24,.097,12.24,"ffe1ac")
 b(0,-.06,0,18.2,.087,12.2,"995636")
 b(0,-.648,0,18.194,.109,12.194,"e5ab63")
 for i in 4:
  b(0,-.067-.175*i,6.231+.31*i,2.48,.175,.395,WOOD)
  b(0,-.007-.175*i,6.248+.31*i,2.56,.058,.403,"edb877")
 for s in [-1,1]:
  for i in 6:
   var z=-5.567+2.172*i
   tube(s*9.29,-.614,z,.555,.451,"669e95")
   for j in 3:
    var u=s*(9.321+.251*sin(4.1*j))
    var v=z+.496*cos(3.7*j)
    oval(u,-.369,v,.525,.451,.558,["367953","62a156","96bc55"][(j+i)%3])
    for k in 2:
     var x=u+.104*sin(i*2.1+k*4.)
     var f=v+.131*cos(j*3.1+k*3.3)
     oval(x,.058,f,.089,.072,.083,FLOWERS[(i+j+k)%5])
     oval(x,.114,f,.036,.031,.035,BRASS)
 for i in 11:
  var x=i*1.727-8.596
  oval(x,-.371,-6.817,1.06,.762,.736,"629454" if i%2 else "88b65a")
  oval(x+.27,-.184,-6.948,.731,.927,.714,"7fb451" if i%2 else "44805c")
 _attach(_mesh())
 var plane=PlaneMesh.new()
 plane.size=Vector2(120.,120.)
 plane.material=water
 _attach(plane,false).position.y=-.774

func boards(rows,level,finish):
 var parts=[]
 for i in 54:
  _at(i)
  var kind=int(rows[i][0])
  if kind in [1,2,3,4,6]:continue
  _floor(kind,i)
 _at(49)
 if level==0:
  b(0,.019,0,1.368,.034,.82,"97603f")
  b(0,.041,0,1.172,.019,.636,"de9f53")
  for x in [-.394,0,.394]:
   b(x,.055,0,.22,.019,.22,BUTTER,0,45)
   b(x,.069,0,.126,.012,.126,"a45339",0,45)
 else:
  b(0,.023,0,1.59,.037,1.71,"5f4435")
  for j in 5:
   var z=(j-2)*.311
   b(0,.056,z,1.44,.034,.272,"da9f64" if j%2==0 else "c4844f")
   b(0,.081,z+.117,1.44,.021,.047,BUTTER)
  for s in [-1,1]:
   for t in [-1,1]:tube(.811*s,.267,.728*t,.051,.51,BARK)
   b(.811*s,.521,0,.081,.074,1.596,BRASS)
 _finish_batch(parts)
 for i in 54:
  var kind=int(rows[i][0])
  if kind not in [1,2,3,4,6]:continue
  _at(i)
  var tint=Color(FLOORING[finish])
  if finish==0:
   match kind:
    2:tint=Color("f6c78e")
    3:tint=Color("efcb91")
    4:tint=Color("93c9bc")
    6:tint=Color("a2acaa")
  tint.a=float(kind)*.1
  var first=colors.size()
  b(0,-.038,0,2.,.076,2.,WHITE)
  for n in range(first,colors.size()):colors[n]=tint
 if not vertices.is_empty():
  var floor_mat=ShaderMaterial.new()
  floor_mat.shader=FLOOR
  floor_mat.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
  floor_mat.set_shader_parameter("finish",finish)
  var slab=_attach(_mesh(),false)
  slab.material_override=floor_mat
  parts.append(slab)
 shift=Vector3.ZERO
 return parts

func _panel(full,brick,index):
 if not full:
  b(0,.172,0,2.,.344,.155,plaster)
  b(0,.07,0,2.,.122,.184,rail)
  b(0,.371,0,2.,.066,.226,enamel)
  b(0,.416,0,2.,.033,.226,rail)
  return
 b(0,1.263,0,2.,2.526,.16,plaster)
 b(0,.078,0,2.,.155,.219,rail)
 b(0,.736,0,2.,.071,.226,enamel)
 for j in 5:
  var x=(j-2)*.4
  b(x,.433,.085,.387,.537,.069,enamel)
  b(x,.431,.114,.326,.435,.034,Color(enamel).darkened(.107))
 if brick:
  for j in 7:
   for k in 4:
    var x=-.745+.497*k
    b(x,.881+j*.221,.101,.482,.205,.056,Color(plaster).darkened(.044*((j+k)%4)))
 if index==6:
  _whale_print()
 elif index%3==0:
  _print(0,1.589,.158,.717)
 else:
  # Long shelves with colourful china, stacked books and a succulent.
  b(0,1.512,.247,1.688,.069,.351,rail)
  for x in [-.61,.61]:b(x,1.394,.147,.061,.191,.13,BRASS)
  _plant(.518,1.541,.244,.453)
  for i in 4:
   var h=.342+.076*(i%3)
   b(-.608+.136*i,1.547+h*.5,.227,.128,h,.201,[INK,c[3],OAK,ROSE][i])
   b(-.608+.136*i,1.656,.339,.103,.034,.017,SHEET)
  tube(.106,1.658,.229,.074,.221,SHEET)
  tube(.106,1.753,.229,.082,.024,BRASS)
 _cornice()

func _whale_print():
 # Layered paper cut-out above the kitchen. Keep the picture in the
 # wall batch so a new finish does not add any per-frame draws.
 b(0,1.59,.149,1.57,1.11,.119,BARK)
 b(0,1.59,.213,1.482,1.022,.037,IVORY)
 b(0,1.59,.24,1.31,.864,.028,"89c3c4")
 tube(.417,1.791,.261,.137,.024,FLAX,0,90)
 for i in 3:
  b(0,1.231+i*.048,.298-i*.011,1.307,.14,.012,["33737e","4797a5","6cb3bd"][i])
 oval(-.09,1.548,.291,.391,.175,.024,INK,-3)
 oval(-.123,1.454,.307,.292,.069,.022,SHEET,-3)
 oval(-.009,1.497,.332,.108,.042,.022,"365975",-39)
 oval(.313,1.534,.28,.153,.052,.023,INK,22)
 for s in [-1,1]:
  oval(.423+.063*s,1.619,.286,.104,.043,.025,INK,s*39)
  oval(-.232+.057*s,1.839,.28,.073,.029,.017,SHEET,-s*41)
 tube(-.353,1.562,.319,.022,.021,WHITE,0,90)
 tube(-.353,1.562,.336,.013,.021,NAVY,0,90)
 for j in 3:oval(-.235,1.718+.038*j,.292,.016,.022,.012,SHEET)

func _cornice():
 b(0,2.391,.082,2.,.107,.174,enamel)
 b(0,2.488,0,2.,.118,.247,rail)
 b(0,2.569,0,2.007,.052,.292,"f6dcb2")

func _lightbox(warm):
 # Real gaps in the eaves open to the bay. Muntins and a separate glass
 # batch let the reflected light slide past the view as the camera turns.
 b(0,.246,0,2.,.492,.164,plaster)
 b(0,.09,0,2.,.152,.211,rail)
 b(0,.469,.082,2.,.098,.353,enamel)
 b(0,.533,.087,2.,.055,.376,WHITE)
 b(0,2.363,0,2.,.292,.157,plaster)
 for s in [-1,1]:
  b(.898*s,1.399,0,.199,1.806,.181,rail)
  b(.811*s,1.381,.011,.069,1.752,.193,enamel)
 for y in [.582,1.694,2.202]:b(0,y,0,1.643,.052,.145,enamel)
 b(0,1.359,.009,.066,1.687,.163,enamel)
 panes.append([shift,turn])
 # Pinched, pleated curtains with brass tiebacks.
 tube(0,2.361,.227,.029,1.967,BRASS,90)
 for s in [-1,1]:
  var tone="ffd59a" if warm else "93c7bc"
  for j in 3:
   var dye=Color(tone).darkened(.082*(j%2))
   var x=s*(.747+j*.074)
   var z=.214+.041*(j%2)
   b(x,1.762,z,.091,1.138,.072,dye,s*(5+j))
   b(x,.922,z,.125,.602,.081,dye,-s*(7+j))
  b(.872*s,1.218,.249,.237,.076,.181,BRASS)
  tube(.824*s,1.141,.356,.017,.171,FLAX)
  oval(.824*s,1.063,.356,.039,.062,.039,BRASS)
 if warm:
  _plant(.358,.555,.137,.374)
  tube(-.446,.688,.152,.086,.263,BRASS)
  tube(-.446,.701,.152,.092,.147,BUTTER)
  oval(-.446,.86,.152,.039,.088,.039,FLAX)
 _cornice()

func _edge(id,tall,locked,index):
 match id:
  1,7:_panel(tall,id==7,index)
  2:
   _wall(2,tall,locked)
   for s in [-1,1]:b(.811*s,.431,.101,.27,.094,.109,enamel)
  3,6:
   if tall:_lightbox(id==6)
   else:_window(id==6,false)
  4,5:_wall(id,false,false)

func casing(rows,level,finish,locks):
 var parts=[]
 plaster=WALL[finish]
 rail=PANEL[finish]
 enamel=Color(plaster).lightened(.45)
 panes.clear()
 # The north elevation stays whole. All foreground partitions are cut at
 # waist level, even on a user-built floor with arbitrary internal walls.
 for i in 54:
  _at(i)
  var row=rows[i]
  var locked=locks.has(str(level*54+i))
  shift.z-=1.
  _edge(int(row[2]),i<9,locked,i)
  shift.z+=1.
  shift.x-=1.
  turn=PI*.5
  _edge(int(row[3]),false,locked,i)
  if row.size()==6:
   shift.x+=2.
   _edge(int(row[4]),false,false,i)
   _at(i)
   shift.z+=1.
   _edge(int(row[5]),false,false,i)
 _finish_batch(parts)
 if not panes.is_empty():
  for pane in panes:
   shift=pane[0]
   turn=pane[1]
   b(0,1.388,-.038,1.64,1.68,.029,WHITE)
  var film=ShaderMaterial.new()
  film.shader=GLASS
  var glass=_attach(_mesh(),false)
  glass.material_override=film
  parts.append(glass)
  shift=Vector3.ZERO
  turn=0.
 return parts
