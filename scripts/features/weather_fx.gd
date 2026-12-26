extends RefCounted

# Camera-space motes use fixed trajectories. Pause menus and indoor activities
# never receive a second layer of rain, and no gameplay RNG is consumed.
const PINK=[Color("fff0f2eb"),Color("ffa9bfc9"),Color("fff1e5db")]
const LEAVES=[Color("fc9947e2"),Color("d95424e2"),Color("fbd04fe7")]
func draw(g,coast=false):
 if g.room>=0 or (not coast and g.page!="" and not g.sky.preview):return
 var sky=g.sky
 var season=sky.current_season(g.s)
 var weather=sky.weather(g.s)
 var t=g.time
 var size=g.view
 if weather=="Light rain":
  for i in (62 if coast else 132):
   var p=Vector2(fposmod(i*491.71-t*99,size.x),fposmod(i*376.37+t*(438+i%11*15),size.y))
   g.ui.draw_line(p,p+Vector2(-2,10+i%7),Color(.87,.96,1,.41),1.2,true)
  for i in (6 if coast else 17):
   var age=t*2.5+i*.27
   var u=fmod(age,1.)
   var p=Vector2(fposmod(i*836.12+floor(age)*672.1,size.x),size.y*(.74+.26*fposmod(i*.71+floor(age)*.27,1.)))
   var r=1.+u*6.
   g.ui.draw_set_transform(p,0,Vector2(1,.37))
   g.ui.draw_arc(Vector2.ZERO,r,0,TAU,10,Color(1,1,1,(1.-u)*.48),1.8,true)
  g.ui.draw_set_transform(Vector2.ZERO)
 elif weather=="Light snow":
  for i in (65 if coast else 104):
   var x=fposmod(i*343.74-t*16+sin(t*1.2+i)*21,size.x)
   var y=fposmod(i*529.68+t*(33+i%13*2.6),size.y)
   g.ui.draw_circle(Vector2(x,y),1.05+(i%6)*.36,Color(1,1,1,.48+(i%3)*.18),true,-1,true)
 elif coast:return
 elif season==0 or season==2:
  var gust=weather=="Breezy"
  for i in (23 if gust else 13):
   var x=fposmod(i*271.97-t*(41 if gust else 19)+sin(t*.9+i)*24,size.x)
   var y=fposmod(i*113.13+t*(20+i%8*2.5),size.y+12)-6
   var p=Vector2(x,y)
   var d=Vector2.from_angle(sin(t*1.6+i)*1.8+i)*(2.3+i%4*.53)
   var v=d.orthogonal()*(.21+.4*absf(sin(t*2.8+i)))
   var ink=PINK[i%3] if season==0 else LEAVES[i%3]
   g.ui.draw_colored_polygon(PackedVector2Array([p-d,p-v,p+d,p+v]),ink)
 elif season==1 and sky.current_time(g.s)>1080:
  for i in 14:
   var p=Vector2(fposmod(i*347.91+sin(i+t*.78)*33,size.x),size.y*(.62+.23*sin(i*12.12+t*.51)))
   var glow=.48+.45*sin(i+t*2.1)
   g.ui.draw_circle(p,5,Color(1,1,.45,glow*.22),true,-1,true)
   g.ui.draw_circle(p,1.8,Color(1,1,.57,glow),true,-1,true)

func icon(g,x,y,sz):
 var kind=g.sim.weather()
 if kind=="Light snow":
  var center=g.origin+Vector2(x,y)
  for i in 6:
   var dir=Vector2.from_angle(i*PI/3)*sz*.4
   g.ui.draw_line(center,center+dir,Color("92dfff"),2.4,true)
   for side in [-1,1]:
    g.ui.draw_line(center+dir*.55,center+dir*.8+dir.orthogonal()*.25*side,Color("92dfff"),2.,true)
 else:g.pic("rain" if kind=="Light rain" else ("moon" if g.sim.night() else "sun"),x,y,sz)
