extends "res://scripts/features/quay/pier_art.gd"

const Pier=preload("res://scripts/features/quay/pier_art.gd")
const Booths=preload("res://scripts/features/quay/booth_art.gd")
const Wheel=preload("res://scripts/features/quay/wheel_exterior.gd")
var wheel=Wheel.new()
var hub:Vector2
var doors=[]

func build(s,q):
 hub=q.WHEEL
 doors=q.GOALS
 Pier.new().build(s,q)
 Booths.new().build(s,q)
 wheel.build(s,q)
 _garlands(s)
 _plant(s)

func _garlands(s):
 # Frame the view down the centre walk. No cables across the sight line
 # from the north bridge to the star in the hub.
 var runs=[
  [Vector2(-67.7,21.7),Vector2(-57.95,20.9),Vector2(-57.95,33.6),Vector2(-57.95,41.5)],
  [Vector2(-50.05,41.5),Vector2(-50.05,33.6),Vector2(-50.05,20.9),Vector2(-38.6,21.1),Vector2(-26.6,20.3)],
  [Vector2(-67.7,33.6),Vector2(-57.95,33.6)],
  [Vector2(-50.05,33.6),Vector2(-39.43,33.6)]]
 var posts={}
 var lines=_group(s,"QuayFestoon",hub)
 for run in runs:
  for i in run.size():
   var p=run[i]
   posts[p]=true
   if i>0:_festoon(run[i-1]-hub,p-hub)
 _finish(s,lines,[35.,56.,79.][s.quality],true)
 for p in posts:
  var post=_group(s,"GarlandPost",p)
  _disk(Vector3.UP*2.475,.084,4.95,INK)
  for part in [[.1,.302,.2,INK],[.335,.226,.361,SEA],[.57,.248,.11,BRASS],
     [4.64,.155,.125,BRASS],[4.83,.128,.25,SEA],[5.038,.062,.28,BRASS]]:
   _disk(Vector3.UP*part[0],part[1],part[2],part[3])
  _ball(Vector3.UP*5.165,Vector3.ONE*.223,GLOW)
  _finish(s,post,[44.,67.,88.][s.quality])
  s.obstacles.append([p,.54*.54])
  s.trees.append([post,p])
  if absf(p.x-hub.x)<5. and p.y<38.:
   s.bulb(post.position+Vector3.UP*3.17,"ffb769",6.94,5.35)

func _festoon(a,b):
 var count=ceili(a.distance_to(b)/.83)
 var prev=Vector3(a.x,4.81,a.y)
 for i in range(1,count+1):
  var t=float(i)/count
  var p=a.lerp(b,t)
  var end=Vector3(p.x,4.81-2.04*t*(1.-t),p.y)
  _rod(prev,end,.025,INK)
  prev=end
  if i==count:break
  if i%3==0 and (absf(a.x-b.x)<1. or absf(t-.5)>.108):
   _lantern(end-Vector3.UP*.223,GLOW if i%2 else ROSE,.79)
  else:
   _disk(end-Vector3.UP*.069,.041,.139,INK)
   _ball(end-Vector3.UP*.195,Vector3(.138,.189,.138),GLOW)

func _plant(s):
 # Keep the broad crowns outside both approaches and the viewing axis.
 for row in [[-68.3,26.6,1.19],[-66.95,38.1,1.31],[-67.45,46.1,.95],[-47.2,47.26,.78],
    [-40.99,18.85,1.12],[-30.43,18.6,1.03],[-20.36,26.,1.37],[-20.54,38.75,1.1],
    [-24.8,46.7,.91],[-37.8,47.1,1.03]]:
  var p=Vector2(row[0],row[1])
  var at=Vector3(p.x,.15,p.y)
  var tree=s.model("tree_a",at,p.y,row[2],3)
  s.model("coastal_bush",at+Vector3.UP*.19,p.x,1.23,3)
  var foot=at-Vector3(hub.x,.15,hub.y)
  for part in [[.078,.55,.144,INK],[.193,.614,.117,WOOD],[.284,.637,.075,BRASS]]:
   _disk(foot+Vector3.UP*part[0],part[1],part[2],part[3])
  # Stage.model already registers the trees north of z=20.
  if p.y>=20.:
   s.obstacles.append([p,.69*.69])
   s.trees.append([tree,p,(at+Vector3.UP*3.12*row[2])*s.CANOPY_SPACE,pow(2.02*row[2],2.)])
 _finish(s,_group(s,"QuayPlanters",hub),[40.,59.,76.][s.quality],true)

func frame(center,seconds,angle,lens):
 var dist=hub.distance_squared_to(center)
 var cutoff=wheel.range_end+10.
 if dist>cutoff*cutoff:return 0.
 # At the far bank, sample absolute time at 12 Hz. Returning to the park
 # picks up the correct phase even after an indoor activity.
 if seconds!=wheel.last_turn and (dist<3600. or seconds-wheel.last_turn>=1./12. or seconds<wheel.last_turn):
  wheel.turn(seconds)
 if center.y<0. or center.x> -15.:return 0.
 var approach=1.-smoothstep(4.,17.,absf(center.x-hub.x))
 approach*=smoothstep(1.,14.,center.y)*smoothstep(4.,12.,hub.y-center.y)
 approach*=smoothstep(.44,.985,-cos(angle))
 var lift=approach*1.87
 for i in doors.size():
  var near=1.-smoothstep(2.,6.5,center.distance_to(doors[i]))
  lift=maxf(lift,near*(1.23 if i==7 else .89))
 return lift*smoothstep(3.3,6.82,lens)
