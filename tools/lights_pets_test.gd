extends "res://tools/lights_family_test.gd"
const Pets=preload("res://scripts/features/lights/pets.gd")
const Hearth=preload("res://scripts/features/lights/hearth.gd")

class Surface extends NullCanvas:
 func draw_texture_rect_region(_a,_b,_c):pass

func fresh():
 sim=Life.new(false)
 check(sim.choose_start("solo"),"solo life")
 h.ui=Surface.new()
 check(Pets.read(sim.s).is_empty(),"no changes to old saves")
 open_page()

func open_page():
 h.open(sim,"pets",Pets)
 h.game.draw(h)
 check(sim.valid(sim.s),"pets page saves")

func press(op,v=null):
 for b in h.game.hot:
  if b[1]==op and b[2]==v:
   check(Rect2(0,0,1000,450).encloses(b[0]),"hitbox fits")
   var c=b[0].get_center()
   tap(c.x,c.y)
   return true
 return check(false,"could not press "+str([op,v]))

func reject(op,v=null):
 var copy=sim.s.duplicate(true)
 check(Pets.act(sim,op,v)=="" and sim.s==copy,"reject "+op)

func repeat_cues(n):
 press("train")
 var cues=h.game.cues
 var before=sim.s.time
 check(cues.size()==3+mini(3,n),"increasing difficulty")
 press("hide")
 press("cue",(cues[0]+1)%3)
 check(h.game.shown and h.game.progress==0 and before==sim.s.time,"safe retries")
 press("hide")
 for i in cues:press("cue",i)
 check(Pets.litter(sim.s).tricks==mini(3,n+1) and sim.s.time==before+20,"learned trick")
 reject("trick")

func cycle(kind,mate):
 var money=sim.s.cash
 var s=sim.s
 press("mate",mate)
 press("pair",mate)
 var p=h.data.nest
 check(p.kind==kind and p.mate==mate and money-s.cash==24,"parent and guest")
 reject("pair",mate)
 reject("name",1)
 reject("place",2)
 reject("trick")
 check(Pets.describe(s).is_empty(),"no early birth")
 if mate:
  press("bed")
  reject("bed")
 day()
 persist()
 reject("name",2)
 day()
 persist()
 sim.s.extensions=JSON.parse_string(JSON.stringify(s.extensions))
 open_page()
 p=h.data.nest
 check(Pets.describe(s).coat==Pets.COATS[mate],"inherited color")
 reject("name",-1)
 reject("name",10)
 reject("bed")
 reject("feed")
 press("pick",mate)
 press("name",mate)
 reject("name",1)
 var before=4 if mate else 1
 check(before==p.bond,"welcome bonus")
 for i in 3:
  reject("place",2)
  press("feed")
  reject("feed")
  if i:press("groom")
  else:
   check(Pets.together(s,3-kind,"groom")=="","different species")
   check(Pets.together(s,kind,"groom")!="","home care counts once")
   h.game.draw(h)
  reject("groom")
  repeat_cues(i)
  check(p.bond==before+(i+1)*11,"favorite care bonus")
  persist()
  day()
  open_page()
 check(Pets.ready(s,p),"grown pet")
 press("view","homes")
 var id=Pets.homes(s)[1]
 var prior=sim.greet(id)
 press("visit",id)
 press("view","")
 check(p==Pets.litter(s) and sim.greet(id)==prior,"keep")
 press("view","homes")
 press("visit",id)
 press("place",id)
 check(Pets.litter(s).is_empty() and h.data.album[0][4]==id and sim.greet(id)==prior+4,"adoptive family")
 reject("place",id)
 check(Pets.current(s)==kind and Pets.describe(s).is_empty(),"adult stays")
 press("view","")
 persist()

func families():
 for kind in [1,2]:
  fresh()
  reject("adopt",-1)
  reject("pair",1)
  press("adopt",kind)
  check(Pets.current(sim.s)==kind,"adopt")
  reject("adopt",kind)
  reject("pair",3)
  sim.s.time=1425
  reject("pair",0)
  day()
  sim.s.cash=15
  reject("pair",0)
  sim.s.cash=850
  for i in 7:cycle(kind,i%3)
  check(h.data.album.size()==6,"bounded history")

func bad_save():
 fresh()
 press("adopt",2)
 press("pair",0)
 var s=sim.s
 var copy=h.data.duplicate(true)
 for k in copy.nest.keys():
  var bad=copy.duplicate(true)
  bad.nest.erase(k)
  check(not Pets.valid(bad,s),"missing "+k)
  for v in [null,[],{},-2,"bad",9999,1.5]:
   bad=copy.duplicate(true)
   bad.nest[k]=v
   check(not Pets.valid(bad,s),"bad "+k)
 for record in [[1,1,1,2,16,1],[1,1,9,0,4,3],[1,1,1,2,5,9],false,null,{}]:
  copy.album=[record]
  check(not Pets.valid(copy,s),"bad adoption")
 day()
 day()
 h.game.draw(h)
 press("name",0)
 var h2=Desk.new()
 h2.open(sim,"hearth",Hearth)
 check(h2.game.world.decor(h2).young.kind==2,"puppy in 3D home")
 check(h2.data.cat==false and Pets.H.dog(s).id==0,"keep dog")
 var t=sim.s.time
 sim.s.time=1430
 for op in Pets.CARE:reject(op)
 sim.s.time=t
 persist()

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 families()
 bad_save()
 print("Pet Families: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
