extends "res://scripts/features/bay33/terminal/art/model.gd"

var tug
var crossing

func build(shared):
 share(shared)
 block(0,-2.651,0,206.,.13,135.,"839199",TILE)
 block(0,-2.529,-41.,204.,.08,9.3,"556976")
 for i in 26:
  block((i-13)*8,-2.478,-41.,4.24,.017,.33,VANILLA)
  block((i-13)*8,-2.436,-35.,.113,.14,.11,GOLD,LIT)
 for x in [-32.,-16.,0.,16.,32.]:
  block(x,-2.577,-20.,.147,.011,18.,GOLD)
  for j in 4:block(x,-2.561,-14.-j*2.,1.47,.021,.106,GOLD)
 for side in [-1,1]:
  block(0,-2.564,-31.+side*1.5,146.,.013,.13,VANILLA)
  block(0,-2.565,-31.+side*1.76,146.,.012,.052,GOLD)
 for i in 31:
  var a=i*.207
  var h=7.+12.*sin(a*7.+1.)*sin(a*7.+1.)
  oval(sin(a)*84.,-3.7,cos(a)*67.,37.,h,31.,"83b5bb" if i%2 else "a6cace")
  if i%2==0:
   var x=sin(a)*76.
   var z=cos(a)*54.
   for j in 7:
    oval(x+j*2.04,14.+3.*cos(a*7.+1.)+2.*sin(j*.46),z,8.,2.1+j%3,7.,"fff7e9")
 for j in 4:
  var x=-28.+j*19.
  block(x,-.68,-49.,13.,4.,8.,"a7c5c8")
  block(x,1.41,-49.,13.6,.3,8.4,TEAL)
  for i in 4:block(x+(i-1.5)*3.,-.77,-44.91,2.59,3.65,.32,"698ba1")
 # Control tower and beacon.
 tube(-13.,2.4,-42.,2.52,10.,VANILLA,PAINT)
 for y in [5.85,6.91]:
  tube(-13.,y,-42.,2.59,.54,CORAL,PAINT)
 tube(-13.,7.59,-42.,5.13,.51,INK)
 tube(-13.,8.487,-42.,4.86,1.652,"417688")
 tube(-13.,9.32,-42.,5.45,.4,VANILLA)
 tube(-13.,10.28,-42.,.13,1.827,INK)
 tube(-13.,11.21,-42.,.24,.22,CORAL,LIT)
 for j in 12:
  var a=j*TAU/12.
  tube(-13.+sin(a)*2.37,8.45,-42.+cos(a)*2.37,.173,1.88,SILVER)
 flush(self,false)
 _plane(-3.1,-20.1,.12,TEAL)
 _plane(-24.,-22.1,2.85,CORAL)
 _plane(20.3,-19.73,.47,"3982af")
 _plane(-17.,-1.31,-1.05,"458caa")
 _plane(19.8,-.5,-1.8,CORAL)
 tug=group("Tug")
 pad(0,-2.169,0,2.216,.605,1.145,GOLD)
 pad(.49,-1.673,0,.967,.591,1.044,OCEAN,STEEL)
 pad(.49,-1.364,0,1.156,.108,1.168,VANILLA)
 tube(.49,-1.227,0,.156,.194,CORAL,LIT)
 for i in 4:
  if i>0:
   block(-i*2.4,-2.135,0,1.967,.143,1.153,SILVER)
   block(-i*2.4+1.2,-2.12,0,.532,.089,.12,INK)
   for j in 3:
    pad(-i*2.4+(j-1)*.62,-1.863,0,.58,.424,.845,[CORAL,OCEAN,OAK][(i+j)%3])
  for dx in [-.71,.71]:
   for z in [-.56,.56]:
    tube(-i*2.4+dx,-2.348,z,.462,.161,INK,PAINT,0.,PI*.5)
    tube(-i*2.4+dx,-2.348,z,.24,.176,SILVER,STEEL,0.,PI*.5)
 flush(tug,false)
 crossing=_plane(0,-41.,0.,"db7e3d")

func _plane(x,z,angle,accent):
 var aircraft=group("Skyhopper")
 aircraft.position=Vector3(x,-2.58,z)
 aircraft.rotation.y=angle
 # Longitudinal axis points to +X. Domed cabin and tapered nose.
 oval(-.31,2.131,0,16.24,3.069,2.952,VANILLA)
 oval(5.056,2.052,0,5.81,2.194,2.31,VANILLA)
 oval(5.24,2.49,0,3.58,1.491,2.122,NIGHT)
 oval(-.63,1.96,0,15.74,.898,2.987,accent)
 for side in [-1,1]:
  for i in 11:
   var px=i*.756-4.51
   var radius=1.49*sqrt(1.-pow((px+.31)/8.12,2.)-.041)
   pad(px,2.426,radius*side,.344,.462,.114,INK)
  pad(4.15,2.056,1.079*side,.665,1.393,.166,OAK,PAINT,0.,.142*side)
  pad(4.15,2.056,1.128*side,.592,1.307,.122,VANILLA,PAINT,0.,.142*side)
  pad(4.15,2.41,1.191*side,.312,.319,.13,NIGHT)
  pad(-1.239,1.643,side*4.545,2.556,.245,8.26,"eadfcd",PAINT,0.,-.321*side,-.073*side)
  pad(-2.47,2.264,side*8.342,1.329,.837,.112,accent,PAINT,0.,0.,side*.395)
  pad(-6.491,2.661,side*1.89,1.495,.169,3.293,VANILLA,PAINT,0.,-.32*side)
  tube(.352,1.235,side*3.452,1.363,2.13,accent,PAINT,PI*.5)
  tube(1.411,1.235,side*3.452,1.393,.216,SILVER,STEEL,PI*.5)
  tube(1.527,1.235,side*3.452,1.174,.031,INK,PAINT,PI*.5)
  tube(1.565,1.235,side*3.452,.373,.152,SLATE,STEEL,PI*.5)
  for dx in [-1.669,5.038]:
   tube(dx,.65,side*.707,.109,1.201,SLATE)
   tube(dx,.286,side*.707,.592,.301,INK,PAINT,0.,PI*.5)
 shade(0,0,20.,7.75)
 shade(-.61,0,5.8,22.)
 pad(-6.529,3.531,0,2.059,3.978,.237,accent,PAINT,.404)
 for dx in [-.644,.644]:
  pad(-6.921+dx*.37,4.432,.136,.853,.238,.051,GOLD,PAINT,dx*.75)
  pad(-6.921+dx*.37,4.432,-.136,.853,.238,.051,GOLD,PAINT,dx*.75)
 flush(aircraft,false)
 return aircraft

func update(view):
 tug.position=Vector3(fposmod(view.time*2.69+27.,73.)-35.,0.,-14.12)
 var phase=fposmod(view.time*.063,1.)
 crossing.position=Vector3(phase*109.-54.,-2.59+pow(maxf(0.,phase-.46),2.)*58.,-41.)
 crossing.rotation.z=.224*smoothstep(.42,.62,phase)
 var lift=smoothstep(.4,1.,view.progress) if view.motion=="fly" else 0.
 position=Vector3(0,-12.*lift,21.*lift)
