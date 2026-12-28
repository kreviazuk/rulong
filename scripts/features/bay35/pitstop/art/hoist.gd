extends "res://scripts/features/bay35/pitstop/art/forge.gd"

var table:MeshInstance3D
var arms:Array[Node3D] = []
var drums:Array[Node3D] = []
var slides:Array[Node3D] = []
const ARM_LENGTH = 1.86
const DRUM_OFFSET = .18
const DECK = "476475"

func build(parent:Node3D,mat:Material):
 for s in BOTH:
  # Slide blocks travel inside fixed guide channels.
  soft(Vector3(.491*s,.035,0),Vector3(.374,.07,2.21),.022,INK)
  box(Vector3(.491*s,.068,0),Vector3(.266,.02,2.096),STEEL)
  box(Vector3(.491*s,.079,0),Vector3(.13,.012,2.056),NAVY)
  for z in BOTH:
   box(Vector3(.491*s,.08,z*1.014),Vector3(.301,.065,.082),GOLD)
   var p := Vector3(.94*s,.0,1.34*z)
   soft(p+Y*.026,Vector3(.896,.098,.841),.041,INK)
   box(p+Y*.077,Vector3(.699,.013,.699),NAVY)
   for d in BOTH:
    soft(p+Vector3(d*.359,.069,0),Vector3(.11,.087,.815),.031,DECK)
    for k in 7:
     box(p+Vector3(d*.359,.114,(k-3)*.095),Vector3(.092,.006,.047),
      GOLD if k%2==0 else INK,Vector3(0,.26,0))
    for u in BOTH:
     cylinder(p+Vector3(d*.357,.118,u*.351),.018,.015,STEEL,Vector3.ZERO,ALLOY,6)
    soft(p+Vector3(0,.065,d*.363),Vector3(.59,.061,.074),.017,NAVY)
 pack(parent,"RecessedTestBench",finish(mat))
 for s in BOTH:
  soft(Vector3(.494*s,.162,0),Vector3(.335,.098,2.181),.021,TEAL)
  box(Vector3(.655*s,.168,0),Vector3(.022,.026,2.067),GOLD)
  for z in BOTH:
   cylinder(Vector3(.418*s,.247,.728*z),.103,.074,INK)
   cylinder(Vector3(.418*s,.217,.728*z),.114,.023,STEEL)
 for z in BOTH:
  box(Vector3(0,.167,.794*z),Vector3(1.002,.078,.104),DECK)
 table = pack(parent,"LiftSaddle",finish(mat))
 soft(Vector3.ZERO,Vector3(.076,.094,ARM_LENGTH),.019,GOLD)
 box(Vector3.ZERO,Vector3(.079,.025,ARM_LENGTH-.055),"dc7a26")
 for z in [-1.,0.,1.]:
  var c := Vector3(0,0,z*(ARM_LENGTH/2.-.04))
  rod(c-X*.057,c+X*.057,.047,NAVY,ALLOY)
  rod(c-X*.062,c+X*.062,.026,STEEL,ALLOY)
 var beam = finish(mat)
 # Four pin-jointed beams form two scissors. Keep the beam lengths fixed
 # and adjust the angle as the saddle rises.
 for j in 4:
  arms.append(pack(parent,"Scissor%d"%j,beam))
 soft(Vector3.ZERO,Vector3(.288,.059,.163),.02,STEEL)
 var shoe = finish(mat)
 for j in 4:slides.append(pack(parent,"Slide%d"%j,shoe))
 rod(X*(-.289),X*.289,.104,"8493a4",ALLOY,32)
 for j in 9:
  var a = TAU*j/9
  box(Vector3(0,.104,0).rotated(X,a),Vector3(.566,.004,.012),
   GOLD if j==0 else NAVY,Vector3(a,0,0))
 for x in BOTH:
  ring(x*.246,.102,.005,GOLD,ALLOY,24)
 var roller = finish(mat)
 for j in 8:
  var p := Vector3(.94*(-1. if not j%2 else 1.),.02,1.34*(-1. if j%4<2 else 1.))
  p.z += DRUM_OFFSET*(-1. if j<4 else 1.)
  drums.append(pack(parent,"Roller%d"%j,roller,p))

func pose(height:float,spin:float):
 table.position.y = height
 var theta = asin((height+.062)/(ARM_LENGTH-.08))
 var reach = cos(theta)*(ARM_LENGTH*.5-.04)
 for j in 4:
  var side = -1. if j<2 else 1.
  var dir = -1. if j%2==0 else 1.
  arms[j].position = Vector3(.491*side+.05*dir,height*.5+.096,0.)
  arms[j].rotation.x = dir*theta

  slides[j].position = Vector3(.491*side,.067,dir*reach)
 for drum in drums:
  drum.rotation.x = -4.*spin
