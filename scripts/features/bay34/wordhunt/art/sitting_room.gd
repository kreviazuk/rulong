extends "res://scripts/features/bay34/wordhunt/art/market.gd"

func _doll():
 for s in [-1,1]:
  ball(.091*s,.091,.127,.102,.086,.143,"873538")
  tube(.193*s,.348,0,.056,.19,GLAZE,s*29)
  ball(.236*s,.241,0,.059,.056,.065,PEACH)
  ball(s*.207,.61,-.031,.109,.162,.092,CARAMEL,-s*19)
  oval(s*.179,.76,-.016,.057,.05,.076,CHERRY)
 tapered(0,.267,0,.198,.257,"d95073")
 disc(0,.158,0,.201,.038,CREAM)
 for i in 2:oval(0,.326-i*.061,.16,.019,.019,.02,CREAM)
 ball(0,.642,-.047,.237,.227,.192,BEAN)
 ball(0,.599,.041,.227,.213,.197,"ffcc97")
 for i in range(-2,3):
  ball(i*.069,.764-.022*i*i,.152-i*i*.009,.061,.053,.044,CARAMEL,-12)
 for s in [-1,1]:
  ball(.086*s,.604,.222,.029,.041,.018,INK)
  grain(.076*s,.62,.237,.009,.011,.006,IVORY)
  grain(.136*s,.555,.194,.032,.014,.011,"ff8e79",0,36*s)
 oval(0,.53,.229,.032,.018,.013,"ab4841")

func _fan():
 ball(0,.053,0,.278,.056,.23,NAVY)
 tube(0,.237,-.084,.053,.383,AQUA)
 ball(0,.506,-.146,.132,.122,.093,NAVY)
 for z in [-.061,.073]:
  hoop(0,.51,z,.354,.443,.354,AQUA,0,90)
 for i in 5:
  var theta=TAU*i/5.
  ball(.171*sin(theta),.51+.171*cos(theta),0,.086,.148,.031,"58bcb9",-72*i+14)
 for i in 10:
  var theta=TAU*i/10.
  var p=Vector3(.351*sin(theta),.51+.351*cos(theta),.073)
  stick(Vector3(0,.51,.115),p,.009,IVORY)
  stick(p,p-Vector3.BACK*.137,.009,AQUA)
 hoop(0,.51,.095,.225,.18,.225,IVORY,0,90)
 disc(0,.51,.121,.083,.072,GOLD,0,90)

func _alarm_clock():
 disc(0,.37,0,.302,.204,CHERRY,0,90)
 hoop(0,.37,.102,.287,.594,.287,HONEY,0,90)
 disc(0,.37,.113,.266,.028,IVORY,0,90)
 for i in 12:
  var t=TAU*i/12.
  b(.228*sin(t),.37+.228*cos(t),.132,.019,.051,.014,NAVY,-30*i)
 for s in [-1,1]:
  stick(Vector3(0,.37,.151),Vector3(s*.126,.465+s*.044,.151),.018,NAVY)
  tube(s*.174,.068,0,.03,.136,NAVY,s*27)
  tube(s*.171,.623,0,.018,.157,BRASS,-s*36)
  ball(s*.223,.678,0,.145,.077,.105,CHERRY,-s*36)
  oval(s*.263,.739,0,.032,.036,.033,GOLD)
 disc(0,.37,.171,.036,.022,CHERRY,0,90)
 tube(0,.697,0,.024,.108,NAVY)
 tube(0,.769,0,.043,.044,BRASS)

func _household(key):
 match key:
  "alarm_clock":_alarm_clock()
  "lamp":
   ball(0,.049,0,.244,.053,.239,JADE)
   disc(0,.294,0,.039,.549,BRASS)
   ball(0,.241,0,.119,.171,.119,AQUA)
   ball(0,.477,0,.112,.119,.112,CREAM)
   tapered(0,.653,0,.356,.343,"ffc254")
   disc(0,.484,0,.361,.036,HONEY)
   disc(0,.828,0,.254,.023,HONEY)
   stick(Vector3(.195,.501,0),Vector3(.198,.319,0),.009,BRASS)
   oval(.198,.319,0,.028,.034,.028,BEAN)
  "vase":
   turn(0,0,0,[[0,0],[.171,0],[.177,.064,GOLD],[.277,.19],[.289,.311],[.261,.406],[.119,.622],
    [.119,.728],[.153,.761],[.157,.802,GOLD],[.124,.802],[.123,.758],[0,.699,NAVY]],"28689b")
   for i in 3:hoop(0,.209+.047*i,0,.279+.005*i,.232,.279+.005*i,IVORY)
   for i in 14:oval(.252*sin(i*.449),.418,.252*cos(i*.449),.034,.066,.018,SKY,0,i*25.71,-33)
  "houseplant":
   turn(0,0,0,[[0,0],[.191,0],[.244,.265],[.266,.268],[.266,.332],[.239,.332],[0,.32,BARK]],"cc5d35")
   for i in 11:
    var a=i*2.399
    var r=.295+.069*cos(i*43.)
    var h=.544+.193*sin(i*41.)
    var p=Vector3(r*sin(a),h,r*cos(a))
    stick(Vector3(0,.281,0),p,.013,PINE)
    ball(p.x*.814,p.y,p.z*.814,.103,.185,.04,[LEAF,"7eae29",PINE][i%3],21,137.5*i,64-i*4)
  "candle":
   disc(0,.039,0,.259,.078,"b86930")
   disc(0,.305,0,.183,.53,"ffe6a4")
   for i in 7:
    var a=TAU*i/7.
    oval(.176*sin(a),.524,.176*cos(a),.036,.12+.062*sin(i*34.),.026,CREAM)
   tube(0,.615,0,.012,.106,INK,4)
   ball(0,.721,0,.088,.141,.079,"ff9220",-7)
   ball(0,.689,.045,.056,.094,.059,"fff04f")
  "basketball":
   ball(0,.35,0,.355,.35,.35,"e5671e")
   hoop(0,.35,0,.351,.39,.351,BEAN,18)
   hoop(0,.35,0,.351,.39,.351,BEAN,110)
   for side_sign in [-1,1]:
    hoop(.211*side_sign,.421*side_sign-.349*(side_sign-1),0,.288,.393,.288,BEAN,108)
  "crayons":
   for i in 6:
    var x=.118*(i-2.5)
    var h=.521+.106*cos(i*6.83)
    var tint=[CHERRY,"ff9821",GOLD,"3eb345","399cd4","8d51af"][i]
    tube(x,h*.5,0,.055,h,tint)
    tube(x,h-.041,0,.056,.019,INK)
    tapered(x,h+.054,0,.051,.108,tint)
   b(0,.17,0,.765,.33,.174,GOLD)
   b(0,.201,.09,.765,.139,.011,JADE)
   for i in 6:b(.099*(i-2.5),.195,.1,.037,.091,.012,CREAM,-14)
  "blocks":
   for i in 3:
    for j in 3-i:
     var x=(j-1+i*.5)*.277
     var y=.137+.273*i
     var col=[CHERRY,GOLD,BLUE,PURPLE,"23a17e","f67924"][i*3+j if i<2 else 5]
     b(x,y,0,.274,.271,.281,col)
     b(x,y,.142,.213,.212,.014,CREAM)
     match (j+i)%3:
      0:tube(x,y,.153,.081,.014,col,0,90)
      1:prism(x,y,.153,.176,.164,.015,col)
      2:b(x,y,.153,.111,.111,.017,col,45)
  "doll":_doll()
  "baseball":
   ball(0,.31,0,.312,.313,.312,IVORY)
   for side_sign in [-1,1]:
    for i in range(-8,9):
     var a=i*.201
     var x=(.128+.071*abs(sin(a)))*side_sign
     var r=sqrt(.311*.311-x*x)
     var p=Vector3(x,.31+r*sin(a),r*cos(a))
     var offset=Vector3(.032*side_sign,.021*cos(a),-.021*sin(a))
     stick(p-offset,p+offset,.013,CHERRY)
  "basket":
   turn(0,0,0,[[0,0],[.245,0],[.372,.38],[0,.38]],CARAMEL)
   for i in 6:
    var r=.263+i*.021
    disc(0,.054+i*.058,0,r,.049,HONEY)
   hoop(0,.374,0,.376,.681,.376,BARK)
   disc(0,.384,0,.353,.018,BEAN)
   for i in 14:
    var a=TAU*i/14.
    stick(Vector3(.26*sin(a),.016,.26*cos(a)),Vector3(.373*sin(a),.372,.373*cos(a)),.016,CARAMEL)
   for i in 12:
    var a=PI*i/12.
    var t=PI*(i+1)/12.
    stick(Vector3(.33*cos(a),.369+.394*sin(a),0),Vector3(.33*cos(t),.369+.394*sin(t),0),.031,BARK)
  "picture_frame":
   b(0,.327,0,.841,.654,.112,BARK)
   b(0,.327,.054,.793,.601,.03,BRASS)
   b(0,.327,.081,.728,.541,.028,IVORY)
   b(0,.327,.104,.606,.436,.031,SKY)
   tube(.139,.446,.121,.066,.018,GOLD,0,90)
   prism(-.077,.248,.141,.432,.275,.026,BLUE)
   prism(.145,.207,.155,.312,.192,.028,LEAF)
   b(0,.153,.171,.604,.084,.01,AQUA)
   b(0,.174,-.16,.129,.408,.033,WOOD,0,0,29)
  "throw_pillow":
   ball(0,.332,0,.432,.332,.205,"e37483")
   for x in [-1,1]:
    for y in [-1,1]:ball(.267*x,.328+.213*y,0,.161,.124,.109,"ed8790",-x*y*24)
   for i in 8:
    var a=TAU*i/8.
    oval(.109*sin(a),.34+.11*cos(a),.189,.036,.083,.015,CREAM,-45*i)
   ball(0,.338,.201,.061,.061,.037,GOLD)
   hoop(0,.33,0,.43,.471,.331,CREAM,0,90)
  "toaster":
   b(0,.219,0,.701,.405,.417,AQUA)
   for s in [-1,1]:
    ball(.335*s,.242,0,.081,.215,.204,AQUA)
    b(0,.409,.097*s,.59,.029,.129,NAVY)
    ball(0,.513,.097*s,.238,.118,.049,HONEY)
    b(0,.476,.097*s,.432,.117,.084,HONEY)
    ball(0,.532,.109*s,.206,.081,.05,SUGAR)
    b(.194*s,.036,0,.13,.068,.38,NAVY)
   tube(.187,.199,.211,.071,.042,IVORY,0,90)
   b(-.13,.192,.212,.219,.064,.02,NAVY)
   b(.436,.306,.02,.104,.055,.109,CHERRY)
  "fan":_fan()
