extends "res://scripts/features/lights/metro_hall.gd"

# Only the underground cinema has a foyer. The original ticket remains the
# sole payment record, including when the app closes on the way to a seat.
var party=[]
var targets=[]
var aisle=0.
var seated=false
var walking=false
var row=0
var col=0
var film=""
var partner=Vector2(-5.01,-2.14)
var partner_goals=[]

func crew_count():return 0

func prepare(h,g):
 row=int(h.game.seat)/6
 col=int(h.game.seat)%6
 film=h.game.FILMS[h.game.film][0]
 if h.game.guest:party=[h.game.guest]
 start(h,g)
 if party:
  people.append(rig._new_actor(hall,{"key":"guest","id":party[0],"age":27},[]))
 cam.set_orthogonal(5.75,.05,42.)
 cam.position=Vector3(0,9.04,12.77)
 cam.look_at(Vector3(0,1.33,.11))
 cam.environment.ambient_light_color=Color("efd5ef")
 cam.environment.ambient_light_energy=.33
 point=Vector2(-5.01,-3.23)
 aisle=2.63-row*1.97
 targets=[Vector2(-5.01,aisle),Vector2((col-2.5)*1.28,aisle),Vector2((col-2.5)*1.28,aisle-.53)]
 if party:partner_goals=[targets[0],targets[1]+Vector2(1.28,0),targets[2]+Vector2(1.28,0)]
 step(0.,0.)

func build(p):
 p.b(0,-.16,0,18,.32,11,"46365e")
 p.b(0,2.1,-3.86,18,4.2,.18,"2b213f")
 for i in 41:
  var x=(i-20)*.39
  p.oval(x,2.28,-3.73,.265,3.,.314,"812748" if i%2 else "9f3451")
  p.oval(x,2.51,-3.35,.058,.058,.058,GOLD)
 p.b(0,2.01,-3.35,6.73,.81,.25,NAVY)
 sign_text(film,0,2.,-3.2,4.19,WHITE)
 for j in 3:
  var z=2.1-j*1.97
  for i in 6:
   var x=(i-2.5)*1.28
   var booked=j==row and (i==col or (party and i==col+1))
   var color="e39b33" if booked else ("b24550" if j%2==0 else "872f58")
   p.b(x,.22,z,.95,.414,.82,NAVY)
   p.oval(x,.471,z,.537,.147,.484,color)
   p.oval(x,.906,z-.342,.544,.694,.166,color)
   p.oval(x,1.336,z-.243,.403,.176,.107,"ffd484" if booked else "ef7463")
   for k in [-1,1]:p.b(x+k*.591,.463,z,.123,.521,.83,NAVY)
   if booked:p.oval(x,.055,z+.727,.264,.036,.153,GOLD)
  for side in [-1,1]:
   p.b(side*4.21,.022,z,.087,.024,1.57,GOLD)
   sign_text(["A","B","C"][j],side*4.04,.75,z,.263,WHITE)
 for side in [-1,1]:
  p.b(side*6.36,1.8,0,.61,3.73,10,NAVY)
  for j in 6:p.oval(side*5.97,.82,j*1.28-3.1,.2,.3,.21,"ffbd68")

func build_train(_p):pass

func step(t,dt):
 if targets.is_empty() and partner_goals.is_empty() and not seated:return
 var old=point
 var old_partner=partner
 if walking and partner_goals:
  partner=partner.move_toward(partner_goals.front(),dt*4.25)
  if partner==partner_goals.front():partner_goals.pop_front()
 if walking and not targets.is_empty():
  point=point.move_toward(targets.front(),dt*4.25)
  if point==targets.front():
   targets.pop_front()
 if walking:seated=targets.is_empty() and partner_goals.is_empty()
 rig.animation.clock=t
 for i in 1+people.size():
  var person=hero if i==0 else people[0]
  var pos=point if i==0 else partner
  var previous=old if i==0 else old_partner
  var sitting=targets.is_empty() if i==0 else partner_goals.is_empty()
  var pose="sit" if sitting else ("walk" if previous!=pos else "idle")
  if sitting:person.yaw=PI
  rig._move(person,{"x":pos.x*.5+4.,"y":pos.y*.5+2.5,"target":-1,"pose":pose},{},1,dt)
  if sitting:person.actor.body.position.y+=.376
