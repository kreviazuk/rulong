extends "res://scripts/features/lights/landmarks_art.gd"

const COLORS=["db643c","3685b5","448d69"]

func canopy(i,level):
 var tint=COLORS[i]
 box(Vector3(0,.43,0),1.97,.76,.8,OAK)
 for n in 9:
  box(Vector3(-.88+n*.22,.45,.42),.207,.73,.06,WALNUT if n%2 else OAK)
 box(Vector3(0,.85,0),2.23,.12,1.05,MILK)
 box(Vector3(0,.48,.47),1.28,.43,.06,tint)
 for n in 3:disk(Vector3((n-1)*.33,.49,.512),.09,.04,GOLD if n==1 else MILK,true)
 for sign_dir in SIDES:
  var x=sign_dir*.92
  rod(Vector3(x,.06,-.31),Vector3(x,2.39,-.31),.05,OAK)
  oval(Vector3(x,2.44,-.31),.16,.2,.16,GOLD)
 if level>=2:
  for n in 9:
   var x=(n-4)*.262
   var col=MILK if n%2 else tint
   box(Vector3(x,2.26,0),.27,.115,1.33,col)
   box(Vector3(x,2.14,.617),.271,.27,.09,col)
   oval(Vector3(x,2.,.617),.27,.22,.09,col)
 else:
  rod(Vector3(-.92,2.28,-.31),Vector3(.92,2.28,-.31),.028,WALNUT)
  for k in 7:
   var x=(k-3)*.23
   box(Vector3(x,2.17,-.31),.145,.17,.045,[GOLD,MILK,tint][k%3],PI*.25)
 if level>=3:
  for sign_dir in SIDES:
   var x=sign_dir*1.05
   rod(Vector3(x,2.16,.34),Vector3(x,1.78,.34),.025,WALNUT)
   oval(Vector3(x,1.64,.34),.32,.4,.32,GLOW)
   disk(Vector3(x,1.44,.34),.09,.05,RED)

func kite(p,kind):
 var fabric="49b9e2" if kind==0 else "ff7757"
 box(p,.59,.59,.06,fabric,PI*.25)
 box(p,.046,.84,.075,GOLD)
 box(p,.84,.046,.075,MILK)
 rod(p-Vector3(0,.36,0),p-Vector3(.1,.65,0),.016,NAVY)
 for j in 2:box(p+Vector3(-.04-j*.04,-.46-j*.16,.015),.17,.09,.04,RED if j else GOLD,.39-j*.56)

func stock(spot,i,pick,p):
 if spot==0:
  if i==0:
   oval(p+Vector3.UP*.1,.53,.26,.35,"bc714a" if not pick else "f4b563")
   for j in 3:box(p+Vector3((j-1)*.105,.2,.055),.04,.04,.17,"ffe194",.4)
  elif i==1:
   disk(p+Vector3.UP*.13,.17,.25,"bc3962" if pick else "f5bf46")
   disk(p+Vector3.UP*.28,.18,.06,MILK)
   box(p+Vector3(0,.13,.16),.18,.11,.04,MILK)
  else:
   disk(p+Vector3.UP*.205,.125,.41,"f4aa35" if pick else JADE)
   disk(p+Vector3.UP*.43,.11,.075,MILK)
   box(p+Vector3(0,.24,.1),.13,.16,.06,GOLD)
 elif spot==1:
  if i==0:kite(p+Vector3.UP*.69,pick)
  elif i==1:
   disk(p+Vector3.UP*.22,.172,.12,GOLD if pick else NAVY,true)
   disk(p+Vector3(0,.22,.08),.095,.055,"ff9240" if pick else GLOW,true)
  else:
   disk(p+Vector3.UP*.2,.125,.32,GOLD if pick else "369ede")
   for edge in [.055,.35]:disk(p+Vector3.UP*edge,.17,.06,OAK)
 else:
  if i==0 and pick:box(p+Vector3.UP*.16,.53,.32,.39,OAK)
  else:disk(p+Vector3.UP*.145,.21,.29,COPPER)
  disk(p+Vector3.UP*.31,.24,.07,"dc8857")
  if i>0:
   for j in 3:
    var top=p+Vector3((j-1)*.15,.63 if j!=1 else .75,.02)
    rod(p+Vector3.UP*.28,top,.021,JADE)
    if i==1:blossom(top,.155,0 if pick else 2)
    else:oval(top,.24,.28,.23,"8fbc5e" if pick else "5dc596",.65*j)

func outpost(spot,level,parts):
 canopy(spot,level)
 for i in 3:
  if parts[i]>=0:stock(spot,i,parts[i],Vector3((i-1)*.62,.916,0))
 if level>=1:
  for side in SIDES:
   var p=Vector3(side*1.37,0,.1)
   disk(p+Vector3.UP*.16,.235,.32,COPPER)
   for i in 3:blossom(p+Vector3((i-1)*.18,.51 if i!=1 else .68,0),.185,i+spot)

func booth(spot,i):
 disk(Vector3.UP*.022,.78,.03,COLORS[spot])
 disk(Vector3.UP*.042,.68,.02,MILK)
 disk(Vector3.UP*.059,.62,.02,COLORS[spot])
 var p=Vector3(.58,0,0)
 box(p+Vector3.UP*.245,.59,.49,.48,OAK)
 box(p+Vector3.UP*.505,.65,.08,.53,GOLD)
 stock(spot,i,i%2,p+Vector3.UP*.55)

func basket(spot,pick):
 var p=Vector3(0,.76,-.41)
 box(p,.55,.28,.38,OAK)
 box(p+Vector3.UP*.115,.58,.073,.4,MILK)
 for j in 3:
  oval(p+Vector3((j-1)*.145,.18,0),.18,.22,.22,COLORS[spot] if j==1 else (GOLD if pick else SAGE))
 for j in [-1,1]:box(p+Vector3(j*.2,0,.19),.05,.29,.03,GOLD)
