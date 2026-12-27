extends "res://scripts/features/bay34/wordhunt/art/cafe.gd"

func _apple(x,y,z,skin,pear):
 if pear:
  ball(x,y+.192,z,.205,.212,.197,skin)
  ball(x,y+.339,z,.136,.202,.14,skin)
 else:
  ball(x,y+.196,z,.215,.206,.205,skin)
  for i in 5:oval(x+.077*cos(i*1.256),y+.291,z+.078*sin(i*1.256),.122,.114,.122,skin)
 var h=y+(.486 if pear else .372)
 tube(x+.009,h+.067,z,.015,.147,BARK,-16)
 oval(x-.065,h+.077,z,.094,.029,.044,PINE,-21)
 grain(x-.106,y+.267,z+.165,.031,.042,.014,"ffd992",-20,-24)

func _bananas():
 for j in 3:
  var z=(j-1)*.169
  var y=.146+(.5-abs(j-1))*.072
  for i in range(-5,6):
   var a=i*.086
   var r=.095-.136*a*a
   var height=y+1.637*a*a+a*.182
   ball(a,height,z,r,r*1.1,r,["ffd636","ffe052","ffbd25"][j])
  tube(.444,y+.467,z,.046,.185,"96ad29",-18)
  tube(.471,y+.554,z,.045,.043,BARK,-18)
  oval(-.456,y+.284,z,.045,.056,.041,BARK)

func _grapes():
 for row in 4:
  var count=2+2*row
  for i in count:
   var a=i*TAU/count+row*.422
   var r=.095+row*.063
   ball(sin(a)*r,.116+row*.146,cos(a)*r,.111,.115,.11,
    ["703084","994582","853eae","ac5b9b"][(row+i)%4])
 ball(.025,.618,0,.129,.12,.132,"8940a1")
 tube(.038,.715,0,.032,.242,BARK,-25)
 for i in range(-1,2):
  oval(-.104,.709,-.042*i,.197,.044,.097,PINE,13,31*i)

func _watermelon():
 ball(-.086,.328,-.121,.369,.337,.338,"82bc38")
 for i in 9:
  hoop(-.086,.328,-.121,.355,.734,.341,"257a39",90,0,20*i)
 disc(.226,.215,.168,.239,.228,"21844e",0,90)
 disc(.226,.215,.29,.223,.03,"cbe76d",0,90)
 disc(.226,.215,.314,.205,.029,"ff4450",0,90)
 for i in 8:
  var a=i*PI/4.
  grain(.226+.129*sin(a),.215+.124*cos(a),.334,.012,.027,.009,INK,-i*45)

func _carrots():
 for i in range(-1,2):
  var z=i*.17
  var y=.105+abs(i)*.019
  var carrot=CylinderMesh.new()
  carrot.top_radius=.122
  carrot.bottom_radius=.026
  carrot.radial_segments=9
  carrot.height=.693
  carrot.rings=0
  shapes.append(carrot.surface_get_arrays(0))
  stamp(shapes.size()-1,Vector3(-.062,y,z),Vector3.ONE,"ff7611",Vector3(0,0,-82))
  for j in 3:
   b(-.267+j*.163,y+.022*j,z+.046+j*.024,.012,.038,.017,"d55017",-13)
   oval(.344,y+.115+j*.052,z,.044,.171,.038,[PINE,GREEN,LEAF][j],-61+28*j)

func _market(key):
 match key:
  "apples","pears":
   var pear=key=="pears"
   _apple(-.174,0,-.124,"bbd534" if pear else CHERRY,pear)
   _apple(.212,0,.112,"d7db37" if pear else "f0441f",pear)
   _apple(-.012,.276,-.176,"bad130" if pear else "c12827",pear)
  "bananas":_bananas()
  "grapes":_grapes()
  "watermelons":_watermelon()
  "carrots":_carrots()
  "broccoli":
   for i in 9:
    var a=TAU*i/9.
    var x=sin(a)*.261
    var z=cos(a)*.235
    stick(Vector3(x*.23,.017,z*.23),Vector3(x,.417,z),.073,"a0c54a")
    for j in 4:oval(x+.077*sin(j*1.57),.412+.061*cos(i*5.),z+.081*cos(j*1.57),
     .118,.14,.118,["217335","3d9f37","417934","73ae27"][j])
   ball(0,.547,0,.24,.183,.221,"459d31")
   for i in 8:oval(sin(i*.785)*.142,.593,cos(i*.785)*.154,.094,.123,.094,"539635")
  "corn":
   for side_sign in [-1,1]:
    var z=side_sign*.147
    tube(0,.136,z,.134,.738,"ffa91a",90)
    for j in 9:
     for i in 8:
      var a=TAU*i/8.
      grain(-.338+j*.082,.136+sin(a)*.112,z+.113*cos(a),.046,.052,.051,
       ["ffbc13","ffe437","ffd944"][(i+j)%3])
    ball(.294,.123,z,.254,.089,.164,PINE,-12)
    ball(.34,.182,z,.214,.115,.109,"8eb03b",19)
  "mushrooms":
   for i in 3:
    var x=.254*(i-1)
    var z=-.175 if i==1 else .124
    var y=.471 if i==1 else (.304 if i==2 else .221)
    ball(x,y*.52,z,.089,y*.56,.09,CREAM)
    ball(x,y,z,.224,.152,.218,"aa5a31" if i==1 else "ce8251")
    ball(x,y-.046,z,.213,.056,.211,"edd696")
    for j in 3:grain(x+.104*sin(j*2.1),y+.13,z+.103*cos(j*2.1),.032,.012,.032,SUGAR)
  "eggplants":
   for side_sign in [-1,1]:
    var z=side_sign*.163
    ball(-.134,.172,z,.294,.181,.17,"592568",-9)
    ball(.105,.235,z,.247,.13,.124,"612d72",11)
    ball(.277,.281,z,.127,.119,.128,LEAF,17)
    stick(Vector3(.305,.293,z),Vector3(.406,.412,z),.039,PINE)
    oval(-.123,.24,z+.153,.123,.017,.015,"c294c7",-7)
  "milk":
   b(0,.319,0,.442,.631,.387,IVORY)
   b(0,.177,0,.448,.181,.393,"319dd5")
   prism(0,.712,0,.386,.169,.442,"3994d2",0,90)
   b(0,.822,0,.443,.061,.035,IVORY)
   disc(0,.431,.199,.141,.026,"298acf",0,90)
   ball(0,.405,.221,.071,.071,.022,IVORY)
   prism(0,.481,.22,.132,.137,.028,IVORY)
   disc(.104,.751,.104,.08,.063,"68d6e5",0,41)
  "eggs":
   b(0,.061,0,.826,.121,.56,"97c9b5")
   b(0,.23,-.302,.846,.422,.046,AQUA,-1,0,-21)
   for i in 6:
    var x=(i%3-1)*.274
    var z=.274*(i/3-.5)
    ball(x,.213,z,.125,.182,.122,IVORY if i%3 else "f7d4a2")
    tube(x,.079,z,.139,.098,"7db495")
  "cheese":
   prism(0,.222,0,.789,.684,.404,"fdb722",0,-13,90)
   for i in 7:
    var x=(i%3-1)*.192
    var y=.227+.09*sin(i*24.)
    var z=.342-absf(x)*1.732
    var p=Vector3(x,y,z).rotated(Vector3.UP,-.227)
    oval(p.x,p.y,p.z,.068,.081,.066,"d98813")
    var q=Vector3(x,.423,.105*(i/3)-.186).rotated(Vector3.UP,-.227)
    oval(q.x,q.y,q.z,.053,.014,.06,"d78a11")
  "bread":
   ball(0,.188,0,.464,.226,.272,"bc6324")
   ball(0,.257,0,.435,.206,.242,HONEY)
   for i in range(-2,3):
    oval(i*.141,.457-.585*(i*.141)**2,0,.034,.017,.145,SUGAR,-i*11,-18)
  "fish":
   ball(-.099,.211,0,.364,.204,.156,"48919d")
   ball(-.098,.147,.012,.334,.139,.154,"b1dbe0")
   for side_sign in [-1,1]:
    oval(.339,.223+.074*side_sign,0,.191,.079,.054,CORAL,side_sign*32)
    oval(-.296,.26,.127*side_sign,.061,.065,.034,IVORY)
    oval(-.313,.274,.149*side_sign,.031,.038,.023,INK)
    oval(-.086,.213,.142*side_sign,.116,.045,.024,CORAL,-16)
   oval(-.003,.389,0,.142,.069,.021,CORAL)
   for i in 3:oval(.033+.056*i,.247,.145-i*.02,.011,.067,.01,"306c8a",13)
