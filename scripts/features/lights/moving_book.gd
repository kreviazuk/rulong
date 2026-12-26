extends RefCounted

const V=preload("res://scripts/features/lights/visit_book.gd")
const R=V.Residents
const N=R.Num
const KEY="moving"
const LIMIT=12
const RATE=[18,27,34,41]
const REASONS=["I want to walk to work.","I miss the sound of waves.","I need a quiet place to write.","I want to grow my own food."]
const BENEFITS=["Near the shops","A view of the bay","A quiet study","A sunny garden"]
const SETTLED=["I can pick up breakfast on my way to work.","I watched the fishing boats come in today.","I've finished the first chapter already.","Come over when the tomatoes are ripe!"]
# Each van has a different fixed load. Cargo indices store the upper left
# cell and one rotation bit. The three suggested positions always fit.
const LOADS=[[0,4,6],[12,1,9],[9,2,12],[8,0,6],[15,4,0],[1,6,12]]
const CARGO=["Sofa","Wardrobe","Desk"]
const SHAPE=[Vector2i(3,1),Vector2i(2,2),Vector2i(2,1)]

static func read(s):return s.get("extensions",{}).get("lights",{}).get(KEY,{})
static func person(s,id):return R.world(s).people[R.IDS.find(int(id))]

static func dims(i,code):
 var a=SHAPE[i]
 return a if code<12 else Vector2i(a.y,a.x)

static func footprint(i,code):
 if code<0:return []
 var size=dims(i,code)
 var x=int(code)%4
 var y=int(code)%12/4
 if x+size.x>4 or y+size.y>3:return []
 var cells=[]
 for row in size.y:
  for col in size.x:cells.append((row+y)*4+x+col)
 return cells

static func spaces(layout):
 var cells=[]
 for i in 3:cells.append_array(footprint(i,LOADS[layout][i]))
 return cells

static func fits(layout,loadout):
 var free=spaces(layout)
 for i in 3:
  if loadout[i]==-1:continue
  var cells=footprint(i,loadout[i])
  if cells.is_empty():return false
  for n in cells:
   if n not in free:return false
   free.erase(n)
 return true

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=3 or not N.integer(d.get("day"),1,s.day) or not d.get("log") is Array or d.log.size()>LIMIT:return false
 var street=R.world(s)
 var town=s.get("extensions",{}).get("lights",{}).get("stories",{})
 if not street is Dictionary or street.is_empty() or not town is Dictionary or town.is_empty():return false
 var recent=int(d.day)
 for row in d.log:
  if not row is Array or row.size()!=6 or not N.integer(row[0],1,recent):return false
  if not V.D._adult(row[1]) or not N.integer(row[2],0,3) or not N.integer(row[3],0,3) or row[2]==row[3]:return false
  if not row[5] is bool or not N.integer(row[4],0,100) or row[4]!=RATE[row[3]]-10*int(row[5]):return false
  recent=int(row[0])
 var o=d.get("offer")
 if not o is Dictionary:return false
 if o.is_empty():return true
 if o.size()!=7 or not V.D._adult(o.get("who")) or not N.integer(o.get("van"),0,LOADS.size()-1):return false
 if not N.integer(o.get("home"),0,3) or not N.integer(o.get("want"),0,3) or not N.integer(o.get("other"),0,3):return false
 if o.home in [o.want,o.other] or o.want==o.other or not N.integer(o.get("pick"),-1,1):return false
 if not o.get("items") is Array or o.items.size()!=3:return false
 for cell in o.items:
  if not N.integer(cell,-1,23) or (o.pick==-1 and cell!=-1):return false
 return fits(o.van,o.items)

static func available(sim,id):
 var s=sim.s
 if R.protected(s,id) or id==V.N.family(s).get("who") or V._out(s,id):return false
 if id==V.visitor(s) or id==sim.Lights.Calls.active(s):return false
 var pair=R.pos(R.world(s),id)
 if pair>=0 and pair<18 and R.world(s).links[pair/2].phase>=2:return false
 var fair=s.extensions.lights.get("commons",{})
 if fair.get("end",-1)==0 and fair.team.any(func(n):return n==id):return false
 return true

static func notice(s):
 if not R.active(s):return ""
 var o=read(s).get("offer",{})
 return "Packing" if o.get("pick",-1)>=0 else ("New listing" if not o.is_empty() else "")

static func propose(sim,d):
 var s=sim.s
 var start=R.number(s,int(s.day)*89+173)%R.IDS.size()
 for i in R.IDS.size():
  var id=R.IDS[(start+i)%R.IDS.size()]
  if not available(sim,id):continue
  if d.log.any(func(r):return r[1]==id and s.day-r[0]<6):continue
  var resident=person(s,id)
  var options=[]
  for k in 4:
   if k!=resident.home and RATE[k]+8<=resident.money:options.append(k)
  if options.size()<2:continue
  var goal=sim.Lights.Town.person(sim.Lights.Town.read(s),id).goal
  var want=[3,1,2,0,3,2,1,0][goal]
  var seed_value=R.number(s,int(s.day)*43+id*7)
  if want not in options:want=options[seed_value%options.size()]
  options.erase(want)
  d.offer={"who":id,"home":int(resident.home),"want":want,"other":options[0],"pick":-1,
   "van":seed_value%LOADS.size(),"items":[-1,-1,-1]}
  R.bulletin(sim,sim.PEOPLE[id]+" is looking for a new home.")
  break

static func target(o):return int(o.other if o.pick==1 else o.want)

# The resident pays the moving company. Helping is voluntary and never
# spends the player's cash. Recheck every reservation at the handover.
static func settle(sim,d,helped):
 var s=sim.s
 var o=d.offer
 if o.is_empty() or not R.active(s) or not available(sim,o.who):return false
 if helped and (d.day!=s.day or o.pick<0 or o.items.any(func(n):return n<0) or s.time+35>1439):return false
 var id=int(o.who)
 var home=target(o)
 var r=person(s,id)
 var price=RATE[home]-10*int(helped)
 if r.home!=o.home or r.money<price+8:return false
 r.money-=price
 r.home=home
 d.log.push_front([int(s.day),id,int(o.home),home,price,helped])
 if d.log.size()>LIMIT:d.log.pop_back()
 d.offer={}
 var title=sim.PEOPLE[id]+" moved to "+R.HOMES[home]
 R.bulletin(sim,title)
 sim.Lights.Town.note(sim,sim.Lights.Town.read(s),id,title)
 if helped:
  var points=6 if o.pick==0 else 4
  V._change(sim,id,points,points)
  V._record(sim,id,"Moving day",SETTLED[home])
  sim.Lights.Bonds.visited(sim,id,"help","We unpacked at "+R.HOMES[home]+".")
  V.Daily.benefit(sim,{"social":16,"fun":12},"sport",3)
  sim.event(title)
  sim.advance(35)
 sim.dirty=true
 return true

static func overnight(sim):
 var s=sim.s
 var d=read(s)
 if d.is_empty() or d.day>=s.day or not R.active(s):return
 if not d.offer.is_empty() and not settle(sim,d,false):
  R.bulletin(sim,sim.PEOPLE[d.offer.who]+" decided to stay put for now.")
 d.offer={}
 d.day=int(s.day)
 propose(sim,d)
 sim.dirty=true

static func resume(sim):
 var d=read(sim.s)
 if d.is_empty():return
 d.day=int(sim.s.day)
 if d.offer.is_empty() and (d.log.is_empty() or d.log.front()[0]!=d.day):propose(sim,d)

static func begin(sim):
 sim.Lights.Town.open(sim)
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 if d.is_empty():
  d.merge({"day":int(sim.s.day),"log":[],"offer":{}})
  if R.active(sim.s):propose(sim,d)
 else:overnight(sim)
 return d
