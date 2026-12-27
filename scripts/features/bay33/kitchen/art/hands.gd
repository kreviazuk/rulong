extends "res://scripts/features/bay33/kitchen/art/food.gd"

const CUFF="248582"
const HAND="ffb37f"
const THUMB="ffc490"

func sleeve(x,y,z,rot):
 egg(x+.089*sin(rot),y-.026,z+.13,.089,.079,.185,SKIN,0,rad_to_deg(rot))
 egg(x+.135*sin(rot),y-.048,z+.281,.113,.102,.146,CREAM,0,rad_to_deg(rot))
 egg(x+.224*sin(rot),y-.081,z+.457,.134,.124,.254,CUFF,0,rad_to_deg(rot))
 egg(x+.293*sin(rot),y-.09,z+.636,.16,.143,.292,CUFF,0,rad_to_deg(rot))

func left_hand(parent):
 sleeve(-.031,.074,.083,-.69)
 egg(-.043,.042,.051,.108,.073,.132,THUMB,0,-29)
 egg(-.117,.022,-.032,.067,.034,.038,HAND,0,-18)
 for i in 4:
  var x=.01-i*.038
  egg(x,.033,-.018,.024,.054,.069,THUMB,-15,0,i*6)
  egg(x+.013,-.002,-.067+i*.009,.022,.044,.027,SKIN,0,0,-21)
  egg(x+.011,-.039,-.077+i*.009,.016,.029,.019,HAND)
 return pack(parent,"CurledFingertips")

func knife_hand(parent):
 # The blade tapers to the spine and the bolster stops short of the fingers.
 b(0,.065,-.047,.016,.125,.306,"859dab")
 b(-.008,.013,-.047,.003,.025,.306,"f7ffff")
 b(.008,.013,-.047,.003,.025,.306,"f7ffff")
 egg(0,.09,-.189,.006,.039,.103,STEEL)
 b(0,.127,-.041,.021,.009,.316,"ebf5f4")
 for i in 6:egg(0,.047,-.158+i*.04,.011,.021,.01,"617381",0,0,-22)
 b(0,.107,.126,.053,.058,.048,RIM)
 egg(0,.113,.259,.027,.028,.161,WALNUT)
 for j in 3:disk(0,.113,.165+j*.105,.007,.055,RIM,90)
 sleeve(.071,.146,.29,.56)
 egg(.053,.135,.246,.091,.077,.117,SKIN,0,16)
 for i in 4:
  egg(.013,.139,.177+i*.043,.069,.036,.026,THUMB,11)
  egg(-.036,.112,.177+i*.043,.024,.043,.025,HAND)
 egg(-.032,.171,.242,.034,.033,.081,SKIN,0,22)
 egg(-.057,.194,.185,.017,.008,.025,"ffeecc",16,24)
 return pack(parent,"DamascusKnife")

func pan_hand(parent):
 sleeve(.602,.197,.054,.72)
 egg(.57,.197,.028,.116,.079,.106,THUMB,0,5)
 for i in 4:
  egg(.502+i*.046,.188,-.021,.025,.038,.077,THUMB,0,0,-17)
  egg(.499+i*.046,.142,-.076,.023,.057,.024,HAND)
 egg(.498,.209,.061,.089,.032,.038,SKIN,-12,36)
 egg(.432,.233,.098,.027,.009,.019,"ffdfc9",-13,32)
 return pack(parent,"Grip")

func server(parent):
 # Fingertips curl under the porcelain rim.
 for s in [-1,1]:
  sleeve(.42*s,-.003,.222,s*.73)
  egg(.343*s,-.016,.141,.12,.056,.081,SKIN,0,-18*s)
  for j in 4:
   egg((.299-.018*j)*s,-.009,.073+.038*j,.099,.024,.021,HAND,0,13*s)
  egg(.329*s,.042,.109,.066,.033,.031,THUMB,7*s,29*s)
  egg(.29*s,.069,.129,.022,.009,.018,"ffdfc9",11*s,29*s)
 return pack(parent,"Serve")
