extends "res://scripts/features/quay/pier_art.gd"

const GLASS="f1b473"
const JADE="176260"
const WINE="942f46"
const PETALS=["ffcc51","ffaacc","ff8260","fff8dc","ffdb8e","f595bc"]

func build(s,q):
 for i in q.GOALS.size():
  var boarding=i==6
  var site=q.GOALS[i]+Vector2(0,2.6 if boarding else -4.)
  var stall=_group(s,"QuayBooth"+str(i),site)
  var far_range=[54.,78.,108.][s.quality]
  var sign_pos=Vector3(0,3.12,2.206)
  if boarding:
   # The boarding gate looks up the central promenade, towards the bridge.
   stall.rotation.y=PI
   _station()
   _solid(s,stall,3.02,3.62,.74)
   sign_pos=Vector3(0,2.893,.87)
  elif i==7:
   _hall()
   _solid(s,stall,3.15,7.25,2.15)
   sign_pos=Vector3(0,3.47,2.206)
  else:
   _pavilion(i)
   _solid(s,stall,3.04,5.95,2.13)
  # Keep lettering on the shell, including when the trim is culled. The
  # back signs are visible on arrival from the lighthouse and east pier.
  var shell=_batch(s,stall,boxes,boxes.cube,far_range)
  boxes._words(s,shell,q.NAMES[i],sign_pos,3.73,.55)
  if not boarding:
   boxes._words(s,shell,q.NAMES[i],Vector3(0,1.93,-1.879),3.53,.48,PI)
  _finish(s,stall,far_range)
  if i<6:_display(i,FABRIC[i])
  if boarding:_ticket_details()
  else:
   for side in SIDES:_planter(i,side)
  _finish(s,stall,[19.,31.,46.][s.quality],true)
  var lamp=Vector3(0,2.23,1.02 if boarding else 2.35)
  s.bulb(stall.transform*lamp,"ffb56e",5.38,5.6)

func _pavilion(i):
 # Recessed counter and glazed side walls. The prizes project beyond the
 # front lip without putting any solid decoration on the player's mat.
 var color=FABRIC[i]
 boxes._box(0,.099,0,5.95,.19,3.67,INK)
 boxes._box(0,.22,0,5.99,.085,3.71,BRASS)
 boxes._box(0,1.481,-.27,5.6,2.49,2.66,color)
 boxes._box(0,2.776,0,5.92,.227,3.6,MILK)
 var lining=["522e43","322b56","164b57","203756","502f3b","23483d"][i]
 boxes._box(0,1.73,1.10,5.13,1.98,.1,lining)
 boxes._box(0,.568,1.475,5.61,.627,.78,WOOD)
 boxes._box(0,.95,1.508,5.77,.163,1.094,MILK)
 boxes._box(0,.831,1.749,5.76,.079,.48,BRASS)
 for j in 13:
  boxes._box((j-6)*.446,.557,1.87,.414,.52,.056,color if j%2==0 else MILK)
 for side in SIDES:
  var x=side*2.633
  boxes._box(x,1.531,1.341,.33,2.464,.644,color)
  for z in [-1.58,1.637]:
   _disk(Vector3(x,1.462,z),.166,2.582,MILK)
   for h in [.326,1.04,2.56]:_disk(Vector3(x,h,z),.193,.117,BRASS)
  _disk(Vector3(x,2.574,1.96),.04,.341,BRASS)
  _lantern(Vector3(x,2.127,1.96),GLOW,1.14)
  for z in [-.83,.44]:
   _disk(Vector3(2.81*side,1.67,z),.494,.112,MILK,Vector3.RIGHT)
   _disk(Vector3(2.87*side,1.67,z),.405,.073,GLASS,Vector3.RIGHT)
   boxes._box(2.919*side,1.67,z,.062,.052,.841,BRASS)
   boxes._box(2.909*side,1.67,z,.056,.841,.044,MILK)
 _rear(color)
 _canopy(i,color)
 _marquee(3.12,color)
 _crest(i,color)

func _rear(color):
 # The approach from the bridge sees two leaded windows below each sign.
 boxes._box(0,1.93,-1.647,4.81,1.36,.113,color)
 boxes._box(0,1.93,-1.743,4.41,1.04,.125,BRASS)
 boxes._box(0,1.93,-1.818,4.31,.929,.061,INK)
 boxes._box(0,.505,-1.755,4.687,.103,.353,WOOD)
 boxes._box(0,1.28,-1.72,4.633,.092,.276,MILK)
 for side in SIDES:
  var x=side*1.087
  boxes._box(x,.89,-1.633,2.141,.76,.124,MILK)
  boxes._box(x,.89,-1.713,2.014,.666,.081,GLASS)
  for j in [-1,0,1]:
   boxes._box(x+j*.52,.89,-1.769,.047,.693,.052,MILK)
  boxes._box(x,.966,-1.778,2.081,.039,.059,BRASS)
  boxes._piece(Vector3(x,.878,-1.822),Vector3(.212,.212,.041),color,Basis(Vector3.BACK,PI*.25))
  _ball(Vector3(x,.878,-1.851),Vector3.ONE*.098,BRASS)
  _disk(Vector3(side*2.36,2.496,-1.904),.038,.478,BRASS)
  _lantern(Vector3(side*2.36,1.973,-1.904),GLOW)
  boxes._box(side*2.541,1.491,-1.678,.098,2.413,.147,WOOD)
  for level in [-1.,1.]:
   _ball(Vector3(side*1.978,1.93+level*.3,-1.858),Vector3.ONE*.087,GLOW)

func _canopy(i,color):
 # A tent, a starry vaulted roof, a sail, a bowling marquee, a gym roof
 # and a grass canopy share one eave height but have different skylines.
 var rise=[1.14,1.24,.73,.39,.57,.91][i]
 var tilt=atan2(rise,2.)
 var length=Vector2(2.,rise).length()
 var count=[13,9,11,15,7,11][i]
 var width=5.96/count
 for j in count:
  var x=(j-(count-1)*.5)*width
  var stripe=color if j%2==0 else MILK
  if i==1 and j%2:stripe="aa9bdc"
  if i==3 and j%2:stripe="6e9ddb"
  if i==5 and j%2:stripe="90c765"
  for side in SIDES:
   boxes._box(x,2.768+rise*.5,side*1.,width,.164,length+.041,stripe,side*tilt)
   if i in [0,1,5]:
    _disk(Vector3(x,2.704,side*2.037),width*.487,.136,stripe,Vector3.BACK)
   else:
    boxes._box(x,2.707,side*1.987,width-.006,.248,.119,stripe)
 boxes._box(0,2.82+rise,0,6.05,.154,.208,BRASS)
 # Stepped gable panels and brass crest feet.
 for side in SIDES:
  for j in 5:
   var height=rise*(j+1)/6.
   boxes._box(side*2.83,2.784+.5*height,0,.102+j*.004,height,4.-(j+1)*.666,color)
  _rod(Vector3(side*.372,2.823,.19),Vector3(side*.372,4.118,.351),.069,BRASS)
  var x=side*2.661
  var h=2.82+rise
  _disk(Vector3(x,h+.267,0),.061,.572,INK)
  _ball(Vector3(x,h+.576,0),Vector3.ONE*.228,GLOW)
  match i:
   0:
    for k in 3:_ring(Vector3(x,h+.132+.112*k,0),.214,.039,[RED,ICE,BRASS][k],Basis(Vector3.RIGHT,PI*.5),10)
   1:
    _star(Vector3(side*1.864,h+.263,.22),.43,GLOW)
   2,4:
    for k in 5:
     boxes._box(x-side*(.127*k+.077),h+.344,0,.129,.407-.065*k,.066,[RED,MILK,BRASS,ICE,INK][k])
   3:
    _pin(Vector3(side*2.125,h,.209),1.32)
    for k in 3:
     boxes._box(side*1.47,h+.17+k*.211,.351,1.18-.253*k,.15,.49,[RED,MILK,BRASS][k])
   5:
    _ball(Vector3(side*1.789,h,.263),Vector3(1.46,.778,.867),"6fac4e")
    _ball(Vector3(side*2.282,h,.295),Vector3(.812,.462,.773),"98cd63")

func _marquee(y,color):
 for j in 3:
  var w=4.12-j*.082
  var r=.574-j*.061
  var z=1.935+j*.089
  var tint=[color,BRASS,INK][j]
  boxes._box(0,y,z,w,2*r,.154,tint)
  for side in SIDES:_disk(Vector3(side*w*.5,y,z),r,.154,tint,Vector3.BACK)
 for j in 13:
  for side in SIDES:
   _ball(Vector3((j-6)*.336,y+side*.445,2.213),Vector3.ONE*.091,GLOW)

func _crest(i,color):
 var at=Vector3(0,4.47,.713)
 if i==4:
  # Basketball board and a suspended hoop.
  boxes._box(0,4.35,.38,2.42,1.88,.239,INK)
  boxes._box(0,4.35,.529,2.285,1.769,.092,MILK)
  boxes._box(0,4.35,.59,2.061,1.552,.061,color)
  _ring(at+Vector3(0,-.579,.637),.594,.065,RED,Basis(Vector3.RIGHT,PI*.5))
 elif i==1:
  _disk(Vector3(0,4.487,.367),1.116,.243,INK,Vector3.BACK)
  _ring(Vector3(0,4.487,.548),1.062,.045,ICE,Basis.IDENTITY,24)
 elif i==5:
  _ball(Vector3(0,3.981,.19),Vector3(2.646,1.433,1.341),"82b751")
  _ball(Vector3(0,3.854,.856),Vector3(2.017,.41,.802),"408b54")
  at+=Vector3(0,.075,.172)
 else:
  _disk(Vector3(0,4.451,.19),.952,.38,color,Vector3.BACK)
  _disk(Vector3(0,4.451,.408),.854,.094,INK,Vector3.BACK)
  _ring(Vector3(0,4.451,.465),.866,.048,GLOW,Basis.IDENTITY,24)
 if i!=5:
  _disk(at-Vector3.BACK*.115,.163,.312,BRASS,Vector3.BACK)
  # The reverse of the crest faces the bridge. A brass compass rose
  # reads at a distance without duplicating the intricate game pieces.
  var rear_z=[-.02,.221,-.02,-.02,.237][i]
  var hub=Vector3(0,4.468,rear_z)
  for k in 4:
   boxes._piece(hub,Vector3(.106,1.274 if k%2==0 else .814,.054),BRASS,Basis(Vector3.BACK,PI*.25*k))
  _disk(hub-Vector3.BACK*.038,.169,.076,GLOW,Vector3.BACK)
 _icon(i,at)

func _star(at,r,c):
 for j in 10:
  var a=PI/2.+TAU*j/10.
  var b=PI/2.+TAU*(j+1)/10.
  var u=at+_radial(a)*r*(1. if j%2==0 else .52)
  var v=at+_radial(b)*r*(1. if j%2==1 else .52)
  _rod(u,v,.047,c)
  if j%2==0:_rod(at,u,.068,BRASS)
 _disk(at,.32*r,.128,BRASS,Vector3.BACK)

func _pin(at,r):
 _ball(at+Vector3.UP*.293*r,Vector3(.391,.61,.391)*r,MILK)
 _disk(at+Vector3.UP*.599*r,.1*r,.36*r,MILK)
 _disk(at+Vector3.UP*.627*r,.111*r,.105*r,RED)
 _ball(at+Vector3.UP*.825*r,Vector3(.263,.325,.263)*r,MILK)

func _mole(at,r):
 _ball(at,Vector3(.915,1.007,.82)*r,"93503a")
 _ball(at+Vector3(0,-.124,.345)*r,Vector3(.586,.381,.231)*r,"ffca8e")
 _ball(at+Vector3(0,-.053,.467)*r,Vector3(.203,.153,.101)*r,INK)
 for side in SIDES:
  _ball(at+Vector3(side*.311,.355,0)*r,Vector3(.229,.226,.162)*r,"613829")
  _ball(at+Vector3(side*.186,.103,.382)*r,Vector3(.091,.124,.058)*r,INK)
  _ball(at+Vector3(side*.186+.009,.123,.408)*r,Vector3.ONE*.033*r,MILK)
  _ball(at+Vector3(side*.056,-.228,.46)*r,Vector3(.093,.134,.056)*r,MILK)

func _icon(i,at):
 match i:
  0:
   for k in 3:_ring(at+_radial(PI*.5+TAU*k/3.)*.302+Vector3.BACK*k*.076,.354,.063,[BRASS,ICE,RED][k])
  1:_star(at,.854,GLOW)
  2:
   boxes._piece(at+Vector3.DOWN*.306,Vector3(.966,.144,.315),RED)
   for sign_side in SIDES:
    boxes._piece(at+Vector3(sign_side*.467,-.216,0),Vector3(.292,.147,.314),MILK,Basis(Vector3.BACK,sign_side*.71))
   _rod(at+Vector3.DOWN*.246,at+Vector3.UP*.56,.04,BRASS)
   for j in 6:
    var x=.078+j*.065
    boxes._piece(at+Vector3(x,.169-.056*j,0),Vector3(.081,.646-.107*j,.09),MILK)
    boxes._piece(at+Vector3(-x,.108-.05*j,0),Vector3(.081,.543-.086*j,.09),ICE)
  3:
   _pin(at+Vector3(-.19,-.563,.07),1.165)
   _ball(at+Vector3(.26,-.249,.28),Vector3.ONE*.685,"39bcc9")
   for j in 3:_ball(at+Vector3(.26,-.214,.613)+_radial(j*TAU/3.)*.087,Vector3.ONE*.068,INK)
  4:
   _ball(at+Vector3.BACK*.14,Vector3.ONE*1.18,"ff8b3c")
   for a in [-.73,.73]:_ring(at+Vector3.BACK*.14,.596,.028,INK,Basis(Vector3.BACK,a)*Basis(Vector3.UP,PI*.5))
   _ring(at+Vector3.BACK*.14,.595,.027,INK,Basis(Vector3.UP,.438))
  5:
   _mole(at+Vector3.BACK*.1,1.21)
   for side in SIDES:_ball(at+Vector3(side*.454,-.291,.39),Vector3(.236,.473,.161),"65c86c",-side*.64)

func _display(i,color):
 boxes._box(0,1.084,1.78,4.73,.113,.347,color)
 # A line of brass pennants caps the shadowed recess above the prizes.
 boxes._box(0,2.492,1.176,4.707,.047,.062,BRASS)
 for side in SIDES:
  boxes._box(side*2.337,1.812,1.169,.049,1.386,.068,BRASS)
 for j in 9:
  var p=Vector3((j-4)*.506,2.412,1.201)
  boxes._piece(p,Vector3(.133,.133,.042),color if j%2==0 else MILK,Basis(Vector3.BACK,PI*.25))
  _ball(p+Vector3.BACK*.026,Vector3.ONE*.052,BRASS)
 for j in 5:
  var x=(j-2)*.852
  var pos=Vector3(x,1.14,1.722)
  match i:
   0:
    _disk(pos+Vector3.UP*.403,.059,.814,BRASS)
    _ball(pos+Vector3.UP*.825,Vector3.ONE*.15,MILK)
    for k in 2:_ring(pos+Vector3.UP*(.079+k*.115),.239,.048,FABRIC[(j+k)%6],Basis(Vector3.RIGHT,PI*.5),12)
   1:
    _rod(pos,pos+Vector3.UP*.603,.031,BRASS)
    _star(pos+Vector3.UP*(.704+.137*(j%2)),.328,[ICE,GLOW,ROSE][j%3])
   2:
    boxes._piece(pos+Vector3.UP*.178,Vector3(.667,.215,.289),FABRIC[j])
    _disk(pos+Vector3.UP*.539,.027,.693,MILK)
    for k in 4:boxes._piece(pos+Vector3(.061+k*.071,.581-k*.063,0),Vector3(.076,.481-.118*k,.091),GLOW)
   3:_pin(pos,.91)
   4:
    _ball(pos+Vector3.UP*.297,Vector3.ONE*.536,"f78924")
    _ring(pos+Vector3.UP*.297,.278,.014,INK,Basis(Vector3.UP,1.22),12)
    _ring(pos+Vector3.UP*.297,.278,.014,INK,Basis(Vector3.RIGHT,1.37),12)
   5:
    _mole(pos+Vector3.UP*(.184+.202*(j%2)),.705)
    _ball(pos,Vector3(.818,.33,.55),"69bc64")

func _planter(i,side):
 # Stained wood boxes and contrasting blossoms on both ends of the counter.
 var x=side*(2.62 if i==7 else 2.589)
 var base=Vector3(x,.376,1.926)
 var tint=JADE if i==7 else FABRIC[i]
 var flower=PETALS[i%PETALS.size()]
 # A low box of trailing leaves beneath each rear lantern.
 var sill=Vector3(side*2.378,.638,-1.796)
 boxes._piece(sill-Vector3.UP*.064,Vector3(.579,.67,.384),WOOD)
 boxes._piece(sill+Vector3.UP*.208,Vector3(.624,.086,.426),tint)
 for j in [-1,0,1]:
  _ball(sill+Vector3(.16*j,.364,.008),Vector3(.244,.381,.321),"589853",-j*.69)
  _ball(sill+Vector3(.184*j,.276,-.167),Vector3(.168,.338,.171),"80ae57",-j*.61)
 boxes._piece(Vector3(x,.082,1.926),Vector3(.797,.164,.487),"664334")
 boxes._piece(base,Vector3(.819,.449,.491),WOOD)
 for d in SIDES:
  boxes._piece(base+Vector3(d*.348,0,.243),Vector3(.063,.418,.043),"824631")
  _ball(base+Vector3(d*.348,0,.266),Vector3.ONE*.052,BRASS)
 for h in [-.159,.161]:
  boxes._piece(base+Vector3.UP*h,Vector3(.846,.061,.533),tint)
 for j in 3:
  var tip=base+Vector3((j-1)*.255,.38+.085*((i+j)%2),.035)
  _ball(tip-Vector3.UP*.123,Vector3(.374,.27,.428),"3b824f")
  for d in SIDES:
   _ball(tip+Vector3(d*.113,-.014,0),Vector3(.121,.287,.127),"83b552",-d*.71)
  var bud=tip+Vector3(0,.011,.126)
  for k in 5:
   _ball(bud+_radial(k*TAU/5.+j)*.073,Vector3(.097,.108,.072),flower)
  _ball(bud+Vector3.BACK*.032,Vector3(.102,.101,.084),BRASS)

func _hall():
 # A glass lantern crowns the brass-framed rotunda. A second, lower
 # colonnade and lit transoms mark the door from the plaza.
 boxes._box(0,.143,0,6.23,.286,3.97,INK)
 boxes._box(0,.298,0,6.29,.083,4.03,BRASS)
 boxes._box(0,1.768,0,6.,2.9,3.2,JADE)
 _rear(WINE)
 for h in [.42,2.978,3.197]:
  boxes._box(0,h,0,6.188,.116,3.6,MILK)
 for side in SIDES:
  var x=side*2.031
  boxes._box(x,1.685,1.637,1.541,1.801,.131,WOOD)
  boxes._box(x,1.685,1.724,1.423,1.712,.071,GLASS)
  boxes._box(x,1.96,1.78,1.473,.066,.05,MILK)
  boxes._box(x,1.685,1.78,.052,1.752,.05,MILK)
  for z in [-.71,.71]:
   boxes._box(side*3.031,1.685,z,.106,1.81,1.225,BRASS)
   boxes._box(side*3.096,1.685,z,.056,1.713,1.108,GLASS)
   boxes._box(side*3.139,1.685,z,.048,1.752,.046,MILK)
  # Paneled double doors with transom, lower kick rail and pull handles.
  var door=side*.469
  boxes._box(door,1.451,1.717,.931,2.488,.208,WINE)
  boxes._box(door,1.713,1.84,.767,1.729,.084,BRASS)
  boxes._box(door,1.713,1.911,.701,1.646,.078,"366176")
  boxes._box(door,2.068,1.964,.734,.076,.055,BRASS)
  boxes._box(door,.592,1.847,.742,.341,.055,BRASS)
  boxes._box(door,.592,1.886,.661,.27,.05,WINE)
  _disk(Vector3(side*.205,1.311,2.05),.052,.517,BRASS)
  for y in [1.081,1.541]:
   _rod(Vector3(side*.205,y,1.921),Vector3(side*.205,y,2.053),.042,BRASS)
  for a in [1.076,2.904]:
   _disk(Vector3(a*side,1.664,1.782),.134,2.79,MILK)
   for h in [.431,.589,2.793,2.959]:
    _disk(Vector3(a*side,h,1.782),.181,.117,BRASS)
  _disk(Vector3(side*1.34,2.81,1.999),.041,.541,BRASS)
  _lantern(Vector3(side*1.34,2.28,1.999),GLOW,1.15)
 _marquee(3.47,WINE)
 boxes._box(0,3.345,0,6.283,.193,4.02,JADE)
 # Stacked copper eaves, open lattice and a ruby finial.
 for j in 4:
  boxes._box(0,3.49+j*.141,0,6.34-.412*j,.178,4.08-.342*j,["2c7974","45958a"][j%2])
 for layer in [[4.073,1.784,.213,INK],[4.189,1.694,.089,BRASS],[4.8,1.45,1.21,GLASS],
    [5.427,1.722,.167,BRASS],[5.577,1.884,.17,JADE],[5.698,1.496,.122,SEA],
    [5.825,1.104,.144,JADE],[5.976,.766,.16,SEA],[6.117,.416,.172,BRASS]]:
  _disk(Vector3.UP*layer[0],layer[1],layer[2],layer[3])
 for j in 12:
  var rib=Vector3(0,4.8,1.454).rotated(Vector3.UP,TAU*j/12.)
  _disk(rib,.067,1.188,JADE)
  _ball(rib+Vector3.UP*.341,Vector3(.15,.184,.146),GLOW)
 _disk(Vector3.UP*6.44,.071,.83,BRASS)
 _lantern(Vector3.UP*6.637,GLOW,1.612)

func _station():
 # An open three-bay boarding gate keeps the passing gondolas visible.
 boxes._box(0,.105,0,6.,.19,1.453,INK)
 boxes._box(0,.228,0,6.014,.072,1.462,BRASS)
 for side in SIDES:
  for x in [1.008,2.77]:
   var post=Vector3(x*side,1.525,0)
   _disk(post,.118,2.63,SEA)
   for h in [.347,.591,2.377,2.632]:
    _disk(Vector3(x*side,h,0),.154,.104,BRASS)
  _disk(Vector3(side*2.593,2.583,.381),.045,.401,BRASS)
  _lantern(Vector3(side*2.593,2.117,.381),GLOW)
  # Slatted seats and curved handrails flank the boarding lane.
  for j in 4:
   boxes._box(side*1.91,.731,.054+j*.136,1.357,.088,.126,WOOD)
   boxes._box(side*1.91,.86+j*.135,-.071,1.357,.116,.086,WOOD)
  for x in [1.386,2.456]:
   _disk(Vector3(side*x,.513,.243),.063,.479,INK)
   _rod(Vector3(side*x,.727,.459),Vector3(side*x,.954,.459),.035,BRASS)
   _rod(Vector3(side*x,.954,.459),Vector3(side*x,.954,-.114),.035,BRASS)
  _disk(Vector3(side*.802,.747,.565),.065,.989,BRASS)
  _ball(Vector3(side*.802,1.226,.565),Vector3.ONE*.184,GLOW)
 for j in 15:
  var tint=JADE if j%2==0 else MILK
  boxes._box((j-7)*.401,2.789,0,.401,.15,1.584,tint,.218)
  _disk(Vector3((j-7)*.401,2.607,.73),.189,.115,tint,Vector3.BACK)
 boxes._box(0,2.893,.686,4.267,1.052,.171,BRASS)
 boxes._box(0,2.893,.794,4.195,.927,.115,INK)
 for side in SIDES:
  _disk(Vector3(side*2.096,2.893,.68),.529,.177,BRASS,Vector3.BACK)
  _disk(Vector3(side*2.096,2.893,.784),.458,.116,INK,Vector3.BACK)
  _star(Vector3(side*2.097,2.902,.889),.313,GLOW)

func _ticket_details():
 # The velvet rope marks the boundary of the outdoor waiting area.
 var prev=Vector3(-.8,1.13,.568)
 for j in range(1,9):
  var u=j/8.
  var next=Vector3((u-.5)*1.6,1.13-u*(1.-u)*1.29,.568)
  _rod(prev,next,.048,RED)
  prev=next
 for j in 12:
  for side in SIDES:
   _ball(Vector3((j-5.5)*.311,2.893+side*.41,.853),Vector3.ONE*.067,GLOW)
