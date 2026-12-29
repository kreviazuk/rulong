extends RefCounted

# key, title, icon, colour, camera framing in metres. These frames never
# determine the walking target: each label uses its live door or landing.
const REGIONS={
 "town":["中心城区","Town centre","house","247d74",Rect2(0,-94,151,123)],
 "forest":["枫林 · 松溪马厩","Maple Woods","play_forest","418254",Rect2(34,-180,116,107)],
 "shore":["白沙滩与海岛","Beach & islands","play_island","217893",Rect2(-135,-104,146,121)],
 "peak":["云峰与金字塔","Peak & pyramid","play_castle","a36632",Rect2(-199,-240,188,145)],
 "quay":["灯港乐园","Lantern Quay","play_stars","ad4e3a",Rect2(-86,-12,94,76)],
 "shops":["街区与活动","Shops & activities","grocery","87527a",Rect2(20,-91,124,121)],
 "pier":["南港栈桥","South Pier","compass","a65c32",Rect2(7,2,123,58)]}
const HOME={"quay":"quay_map","pier":"harbor_map"}
const SPECIAL={
 "woods":["枫林 · 松溪马厩","Pine Creek Stable"],
 "swim":["游泳区","Swim area"],
 "rov_post":["水下搜寻站","ROV station"]}
var regions={}
var places={}

func _add(key,op,at,name_):
 places[op]={"area":key,"op":op,"at":at,"title":name_}
 regions[key].append(op)

func _route(g,f,guide,key,id):
 var title=guide.NAMES[id]
 var short={1:"Apts",12:"Post",17:"Flower Is.",18:"Lighthouse",19:"Airport",22:"Donki"}.get(id,title)
 _add(key,"route:"+str(id),guide.goal(f.stage.district,id),g.language.display(title))
 places["route:"+str(id)].short=g.language.display(short)

func populate(g,f,guide):
 regions.clear()
 places.clear()
 var d=f.stage.district
 var wild=g.sim.is_solo() and f.integrated and is_instance_valid(d.forest.root)
 var harbor=d.harbor.available(g,f)
 for key in REGIONS:regions[key]=[]
 for id in range(16)+[22,23,24]:_route(g,f,guide,"town",id)
 if wild:
  var lang=0 if g.language.chinese else 1
  _add("forest","woods",d.forest.STABLE,SPECIAL.woods[lang])
  _add("shore","swim",f.stage.swim.SHORE,SPECIAL.swim[lang])
  _add("shore","rov_post",f.patrol.POST,SPECIAL.rov_post[lang])
 for id in range(16,20):_route(g,f,guide,"shore",id)
 for id in [20,21]:_route(g,f,guide,"peak",id)
 if guide.quay(d)!=null:
  for id in range(guide.FIRST_QUAY,guide.FIRST_QUAY+guide.QUAY_COUNT):_route(g,f,guide,"quay",id)
 if harbor:
  for key in d.harbor.doors:
   var group="pier" if key in d.harbor.PIER else "shops"
   _add(group,"walk_to:"+key,d.harbor.doors[key],g.language.display(d.harbor.LABELS[key]))
 for key in REGIONS:
  if regions[key].is_empty():regions.erase(key)

func title(g,key):
 return REGIONS[key][0 if g.language.chinese else 1]

func color(key):
 return Color(REGIONS[key][3])

func command(key):
 return HOME.get(key,"area:"+key)

func region_for(op):
 for key in regions:
  if command(key)==op:return key
 return ""
