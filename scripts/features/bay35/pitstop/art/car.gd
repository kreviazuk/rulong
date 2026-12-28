extends "res://scripts/features/bay35/pitstop/art/forge.gd"

# The shell is lofted across rounded horizontal stations. Wheel wells
# are open all the way to the suspension, including at full lift.
const WINDOW = "264050"
const BODY = "ffffff"
const TRIM = "203c47"
const FORE := Vector3(PI*.5,0,0)
const SIDE := Vector3(0,0,-PI*.5)

func shell(mat:Material):
 # Front overhang and nose
 soft(Vector3(0,.769,-1.962),Vector3(1.86,.627,.324),.144,BODY,Vector3.ZERO,COAT,4)
 soft(Vector3(0,.505,-2.036),Vector3(1.851,.182,.23),.082,TRIM,Vector3.ZERO,MATTE,3)
 soft(Vector3(0,.412,-2.015),Vector3(1.747,.078,.22),.032,SILVER,Vector3.ZERO,ALLOY)
 soft(Vector3(0,.798,-2.107),Vector3(.93,.289,.078),.038,INK)
 for j in 4:
  soft(Vector3(0,.729+j*.049,-2.145),Vector3(.863,.012,.012),.005,STEEL,Vector3.ZERO,ALLOY,1)
 cylinder(Vector3(0,.81,-2.16),.093,.034,TRIM,FORE,ALLOY,36)
 cylinder(Vector3(0,.81,-2.18),.073,.009,GOLD,FORE,ALLOY,36)
 for s in BOTH:
  box(Vector3(.017*s,.812,-2.186),Vector3(.018,.073,.004),MILK,Vector3(0,0,-s*.44))
  headlamp(s)
 # Tail panel, rear bumper, exhaust, lamp stacks
 soft(Vector3(0,.742,1.956),Vector3(1.88,.627,.309),.139,BODY,Vector3.ZERO,COAT,4)
 soft(Vector3(0,.476,2.003),Vector3(1.91,.213,.289),.087,TRIM)
 soft(Vector3(0,.519,2.097),Vector3(1.747,.056,.114),.027,SILVER,Vector3.ZERO,ALLOY)
 soft(Vector3(0,.868,2.115),Vector3(1.183,.139,.027),.013,TRIM)
 soft(Vector3(0,.885,2.129),Vector3(.265,.048,.032),.015,STEEL,Vector3.ZERO,ALLOY)
 for s in BOTH:
  soft(Vector3(.737*s,.849,2.091),Vector3(.265,.344,.101),.048,TRIM)
  for j in 3:
   soft(Vector3(.737*s,.764+j*.091,2.14),Vector3(.209,.079,.038),.019,
    ["ffe7be","f57e37","ed352f"][j],Vector3.ZERO,LAMP)
  cylinder(Vector3(.64*s,.343,2.018),.058,.18,SILVER,FORE,ALLOY,18)
  cylinder(Vector3(.64*s,.343,2.11),.047,.007,INK,FORE,MATTE,18)
 plate(-2.16,.504)
 plate(2.119,.668)
 # Central structural tunnel, rails and belly plate.
 for end in BOTH:
  soft(Vector3(0,.421,end*1.937),Vector3(1.781,.201,.22),.052,TRIM)
  box(Vector3(0,.729,end*1.884),Vector3(1.842,.44,.104),BODY,Vector3.ZERO,COAT)
 soft(Vector3(0,.596,0),Vector3(1.285,.542,3.763),.13,INK)
 for s in BOTH:
  box(Vector3(.357*s,.33,0),Vector3(.119,.065,3.683),NAVY)
  for j in 5:
   box(Vector3(.357*s,.291,.401*(j-2)),Vector3(.153,.029,.067),STEEL)
 soft(Vector3(0,.714,0),Vector3(1.91,.681,1.73),.094,BODY,Vector3.ZERO,COAT,3)
 soft(Vector3(0,.377,0),Vector3(1.97,.134,1.783),.053,TRIM)
 # Continuous upper shoulder, hood and two cream stripes.
 soft(Vector3(0,1.026,-.009),Vector3(1.882,.171,3.941),.078,BODY,Vector3.ZERO,COAT,3)
 soft(Vector3(0,1.082,-1.412),Vector3(1.415,.103,1.179),.049,BODY,Vector3.ZERO,COAT)
 for s in BOTH:
  box(Vector3(.097*s,1.134,-1.41),Vector3(.12,.004,1.077),MILK)
  for j in 5:
   box(Vector3(.562*s,1.136,-1.177+j*.038),Vector3(.147,.005,.018),TRIM)
 # Windscreen, panoramic quarter glass and pale roof cap.
 _loft([[1.079,.914,-1.11,2.003,.224],
  [1.13,.919,-1.105,1.991,.239],[1.168,.907,-1.059,1.948,.24],
  [1.564,.801,-.609,1.655,.271],[1.634,.779,-.544,1.601,.276]],WINDOW,GLASS)
 _loft([[1.593,.784,-.588,1.639,.289],[1.638,.841,-.654,1.689,.294],
  [1.698,.845,-.648,1.679,.301],[1.746,.785,-.587,1.635,.302],
  [1.764,.717,-.515,1.551,.28],[1.782,.002,.512,.516,.001]],MILK,MATTE)
 for s in BOTH:
  _flank(s)
  _arch(s,-1.34)
  _arch(s,1.34)
  rod(Vector3(.51*s,1.166,-1.08),Vector3(.252*s,1.218,-1.015),.013,INK)
  rod(Vector3(.53*s,1.21,-1.019),Vector3(.051*s,1.197,-1.032),.016,TRIM)
  # Low roof rails
  for z in [-.276,1.317]:
   soft(Vector3(.61*s,1.763,z),Vector3(.089,.057,.183),.024,TRIM)
  rod(Vector3(.61*s,1.789,-.276),Vector3(.61*s,1.789,1.317),.024,STEEL,ALLOY)
 return finish(mat)

func _loft(profile:Array,tone,f:int):
 var n := 9
 var columns := 4*(n+1)
 for j in profile.size():
  var row = profile[j]
  var prev = profile[maxi(0,j-1)]
  var next = profile[mini(profile.size()-1,j+1)]
  for i in columns:
   var q := floori(float(i)/(n+1.))
   var t = (q+float(i%(n+1))/n)*PI/2
   var radial := Vector3(cos(t),0,sin(t))
   var pos := _contour(row,q,radial)
   var slope := _contour(next,q,radial)-_contour(prev,q,radial)
   var normal := (radial*slope.y-Y*slope.dot(radial)).normalized()
   point(pos,normal,Color(tone),f,.85 if not j else 1.)
   if j:
    var a = points.size()-1
    var b = a+1 if i+1<columns else a+1-columns
    quad_indices(a,a-columns,b-columns,b)

func _contour(row,q:int,radial:Vector3)->Vector3:
 var x = (row[1]-row[4])*(1. if q==0 or q==3 else -1.)
 var z = row[3]-row[4] if q<2 else row[2]+row[4]
 return Vector3(x,row[0],z)+radial*row[4]

func _flank(s:float):
 # Pillars, window gaskets, sill strip, door seams and pulls
 for pair in [[-.95,-.478],[.116,.138],[1.012,1.009],[1.811,1.501]]:
  var a := Vector3(.898*s,1.077,pair[0])
  var b := Vector3(.775*s,1.621,pair[1])
  var delta := b-a
  soft((a+b)*.5,Vector3(.089,delta.length()+.028,.087 if pair[0]<1.5 else .146),
   .028,TRIM if pair[0]>0. and pair[0]<1.5 else MILK,Basis(Quaternion(Y,delta.normalized())))
 soft(Vector3(.944*s,1.081,.419),Vector3(.038,.032,2.842),.014,SILVER,Vector3.ZERO,ALLOY,1)
 for z in [-.715,.118,.76]:
  box(Vector3(.955*s,.729,z),Vector3(.006,.58,.014),TRIM)
 for z in [-.049,.632]:
  soft(Vector3(.97*s,.957,z),Vector3(.055,.038,.185),.018,MILK)
  box(Vector3(.95*s,.931,z),Vector3(.021,.014,.149),TRIM)
 for j in 2:
  box(Vector3(.958*s,.498+.068*j,0),Vector3(.009,.031+.024*j,1.602),[GOLD,MILK][j])
 # Round racing badge
 cylinder(Vector3(.959*s,.775,-.327),.147,.012,MILK,SIDE,MATTE,36)
 cylinder(Vector3(.967*s,.775,-.327),.129,.009,TRIM,SIDE,MATTE,36)
 for k in BOTH:
  box(Vector3(.974*s,.775,-.327+.027*k),Vector3(.007,.148,.031),MILK,Vector3(k*.39,0,0))
 # Mirrored housings
 rod(Vector3(.906*s,1.134,-.721),Vector3(1.077*s,1.201,-.721),.032,INK)
 soft(Vector3(1.066*s,1.237,-.71),Vector3(.206,.148,.151),.067,MILK)
 soft(Vector3(1.066*s,1.237,-.642),Vector3(.166,.113,.032),.015,WINDOW,Vector3.ZERO,GLASS)

func _arch(side:float,z:float):
 frame = Transform3D(Basis(Y,PI if side<0 else 0.),Vector3(0,.52,z))
 # Arch boxing keeps daylight out without hiding the strut or studs.
 soft(Vector3(.62,.179,0),Vector3(.053,.632,1.009),.023,"15202c")
 box(Vector3(.778,.42,0),Vector3(.267,.076,.445),"15202c")
 for d in BOTH:
  box(Vector3(.783,.161,d*.484),Vector3(.225,.56,.061),TRIM)
 # Curved inner fender and outer lip share the tire axis.
 lathe([[.911,.527],[1.012,.505],[1.022,.476],[.972,.463],[.775,.477],[.627,.481]],
  TRIM,MATTE,38,-1.81,3.62)
 lathe([[.909,.528],[.986,.518],[1.006,.504]],BODY,COAT,38,-1.81,3.62)
 for i in 8:
  var p := Vector3(1.017,.494,0).rotated(X,-1.655+i*.47)
  cylinder(p,.009,.009,STEEL,SIDE,ALLOY,6)
 # Side skin fills the valleys between each round arch and the shoulder.
 for i in 33:
  var t = PI*(float(i)/32.-.5)
  var upper := Vector3(.931,.52,.506*sin(t))
  point(upper,X,Color(BODY),COAT)
  point(Vector3(.938,.497*cos(t),upper.z),X,Color(BODY),COAT,.78)
  if i:
   var a = points.size()-1
   quad_indices(a,a-1,a-3,a-2)
 frame = Transform3D.IDENTITY

func headlamp(s:float):
 var p := Vector3(.679*s,.829,-2.118)
 cylinder(p,.167,.085,TRIM,FORE,MATTE,36)
 cylinder(p-Z*.047,.146,.027,SILVER,FORE,ALLOY,36)
 cylinder(p-Z*.061,.124,.021,"ffcc78",FORE,LAMP,36)
 ball(p-Z*.073,Vector3(.102,.102,.023),MILK,Vector3.ZERO,LAMP,20)
 soft(Vector3(.637*s,.508,-2.147),Vector3(.207,.056,.029),.013,GOLD,Vector3.ZERO,LAMP)

func plate(z:float,y:float):
 soft(Vector3(0,y,z),Vector3(.427,.155,.035),.017,MILK)
 for s in BOTH:
  cylinder(Vector3(.181*s,y,z),.011,.044,INK,FORE,MATTE,8)
 var strokes = [.093,.07,.056,.056,.094,.051,.07,.083,.066]
 for i in strokes.size():
  box(Vector3((i-4)*.032,y,z),Vector3(.014+.005*(i%2),strokes[i],.04),TRIM)
