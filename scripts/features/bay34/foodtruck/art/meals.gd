extends "truck.gd"

var catalogue={}

# Griddle and takeaway use the same mesh recipe. The plate / paper sleeve
# only changes the base. The actual order controls quantity and toppings.
func meal(dish:int,qty:int,onion:bool,cheese:bool,stage:String,bag:bool=false):
 var key=[dish,qty,onion,cheese,stage,bag]
 if catalogue.has(key):return catalogue[key]
 var burnt=stage=="burnt"
 var serve=stage in ["packed","served"]
 if serve:
  pad(0,.036,0,.782,.062,.48,.03,"c7783f" if bag else ALU)
  pad(0,.066,0,.752,.03,.458,.014,VANILLA)
  for j in [-1,1]:
   pad(j*.375,.09,0,.032,.112,.481,.015,RED)
   if bag:
    b(0,.132,j*.232,.749,.159,.027,"edbd76")
    b(0,.182,j*.252,.747,.039,.018,RED)
    for k in 2:b(.342*k-.174,.119,j*.251,.061,.057,.012,JADE,45)
 for i in qty:
  var x=.374*(i-(qty-1)*.5)
  var y=.088 if serve else .0
  var crust="362739" if burnt else "eca33f"
  var meat="251d24" if burnt else ("c95c45" if stage=="front" else "793f29")
  if dish==0:
   bun(x,y+.043,0,.181,.042,.175,crust)
   bun(x,y+.085,0,.183,.04,.173,meat)
   if stage in ["ready","packed","served"]:
    for j in 9:
     var a=TAU*j/9.
     oval(x+.138*cos(a),y+.118,.133*sin(a),.057,.027,.063,"70b637",12*sin(a))
    bun(x,y+.132,0,.173,.025,.179,RED)
    bun(x,y+.199,0,.182,.086,.176,crust)
    for j in 10:
     var a=j*2.397
     oval(x+.033*sqrt(j)*cos(a),y+.285-j*.0018,.033*sqrt(j)*sin(a),.017,.005,.007,VANILLA,a*13)
   else:
    for j in 5:b(x+.053*(j-2),y+.125-.003*abs(j-2),0,.016,.008,.136,"4a2725",0,22)
  elif dish==1:
   for j in [-1,1]:bun(x+j*.079,y+.074,0,.069,.082,.249,crust)
   bun(x,y+.127,0,.065,.06,.279,"502d23" if burnt else "d95224")
   for j in 9:oval(x+.023*sin(j*1.7),y+.182,.046*(j-4),.015,.01,.03,"301f2d" if burnt else SUN,0,36*cos(j*1.7))
  else:
   tube(x,y+.102,0,.017,.66,BROWN,0,90)
   bun(x,y+.102,0,.078,.078,.242,crust)
   for j in 10:
    for k in 7:
     var a=k*PI/6.
     var tone=["ffcc28","ffda52","ffad13"][(j+k)%3]
     if burnt or (stage!="front" and (k*7+j*5)%17==0):tone="472026"
     oval(x+.081*cos(a),y+.102+.081*sin(a),.045*(j-4.5),.029,.029,.03,tone)
   for j in [-1,1]:oval(x+j*.059,y+.084,.18,.042,.021,.121,GREEN,0,j*24)
  if cheese:
   if dish==0:pad(x,y+.143,0,.293,.024,.313,.01,SUN,Vector3(0,.467,0))
   else:
    for k in 4:b(x,y+.194,.095*(k-1.5),.17,.016,.028,"ffed81",0,33*k)
  if onion:
   for k in 3:
    var r=.069
    var h=.181 if dish==0 else .207
    var p=x+.127*(k-1) if dish==0 else x
    var z=-.113 if dish==0 else .107*(k-1)
    roundel(p,y+h,z,r,.022,"ae52a6")
    roundel(p,y+h+.014,z,.051,.012,"ffdafa")
    roundel(p,y+h+.021,z,.029,.006,"b863ae")
 var result=_mesh()
 catalogue[key]=result
 return result
