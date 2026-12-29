extends RefCounted

# A ride is optional. Follow either side of the fork, clear both fallen
# trees and cross both bridges in order. No countdown or activity scene.
const Terrain=preload("res://scripts/features/wilds/forest_terrain.gd")
const HOME=Terrain.LOOP[0]
const STOPS=[
 [Terrain.LOGS[0],1.3,"东坡倒木","East log"],
 [Terrain.LOOP[3],6.8,"东山弯","East bend"],
 [Terrain.LOOP[5],6.8,"北岭","North ridge"],
 [Vector2(Terrain.RIVER,Terrain.BRIDGES[1]),2.3,"北桥","North bridge"],
 [Terrain.LOGS[1],1.3,"西坡倒木","West log"],
 [Terrain.LOOP[9],6.8,"溪谷","Creek valley"],
 [Terrain.LOOP[11],6.8,"南坡","South bend"],
 [Vector2(Terrain.RIVER,Terrain.BRIDGES[0]),2.3,"南桥","South bridge"]]
const FINISH="I rode the Maple Woods loop across both bridges."
var count=0
var direction=0
var elapsed=0.
var best=0.
var complete=0.

func reset():
 count=0
 direction=0
 elapsed=0.
 complete=0.

func _index():
 return STOPS.size()-1-count if direction<0 else count

func update(g,wood,p,dt):
 if not wood.riding:
  if direction!=0 or complete>0.:reset()
  return
 if complete>0.:
  complete-=dt
  if complete<=0.:reset()
  return
 if direction==0:
  if p.distance_to(HOME)<3.1:direction=2
  return
 if direction==2:
  if absf(p.y-HOME.y)<4. and absf(p.x-HOME.x)>3.2:direction=signi(roundi(p.x-HOME.x))
  return
 elapsed+=dt
 if count<STOPS.size():
  var stop=STOPS[_index()]
  if p.distance_to(stop[0])>stop[1]:return
  if stop[0] in Terrain.LOGS and (wood.jump_height<.44 or absf(p.x-stop[0].x)>.49):return
  count+=1
  return
 if p.distance_to(HOME)>3.1:return
 complete=4.
 if best==0. or elapsed<best:best=elapsed
 if FINISH not in g.s.today:g.venues.passport.settle(g,"trails",FINISH)

func hud(g,f,wood):
 var zh=g.language.chinese
 var label="枫林 · 自由骑行" if zh else "Maple Woods · Free ride"
 var point=null
 var warn=false
 if complete>0.:
  label=("环线 %.1f 秒   本次最快 %.1f 秒" if zh else "Lap %.1f s   Session best %.1f s")%[elapsed,best]
 elif direction==2:
  label="左右任选一条路，绕林一圈" if zh else "Follow either fork for a lap"
 elif direction!=0:
  var stop=[HOME,3.1,"马厩岔口","Trailhead"] if count==STOPS.size() else STOPS[_index()]
  point=stop[0]
  var gap=point.distance_to(f.point)
  warn=point in Terrain.LOGS and gap<4.35 and wood.jump_height==0. and wood.speed>=wood.TAKEOFF_SPEED
  var name=("起跳" if zh else "Jump") if warn else stop[2 if zh else 3]
  label="%d/%d   %s  %d m"%[count,STOPS.size(),name,roundi(gap)]
 elif f.point.distance_to(HOME)<12.:
  point=HOME
  label="沿路到岔口，可绕林骑行" if zh else "Ride to the fork for a lap"
 if complete<=0.:label+="    %.1f m/s"%wood.speed
 var width=minf(356.,g.view.x-2.*(g.margin+148.))
 var left=(g.view.x-width)*.5
 g.card(g.rect(left,16,width,42),Color("99402ae8") if warn else Color("163f36e8"),19,1)
 var offset=0.
 if point!=null and point.distance_to(f.point)>.1:
  var dir=f.point.direction_to(point).rotated(f.stage.angle)
  var a=g.origin+Vector2(left+23,37)
  var side=dir.orthogonal()*6.
  g.ui.draw_colored_polygon(PackedVector2Array([a+dir*10.,a-dir*7.-side,a-dir*4.,a-dir*7.+side]),g.GOLD)
  offset=14.
 g.raw_txt(label,g.view.x*.5+offset,36,16,g.WHITE,1,width-24.-offset*2.)
