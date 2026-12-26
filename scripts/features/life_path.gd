extends RefCounted

# The starting story is permanent. Partnership, parenthood and who walks
# beside Alex are independent so later stories can change them separately.
const KEY="life_path"

static func initial(start):
 var family=start=="family"
 return {"start":start,"partner":"unspecified" if family else "single",
         "parent":family,"companion":"ruby" if family else "none","groceries":false}

static func valid(ext):
 if not ext.has(KEY):return true # All pre-0.21 games already have Ruby.
 var p=ext[KEY]
 if not p is Dictionary or p.get("start") not in ["solo","family"]:return false
 if p.get("partner") not in ["single","unspecified","dating"] or not p.get("parent") is bool:return false
 if p.partner=="dating" and (p.start!="solo" or p.parent or p.get("companion")!="none"):return false
 if p.get("companion") not in ["none","ruby"] or not p.get("groceries") is bool:return false
 return p.parent or p.companion!="ruby"

static func read(s):return s.extensions.get(KEY,{})
static func is_solo(s):return read(s).get("start")=="solo"
static func has_child(s):return read(s).get("parent",true)
static func with_ruby(s):return has_child(s) and read(s).get("companion","ruby")=="ruby"
static func first_day(s):return is_solo(s) and s.day==1
static func bought_food(s):return read(s).get("groceries",false)

static func suggestion(sim):
 var s=sim.s
 var work=sim.careers.current()
 if s.shift==0 and sim.careers.blocked()=="":
  if not sim.careers.hired(work):return [0,"Interview with Mia"]
  var job=sim.careers.jobs[work]
  return [sim.KEY.find(job.place),"Last shift · "+job.title]
 if not bought_food(s) and s.cash>=5:return [4,"Buy a roll"]
 return [1,"Rest at home"] if sim.housed() else [3,"Free inn stay"]
