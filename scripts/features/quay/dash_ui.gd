extends RefCounted

# Local playfield coordinates. The host draws and handles its own toolbar.
const START=Rect2(373,347,254,75)
const INK="11354a"
const PANEL="10364aea"
const WHITE="fff9e9"
const GOLD="ffcd55"
const MINT="83efd4"
const RED="ff9584"

# The thumb pads give full lock. Sliding towards the centre trims the turn.
static func steer(p:Vector2) -> float:
 var dx=p.x-500.
 return signf(dx)*clampf((absf(dx)-44.)/210.,0.,1.)

static func _panel(h,x,y,w,height,radius=18):
 h.box(x,y+3,w,height,"0a243642",radius)
 h.box(x-1,y-1,w+2,height+2,"fff5d681",radius+1)
 h.box(x,y,w,height,PANEL,radius)

static func _chevron(h,x,y,side,size,ink,weight):
 for s in [-1,1]:
  h.line(x-size*.52*side,y+size*s,x+size*.52*side,y,ink,weight)
 h.dot(x+size*.52*side,y,weight*.5,ink)

static func _flag(h,x,y,color):
 h.line(x-6,y-9,x-6,y+8,WHITE,2.6)
 h.box(x-6,y-9,14,10,color,2)
 h.dot(x-6,y+8,3,color)

static func _ramp(h,x,y):
 for i in [-1,1]:
  for s in [-1,1]:h.line(x+s*8,y+i*4+3,x,y+i*4-2,GOLD,3.8)

static func _boom(h,x,y):
 h.dot(x,y,10,"d84a43")
 for s in [-1,1]:h.line(x-4,y-4*s,x+4,y+4*s,WHITE,2.8)

static func _dock(h,r):
 _panel(h,20,16,290,80)
 # Three rows of checks make a small racing pennant.
 for i in 4:
  for j in 3:
   h.box(42+i*7,34+j*7,7,7,GOLD if (i+j)%2==0 else "36586b")
 h.line(41,34,41,60,WHITE,2.5)
 h.text("Harbor Dash",186,44,29,WHITE,207)
 h.text("%d m   ·   %d gates   ·   3 jumps"%[r.FINISH,r.GATES],165,77,17,MINT,263)
 _panel(h,20,327,314,106)
 h.text("Hold left or right to steer.",177,351,19,WHITE,286)
 h.text("Release to go straight.",177,380,17,MINT,286)
 h.text("Reach the finish in %d s."%r.TIME_LIMIT,177,409,17,GOLD,286)
 _panel(h,666,327,314,106)
 _flag(h,695,351,MINT)
 _ramp(h,695,380)
 _boom(h,695,409)
 h.text("Pass between green flags",835,351,17,WHITE,244)
 h.text("Jump off yellow ramps",835,380,17,WHITE,244)
 h.text("Dodge red barriers",835,409,17,WHITE,244)
 var x=START.position.x
 var y=START.position.y
 h.box(x,y+5,START.size.x,START.size.y,"884614ab",26)
 h.box(x,y,START.size.x,START.size.y,GOLD,26)
 h.box(x+22,y+3,START.size.x-44,3,"fff9d47f",1)
 h.text("Launch",482,383,28,INK)
 _chevron(h,559,384,1,10,INK,4)
 _chevron(h,571,384,1,10,INK,4)

static func _instruments(h,r):
 _panel(h,16,13,216,77)
 var remaining=r.TIME_LIMIT-r.elapsed
 var clock="%.1f s"%r.elapsed
 if remaining<=10.:clock="%.1f s left"%remaining
 h.text("%d m left"%ceili(r.FINISH-r.distance),78,36,19,WHITE,110)
 h.text(clock,175,36,17,RED if remaining<=10. else WHITE,99)
 h.line(35,55,213,55,"517485",4)
 var pos=35.+178.*r.distance/r.FINISH
 h.line(35,55,pos,55,MINT,4)
 h.dot(pos,55,4,GOLD)
 h.text("%d km/h"%roundi(r.speed*3.6),78,73,16,GOLD if r.boost>0. else MINT)
 var status="Boost" if r.boost>0. else "Streak  %d"%r.combo
 if r.hit>0.:status="Impact"
 h.text(status,171,73,15,RED if r.hit>0. else GOLD if r.boost>0. else WHITE)
 _panel(h,768,13,216,77)
 h.text("%d points"%r.score,876,36,22,GOLD,190)
 _flag(h,798,68,MINT)
 h.text("%d / %d"%[r.gates,r.GATES],850,68,18,WHITE)
 _ramp(h,909,68)
 h.text("%d / 3"%r.jumps,950,68,18,WHITE)

# Estimate lateral drift after letting go. Early on, take the safe side
# towards the next gate. Near the barrier, aim for the nearest clear water.
static func cue(r) -> float:
 if r.cursor>=r.COURSE.size():return 0.
 var m=r.COURSE[r.cursor]
 var eta=(m[0]-r.distance)/maxf(1.,r.speed)
 var braking=20. if r.distance-r.lift_at<r.FLIGHT else 49.
 var drift=r.vx*minf(absf(r.vx)/braking*.5,eta)
 var dx=m[1]-r.x-drift
 if m[2]!=r.BOOM:return signf(dx) if absf(dx)>1.35 else 0.
 if absf(dx)>=r.BLOCK+.45:return 0.
 if absf(dx)<.3 or (absf(dx)<r.BLOCK and eta>.7):
  return signf(r.COURSE[r.cursor+1][1]-m[1])
 return -signf(dx)

static func _guide(h,r):
 var name="Finish"
 var color=WHITE
 var side=cue(r)
 var meters=r.FINISH-r.distance
 if r.cursor<r.COURSE.size():
  var m=r.COURSE[r.cursor]
  meters=m[0]-r.distance
  if m[2]==r.BOOM:
   name="Barrier" if side else "Clear"
   color=RED if side else MINT
  else:
   var jump=m[2]==r.WAVE
   color=GOLD if jump else MINT
   name="Ramp" if jump else "Gate"
 # Keep the line of sight to distant flags and the finish gantry clear.
 _panel(h,379,390,242,42,21)
 h.text("%s   ·   %d m"%[name,ceili(meters)],500,411,18,color,174)
 if side!=0.:
  _chevron(h,500+side*96,411,side,8,color,4)
 else:
  for s in [-1,1]:h.dot(500+s*96,411,3.5,MINT)
 if r.elapsed<r.until:
  h.box(768,98,216,34,"9f352ff0" if r.hit>0. else PANEL,17)
  h.text(r.notice,876,115,17,WHITE if r.hit>0. else GOLD,198)

static func _pads(h,r):
 for side in [-1,1]:
  var x=500+392*side
  var amount=maxf(0.,r.steering*side)
  var ink=INK if amount>0. else WHITE
  h.box(x-87,335,174,94,"fff7df88",28)
  h.box(x-85,337,170,90,GOLD if amount>0. else "10364ad4",26)
  _chevron(h,x+side*amount*8,382,side,19,ink,7)
  if amount>0.:h.box(x-49,413,98*amount,4,INK,2)

static func draw(h,r):
 if r.done:
  _panel(h,278,14,444,48)
  var label="Time up" if r.timed_out else "Finish"
  h.text("%s   ·   %.2f s   ·   %d points"%[label,r.elapsed,r.score],500,38,21,GOLD,424)
 elif not r.racing:_dock(h,r)
 else:
  _instruments(h,r)
  _guide(h,r)
  _pads(h,r)
