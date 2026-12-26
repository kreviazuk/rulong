extends RefCounted

# A session lives only in the editor. Until Apply the floor and its
# fittings are a copy, including during a drag or a rejected layout.
const Rooms=preload("res://scripts/features/lights/build_rooms.gd")
const Art=preload("res://scripts/features/lights/build_art.gd")
const P=Rooms.P
const WALLS=[1,7,3,6,2,0,4,5]
const TRIM=[1,7,3,6,4,5]
const FINISH=["Timber","Brick","Glass","Lit glass","Hedge","Railing"]
const LABELS=["Timber","Brick","Window","Lit glass","Door","Erase","Hedge","Railing"]
const GRID=Rect2(Art.X,Art.Y,9*Art.W,6*Art.H)
const CONNECT=Rect2(392,400,290,45)
const REDO=Rect2(281,400,101,45)
const LEFT=Rect2(710,121,134,43)
const RIGHT=Rect2(853,121,134,43)
const TURN=Rect2(710,271,277,46)
const FIELDS=["quality","turns","locks"]
var mode=0
var wall=0
var surface=10
var trim=1
var walls_only=false
var clone=false
var pick=-1
var past=[]
var future=[]
var initial={}
var current={}
var drawing={}
var origin=Vector2.ZERO
var point=Vector2i.ZERO
var started=false
var source=-1
var area=[]
var edges=[]
var previous=-1
var error=""
var inaccessible=[]
var suggested={}
var openings=0

func clear(b):
 b.painting=false
 pick=-1
 past.clear()
 future.clear()
 initial={}
 current={}
 drawing={}
 suggested={}
 openings=0
 reset_marks()

func reset_marks():
 area=[]
 edges=[]
 error=""
 inaccessible=[]
 previous=-1

static func fittings(h):
 var room=h.s.extensions.lights.get("hearth",{})
 var data={}
 for f in FIELDS:data[f]=room.get(f,{}).duplicate()
 return data

func prepare(h,b):
 if not current.is_empty():return
 var i=b.level*54
 initial={"rows":b.plan.cells.slice(i,i+54,1,true),"decor":fittings(h)}
 current=initial

func updated(data):
 return not data.is_empty() and data!=initial

func show_preview(h,b,w,data):
 var hearth=h.s.extensions.lights.get("hearth",{})
 var rows=data.rows
 var level=b.level
 var base=54*level
 inaccessible=[]
 error=Rooms.safe(rows,level,hearth)
 var reach=Rooms.access(rows)
 if reach.size()<54:
  for i in Rooms.access(initial.rows):
   if not reach.has(i):inaccessible.append(i)
  if error=="" and not inaccessible.is_empty():error="Add a door to reconnect the floor."
 # Queued actions can belong to someone on another floor. Test paths
 # from the stairs with each person's own keys, including access to items.
 if error=="":
  for who in hearth.get("actors",{}):
   var private_paths={}
   for job in hearth.actors[who].queue:
    var cell=int(job[0])-base
    if cell<0 or cell>=54 or job[2]!="":continue
    if private_paths.is_empty():private_paths=Rooms.access(rows,hearth.locks,base,who)
    if not private_paths.has(cell):
     error="A queued action needs a path."
     break
 var changed={}
 for i in 54:
  var key=str(base+i)
  if rows[i]!=initial.rows[i] or FIELDS.any(func(f):return data.decor[f].get(key)!=initial.decor[f].get(key)):
   changed[base+i]=b.plan.cells[base+i]
 w.draft={"rows":rows,"issue":error,"changed":changed} if not changed.is_empty() else {}
 suggest_doors(b,hearth,data)

# Offer a reversible repair only in this session's new partitions. A
# bigger project may need several doors. Never cut a pre-existing wall.
func suggest_doors(b,hearth,data):
 openings=0
 suggested={}
 if b.painting or inaccessible.is_empty():return
 var candidates=[]
 var base=54*b.level
 for i in 54:
  if data.decor.locks.has(str(base+i)):continue
  for dir in [1,2]:
   var j=Rooms.neighbor(i,dir)
   if j<0 or data.rows[i][1]!=0 or data.rows[j][1]!=0:continue
   if Rooms.P.closed(initial.rows[i],initial.rows[j],i,j):continue
   if not Rooms.P.closed(data.rows[i],data.rows[j],i,j):continue
   candidates.append([0,i,dir])
 if candidates.is_empty():return
 var proposal=data.duplicate(true)
 var n=Rooms.open_routes(proposal.rows,candidates)
 if not n or Rooms.safe(proposal.rows,b.level,hearth)!="":return
 var reach=Rooms.access(proposal.rows)
 if inaccessible.any(func(i):return not reach.has(i)):return
 suggested=proposal
 openings=n

func save_step(h,b,w,data):
 if data!=current:
  past.append(current)
  if past.size()>32:past.pop_front()
  future.clear()
  current=data
 show_preview(h,b,w,current)

func step(h,b,w,undo):
 reset_marks()
 pick=-1
 var stack=past if undo else future
 if stack.is_empty():
  if undo and not updated(current):
   clear(b)
   b.undo(h)
  return
 if undo:future.append(current)
 else:past.append(current)
 current=stack.pop_back()
 show_preview(h,b,w,current)

func apply(h,b,w):
 if not updated(current):return h.toast("Make a change to the floor first")
 show_preview(h,b,w,current)
 if error!="":return h.toast(error)
 var changes=w.draft.changed
 if changes.is_empty():return
 var hearth=h.s.extensions.lights.get("hearth",{})
 for i in changes:b.plan.cells[i]=current.rows[i%54]
 if hearth.is_empty() and not current.decor.turns.is_empty():
  hearth=h.sim.Lights.Hearth.initial(h.s)
  h.s.extensions.lights.hearth=hearth
 if not hearth.is_empty():
  for field in FIELDS:hearth[field]=current.decor[field]
 b.commit(h,changes,initial.decor)
 w.clear(b)
 h.toast("Renovation saved. Undo restores the whole floor.")

static func grid(p):
 return Vector2((p.x-Art.X)/Art.W,(p.y-Art.Y)/Art.H)

# Address all four outside edges as well as the two shared inside edges.
static func segment(a,b):
 var x=mini(a.x,b.x)
 var y=mini(a.y,b.y)
 if a.x==b.x:return [y*9+mini(x,8),3 if x==9 else 1]
 return [mini(y,5)*9+x,0 if y==6 else 2]

static func nodes(p):
 var v=grid(p)
 var a=Vector2i(v.round()).clamp(Vector2i.ZERO,Vector2i(9,6))
 var x=clampi(floori(v.x),0,8)
 var y=clampi(floori(v.y),0,5)
 if absf(a.y-v.y)<=absf(a.x-v.x):return [Vector2i(x,a.y),Vector2i(x+1,a.y)]
 return [Vector2i(a.x,y),Vector2i(a.x,y+1)]

static func finish_at(rows,i,d):
 var j=Rooms.neighbor(i,d)
 var row=rows[maxi(i,j)]
 if j<0 and d in [0,3]:return 0 if row.size()==4 else int(row[5 if d==0 else 4])
 return int(row[2+d%2])

func paint_edge(h,b,a,z):
 var material=WALLS[wall]
 var info=segment(a,z)
 var i=info[0]
 var d=info[1]
 var j=Rooms.neighbor(i,d)
 if material==2 and j<0:
  error="Place a door between two tiles."
  return
 var key=str(b.level*54+maxi(i,j))
 if drawing.decor.locks.has(key) and drawing.rows[maxi(i,j)][1] not in [1,29]:
  error="Unlock this door in Home Life first."
  return
 if finish_at(drawing.rows,i,d)==material:return
 Rooms.edge(drawing.rows,i,d,material)
 edges.append([a,z])

func draw_line(h,b,p):
 var v=grid(p)
 var target=Vector2i(v.round()).clamp(Vector2i.ZERO,Vector2i(9,6))
 if not started:
  # A tap chooses the nearest edge. Longer gestures interpolate every
  # segment, even if the screen reports just start and end positions.
  if p.distance_to(origin)<13.:
   drawing=current.duplicate(true)
   edges.clear()
   var tap=nodes(p)
   paint_edge(h,b,tap[0],tap[1])
   return
  started=true
  drawing=current.duplicate(true)
  edges.clear()
  var f=grid(origin)
  var delta=v-f
  if absf(delta.x)>absf(delta.y):
   point.x=clampi(floori(f.x) if delta.x>0 else ceili(f.x),0,9)
  else:
   point.y=clampi(floori(f.y) if delta.y>0 else ceili(f.y),0,6)
 if target==point:return
 while point!=target:
  var delta=target-point
  var next=point+Vector2i(signi(delta.x),0) if absi(delta.x)>=absi(delta.y) else point+Vector2i(0,signi(delta.y))
  paint_edge(h,b,point,next)
  point=next

# Doors split rooms for finishes while allowing people to walk through.
static func inside(rows,id):
 var found={id:true}
 var work=[id]
 while not work.is_empty():
  var i=work.pop_back()
  for d in 4:
   var j=Rooms.neighbor(i,d)
   if j<0 or found.has(j) or finish_at(rows,i,d)!=0:continue
   found[j]=true
   work.append(j)
 return found.keys()

func fill(cell):
 if previous==cell:return
 previous=cell
 area=inside(current.rows,cell)
 drawing=current.duplicate(true)
 for i in area:
  if walls_only:
   for dir in 4:
    var old=finish_at(drawing.rows,i,dir)
    if old in [1,4,5,7]:Rooms.edge(drawing.rows,i,dir,TRIM[trim])
  else:drawing.rows[i][0]=surface

func occupied(h,b,i):
 var abs_id=b.level*54+i
 if current.decor.locks.has(str(abs_id)):return "Unlock this spot in Home Life first."
 for r in h.s.extensions.lights.get("hearth",{}).get("actors",{}).values():
  if r.cell==abs_id:return "Move the person first."
  for job in r.queue:
   if job[0]==abs_id:return "A family member has plans here."
 return ""

func relocate(h,b,id):
 drawing=current.duplicate(true)
 area=[source]
 if source==id:return
 if id==P.ENTRY:
  error="Keep the stairs clear."
  return
 if clone and current.rows[id][1]!=0:
  error="Copy to an empty tile."
  return
 for target in [source,id]:
  if clone and target==source:continue
  error=occupied(h,b,target)
  if error!="":return
 area.append(id)
 drawing.rows[id][1]=current.rows[source][1]
 if not clone:drawing.rows[source][1]=current.rows[id][1]
 var from=str(54*b.level+source)
 var to=str(54*b.level+id)
 for f in ["quality","turns"]:
  var origin_meta=current.decor[f]
  var new_meta=drawing.decor[f]
  new_meta.erase(to)
  if origin_meta.has(from) and (not clone or f=="turns"):new_meta[to]=origin_meta[from]
  if not clone:
   new_meta.erase(from)
   if origin_meta.has(to):new_meta[from]=origin_meta[to]

func rotate(h,b,w):
 if pick<0:return h.toast("Select a piece first")
 var why=occupied(h,b,pick)
 if why!="":return h.toast(why)
 var next=current.duplicate(true)
 var key=str(b.level*54+pick)
 var angle=(int(next.decor.turns.get(key,0))+1)%4
 if angle:next.decor.turns[key]=angle
 else:next.decor.turns.erase(key)
 save_step(h,b,w,next)

func gesture(h,b,w,event,p):
 var id=Art.cell(p)
 var within=GRID.grow(6).has_point(p) if mode==0 else id>=0
 if event=="down":
  if not within:return
  prepare(h,b)
  reset_marks()
  origin=p
  started=false
  point=Vector2i(grid(p).round()).clamp(Vector2i.ZERO,Vector2i(9,6))
  if mode==2:
   source=pick if pick>=0 else id
   if current.rows[source][1]==0:return h.toast("Pick a piece of furniture to move")
  drawing=current.duplicate(true)
  b.painting=true
 if not b.painting:return
 if event=="cancel" or (not within and event=="up"):
  reset_marks()
  drawing={}
  show_preview(h,b,w,current)
  b.painting=false
  return
 if not within:return
 error=""
 match mode:
  0:draw_line(h,b,p)
  1:fill(id)
  2:relocate(h,b,id)
 var refusal=error
 if event=="up":
  b.painting=false
  if refusal!="" and drawing==current:h.toast(refusal)
  if mode==2:pick=id if refusal=="" else -1
  save_step(h,b,w,drawing)
  drawing={}
 else:
  show_preview(h,b,w,drawing)
  if refusal!="":error=refusal

static func section(i):
 return Rect2(710+i*94,66,89,45)

static func edge_button(i):
 return Rect2(710+i%2*143,122+i/2*52,134,43)

static func floor_button(i):
 return Rect2(710+i%3*94,172+i/3*38,89,34)

static func trim_button(i):
 return Rect2(710+i%2*143,173+i/2*50,134,43)

func input(h,b,w,event,p):
 if b.painting or event!="down" or GRID.grow(6).has_point(p):
  gesture(h,b,w,event,p)
  return
 if CONNECT.has_point(p) and openings>0:
  reset_marks()
  save_step(h,b,w,suggested)
  return
 if w.UNDO.has_point(p):return step(h,b,w,true)
 if REDO.has_point(p):return step(h,b,w,false)
 if w.APPLY.has_point(p):return apply(h,b,w)
 if w.DISCARD.has_point(p):
  if not updated(current):
   w.spec.yard=false
   w.studio=null
  w.clear(b)
  return
 for i in 3:
  if section(i).has_point(p):
   mode=i
   pick=-1
   area=[]
   edges=[]
   return
 if mode==0:
  for j in 8:
   if edge_button(j).has_point(p):wall=j
 elif mode==1:
  if LEFT.has_point(p):walls_only=false
  elif RIGHT.has_point(p):walls_only=true
  elif walls_only:
   for i in 6:
    if trim_button(i).has_point(p):trim=i
  else:
   for i in 12:
    if floor_button(i).has_point(p):surface=i
 else:
  if LEFT.has_point(p):clone=false
  elif RIGHT.has_point(p):clone=true
  elif TURN.has_point(p):rotate(h,b,w)

static func screen(p):
 return Vector2(Art.X+Art.W*p.x,Art.Y+Art.H*p.y)

func highlight(h,b):
 var color="fff18e" if error=="" else "ff8766"
 for i in area:
  var p=Art.pos(i)
  h.box(p.x-34,p.y-25,68,50,"fff4a12b",3)
  for dir in 4:
   if Rooms.neighbor(i,dir) in area:continue
   var x=i%9
   var y=i/9
   var a=screen(Vector2i(x+int(dir==3),y+int(dir==0)))
   var end=a+(Vector2(Art.W,0) if dir%2==0 else Vector2(0,Art.H))
   h.line(a.x,a.y,end.x,end.y,color,3)
 for edge in edges:
  var a=screen(edge[0])
  var z=screen(edge[1])
  h.line(a.x,a.y,z.x,z.y,color,3.)
  for v in [a,z]:
   h.dot(v.x,v.y,5,color)
   h.dot(v.x,v.y,2,b.INK)
 for i in inaccessible:
  var v=Art.pos(i)
  h.box(v.x-34,v.y-24,68,48,"b338294c",5)
  h.dot(v.x,v.y,9,"b33829")
  h.text("!",v.x,v.y,16,b.CREAM)
 if mode==2 and pick>=0 and not b.painting:
  var p=Art.pos(pick)
  var dir=Vector2.DOWN.rotated(PI*.5*int(current.decor.turns.get(str(pick+b.level*54),0)))
  var v=p+dir*20
  var side=dir.orthogonal()*7
  h.dot(v.x,v.y,12,b.TEAL)
  h.poly([v+dir*8,v-dir*5+side,v-dir*5-side],b.CREAM)

func draw(h,b,w):
 highlight(h,b)
 var info=""
 for i in 3:
  w.button(h,section(i),["Draw","Fill","Move"][i],b.GOLD if mode==i else b.PALE,b.INK,17)
 if mode==0:
  for i in 8:
   var r=edge_button(i)
   var c=r.get_center()
   var id=WALLS[i]
   var on=wall==i
   w.button(h,r,"",b.TEAL if on else b.PALE,b.INK)
   h.box(c.x-57,c.y-11,26,22,Art.EDGE_COL[id] if id else "b75035",4)
   if id in [3,6]:h.box(c.x-53,c.y-8,18,16,b.GOLD if id==6 else Art.AZURE,3)
   if id==2:h.dot(c.x-38,c.y,3,b.GOLD)
   if id==0:h.text("×",c.x-44,c.y,20,b.CREAM)
   h.text(LABELS[i],c.x+15,c.y,17,b.CREAM if on else b.INK,89)
  info="Drag along edges. Tap for one section."
 elif mode==1:
  w.button(h,LEFT,"Floor",b.MINT if walls_only else b.TEAL,b.INK if walls_only else b.CREAM)
  w.button(h,RIGHT,"Walls",b.TEAL if walls_only else b.MINT,b.CREAM if walls_only else b.INK)
  for i in (6 if walls_only else 12):
   var r=trim_button(i) if walls_only else floor_button(i)
   var x=r.position.x
   var c=r.get_center()
   var on=i==(trim if walls_only else surface)
   w.button(h,r,"",b.GOLD if on else b.PALE,b.INK)
   h.box(x+5,c.y-9,16,18,Art.EDGE_COL[TRIM[i]] if walls_only else Art.SURFACE[i],4)
   h.text(FINISH[i] if walls_only else P.TILES[i],c.x+9,c.y,16 if walls_only else 15,b.INK,r.size.x-29)
  info="Keeps doors and windows." if walls_only else "Doors and walls stop the fill."
 else:
  w.button(h,LEFT,"Move / swap",b.MINT if clone else b.TEAL,b.INK if clone else b.CREAM)
  w.button(h,RIGHT,"Copy",b.TEAL if clone else b.MINT,b.CREAM if clone else b.INK)
  h.box(710,174,277,87,b.PALE,14)
  var selected=pick>=0
  var obj=int(current.rows[pick][1]) if selected else 2
  Art.thing(h,obj,754,216)
  h.text(P.STUFF[obj] if selected else "Select an item",880,201,18,b.INK,185)
  h.text("Tap again to place" if selected else "Tap or drag",880,234,16,b.TEAL,183)
  w.button(h,TURN,"Rotate 90 degrees",b.MINT if selected else b.PALE,b.INK)
  info="Copies start without upgrades." if clone else "Upgrades move with furniture."
 var changed=0 if w.draft.is_empty() else w.draft.changed.size()
 var caption="Preview  ·  %d changed tiles"%changed if changed else ["Draw a wall or add a door","Tap inside a room","Choose an item on the plan"][mode]
 h.box(710,330,277,49,b.INK if error=="" else "a84031",12)
 h.text(caption if error=="" else error,848,354,17,b.CREAM,262)
 w.button(h,w.DISCARD,"Cancel" if changed else "Rooms",b.PALE,b.INK)
 w.button(h,w.APPLY,"Apply",b.GOLD if changed and error=="" else "d6e4da",b.INK,19)
 w.button(h,w.EXIT,"Tile tools",b.CREAM,b.INK)
 w.button(h,w.UNDO,"Undo",b.MINT if not past.is_empty() or not b.edits.is_empty() else b.PALE,b.INK)
 w.button(h,REDO,"Redo",b.MINT if not future.is_empty() else b.PALE,b.INK)
 if openings:
  w.button(h,CONNECT,"Add %d door%s to reconnect"%[openings,"s" if openings!=1 else ""],b.GOLD,b.INK)
 else:
  h.box(392,400,290,45,b.INK,12)
  h.text(info,537,422,16,b.CREAM,276)
