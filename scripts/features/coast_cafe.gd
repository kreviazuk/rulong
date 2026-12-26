extends "res://scripts/features/coast_batch.gd"

# Local +Z projects from the wall to the promenade.
const PLINTH=.15
const CORNICE=3.54
# AMBER is the café's warm emissive swatch in surface.gdshader.
const AMBER="ffe2a0"
const BRASS="e2ac66"
const WOOD="3e2c32"
func build(s,center,turn,scale_by):
 var frame=Transform3D(Basis(Vector3.UP,turn),center-Vector3.UP*PLINTH).translated_local(Vector3(0,0,1.94*scale_by))
 var board=MultiMeshInstance3D.new()
 board.name="CoffeeHouse"
 board.transform=frame
 board.material_override=s.mat(2)
 board.visibility_range_end=[24.,40.,58.][s.quality]
 var bulbs=preload("res://scripts/features/coast_batch.gd").new()
 var inner=3.225*scale_by
 var span=1.57
 for side in [-1.,1.]:
  _alcove(side,inner+span)
  # Close the two returns with plaster, stained cedar lattice and a tiled hood.
  var x=side*(inner+span*.5)
  _box(x,PLINTH+CORNICE*.5,-1.83,span+.012,CORNICE,3.66,"ebc895")
  _box(x,3.71,-1.79,span+.083,.12,3.85,WOOD)
  for h in [.38,2.98,3.54]:
   _box(x,h,-1.81,span+.044,.105,3.71,"693e30")
  _box(x,.45,.028,span,.60,.076,"5c4337")
  _box(x,1.92,.025,span-.13,2.32,.089,"854931")
  for k in 13:
   _box(x+(k-6)*(span-.15)/13.,1.92,.084,.054,2.32,.081,"56372b")
  for y in [.786,1.33,2.64,3.06]:
   _box(x,y,.094,span,.072,.094,"b27d4a")
  _box(x,3.18,.20,span,.10,.50,WOOD)
  for k in 10:
   _box(x+(k-4.5)*span/10.,3.345,.228,span/10.,.119,.63,"b5533c" if k%2 else "cc6944",.31)
  _box(x,3.564,.024,span,.22,.15,"72492f")
  # Project the double-faced signs above the walkable strip, with the
  # bottom bracket 1.92 m above the pavement.
  var u=side*(inner+.43)
  var red=side<0
  var tone="973633" if red else "205548"
  for y in [2.11,3.579]:
   _box(u,y,.45,.094,.069,.835,WOOD)
   _box(u,y,.862,.121,.081,.07,BRASS)
  _box(u,2.845,.82,.604,1.44,.543,BRASS)
  _box(u,2.845,.82,.612,1.36,.551,tone)
  for dx in [-1.,1.]:
   _box(u+dx*.282,2.845,1.106,.021,1.33,.026,AMBER)
   _words(s,board,"C\nA\nF\nÉ",Vector3(u+dx*.323,2.845,.82),.411,1.16,dx*PI*.5)
  _words(s,board,"B\nR\nE\nW" if red else "T\nE\nA",Vector3(u,2.845,1.117),.461,1.245)
  var hanger=side*.872
  _box(hanger,2.54,.698,.025,.256,.025,WOOD)
  for y in [2.064,2.421]:
   _box(hanger,y,.698,.147,.057,.147,WOOD)
  bulbs._piece(Vector3(hanger,2.246,.698),Vector3(.252,.369,.252),AMBER)
  for y in [2.138,2.354]:
   bulbs._piece(Vector3(hanger,y,.698),Vector3(.217,.042,.217),"ba4434")
 var shades=MultiMeshInstance3D.new()
 var sphere=SphereMesh.new()
 sphere.rings=6
 sphere.radial_segments=12
 shades.multimesh=bulbs._mesh(sphere)
 shades.material_override=board.material_override
 shades.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shades.visibility_range_end=[18.,31.,48.][s.quality]
 board.add_child(shades)
 board.multimesh=_mesh(cube)
 s.add_child(board)
 s.district.buildings[-1].append(board)

# Two short window bays stop inside the old solid strip. Leave the
# openings of the cross streets clear, with no new doors or obstacles.
func _alcove(side,edge):
 var w=8.02-edge
 var x=side*(edge+w*.5)
 var z=-.37 if side<0 else -.14
 var paint="275b74" if side<0 else "a44f38"
 var trim="183c4e" if side<0 else "583634"
 var stock=["f5cd72","367e80","e98b47","b33942","f4e4c1","81bb9c"]
 _box(x,2.47,z-1.99,w,4.64,3.37,"f1d1a7")
 _box(x,1.39,z-.29,w,1.74,.053,trim)
 _box(x,.41,z-.04,w,.53,.62,paint)
 _box(x,3.56,z-.16,w,2.42,.41,paint)
 _box(x,4.86,z-1.81,w+.13,.18,3.98,trim)
 for dx in [-1.,1.]:
  _box(x+dx*(w*.5-.073),2.45,z,.15,4.59,.7,trim)
  _box(x+dx*.64,3.77,z+.085,1.08,1.12,.12,trim)
  _box(x+dx*.64,3.77,z+.16,.96,1.,.05,"365876")
  _box(x+dx*.64,3.77,z+.209,.05,1.,.055,BRASS)
  _box(x+dx*.64,3.74,z+.197,.95,.05,.052,BRASS)
  _box(x+dx*.64,3.22,z+.104,1.2,.092,.32,trim)
 for i in 9:
  var u=x+(i-4)*w/9.
  var col=paint if i%2==0 else "fff1cf"
  _box(u,2.51,z+.4,w/9.+.002,.065,.954,col,.39)
  _box(u,2.236,z+.835,w/9.,.19,.071,col)
 for j in 3:
  var y=.69+j*.478
  _box(x,y,z,w,.061,.64,"b27b4a")
  _box(x,y+.045,z+.314,w,.032,.037,BRASS)
  for k in 8:
   var u=x+(k-3.5)*.30
   var h=.165+float((k*5+j*3)%7)*.032
   var col=stock[(k+j*3)%stock.size()]
   _box(u,y+.036+h*.5,z+.10,.248,h,.245,col)
   _box(u,y+.054+h,z+.10,.26,.043,.266,"ffe5b4")
   _box(u,y+.036+h*.54,z+.225,.135,.082,.016,"fff2d4")
 _box(x,2.154,z+.053,2.47,.045,.055,AMBER)
