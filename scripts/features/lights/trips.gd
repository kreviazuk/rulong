extends "res://scripts/features/lights/destination.gd"
const SKY="d6eef2"
const SKY2="eef7f6"
const NAVY="275266"
const SAGE="95ccb9"
const SNOW="f4fafc"
const PLUM="566b85"
const DEST=[{"n":"Cedar Hot Springs","sub":"Steaming pools & pine air","fee":10,"tag":"CEDAR","c":TEAL,"fav":0},{"n":"Clover Valley Farm","sub":"Gentle lambs & apple pie","fee":8,"tag":"CLOVER","c":CORAL,"fav":2},{"n":"Frostpine Ski Trail","sub":"Crisp slopes & warm cocoa","fee":12,"tag":"FROST","c":NAVY,"fav":1}]
const ITEMS=["Wool Scarf","Film Camera","Trail Boots","Big Tea Jug"]
const SEATS=[["1A Window","Cloud watching   ·   Fun +3"],["2B Aisle","Snack cart   ·   Hunger +4"],["3C Wing","Quiet nap   ·   Energy +3"]]
const S1=[[["Yuzu Citrus Pool","Fragrant warm soak (10m)","a yuzu soak"],["Cedar Steam Tub","Quiet timber bath (10m)","the cedar tub"],["Garden Foot Bath","Misty lantern view (10m)","a foot bath"]],[["Brush Woolly Lamb","Soft fleece & bleats (10m)","brushing lambs"],["Feed Meadow Ducks","Pond splashes (10m)","feeding ducks"],["Gather Warm Eggs","Straw coop basket (10m)","gathering eggs"]],[["Pine Glade Run","Smooth winding trail (10m)","the pine glade"],["Ridge Overlook","Wide sunlit slope (10m)","the ridge run"],["Snowshoe Path","Quiet fir walk (10m)","a snowshoe walk"]]]
const S2=[[["Chilled Milk $2","Creamy bath treat (10m)",2,"chilled milk"],["Herbal Tea","Warm garden cup (10m)",0,"herbal tea"],["Cedar Sketch","Draw misty hills (10m)",0,"a hill sketch"]],[["Apple Pie $2","Warm oven slice (10m)",2,"warm apple pie"],["Hayride Loop","Scenic poppy lane (10m)",0,"a hayride"],["Pet Baby Goat","Playful meadow kid (10m)",0,"petting a goat"]],[["Spiced Cocoa $2","Fireside mug (10m)",2,"spiced cocoa"],["Hearth Rest","Thaw by warm logs (10m)",0,"fireside rest"],["Build Snowman","Pebble grin (10m)",0,"a snowman"]]]
# A ticket is paid only once. The seat, both stops and the activity
# checkpoint survive a return to town or a JSON round trip.
const ACTIONS=[
 [["Pick yuzu","Slice the fruit","Float the slices"],["Rinse the ladle","Scoop hot water","Pour into the tub"],["Set out a towel","Test the water","Rest your feet"]],
 [["Greet the lamb","Brush the fleece","Offer a treat"],["Find the ducks","Scatter grain","Refill the pond"],["Open the coop","Collect the eggs","Line the basket"]],
 [["Check bindings","Pass the pines","Brake at the flag"],["Fit the poles","Carve a turn","Stop at the lodge"],["Strap on shoes","Follow the trail","Find the marker"]]]
var memory=0
var hint=false
func start(h):
 if h.data.is_empty():
  h.data.merge({"p":0,"d":-1,"b":[],"st":-1,"c1":-1,"step":0,"sp":[0,0,0],"m":[],"tr":0,"rd":0,"rc":0})
 for k in ["p","d","st","c1","step","tr","rd","rc"]:
  h.data[k]=int(h.data[k])
 for i in h.data.b.size():h.data.b[i]=int(h.data.b[i])
 for i in h.data.sp.size():h.data.sp[i]=int(h.data.sp[i])

func _reset(h,p):
 memory=0
 h.data.step=0
 h.data.p=p
 h.data.d=-1
 h.data.b=[]
 h.data.st=-1
 h.data.c1=-1
 h.save()
func back(h):
 hot=[]
 if strolling:
  desk_view()
  return true
 if h.data.is_empty():
  return false
 var p=int(h.data.p)
 if p==2:
  h.data.p=1
  h.data.st=-1
  h.save()
  return true
 if p==5 or p==6:
  _reset(h,0)
  return true
 return false
static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 var keys=["p","d","b","st","c1","step","sp","m","tr","rd","rc"]
 if d.size()!=keys.size() or not d.has_all(keys):return false
 for r in [["p",0,6],["d",-1,2],["st",-1,2],["c1",-1,2],["step",0,3],["tr",0,9999999],["rd",0,s.day],["rc",0,2]]:
  if not Num.integer(d[r[0]],r[1],r[2]):return false
 if not d.b is Array or d.b.size()>2 or not d.sp is Array or d.sp.size()!=3 or not d.m is Array:return false
 for it in d.b:
  if not Num.integer(it,0,2):return false
 if d.b.size()==2 and d.b[0]==d.b[1]:return false
 var count=0
 for owned in d.sp:
  if not Num.integer(owned,0,1):return false
  count+=int(owned)
 if d.m.size()!=mini(6,d.tr) or (count==0)!=(d.tr==0) or count>d.tr:return false
 if (d.rd==0)!=(d.tr==0) or (d.rc==0)!=(d.tr==0):return false
 var recent=s.day
 var paid=0
 var seen={}
 for record in d.m:
  if not record is Array or record.size()!=7 or not Num.integer(record[0],1,recent):return false
  for i in range(1,7):
   if not Num.integer(record[i],0,2):return false
  recent=int(record[0])
  if record[3]==record[4] or not d.sp[int(record[1])]:return false
  seen[int(record[1])]=true
  if recent==d.rd:paid+=1
 if count>seen.size()+d.tr-d.m.size():return false
 if d.tr and (d.rd!=d.m[0][0] or d.rc!=mini(2,paid)):return false
 var page=int(d.p)
 if page!=4 and page!=5 and d.step:return false
 if page==0 or page==6:return d.d==-1 and d.b.is_empty() and d.st==-1 and d.c1==-1
 if d.d<0 or (page>=2 and d.b.size()!=2):return false
 if page==1:return d.st==-1 and d.c1==-1
 if page==2:return d.c1==-1
 if d.st<0:return false
 if page==3:return d.c1==-1
 if d.c1<0:return false
 if page==5:
  if d.step!=3 or not d.tr:return false
  var last=d.m[0]
  return last[1]==d.d and last[2]==d.st and last[3]==d.b[0] and last[4]==d.b[1] and last[5]==d.c1
 return true

func act(h,op,v):
 if h.data.is_empty():
  start(h)
 var p=int(h.data.p)
 if op=="walk" and p in [3,4]:
  enter_world(h,h.data.d)
  return
 if strolling:
  if op=="desk":return desk_view()
  if op=="angle":
   world.wide=not world.wide
   return
  if op=="lead" and Num.integer(v,0,5):
   world.aim(world.approach(v),v)
   return
  if op=="follow" and p==4:
   world.aim(checkpoint(h),h.data.c1)
   return
  if op=="s1" and (not Num.integer(v,0,2) or not world.near(world.approach(v))):return
  if op=="s2" and (not Num.integer(v,0,2) or not world.near(world.approach(v+3))):return
  if op=="stop" and not world.near(checkpoint(h)):return
 if op=="go" and p==0 and Num.integer(v,0,2):
  var i=int(v)
  var fee=DEST[i].fee
  if not ready(h,50,fee):
   return
  if not h.sim.pay(fee):return
  h.sim.advance(15)
  h.sim.event("Checked in for Sky Tickets flight to %s"%DEST[i].n)
  h.data.p=1
  h.data.d=i
  h.data.b=[]
  h.data.st=-1
  h.data.c1=-1
  h.save()
  h.toast("Boarding pass ready!")
 elif op=="bag" and p==1 and Num.integer(v,0,3):
  var i=int(v)
  if i==3:
   h.toast("This tea jug will not fit in the tray.")
   return
  if i in h.data.b:
   h.data.b.erase(i)
  elif h.data.b.size()>=2:
   h.toast("Carry-on tray is full (2/2)")
   return
  else:
   h.data.b.append(i)
  h.save()
 elif op=="sec" and p==1:
  if h.data.b.size()!=2:
   h.toast("Pack 2 approved items first")
   return
  h.data.p=2
  h.data.st=-1
  h.save()
  h.toast("Security cleared! Choose a seat.")
 elif op=="back_sec" and p==2:
  h.data.p=1
  h.data.st=-1
  h.save()
 elif op=="seat" and p==2 and Num.integer(v,0,2):
  h.data.st=int(v)
  h.save()
 elif op=="fly" and p==2:
  var st=int(h.data.st)
  if st<0 or st>2:
   h.toast("Pick a seat before takeoff")
   return
  if not ready(h,15,0):
   return
  var dst=int(h.data.d)
  h.sim.advance(15)
  if st==0:Daily.benefit(h.sim,{"fun":3})
  elif st==1:Daily.benefit(h.sim,{"hunger":4})
  else:h.s.energy=mini(100,int(h.s.energy)+3)
  h.sim.event("Flew in seat %s to %s"%[SEATS[st][0],DEST[dst].n])
  h.data.p=3
  h.data.c1=-1
  h.save()
  h.toast("Landed at %s!"%DEST[dst].n)
  enter_world(h,dst)
 elif op=="s1" and p==3 and Num.integer(v,0,2):
  if not ready(h,10,0):
   return
  var i=int(v)
  var dst=int(h.data.d)
  h.sim.advance(10)
  h.sim.event("Enjoyed %s at %s"%[S1[dst][i][2],DEST[dst].n])
  h.data.c1=i
  h.data.p=4
  if strolling:world.perform("talk")
  hint=false
  h.save()
 elif op=="stop" and p==4 and Num.integer(v,0,2) and h.data.step<3:
  if v!=h.data.step:
   hint=true
   return h.toast("Follow the clue above the picture.")
  hint=false
  h.data.step+=1
  if strolling:world.perform(["wash","work","play"][h.data.d])
  h.save()
 elif op=="page" and p==6 and not h.data.m.is_empty() and v in [-1,1]:
  memory=posmod(memory+v,h.data.m.size())
 elif op=="s2" and p==4 and h.data.step==3 and Num.integer(v,0,2):
  var i=int(v)
  var dst=int(h.data.d)
  var opt=S2[dst][i]
  var cost=int(opt[2])
  if not ready(h,10,cost):
   return
  if cost>0 and not h.sim.pay(cost):return
  h.sim.advance(10)
  var fav=DEST[dst].fav in h.data.b
  var mem=[int(h.s.day),dst,int(h.data.st),int(h.data.b[0]),int(h.data.b[1]),int(h.data.c1),i]
  h.data.sp[dst]=1
  h.data.m.push_front(mem)
  if h.data.m.size()>6:
   h.data.m.resize(6)
  h.data.tr=mini(int(h.data.tr)+1,9999999)
  var day=int(h.s.day)
  var rc=int(h.data.rc) if int(h.data.rd)==day else 0
  var gain=0
  if rc<2:
   gain=5+(1 if fav else 0)+(1 if cost>0 else 0)
   Daily.benefit(h.sim,{"fun":gain})
   h.data.rd=day
   h.data.rc=rc+1
  h.sim.event("Finished Sky Tickets trip to %s"%DEST[dst].n)
  h.data.p=5
  close_world()
  h.save()
  h.toast("Stamp earned! +%d fun"%gain if gain>0 else "Stamp earned & memory saved!")
 elif op=="book" and (p==0 or p==5):
  _reset(h,6)
 elif op=="home" and (p==5 or p==6):
  _reset(h,0)
func _bag_txt(b):
 if b.is_empty():
  return "Empty tray"
 if b.size()==1:
  return ITEMS[int(b[0])]
 return "%s + %s"%[ITEMS[int(b[0])],ITEMS[int(b[1])]]
func draw(h):
 hot=[]
 if h.data.is_empty():
  start(h)
 if strolling:return draw_walk(h)
 h.box(0,0,1000,450,SKY,0)
 h.box(0,260,1000,190,SKY2,0)
 for i in 4:
  var cx=fmod(i*280.0+h.time*(10.0+i*2.0),1120.0)-60.0
  h.oval(cx,48+i*46,44,14,MILK)
  h.oval(cx+22,42+i*46,26,12,MILK)
 h.box(20,14,960,52,NAVY,14)
 var p=int(h.data.p)
 var cnt=int(h.data.sp[0])+int(h.data.sp[1])+int(h.data.sp[2])
 if p==0:
  h.text("SKY TICKETS   ·   DEPARTURES",290,40,21,MILK,520)
  h.box(616,22,168,36,TEAL,12)
  h.text("Stamps: %d / 3"%cnt,700,40,15,MILK,154)
  button(h,800,18,174,44,"Stamp Book","book",0,GOLD,16)
  for i in 3:
   var x=20+i*328
   h.box(x,82,304,350,MILK,16)
   _draw_scene(h,i,x+14,96,276,134)
   if int(h.data.sp[i])==1:
    _draw_stamp(h,x+254,132,24,i,true)
   h.line(x+16,242,x+288,242,PAPER,2)
   h.dot(x,242,8,SKY)
   h.dot(x+304,242,8,SKY)
   h.text(DEST[i].n,x+152,268,19,INK,276)
   h.text(DEST[i].sub,x+152,296,14,TEAL,276)
   h.text("Flight + 2 stops  ~50m",x+152,324,14,PLUM,276)
   button(h,x+22,368,260,48,"Check In  $%d"%DEST[i].fee,"go",i,GOLD,18)
 elif p==1 or p==2:
  _draw_prep(h,p)
 else:
  _draw_trip(h,p,cnt)
func _draw_prep(h,p):
 var dst=int(h.data.d)
 if p==1:
  h.text("SECURITY CHECK   ·   %s"%DEST[dst].n,330,40,20,MILK,600)
  h.text("Step 1/4: Pack 2 Items",810,40,15,GOLD,300)
  h.box(20,80,960,138,MILK,16)
  h.box(44,96,222,106,NAVY,14)
  h.box(66,114,178,70,TEAL,10)
  var sx=155.0+sin(h.time*3.2)*72.0
  h.line(sx,118,sx,180,GOLD,3)
  h.box(274,168,684,22,PLUM,8)
  for i in 10:
   h.dot(290+fmod(i*66.0+h.time*42.0,650.0),179,5,PAPER)
  h.box(314,96,360,72,PAPER,12)
  h.text("Carry-On Tray (%d/2)"%h.data.b.size(),494,116,15,INK,330)
  h.text(_bag_txt(h.data.b),494,144,16,TEAL,340)
  h.box(694,96,264,64,SKY2,10)
  h.text("Pick 2 approved items",826,116,14,INK,244)
  h.text("Leave the large jug at home.",826,140,13,CORAL,244)
  for i in 4:
   var x=20+i*245
   var on=i in h.data.b
   h.box(x,232,225,128,MINT if on else MILK,14)
   _draw_item(h,i,x+112,266)
   button(h,x+12,304,201,46,"Packed!" if on else ITEMS[i],"bag",i,TEAL if on else (CORAL if i==3 else GOLD),15)
  h.text("Tip: %s pairs well with %s!"%[DEST[dst].n,ITEMS[DEST[dst].fav]],345,402,15,INK,620)
  button(h,690,378,288,48,"Clear security","sec",0,TEAL if h.data.b.size()==2 else PAPER,18)
  return
 h.text("FLIGHT CABIN   ·   %s"%DEST[dst].n,330,40,20,MILK,600)
 h.text("Step 2/4: Pick Your Seat",810,40,15,GOLD,300)
 h.poly([Vector2(34,132),Vector2(62,80),Vector2(108,108)],TEAL)
 h.box(46,90,908,136,MILK,58)
 h.box(74,152,852,14,MINT,6)
 for i in 5:
  var wx=160+i*170
  h.oval(wx,128,36,21,SKY)
  h.oval(wx+sin(h.time+i)*10.0,130,14,7,MILK)
 h.text("Flight: 15m   ·   Carry-on: %s"%_bag_txt(h.data.b),500,196,15,INK,760)
 var st=int(h.data.st)
 for i in 3:
  var x=20+i*328
  h.box(x,248,304,116,MINT if st==i else MILK,14)
  h.text(SEATS[i][1],x+152,276,15,TEAL,276)
  button(h,x+22,304,260,48,SEATS[i][0],"seat",i,TEAL if st==i else GOLD,17)
 button(h,20,378,190,48,"Luggage","back_sec",0,PAPER,17)
 h.text("Seat: %s"%(SEATS[st][0] if st>=0 else "Choose one"),450,402,16,INK,420)
 button(h,690,378,290,48,"Take Off  (15m)","fly",0,TEAL if st>=0 else PAPER,18)
func _draw_trip(h,p,cnt):
 if p==3 or p==4:
  var dst=int(h.data.d)
  h.text("%s   ·   %s"%[DEST[dst].n,"EXPLORE" if p==3 or h.data.step<3 else "COZY BREAK"],340,40,20,MILK,620)
  if host:button(h,717,17,247,45,"Walk the grounds","walk",null,GOLD,18)
  else:h.text("Step %d/4"%p,845,40,15,GOLD,200)
  if p==4 and h.data.step<3:return _activity(h,dst)
  _draw_scene(h,dst,20,78,960,186)
  h.box(40,218,920,36,MILK,10)
  var msg="Welcome to %s! Choose how to begin your visit."%DEST[dst].n if p==3 else "After %s, pick a cozy finale to earn your stamp!"%S1[dst][int(h.data.c1)][2]
  h.text(msg,500,236,15,INK,880)
  var opts=S1[dst] if p==3 else S2[dst]
  for i in 3:
   var x=20+i*328
   var o=opts[i]
   h.box(x,278,304,154,MILK,14)
   h.text(o[0],x+152,306,18,INK,276)
   h.text(o[1],x+152,334,14,TEAL,276)
   if p==4 and DEST[dst].fav in h.data.b and (h.data.rd!=h.s.day or h.data.rc<2):
    h.text("+ %s Bonus!"%ITEMS[DEST[dst].fav],x+152,356,13,CORAL,276)
   var bl="Start (10m)" if p==3 else ("Pick ($%d)"%int(o[2]) if int(o[2])>0 else "Pick (Free)")
   button(h,x+22,374,260,48,bl,"s1" if p==3 else "s2",i,GOLD,17)
 elif p==5:
  var dst=int(h.data.d)
  h.text("TRIP COMPLETE   ·   STAMP EARNED!",500,40,21,GOLD,800)
  h.box(60,82,880,280,MILK,18)
  h.box(74,96,852,252,PAPER,12)
  _draw_scene(h,dst,96,114,356,168)
  h.text("Seat %s   ·   %s"%[SEATS[int(h.data.st)][0],_bag_txt(h.data.b)],274,312,14,TEAL,356)
  h.line(476,114,476,332,INK,2)
  _draw_stamp(h,844,158,40,dst,true)
  h.text("POSTCARD MEMORY",625,134,16,TEAL,260)
  h.text(DEST[dst].n,625,172,21,INK,280)
  var photo=h.data.m[0]
  h.text(S1[dst][int(photo[5])][0],690,225,19,NAVY,400)
  h.text(S2[dst][int(photo[6])][0],690,258,18,NAVY,400)
  h.text("Stamps: %d / 3   ·   Trips: %d"%[cnt,int(h.data.tr)],690,308,15,TEAL,400)
  button(h,210,378,250,48,"View Stamp Book","book",0,TEAL,18)
  button(h,540,378,250,48,"Return to Desk","home",0,GOLD,18)
 else:
  h.text("SKY PASSPORT   ·   STAMPS & MEMORIES",350,40,20,MILK,620)
  h.text("Completed Trips: %d"%int(h.data.tr),820,40,15,GOLD,280)
  h.box(20,80,468,284,MILK,16)
  h.text("Destination Stamps",254,110,19,INK,420)
  for i in 3:
   var sx=104+i*150
   _draw_stamp(h,sx,202,44,i,int(h.data.sp[i])==1)
   h.text(DEST[i].tag,sx,268,15,INK,130)
  h.text("All 3 Sky Stamps Collected!" if cnt==3 else "Collect all 3 regional stamps!",254,326,15,TEAL,420)
  h.box(512,80,468,284,MILK,16)
  if h.data.m.is_empty():
   h.text("Your first postcard will appear here.",746,223,19,PLUM,420)
  else:
   var photo=h.data.m[memory]
   var dest=int(photo[1])
   h.text("Day %d   ·   %s"%[photo[0],DEST[dest].n],746,108,19,TEAL,439)
   _draw_scene(h,dest,558,128,376,111)
   h.text("%s   ·   %s"%[S1[dest][int(photo[5])][0],S2[dest][int(photo[6])][0]],746,258,17,INK,432)
   h.text(SEATS[int(photo[2])][0]+"   ·   "+_bag_txt(photo.slice(3,5)),746,284,15,TEAL,428)
   if h.data.m.size()>1:
    button(h,531,305,140,45,"Earlier","page",1,MINT)
    button(h,821,305,140,45,"Later","page",-1,MINT)
   h.text("%d / %d"%[memory+1,h.data.m.size()],746,328,18,INK,125)
  button(h,370,378,260,48,"Back to Sky Desk","home",0,GOLD,18)

func _activity(h,dst):
 var event=int(h.data.c1)
 var stage=int(h.data.step)
 var row=ACTIONS[dst][event]
 h.box(20,80,960,223,MILK,18)
 _draw_scene(h,dst,31,90,938,201)
 h.box(59,106,508,53,NAVY,13)
 h.text("Step %d of 3   ·   "%(stage+1)+row[stage],313,132,21,MILK,483)
 var x=360+stage*130
 if dst==0 and event==1:
  h.box(427,199,147,65,"995a3e",13)
  for j in 9:h.box(432+15*j,203,12,55,"c28253",4)
  h.oval(501,199,73,17,"fbb879")
  h.oval(501,199,66,13,TEAL)
  var handle=382+stage*68
  h.line(handle,240,handle+61,173,"a2553a",8)
  h.oval(handle,236,26,11,GOLD)
  h.oval(handle,232,21,7,SKY)
 elif dst==0 and event==2:
  h.box(385,248,216,19,"996439",8)
  h.box(412,222,84,26,MILK,11)
  h.box(417,216,81,17,SNOW,7)
  h.box(426,216,6,31,GOLD,2)
  if stage>0:
   h.box(540,207,30,42,CORAL,6)
   h.oval(555,207,15,6,MILK)
   h.oval(555,207,11,4,INK)
  if stage==2:
   for i in 4:h.oval(462+20*i,196,14,6,MILK)
 elif dst==0:
  for j in stage+1:
   h.dot(382+j*96,232+6*sin(h.time*3.+j),17,GOLD)
   h.dot(376+j*96,225+6*sin(h.time*3.+j),5,MILK)
   h.oval(390+j*96,214+6*sin(h.time*3.+j),8,4,TEAL)
 elif dst==1 and event==1:
  h.oval(546,243,188,37,"62bbce")
  for j in 3:
   var dx=436+j*89+sin(h.time+j)*9
   var dy=241+sin(j*3.6+h.time)*8
   h.oval(dx,dy+6,25,11,GOLD)
   h.dot(dx+16,dy-7,12,GOLD)
   h.dot(dx+20,dy-10,2.5,INK)
   h.oval(dx+30,dy-4,7,3,CORAL)
   h.oval(dx-5,dy+6,11,5,MILK)
  for i in stage*5:h.dot(467+i*19,243+14*sin(i*2.6),3,"91533b")
 elif dst==1 and event==2:
  h.oval(491,225,100,38,"956344")
  h.oval(491,220,91,34,"d6a065")
  for j in 28:
   var a=TAU*j/28
   var p=Vector2(491+cos(a)*71,220+sin(a)*26)
   h.line(p.x,p.y,p.x+16,p.y+sin(j)*7,GOLD,3)
  for j in 1+stage*2:h.oval(432+j*31,211+cos(j*2.3)*7,17,22,MILK)
  h.box(392,237,198,19,"a16836",9)
 elif dst==1:
  h.oval(x,260,47,10,"24534842")
  for side in [-1,1]:h.box(x+side*20-4,234,8,26,NAVY,3)
  h.oval(x,224,45,26,MILK)
  for j in 5:h.dot(x-28+j*14,208+sin(j*1.45)*4,14,SNOW)
  h.dot(x-39,217,20,PLUM)
  h.dot(x-44,215,4,SNOW)
  h.dot(x-44,216,2,NAVY)
  h.oval(x-49,198,9,5,PLUM)
  if stage>0:h.oval(x+5,199,18,9,CORAL)
  if stage>1:h.oval(x-67,242,16,6,SAGE)
 else:
  for j in 3:
   var xx=360+130*j
   var yy=217+21*j
   h.line(xx,yy,xx,yy-36,INK,4)
   h.poly([Vector2(xx,yy-36),Vector2(xx+22,yy-27),Vector2(xx,yy-19)],TEAL if j<stage else CORAL)
  var px=x-27
  var py=217+21*stage
  if event==2:
   h.oval(px-8,py,13,4,SAGE)
   h.oval(px+12,py+1,13,4,NAVY)
  else:h.line(px-19,py,px+19,py+4,PLUM,4)
  h.line(px,py,px+4,py-27,CORAL,11)
  h.dot(px+6,py-35,10,INK)
  h.box(px+3,py-38,14,5,GOLD,2)
  h.line(px,py-19,px-19,py+3,NAVY,3)
 for j in 3:
  var which=(j+1+dst+event)%3
  var pos=24+j*324
  if which<stage:
   h.box(pos,326,303,72,MINT,12)
   h.text("Done   ·   "+row[which],pos+151,362,17,TEAL,287)
  else:button(h,pos,326,303,72,row[which],"stop",which,GOLD if hint and which==stage else MILK,19)
 h.text("Pick the next action. Progress saves after each step.",500,424,16,NAVY)
func _draw_scene(h,dst,x,y,w,ht):
 h.box(x,y,w,ht,SKY2 if dst==2 else SKY,10)
 if dst==0:
  h.poly([Vector2(x,y+ht*0.62),Vector2(x+w*0.32,y+ht*0.24),Vector2(x+w*0.68,y+ht*0.5),Vector2(x+w,y+ht*0.3),Vector2(x+w,y+ht),Vector2(x,y+ht)],PLUM)
  h.box(x,y+ht*0.58,w,ht*0.42,PAPER,6)
  h.oval(x+w*0.52,y+ht*0.78,w*0.34,ht*0.17,TEAL)
  wave(h,x+w*0.25,y+ht*0.77,w*0.5,h.time*2.2)
  var lx=x+w*0.14+sin(h.time*2.0)*3.0
  h.line(x+w*0.08,y+ht*0.62,x+w*0.08,y+ht*0.24,INK,3)
  h.line(x+w*0.08,y+ht*0.24,lx,y+ht*0.24,INK,2)
  h.dot(lx,y+ht*0.34,7,GOLD)
  for i in 3:
   h.oval(x+w*(0.36+i*0.15),y+ht*0.62-fmod(h.time*12.0+i*17.0,ht*0.28),10,5,MILK)
 elif dst==1:
  h.dot(x+w*0.86,y+ht*0.22,12+sin(h.time*2.0),GOLD)
  h.poly([Vector2(x,y+ht*0.66),Vector2(x+w*0.28,y+ht*0.44),Vector2(x+w*0.62,y+ht*0.6),Vector2(x+w,y+ht*0.48),Vector2(x+w,y+ht),Vector2(x,y+ht)],SAGE)
  h.box(x,y+ht*0.66,w,ht*0.34,MINT,6)
  h.box(x+w*0.14,y+ht*0.4,w*0.2,ht*0.28,CORAL,3)
  h.poly([Vector2(x+w*0.12,y+ht*0.41),Vector2(x+w*0.24,y+ht*0.24),Vector2(x+w*0.36,y+ht*0.41)],NAVY)
  h.box(x+w*0.21,y+ht*0.52,w*0.06,ht*0.16,MILK,2)
  for i in 2:
   var bx=x+w*(0.56+i*0.2)
   var by=y+ht*0.78+sin(h.time*2.5+i*2.0)*2.0
   h.oval(bx,by,14,9,MILK)
   h.dot(bx-13,by-2,5,INK)
 else:
  h.poly([Vector2(x,y+ht*0.64),Vector2(x+w*0.26,y+ht*0.18),Vector2(x+w*0.52,y+ht*0.54),Vector2(x+w*0.74,y+ht*0.22),Vector2(x+w,y+ht*0.62),Vector2(x+w,y+ht),Vector2(x,y+ht)],PLUM)
  h.poly([Vector2(x+w*0.19,y+ht*0.31),Vector2(x+w*0.26,y+ht*0.18),Vector2(x+w*0.34,y+ht*0.3)],SNOW)
  h.box(x,y+ht*0.62,w,ht*0.38,SNOW,6)
  h.line(x+w*0.24,y+ht*0.64,x+w*0.58,y+ht*0.95,SKY,4)
  h.box(x+w*0.72,y+ht*0.5,w*0.16,ht*0.2,PAPER,3)
  h.poly([Vector2(x+w*0.7,y+ht*0.51),Vector2(x+w*0.8,y+ht*0.38),Vector2(x+w*0.9,y+ht*0.51)],NAVY)
  h.box(x+w*0.78,y+ht*0.56,w*0.05,ht*0.08,GOLD,2)
  h.poly([Vector2(x+w*0.1,y+ht*0.72),Vector2(x+w*0.15,y+ht*0.44),Vector2(x+w*0.2,y+ht*0.72)],TEAL)
  for i in 6:
   h.dot(x+w*(0.12+i*0.15),y+10.0+fmod(h.time*20.0+i*27.0,ht-20.0),2.5,MILK)
func _draw_stamp(h,cx,cy,r,i,on):
 if on:
  h.dot(cx,cy,r,DEST[i].c)
  h.dot(cx,cy,r-4,MILK)
  h.dot(cx,cy,r-8,DEST[i].c)
  h.text(DEST[i].tag,cx,cy-3,11 if r<30 else 14,MILK,r*2-10)
  h.text("OK",cx,cy+11,10 if r<30 else 12,GOLD,r*2-10)
 else:
  h.dot(cx,cy,r,PAPER)
  h.dot(cx,cy,r-4,MILK)
  h.text("?",cx,cy,18,PLUM,30)
func _draw_item(h,i,cx,cy):
 if i==0:
  h.box(cx-24,cy-8,48,14,CORAL,6)
  h.box(cx+4,cy+2,14,20,CORAL,4)
  h.line(cx-18,cy-1,cx+18,cy-1,MILK,2)
 elif i==1:
  h.box(cx-22,cy-10,44,28,NAVY,6)
  h.box(cx-12,cy-16,16,8,TEAL,3)
  h.dot(cx,cy+4,9,SKY)
  h.dot(cx,cy+4,5,INK)
 elif i==2:
  h.box(cx-20,cy-12,14,24,NAVY,4)
  h.box(cx-20,cy+4,22,10,TEAL,4)
  h.box(cx+4,cy-10,14,24,NAVY,4)
  h.box(cx+4,cy+6,22,10,TEAL,4)
 else:
  h.box(cx-14,cy-10,28,30,CORAL,8)
  h.box(cx-7,cy-18,14,10,INK,3)
  h.box(cx-9,cy,18,14,GOLD,4)

# All 3-D interactions use the original paid stops and ordered checkpoints.
# The ski courses continue downhill through a separate set of gates.
func checkpoint(h):
 var d=h.data
 var origin=world.approach(d.c1)
 if d.d==2:
  var lanes=[[0,-1.5,.75],[.25,1.5,-1.],[0.,-.75,1.25]]
  return Vector2(origin.x+lanes[d.c1][mini(2,d.step)],[-5.5,-2.75,.5][mini(2,d.step)])
 return origin+[Vector2(-1.5,.25),Vector2(1.75,.25),Vector2.ZERO][mini(2,d.step)]

func draw_walk(h):
 var d=h.data
 var activity=d.p==4 and d.step<3
 var finish=d.p==4 and d.step==3
 var tip="Visit one of three stops   ·   10 min"
 if finish:tip="Pick a last stop for your stamp   ·   10 min"
 if activity:tip="%s    /    Step %d of 3"%[S1[d.d][d.c1][0],d.step+1]
 scenery(h,DEST[d.d].n,tip,"Itinerary")
 if activity:
  var spot=checkpoint(h)
  var near=world.near(spot)
  var id=d.step
  pin(h,spot,str(id+1),"follow",null,true)
  h.box(187,375,496,61,"183947ea",16)
  h.text(ACTIONS[d.d][d.c1][id],435,395,20,MILK,470)
  h.text("Ready to try" if near else "Follow the gold marker   ·   %.1f m"%world.point.distance_to(spot),435,420,16,GOLD,470)
  if near:button(h,697,375,288,60,ACTIONS[d.d][d.c1][id],"stop",id,GOLD,19)
  else:button(h,697,375,288,60,"Go to marker","follow",null,MINT,19)
  return
 var options=S2[d.d] if finish else S1[d.d]
 var first=3 if finish else 0
 var nearby=-1
 for i in 3:
  var k=first+i
  if world.near(world.approach(k)):nearby=i
  pin(h,world.approach(k),str(i+1),"lead",k,world.goal==k)
  aim_button(h,174+i*189,181,"%d   %s"%[i+1,options[i][0]],k)
 if nearby>=0:
  var label="Start   ·   10 min"
  if finish:label="Finish   ·   "+("$2" if options[nearby][2] else "Free")
  button(h,743,377,242,58,label,"s2" if finish else "s1",nearby,GOLD,19)
 else:
  h.box(743,377,242,58,"193c4dd9",15)
  h.text("Tap a stop to walk",864,406,18,MILK,229)
