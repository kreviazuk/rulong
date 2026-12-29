extends "res://scripts/features/bay33/kitchen/art/hands.gd"

# The liquid, stirring hand and foam sit in the same local coordinates.
# Meshes are built once when a recipe first needs the appliance.
var pot_root
var spoon
var bubbles=[]
var oven_root
var door
var tray
var mitts
var element_glow
var dial

func _pot(parent):
 pot_root=group(parent,"Stockpot")
 lathe(0,0,0,[[0.,0.],[.24,0.],[.275,.015],[.295,.045],[.305,.219],[.309,.228,RIM],
  [.301,.24,CREAM],[.29,.238],[.285,.222],[.275,.048],[0.,.041]],MINT,64)
 ring(0,.223,0,.306,.005,RIM)
 ring(0,.195,0,.304,.003,CREAM)
 for sign_x in [-1,1]:
  for sign_z in [-1,1]:
   b(.327*sign_x,.184,.078*sign_z,.092,.032,.032,RIM)
   egg(.284*sign_x,.195,.057*sign_z,.016,.011,.011,STEEL)
  egg(.384*sign_x,.185,0,.039,.031,.12,WALNUT)
  egg(.381*sign_x,.209,0,.014,.008,.087,"c67b39")
 for j in 28:
  var a=j*TAU/28.
  oval(.302*sin(a),.157,.302*cos(a),.009,.013,.009,CREAM)
 pack(pot_root,"Enamel")
 # Spoon shaft runs from its bowl to the thumb and index finger.
 egg(0,0,0,.048,.027,.067,"a86131",0,-21,13)
 egg(.001,.012,0,.034,.018,.052,WALNUT,0,-21,13)
 tube(.14,.145,.064,.019,.414,"d88d4f",-44,23)
 sleeve(.331,.267,.21,.78)
 egg(.305,.26,.173,.077,.073,.092,SKIN,0,-31)
 for i in 4:
  egg(.247+i*.016,.272-i*.019,.112+i*.016,.024,.026,.057,THUMB,0,-20)
 egg(.243,.278,.157,.072,.028,.028,SKIN,-16,-12)
 egg(.198,.302,.147,.02,.006,.014,"ffe4cc",-10)
 spoon=pack(pot_root,"StirringHand")
 for i in 6:
  for j in 3:
   var x=.021*cos(j*2.1)
   var z=.021*sin(j*2.1)
   var r=.011+.003*sin(j*8.+i)
   oval(x,0,z,r,r,r,"f6d484")
   oval(x-.002,r*.83,z+.003,r*.47,r*.27,r*.46,WHITE)
  var foam=pack(pot_root,"Bubble"+str(i))
  foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  bubbles.append(foam)

func _oven(parent):
 oven_root=group(parent,"CountertopOven")
 oven_root.position.x=HOB
 b(0,.053,0,.96,.085,.72,INK)
 b(0,.33,-.347,.93,.534,.031,"4b3331")
 b(0,.587,0,.96,.091,.72,MINT)
 for i in [-1,1]:
  b(i*.451,.319,0,.061,.467,.72,MINT)
  b(i*.415,.314,-.01,.011,.445,.689,"725045")
  b(i*.388,.171,0,.075,.024,.675,STEEL)
  b(i*.372,.027,.249,.118,.035,.122,WALNUT)
  # Paired ivory knobs, viewed from the front of the oven.
  disk(i*.358,.583,.374,.039,.039,RIM,0,90)
  disk(i*.358,.583,.395,.031,.009,CREAM,0,90)
  for j in 5:b(i*.358+.052*sin(j*.7-1.4),.583+.052*cos(j*.7-1.4),.362,.006,.007,.006,RIM)
 for j in 13:tube((j-6)*.058,.174,0,.005,.688,STEEL,0,90)
 for j in 8:b((j-3.5)*.038,.585,.362,.017,.029,.008,INK)
 pack(oven_root,"OvenShell")
 b(0,.019,0,.005,.023,.006,WALNUT)
 dial=pack(oven_root,"Thermostat")
 dial.position=Vector3(.358,.583,.404)
 for i in 3:
  tube(0,.25+i*.064,-.316,.012,.68,HOT,90)
  tube(0,.131,(i-1)*.215,.011,.73,HOT,90)
 element_glow=pack(oven_root,"RadiantHeat")
 var glow=mat.duplicate()
 glow.emission_enabled=true
 glow.emission=Color("fd6b22")
 element_glow.material_override=glow
 door=group(oven_root,"HingedDoor")
 door.position=Vector3(0,.092,.371)
 for i in [-1,1]:
  b(i*.426,.224,0,.074,.448,.036,MINT)
  b(i*.293,.419,.048,.032,.033,.088,RIM)
 b(0,.022,0,.792,.044,.036,MINT)
 b(0,.42,0,.805,.053,.036,MINT)
 tube(0,.422,.094,.018,.716,WALNUT,90)
 pack(door,"HingeAndHandle")
 b(0,.219,0,.792,.371,.006,INK)
 var glass=pack(door,"OvenWindow")
 var tint=StandardMaterial3D.new()
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 tint.albedo_color=Color(.76,.86,.96,.087)
 glass.material_override=tint
 glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 b(0,0,0,.748,.023,.622,"464451")
 b(0,.014,0,.661,.006,.571,"ebc991")
 for i in [-1,1]:
  b(i*.369,.017,0,.015,.048,.629,STEEL)
  b(0,.017,i*.308,.743,.048,.014,STEEL)
 tray=pack(oven_root,"BakingTray")
 for i in [-1,1]:
  sleeve(.41*i,.047,.514,i*.55)
  egg(.358*i,.026,.362,.085,.068,.132,POT,0,12*i)
  egg(.309*i,.062,.306,.05,.037,.072,CLAY,0,20*i)
  egg(.365*i,.041,.445,.097,.081,.063,CREAM,0,10*i)
  for j in 4:oval((.322+.022*j)*i,.089,.36,.005,.003,.043,CREAM)
 mitts=pack(tray,"OvenMitts")

func _simmer(s,t,drag):
 var foam=s.boil
 var level=.146+.046*foam
 var swirl=smoothstep(.0,.74,s.age) if s.action=="stir" else 1.
 var a=swirl*TAU-drag.x*.96
 spoon.position=Vector3(.144*cos(a),level+.051+.028*sin(a),.15*sin(a))
 spoon.rotation=Vector3(-.22*sin(a),.19*sin(a),-.11*cos(a))
 for i in bubbles.size():
  var node=bubbles[i]
  node.visible=s.temp>75. and i<2+roundi(foam*4.)
  if not node.visible:continue
  var angle=2.4*i
  var radius=.15+.057*sin(14.*i)
  var pop=fposmod(t*2.6+i*.71,1.)
  node.position=Vector3(radius*cos(angle),level+.037+.016*pop,radius*sin(angle))
  node.scale=Vector3.ONE*maxf(.02,sin(pop*PI)*(.79+foam))
 return pot_root.position+Vector3.UP*level

func _bake(s,drag):
 var removed=s.phase=="plate"
 var age=s.age if s.action=="remove" else 1.
 var open=smoothstep(0.,.22,age) if removed else clampf(drag.y*.85,0.,.85)
 var pull=smoothstep(.2,.72,age) if removed else 0.
 door.rotation.x=open*1.56
 tray.position=Vector3(0,.195+.028*pull,.538*pull)
 mitts.visible=removed and age>.2
 dial.rotation.z=1.32-.87*s.heat
 element_glow.material_override.emission_energy_multiplier=1.6*s.temp/210.
 return oven_root.position+tray.position+Vector3.UP*.018

func appliance(parent,s,show,pan_position):
 var pot=show and s.turn=="stir"
 var oven=show and s.turn=="remove"
 if pot and not pot_root:
  _pot(parent)
  pot_root.position=pan_position
 if oven and not oven_root:_oven(parent)
 if pot_root:pot_root.visible=pot
 if oven_root:oven_root.visible=oven
 var drag=s.drag*.01 if s.phase=="pan" else Vector2.ZERO
 if pot:return _simmer(s,s.clock,drag)
 if oven:return _bake(s,drag)
 return Vector3.ZERO
