extends "res://scripts/features/quay/pier_art.gd"

# Low silhouettes on the seaward side leave the skyline visible from the
# three paths. Gear and signs sit to the side of the camera's sight line.
const BRINE="236477"
const DARK="574338"
const MINT="8bdaca"

func install(s):
 for row in [["league","Bay League",RED],["forecast","Sky Watch",BRINE],["marina","Offshore Club",SEA]]:
  var anchor=s.district.harbor.PIER[row[0]]
  var unit=_group(s,"Pier_"+row[0],Vector2(anchor.x,44.))
  var sign=Vector3(-1.34,1.56,0.)
  for dx in [-.81,.81]:
   _disk(Vector3(sign.x+dx,.97,0),.065,1.8,DARK)
   _disk(Vector3(sign.x+dx,1.89,0),.09,.075,BRASS)
  boxes._piece(sign,Vector3(2.19,.64,.133),BRASS)
  boxes._piece(sign,Vector3(2.11,.561,.17),row[2])
  boxes._piece(sign+Vector3.UP*.352,Vector3(2.32,.088,.33),INK)
  for i in 5:_ball(sign+Vector3((i-2)*.392,.307,-.115),Vector3.ONE*.064,GLOW)
  match row[0]:
   "league":_league()
   "forecast":_scope()
   "marina":_rods()
  var dist=[23.,37.,53.][s.quality]
  var batched=_batch(s,unit,boxes,boxes.cube,dist)
  boxes._words(s,batched,row[1],sign+Vector3.FORWARD*.12,1.91,.33,PI)
  _finish(s,unit,dist)
  _solid(s,unit,2.39,2.14,.51)
  s.bulb(unit.position+Vector3(-1.26,1.87,-.54),"ffc680",3.61,2.7)
 # Moored just beyond the pilings, in the lee of the working end of the pier.
 for row in [[96.,49.8,.47,1.26],[110.,52.2,-.56,1.86],[117.,47.9,-1.19,1.08]]:
  s.model("sailboat",Vector3(row[0],-.772,row[1]),row[2],row[3])

func _league():
 # Net, rackets and a ball basket.
 for x in [.47,2.15]:_disk(Vector3(x,.67,0),.052,1.33,BRINE)
 for j in 9:boxes._box(.49+.205*j,.87,.07,.021,.69,.022,MILK)
 for j in 5:boxes._box(1.32,.53+.17*j,.07,1.68,.024,.025,MILK)
 boxes._box(1.31,1.27,0,1.89,.093,.14,BRINE)
 for i in 2:
  var center=Vector3(.85+i*.9,1.35,-.167)
  _ring(center,.282,.033,[BRASS,RED][i])
  for j in range(-2,3):
   var y=sqrt(.265*.265-j*j*.01)
   _rod(center+Vector3(-y,.1*j,0),center+Vector3(y,.1*j,0),.009,MILK)
  _rod(center+Vector3.DOWN*.28,center+Vector3.DOWN*.72,.045,INK)
 boxes._box(1.31,.28,-.24,1.53,.36,.44,WOOD)
 for j in 6:_ball(Vector3(.69+j*.24,.51,-.24),Vector3.ONE*.22,"d8e958")

func _scope():
 for a in 3:
  var xy=Vector2.from_angle(a*TAU/3.)*.5
  _rod(Vector3(1.32+xy.x,0,xy.y),Vector3(1.32,1.18,0),.055,DARK)
 _ball(Vector3(1.32,1.24,0),Vector3.ONE*.29,BRASS)
 var dir=Vector3(.81,.4,.42).normalized()
 var c=Vector3(1.32,1.43,0)
 _disk(c,.158,1.28,MILK,dir)
 _disk(c-dir*.74,.081,.28,INK,dir)
 for offset in [-.58,.38,.63]:_disk(c+dir*offset,.18,.078,BRASS,dir)
 _disk(c+dir*.71,.205,.14,BRINE,dir)
 _disk(c+dir*.792,.158,.04,MINT,dir)

func _rods():
 boxes._box(1.3,.42,0,1.46,.78,.53,WOOD)
 for j in 3:boxes._box(1.3,.14+.315*j,0,1.53,.075,.6,DARK)
 for j in 4:
  var foot=Vector3(.78+.32*j,.46,0)
  var tip=foot+Vector3(.24*j-.31,1.48+.17*sin(j),.21)
  _rod(foot,tip,.031,INK)
  _ball(tip,Vector3.ONE*.073,BRASS)
  _rod(tip,tip+Vector3.DOWN*.48,.009,MILK)
  _ball(tip+Vector3.DOWN*.47,Vector3(.097,.17,.097),[RED,MILK][j%2])
 var center=Vector3(1.34,.82,-.359)
 _ring(center,.316,.085,RED)
 for i in 4:
  var dir=_radial(i*PI*.5)
  _disk(center+dir*.316,.09,.165,MILK,Vector3(-dir.y,dir.x,0))
