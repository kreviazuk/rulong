extends RefCounted

# Drawing helpers for the voyage screens. Use the original font directly so
# English VHF lines and the local chart labels never pass through a second
# translation in Desk.text.
const L=preload("res://scripts/features/bay32/yacht/zh.tres")
const FONT=preload("res://assets/maple.ttf")
const INK="123648"
const DEEP="102f42ed"
const PAPER="fff6dd"
const MINT="95eddb"
const GOLD="ffce72"
const TEAL="17676e"
const CORAL="ff8663"
const PURPLE="e6b8ff"
const FIND=["Brass bell","Chart scroll","Red lantern"]
const CLUE=["A name under the salt. This was the Dawn.","A dotted line leads to the lighthouse.","A lens still faces the reef. It warned the fleet."]

static func text(h,value,x,y,size=17,color=PAPER,width=900):
 var px=int(size)
 var w=FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w>width:
  px=maxi(10,floori(px*width/w))
  w=FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var p=Vector2(x-w*.5,y+(FONT.get_ascent(px)-FONT.get_descent(px))*.5)
 h.ui.draw_string(FONT,p.round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

static func button(h,m,id,value,x,y,w,height,bg=GOLD,fg=INK,px=17):
 m.hot[id]=Rect2(x,y,w,height)
 h.box(x,y+3,w,height,"061c3160",13)
 h.box(x,y,w,height,bg,13)
 h.box(x+6,y+1,w-12,2,"ffffff28",1)
 text(h,value,x+w*.5,y+height*.5,px,fg,w-14)

static func _mark(h,p,i,r):
 h.dot(p.x,p.y,r+1.8,INK)
 if i==0:
  h.box(p.x-r,p.y-r,r*2,r*2,GOLD,2)
 elif i==1:
  h.dot(p.x,p.y,r,CORAL)
  h.box(p.x-r*.7,p.y-r*.2,r*1.4,r*.4,PAPER)
  h.box(p.x-r*.2,p.y-r*.7,r*.4,r*1.4,PAPER)
 else:
  h.poly([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r],PURPLE)

# North up. Map positions, physical hazards and 3D scenery share metres.
static func plot(h,m,center:Vector2,scale:float,live=true):
 var b=m.boat
 var extent=b.LIMIT*scale
 var rect=Rect2(center-extent,extent*2.)
 h.ui.draw_rect(rect,Color("165568"))
 for i in [-2,-1,0,1,2]:
  var d=i*20*scale
  h.line(center.x+d,rect.position.y,center.x+d,rect.end.y,"afefd922",1.)
  h.line(rect.position.x,center.y+d,rect.end.x,center.y+d,"afefd922",1.)
 for a in b.SHOALS:
  h.dot(center.x+a.x*scale,center.y+a.y*scale,a.z*scale,"38a997a0")
 for a in b.ROCKS:
  h.dot(center.x+a.x*scale,center.y+a.y*scale,a.z*scale,"aac0af")
 for pier in b.PIERS:
  h.ui.draw_rect(Rect2(center+pier.position*scale,pier.size*scale),Color("cbab81"))
 for p in b.BUOYS:h.dot(center.x+p.x*scale,center.y+p.y*scale,1.5*scale,"e1f7ee")
 h.ui.draw_rect(rect,Color("81c8be"),false,1.5)
 var pos=center+b.pos*scale
 if live:
  var goal=center+m.target_point()*scale
  var count=ceili(pos.distance_to(goal)/7.)
  for i in range(1,count):
   var q=pos.lerp(goal,float(i)/count)
   h.dot(q.x,q.y,1.1,"fff7deaa")
 for i in 3:
  if i==1 and m.rescued:continue
  var q=center+[b.HOME,b.RESCUE,b.WRECK][i]*scale
  if not live:
   m.hot["pin_%d"%i]=Rect2(q-Vector2(22,22),Vector2(44,44))
   if m.target==i:h.ui.draw_arc(q,13.+sin(b.clock*4.),0,TAU,32,Color(PAPER),1.6,true)
  _mark(h,q,i,5. if live else 8.)
 if not live:return
 var f=b.forward()
 var d=f.orthogonal()
 var tip=pos+f*9
 h.poly([tip,pos-f*6+d*5,pos-f*3,pos-f*6-d*5],"ffffff")
 h.line(tip.x,tip.y,tip.x+f.x*5,tip.y+f.y*5,MINT,2.)

static func draw(h,m):
 match m.phase:
  "chart":_chart(h,m)
  "archive":_archive(h,m)
  "offer":_offer(h,m)
  "moored":_moored(h,m)
  "wreck":_wreck(h,m)
  "paused":_pause(h,m)
 if m.notice!="" and m.phase!="paused":
  var x=652 if m.phase in ["offer","chart"] else 500
  h.box(x-175,73,350,37,DEEP,14)
  text(h,L.line(h,m.notice),x,91,15,PAPER,332)

static func _chart(h,m):
 h.box(16,14,322,472,DEEP,24)
 text(h,L.line(h,"Lantern Quay")+"    /    27",177,39,14,MINT)
 text(h,L.line(h,"Free sailing"),177,68,25)
 plot(h,m,Vector2(177,177),1.62,false)
 for i in 3:
  m.hot["route_%d"%i]=Rect2(33+96*i,265,96,40)
  if i==m.target:h.box(33+96*i,265,96,40,TEAL,10)
  _mark(h,Vector2(53+96*i,285),i,7)
  text(h,L.line(h,["Home","Rescue","Wreck"][i]),94+96*i,285,14,PAPER,62)
 text(h,L.line(h,"Stay in the bay. Return to the gold berth."),177,318,14,MINT,300)
 text(h,L.line(h,"Left thumb steers. Slide right lever up or down."),177,342,14,PAPER,298)
 if not m.book.data.owned:
  button(h,m,"buy",L.line(h,"Own this yacht")+"    $%d"%m.book.PRICE,35,365,284,43,TEAL,PAPER)
 else:
  text(h,L.line(h,"My yacht")+"   ·   "+L.line(h,"Trips %d   /   Rescues %d")%[m.book.data.trips,m.book.data.rescues],177,387,16,GOLD,292)
 button(h,m,"launch",L.line(h,"Cast off" if m.book.data.owned else "Free trial"),35,418,284,51)
 if m.toggle_language.is_valid():
  button(h,m,"language",h.ui.get_meta("maple_language").next_label(),526,18,108,44,DEEP,PAPER,15)
 button(h,m,"log",L.line(h,"Logbook"),642,18,108,44,DEEP,PAPER,15)
 button(h,m,"light",L.line(h,"Day" if m.night else "Night"),758,18,84,44,DEEP,PAPER,15)
 button(h,m,"exit",L.line(h,"Back to shore"),850,18,132,44,DEEP,PAPER,15)

static func _archive(h,m):
 var data=m.book.data
 h.box(16,18,380,464,DEEP,24)
 text(h,L.line(h,"Logbook"),206,62,25)
 text(h,L.line(h,"Trips %d   /   Rescues %d")%[data.trips,data.rescues],206,100,16,MINT)
 for i in 3:
  var y=146+82*i
  h.line(42,y-24,370,y-24,"67a7a672",1)
  var known=(data.finds & (1<<i))!=0
  var name_=L.line(h,FIND[i]) if known else "?"
  text(h,"%02d    "%(i+1)+name_,206,y+3,18,GOLD)
  text(h,L.line(h,CLUE[i] if known else "Return with a clue from the wreck."),206,y+33,15,PAPER,344)
 button(h,m,"close",L.line(h,"Free sailing"),38,405,336,54)

static func _offer(h,m):
 h.box(16,62,342,376,DEEP,24)
 text(h,L.line(h,"Buy the yacht?"),187,107,24)
 text(h,L.line(h,"Owner's livery"),187,152,19,GOLD)
 text(h,L.line(h,"The same waters are free to explore on a trial."),187,188,14,PAPER,318)
 var preview=m.book.commit.is_null()
 text(h,L.line(h,"Trial wallet   $%d" if preview else "Cash   $%d")%m.book.cash,187,233,18,MINT)
 text(h,L.line(h,"Session only. Your town savings stay intact." if preview else "This purchase uses your town cash."),187,266,14,PAPER,315)
 button(h,m,"confirm",L.line(h,"Buy for $%d")%m.book.PRICE,38,305,298,51)
 button(h,m,"close",L.line(h,"Cancel"),38,369,298,48,TEAL,PAPER)

static func veil(h,m,color):
 var field=m.stage.rect if m.stage.rect.has_area() else Rect2(0,0,1000,500)
 h.ui.draw_rect(field,h.ink(color))

static func _pause(h,m):
 veil(h,m,"09213877")
 h.box(309,84,382,332,DEEP,25)
 text(h,L.line(h,"Sailing paused"),500,124,24)
 button(h,m,"resume",L.line(h,"Resume"),346,156,308,55)
 button(h,m,"recover",L.line(h,"Tow to channel"),346,227,308,53,TEAL,PAPER)
 button(h,m,"exit",L.line(h,"End trip"),346,296,308,53,"375569",PAPER)
 text(h,L.line(h,"Leaving now discards this trip."),500,380,15,MINT)

static func _moored(h,m):
 h.box(20,44,325,412,DEEP,24)
 text(h,L.line(h,"Logbook")+"    /    %02d"%m.book.data.trips,182,81,15,MINT)
 text(h,L.line(h,"Survivor ashore" if m.delivered else "Back in port"),182,118,25,GOLD,290)
 for i in 3:
  var y=165+39*i
  text(h,L.line(h,["Distance","Top speed","Wreck finds"][i]),111,y,16,PAPER,134)
  text(h,["%d m"%roundi(m.distance),"%.1f m/s"%m.peak,"%d / 3"%m.found()][i],254,y,17,MINT)
 text(h,L.line(h,"Trips %d   /   Rescues %d")%[m.book.data.trips,m.book.data.rescues],182,288,16,PAPER,282)
 button(h,m,"again",L.line(h,"Sail again"),42,325,281,50)
 button(h,m,"exit",L.line(h,"Back to shore"),42,388,281,48,TEAL,PAPER)

static func _wreck(h,m):
 button(h,m,"close",L.line(h,"Back to helm"),823,18,159,46,DEEP,PAPER)
 h.box(20,18,258,46,DEEP,15)
 text(h,L.line(h,"Inspect the wreck")+"   %d / 3"%m.found(),149,41,17,MINT,242)
 h.box(124,391,752,93,DEEP,19)
 button(h,m,"left","<",139,409,55,56,TEAL,PAPER,24)
 button(h,m,"right",">",607,409,55,56,TEAL,PAPER,24)
 var seen=(m.mask & (1<<m.scan))!=0
 text(h,"%02d   /   "%(m.scan+1)+L.line(h,FIND[m.scan]),400,421,20,GOLD)
 var line=CLUE[m.scan] if seen else "Drag to look around. Inspect to log a clue."
 if m.mask==7 and m.complete_time>0.:line="Ship's log complete. Bring it home."
 text(h,L.line(h,line),400,456,15,PAPER,385)
 if seen:
  text(h,L.line(h,"Logged"),765,437,19,MINT)
 elif m.inspect>0.:
  text(h,L.line(h,"Looking..."),765,423,16,PAPER)
  h.box(694,450,142*m.inspect,6,MINT,3)
 else:
  button(h,m,"scan",L.line(h,"Inspect"),685,409,166,56)
