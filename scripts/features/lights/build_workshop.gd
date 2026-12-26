extends RefCounted

const Studio=preload("res://scripts/features/lights/build_studio.gd")
const Rooms=preload("res://scripts/features/lights/build_rooms.gd")
const P=Rooms.P
const Art=preload("res://scripts/features/lights/build_art.gd")
const TIPS=["Drag a box. Doors are added automatically.","Drag across a wall to expand a room.","Remove partitions within the outline.","Return the entire selection to lawn."]
const BORDERS=["Open","Hedge","Railing"]
const FINISH=["Timber","Brick","Glass","Lit glass"]
const FIRST=Rect2(710,10,89,46)
const CENTER=Rect2(804,10,89,46)
const SECOND=Rect2(898,10,89,46)
const EXIT=Rect2(16,400,135,45)
const UNDO=Rect2(161,400,110,45)
const DISCARD=Rect2(710,390,117,48)
const APPLY=Rect2(838,390,149,48)
var spec=Rooms.new()
var start=-1
var end=-1
var draft={}
var studio

func clear(b):
 if studio:studio.clear(b)
 draft={}
 start=-1
 end=-1
 b.painting=false

func preview(h,b):
 if start<0:return
 var hearth=h.s.extensions.lights.get("hearth",{})
 draft=spec.propose(b.plan.cells,b.level,start,end,hearth)

func commit(h,b):
 if draft.is_empty():return h.toast("Drag across the floor to draw an outline")
 if draft.issue!="":return h.toast(draft.issue)
 var delta=draft.changed
 for i in delta:b.plan.cells[i]=draft.rows[i%54]
 b.commit(h,delta)
 var name=Rooms.YARDS[spec.garden] if spec.yard else Rooms.MODES[spec.kind]
 clear(b)
 h.toast(name+" saved. Tap Tile tools to customize each piece.")

func option(i):
 return Rect2(710+i%2*143,66+i/2*53,134,46)

func choose(i):
 if spec.yard:
  if i<8:spec.garden=i
  elif i==8:spec.surface=8+(spec.surface-7)%4
  else:spec.fence=(spec.fence+1)%3
 elif i<4:spec.kind=i
 elif spec.kind==Rooms.CLEAR:return
 elif i==4:spec.room=(spec.room+1)%Rooms.FLOORS.size()
 elif i==5 and spec.kind!=Rooms.JOIN:spec.finish=(spec.finish+1)%4
 elif i==6 and spec.kind!=Rooms.JOIN:spec.side=(spec.side+1)%4
 elif i==7:spec.fit=(spec.fit+1)%3

func input(h,b,event,p):
 if not b.painting and event=="down" and CENTER.has_point(p):
  if not studio:
   clear(b)
   studio=Studio.new()
  return
 if studio:
  if not b.painting and event=="down" and (EXIT.has_point(p) or FIRST.has_point(p) or SECOND.has_point(p)):
   clear(b)
   studio=null
  else:
   studio.input(h,b,self,event,p)
   return
 var cell=Art.cell(p)
 if b.painting:
  if event=="cancel" or (event=="up" and cell<0):
   clear(b)
   return
  if cell>=0 and end!=cell:
   end=cell
   preview(h,b)
  if event=="up":b.painting=false
  return
 if event!="down":return
 if EXIT.has_point(p):
  clear(b)
  b.workshop=null
 elif UNDO.has_point(p):
  if not draft.is_empty():clear(b)
  else:b.undo(h)
 elif DISCARD.has_point(p):
  if draft.is_empty():b.workshop=null
  else:clear(b)
 elif APPLY.has_point(p):commit(h,b)
 elif cell>=0:
  start=cell
  end=cell
  b.painting=true
  preview(h,b)
 elif FIRST.has_point(p) or SECOND.has_point(p):
  spec.yard=SECOND.has_point(p)
  preview(h,b)
 else:
  for i in (10 if spec.yard else 8):
   if option(i).has_point(p):
    choose(i)
    preview(h,b)
    return

func button(h,r,label,bg,fg,size=17):
 h.btn(r.position.x,r.position.y,r.size.x,r.size.y,label,bg,fg,size)

func swatch(h,b,i,label,shade):
 var r=option(i)
 button(h,r,"",b.MINT,b.INK)
 var p=r.get_center()
 h.box(p.x-57,p.y-11,22,22,shade,6)
 h.text(label,p.x+8,p.y,16,b.INK,75)
 h.text("→",p.x+53,p.y,15,b.TEAL)

func draw(h,b):
 for i in 3:
  var on=i==(1 if studio else (2 if spec.yard else 0))
  button(h,[FIRST,CENTER,SECOND][i],["Rooms","Studio","Yard"][i],b.TEAL if on else b.MINT,b.CREAM if on else b.INK,18)
 if studio:
  studio.draw(h,b,self)
  return
 if spec.yard:
  for i in 8:
   var r=option(i)
   var on=spec.garden==i
   button(h,r,"",b.GOLD if on else b.PALE,b.INK)
   var c=r.get_center()
   h.dot(c.x-43,c.y,18,Art.SURFACE[spec.surface])
   if i==6:
    for j in 3:h.oval(c.x-49+6*j,c.y+9-j*8,8,5,"fff3d2")
   elif i in [1,2,7]:
    h.oval(c.x-43,c.y,16,10,"388fa3")
    h.oval(c.x-43,c.y-2,14,8,"74dadd")
    h.dot(c.x-46,c.y-1,4,"fff8de" if i==7 else "ed8357")
    if i==7:
     for j in 3:h.dot(c.x-43,c.y-4-j*4,2,"fff9d0")
   elif i==0:Art.tree(h,c.x-43,c.y+4,.6)
   elif i==4:
    for j in 5:
     var v=Vector2.from_angle(j*TAU/5)*8.
     h.dot(c.x-43+v.x,c.y+v.y,6,"f97867")
    h.dot(c.x-43,c.y,6,"ffe6a1")
   elif i==3:h.ui.draw_texture_rect(preload("res://assets/cupcake.svg"),Rect2(c.x-58,c.y-15,30,30),false)
   else:
    h.oval(c.x-43,c.y+5,8,7,b.INK)
    for j in 3:h.dot(c.x-51+j*8,c.y-4-(j%2)*4,3,b.INK)
   h.text(Rooms.YARDS[i],c.x+18,c.y,16,b.INK,85)
  swatch(h,b,8,P.TILES[spec.surface],Art.SURFACE[spec.surface])
  swatch(h,b,9,BORDERS[spec.fence],["fffef0","5a9956","ac714a"][spec.fence])
 else:
  for i in 4:
   button(h,option(i),Rooms.MODES[i],b.GOLD if i==spec.kind else b.PALE,b.INK)
  if spec.kind!=Rooms.CLEAR:
   var material=Rooms.FLOORS[spec.room]
   swatch(h,b,4,P.TILES[material],Art.SURFACE[material])
   if spec.kind!=Rooms.JOIN:
    swatch(h,b,5,FINISH[spec.finish],Art.EDGE_COL[Rooms.TRIM[spec.finish]])
    var direction=("Join " if spec.kind==Rooms.EXTEND else "Door ")+Rooms.SIDES[spec.side]
    button(h,option(6),direction+" →",b.MINT,b.INK,15)
   button(h,option(7),Rooms.FILL[spec.fit]+" →",b.MINT,b.INK,16)
  h.box(710,281,277,42,b.INK,13)
  h.text(TIPS[spec.kind],848,302,16,b.CREAM,260)
 var label="Tap or drag to preview"
 var info="Choose a style, then drag across the grid."
 var active=false
 if not draft.is_empty():
  active=draft.issue==""
  label="Replaces %d items   ·   Adds %d"%[draft.removed,draft.placed]
  info="%d × %d    ·    %d tiles    ·    %d new doors"%[draft.rect.size.x,draft.rect.size.y,draft.rect.get_area(),draft.doors]
  if not active:label=draft.issue
  var r=draft.rect
  var x=Art.X+r.position.x*Art.W
  var y=Art.Y+r.position.y*Art.H
  var w=r.size.x*Art.W
  var ht=r.size.y*Art.H
  var tint="fff093" if active else "f27259"
  for sign_y in [0,1]:h.line(x,y+sign_y*ht,x+w,y+sign_y*ht,tint,4)
  for sign_x in [0,1]:h.line(x+sign_x*w,y,x+sign_x*w,y+ht,tint,4)
  for dx in [0,w]:
   for dy in [0,ht]:
    h.dot(x+dx,y+dy,6,tint)
    h.dot(x+dx,y+dy,3,b.INK)
 h.text(label,848,357,18,b.INK if active or draft.is_empty() else "b24436",271)
 button(h,DISCARD,"Done" if draft.is_empty() else "Cancel",b.PALE,b.INK)
 button(h,APPLY,"Apply",b.GOLD if active else "d6e4da",b.INK,19)
 button(h,EXIT,"Tile tools",b.CREAM,b.INK)
 button(h,UNDO,"Undo",b.PALE if b.edits.is_empty() and draft.is_empty() else b.MINT,b.INK)
 h.box(282,400,400,45,b.INK,14)
 h.text(info,482,422,17,b.CREAM,383)
