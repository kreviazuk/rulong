extends RefCounted

# Hits are resolved in normalized court space. Distance to the next baseline
# controls both perspective and the height before and after the first bounce.
var score=0
var away=0
var finished=false
var rallies=0
var longest=0
var net=0.
var travel=0.
var wait=.8
var cpu=0.
var player=0.
var start=0.
var target=.42
var speed=.75
var receive=true
var held=false
var from=Vector2.ZERO
var aim=0.
var flash=0.
var reply=0.
var message="First to 5"
var seed_id=1

func setup(seed_value):
 seed_id=seed_value
 serve()

func serve():
 cpu=0.
 player=0.
 start=0.
 travel=0.
 receive=true
 speed=.75
 rallies=0
 held=false
 aim=0.
 target=sin((seed_id%97+score+away+1)*1.39)*.7

func result():return "You %d    /    Rival %d      Longest rally  %d"%[score,away,longest]

func across():
 return lerpf(start,target,travel)

func height():
 if travel<.71:
  var f=travel/.71
  return (1.-f)*46+sin(f*PI)*68.
 return 39.*sin((travel-.71)*6.7)

func width(z):return 194.+z*219.

func project(x,z):return Vector2(500+x*width(z),101+275*z)

func baseline():
 return project(target,1.)

func input(kind,p):
 if kind=="cancel":
  held=false
  return
 if not receive or finished or wait>0:return
 if kind=="down":
  from=p
  held=true
  player=clampf((p.x-500.)/width(1),-1.,1.)
  aim=-.75 if cpu>=0. else .75
 elif held:
  if absf(p.x-from.x)>8:aim=clampf((p.x-from.x)/118.,-.98,.98)
  if kind!="up":return
  held=false
  if travel<.68:
   message="Wait for green"
   flash=.33
   return
  if absf(player-target)>.265:
   message="Move closer!"
   flash=.25
   return
  reply=.24
  rallies+=1
  longest=maxi(longest,rallies)
  start=across()
  travel=0.
  target=aim
  receive=false
  speed=minf(1.35,.84+rallies*.115)
  net=.22

func point(won):
 if won:score+=1
 else:away+=1
 message="Point to you!" if won else "Rival scored"
 wait=.83
 held=false
 if score==5 or away==5:finished=true

func tick(dt):
 net=maxf(0.,net-dt)
 flash=maxf(0.,flash-dt)
 reply=maxf(0.,reply-dt)
 if wait>0:
  wait=maxf(0.,wait-dt)
  if wait==0:serve()
  return
 travel+=dt*speed
 if not receive and travel>.25:
  cpu=move_toward(cpu,target,dt*(1.16+minf(.45,(score+away)*.075)))
 if travel<1.:return
 if receive:return point(false)
 if absf(cpu-target)>.18 or rallies>=8:return point(true)
 start=target
 target=.86*sin((seed_id%131+score+away+rallies)*2.17)
 receive=true
 travel=0.
 speed=minf(1.35,.72+rallies*.11)

func racket(h,x,y,k,side):
 var tx=x+side*17*k
 var ty=y-28*k
 h.line(x,y,tx,ty,"573652",7*k)
 h.oval(tx,ty,19*k,23*k,"fff0af")
 h.oval(tx,ty,15*k,19*k,"40567c")
 for i in range(-2,3):
  h.line(tx+i*5*k,ty-15*k,tx+i*5*k,ty+15*k,"d1e4ee",k)
  h.line(tx-12*k,ty+i*6*k,tx+12*k,ty+i*6*k,"d1e4ee",k)

func draw(h):
 h.box(0,0,1000,450,"75b5a2")
 h.box(0,0,1000,100,"64bbca")
 h.dot(801,65,26,"fff3be")
 for i in 24:
  h.dot(i*44,90+7*sin(i*2.1),35 if i%2 else 25,"44785e" if i%2 else "65a372")
 h.box(0,78,1000,24,"245e58")
 for i in 21:h.box(11+i*50,78,23,4,"a3eacf")
 h.poly([project(-1,0),project(1,0),project(1,1),project(-1,1)],"377e91")
 for x in [-1.,-.8,.8,1.]:
  var a=project(x,0)
  var b=project(x,1)
  h.line(a.x,a.y,b.x,b.y,"e3f5ce",2)
 for z in [0.,.23,.76,1.]:
  var a=project(-1. if z==0 or z==1 else -.8,z)
  h.line(a.x,a.y,1000-a.x,a.y,"fff6dd",3)
 h.line(500,164,500,310,"fff6dd",2)
 h.box(192,209,616,31,"224459aa")
 for i in 45:h.box(192+i*14,209,1,31,"c1dbd598")
 for i in 4:h.box(192,209+i*9,616,1,"c1dbd598")
 h.box(192,206,616,5,"ffedbe",2)
 for x in [188,804]:h.box(x,193,8,53,"27465d",4)
 var npc=project(cpu,0.)
 h.oval(npc.x,npc.y,26,5,"246363")
 h.box(npc.x-13,npc.y-20,26,20,"ee8459",6)
 h.face(3,npc.x,npc.y-31,43)
 racket(h,npc.x+12,npc.y-13,.72,1)
 var q=project(player,1.)
 h.oval(q.x,q.y,49,10,"335d74")
 h.box(q.x-18,q.y-20,36,20,"344f77",10)
 h.face(0,q.x,q.y-42,60)
 racket(h,q.x+23,q.y-6-reply*54,1.,1)
 var z=travel if receive else 1.-travel
 var b=project(across(),z)
 if wait==0:
  h.oval(b.x,b.y,11,4,"16394970")
  h.dot(b.x,b.y-height(),8+z*4,"ffffff")
  h.dot(b.x,b.y-height(),6+z*4,"cbeb38")
 overlay(h)

func overlay(h):
 var q=project(player,1.)
 var ready=travel>=.68 and receive and wait==0
 if receive and wait==0:
  var m=baseline()
  var c="b1ff95" if ready else "ffce7a"
  h.box(m.x-72,367,144,18,c,8)
  h.text("HIT" if ready else "WAIT",m.x,376,14,"174356")
  if held:
   var t=project(aim,0.)
   h.line(q.x,337,t.x,t.y,"ffdfa28c",3)
   h.dot(t.x,t.y,6,"ffbf4c")
 h.box(0,0,1000,43,"19344c")
 h.text("YOU    %d     /     %d    KAI"%[score,away],164,22,21,"fff1ab")
 h.text("FIRST TO 5",500,22,17,"edffff")
 h.text("RALLY    %d"%rallies,856,22,19,"ccf7d4")
 h.box(0,390,1000,60,"19344c")
 h.text("Touch the landing strip. Slide to aim. Release when green, or tap to return.",500,420,19,"fff5de",942)
 if wait>0 or flash>0:
  h.box(344,196,312,51,"18384d",14)
  h.text(message,500,221,25,"ffdf7f")
