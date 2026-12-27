extends RefCounted

const Words = preload("words.tres")
const Plates = preload("plates.gd")
const INK = "213e3d"
const PINE = "153c3c"
const MINT = "d9ede0"
const PAPER = "fff8e6"
const SAND = "eee1c4"
const TEAL = "1c6c61"
const BRASS = "d8a95e"
const GOLD = "ffcd65"
const ROSE = "a43f2d"
const MODELS = ["Stegosaurus","Triceratops"]
const PARTS = ["Skull","Neck","Ribs","Hips","Front legs","Hind legs","Tail","Plates","Horns"]
const SHAPES = [
 "Look for the eye socket.", "Short links behind the skull.", "Arches around the chest.",
 "A broad bridge at the back.", "The pair nearest the head.", "The pair below the hips.",
 "A long chain with a thin tip.", "Tall blades along the back.", "Tips above eyes and nose."
]
const STEPS = ["Dig","Sort","Assemble","Exhibit"]
const PHASES = ["dig","sort","build","show"]
const ACTIONS = ["brush","tap","pick"]
const CATEGORIES = ["Head","Trunk","Limbs"]
const DIG = ["Sweep or brush twice.","Brush once more.","Tap the hard crust.",
 "Brush off the dust.","Lift the clean fossil.","Find another mound."]
const NOTICES = {
 "stage":"Try another action.", "save":"Save failed. No progress changed.",
 "done":"Already done.", "brush":"Brush off the dust.", "tap":"Tap the hard crust.",
 "pick":"Lift the clean fossil.", "category":"Try a different body region.",
 "slot":"That joint belongs to a different piece.", "turn":"Wrong angle. Turn the fossil upright.",
 "empty":"Nothing to undo.", "incomplete":"Fit all eight pieces first.", "correct":"Good eye!",
 "wrong":"Try again. Check the shape.", "snap":"A perfect fit!", "miss":"Drop closer to a joint."
}

var _zh := false
var _plates = Plates.new()

static func entrance(zh:bool) -> String:
 return Words.label("Fossil Lab",zh)

func _t(en):
 return Words.label(en,_zh)

# Draw once, without Desk's automatic translation of the English exhibit text.
func _line(h, s, x, y, width, px=17, color=INK):
 var font = h.FONT
 var w = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w>width:
  px=maxi(11,floori(px*width/w))
  w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var p = Vector2(x-w*.5,y+(font.get_ascent(px)-font.get_descent(px))*.5)
 h.ui.draw_string(font,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

func _button(h,a,id,x,y,w,height,label,bg=MINT,symbol="",px=17):
 var down = a.pressed==id
 a.hot[id]=Rect2(x,y,w,height)
 var color = PAPER if bg in [TEAL,PINE,ROSE] else INK
 if down: y+=2
 else: h.box(x,y+2,w,height,"102a3045",12)
 h.box(x,y,w,height,bg,12)
 h.box(x+6,y+2,w-12,2,"ffffff45",1)
 var offset = 0
 if symbol!="":
  if label!="": offset=34
  _plates.draw(h,Vector2(x+(24 if offset else w*.5),y+height*.5),.78,symbol,color,bg)
 if label!="":
  _line(h,label,x+(w+offset)*.5,y+height*.5,w-offset-14,px,color)

func _header(h,a):
 var x=a.field.position.x
 var end=a.field.end.x
 h.box(x,-50,a.field.size.x,50,PINE)
 h.box(x,-2,a.field.size.x,2,BRASS)
 _button(h,a,"exit",x+10,-46,108,39,"← "+_t("Gallery"),PAPER)
 _plates.draw(h,Vector2(x+148,-26),.98,"spiral",GOLD,PINE)
 _line(h,entrance(_zh),x+226,-26,119,20,PAPER)
 var step=PHASES.find(a.book.phase)
 var span=(a.field.size.x-620.)/4.
 for i in 4:
  var u=x+295+i*span
  if i==step: h.box(u,-42,span,32,"305955",12)
  var col=GOLD if i==step else ("b2ded0" if i<step else "9cb5a9")
  h.dot(u+12,-26,4,col)
  _line(h,_t(STEPS[i]),u+span*.5+7,-26,span-22,15,col)
 _button(h,a,"switch",end-312,-46,122,39,_t("Swap exhibit"),GOLD)
 _button(h,a,"hint",end-183,-46,90,39,_t("Hide hint" if a.hint else "Hint"),GOLD if a.hint else MINT)
 _button(h,a,"lang",end-86,-46,76,39,"English" if _zh else Words.label("Chinese",true),PAPER, "",16)

func _even_row(h,a,x,y):
 var w=(a.area.size.x-18.)/8.
 for i in 8:
  var id=i+a.book.model if i==7 else i
  var u=x+9+w*i
  var fitted=a.book.slots&(1<<i)
  var bg=TEAL if fitted else (GOLD if i==a.selected else PAPER)
  _button(h,a,"part:"+str(i),u+2,y,w-4,52,"",bg)
  var base=y+(2 if a.pressed=="part:"+str(i) else 0)
  var color=PAPER if fitted else INK
  _plates.draw(h,Vector2(u+w*.5,base+15),.71,"check" if fitted else PARTS[id],color,bg)
  _line(h,PARTS[id],u+w*.5,base+38,w-13,14,color)

func _guide(a):
 var b=a.book
 match b.phase:
  "kit": return "Use Swap exhibit to work on the other dinosaur." if a.hint else "Choose a dinosaur and take the tools."
  "dig": return "Brush twice, tap, brush again, then lift." if a.hint else "Sweep across a mound or tap it with a tool."
  "sort": return "Choose a fossil, then its body region."
  "build":
   if b.slots==255: return "Tap a piece to detach it." if a.hint else "All eight pieces are in place."
   if a.selected>=0 and b.turns[a.selected]!=0: return "Turn the piece first, then drag it onto the joint."
   return "Tap a joint or drag the piece onto it."
  "show": return "Drag to orbit. Pinch or scroll to zoom."
 return ""

func _footer(h,a):
 var x=a.area.position.x
 var y=a.field.end.y-72
 var w=a.area.size.x
 h.box(x,a.area.end.y,w,a.field.end.y-a.area.end.y,PINE)
 h.box(x,a.area.end.y,w,2,BRASS)
 if a.book.phase=="build": _even_row(h,a,x,a.area.end.y+8)
 var notice=NOTICES.has(a.message)
 var available=w
 if a.book.phase!="kit":
  _button(h,a,"reset",x+w-100,y+14,88,44,_t("Reset"),SAND)
  available-=100
  if a.book.can_undo():
   _button(h,a,"undo",x+w-214,y+14,106,44,_t("Undo"),MINT,"undo")
   available-=114
 var color=PAPER
 if notice: color="a0edce" if a.message in ["correct","snap"] else "ffd28b"
 _line(h,_t(NOTICES[a.message] if notice else _guide(a)),x+available*.5,y+36,available-25,18,color)

func _count(a):
 var b=a.book
 if b.phase=="dig": return b.depth.count(5)
 var mask=a.found if b.phase=="show" else (b.sorted_mask if b.phase=="sort" else b.slots)
 var count=0
 for i in 8:
  if mask&(1<<i): count+=1
 return count

func _heading(h,a,x):
 var model=MODELS[a.book.model]
 var phase=a.book.phase
 h.box(x-122,0,244,a.field.end.y,"79523c")
 h.box(x-119,0,238,a.field.end.y,BRASS)
 h.box(x-117,0,234,a.field.end.y,SAND)
 h.box(x-112,6,224,a.field.end.y-12,PAPER,11)
 for dx in [-101,101]:
  for y in [17,a.field.end.y-17]:
   h.dot(x+dx,y,3,BRASS)
   h.dot(x+dx-1,y-1,1,PAPER)
 var text=model+"  ·  "+_t(model) if _zh else model
 _line(h,text,x,33,195,21)
 h.line(x-92,54,x+92,54,BRASS,1.)
 if phase in ["kit","show"]:
  var trait_line="Plates along the back." if a.book.model==0 else "Three horns and a frill."
  _line(h,_t(trait_line),x,73,201,15,TEAL)
 if phase!="kit":
  var count=_count(a)
  var y=97 if phase=="show" else 72
  for i in 8:
   h.box(x-92+i*19,y-3,15,7,TEAL if i<count else SAND,3)
  _line(h,"%d / 8"%count,x+76,y,48,15,TEAL)

func _illustration(h,x,y,symbol,scale=1.):
 var r=37.*scale
 h.dot(x,y,r+3,SAND)
 h.dot(x,y,r,"f7ebcf")
 for i in 24:
  var n=Vector2.from_angle(i*PI/12)
  h.ui.draw_line(Vector2(x,y)+n*(r+2),Vector2(x,y)+n*(r-1),h.ink(BRASS),1.1,true)
 _plates.draw(h,Vector2(x,y),scale*1.38,symbol,TEAL,"f7ebcf")

func _kit(h,a,x,end):
 var y=63+(end-168)*.34
 _illustration(h,x,y,"Plates" if a.book.model==0 else "Horns",clampf((end-200)/220.,1.,1.7))
 for i in 3:
  var v=y+(end-95-y)*.5+31*i
  h.dot(x-85,v,10,TEAL)
  _line(h,str(i+1),x-85,v,18,14,PAPER)
  _line(h,_t(["Find eight pieces.","Sort by body region.","Mount the skeleton."][i]),x+14,v,168,16)
 _line(h,_t("Drag to see the model."),x,end-104,200,15,TEAL)
 _button(h,a,"kit",x-96,end-77,192,52,_t("Take the tools"),GOLD)

func _selected(h,a,x,y,id):
 var piece=id+a.book.model if id==7 else id
 var en=PARTS[piece]
 if a.book.phase=="show" and a.target>=0: en="Find the "+en.to_lower()+"."
 _line(h,en,x,y,202,21)
 if a.hint:
  _line(h,Words.label(PARTS[piece],true)+"  ·  "+Words.label(SHAPES[piece],true),x,y+28,204,15,TEAL)
 else: _line(h,_t(SHAPES[piece]),x,y+28,204,15,TEAL)

func _work(h,a,x,end):
 var dig=a.book.phase=="dig"
 var piece=a.selected
 var depth=a.book.depth[piece] if piece>=0 else 0
 var bottom=end-190
 var y=90+(bottom-90)*.29
 var icon="brush"
 if dig:
  icon="check" if depth==5 else a.book.TOOL[depth]
 elif piece>=0: icon=PARTS[piece+a.book.model if piece==7 else piece]
 _illustration(h,x,y,icon,clampf((bottom-90)/177.,.91,1.55))
 if dig:
  _line(h,_t("Excavation tray"),x,bottom-62,202,19)
  _line(h,_t(DIG[depth]),x,bottom-33,198,16,TEAL)
 else:
  _selected(h,a,x,bottom-62,piece)
 for i in 3:
  var id=ACTIONS[i] if dig else "cat:"+str(i)
  var label=["Brush","Tap","Lift"][i] if dig else CATEGORIES[i]
  var bg=GOLD if dig and id==a.tool else MINT
  _button(h,a,id,x-96,bottom+i*56,192,48,_t(label),bg,id if dig else label,18)

func _build(h,a,x,end):
 var b=a.book
 var y=90+(end-255)*.36
 if a.selected<0:
  _illustration(h,x,y,"check",1.4)
  _line(h,_t("Ready to exhibit"),x,end-165,204,20,TEAL)
  _button(h,a,"tag",x-96,end-84,192,54,_t("Pin the label"),GOLD)
  return
 var turn=b.turns[a.selected]
 var piece=a.selected+b.model if a.selected==7 else a.selected
 _illustration(h,x,y,PARTS[piece],clampf((end-220)/200.,1.,1.7))
 _selected(h,a,x,end-219,a.selected)
 h.box(x-72,end-157,144,37,MINT if turn==0 else SAND,12)
 _line(h,_t("Upright") if turn==0 else "%d°"%(90*turn),x,end-139,130,20,TEAL if turn==0 else INK)
 _line(h,_t("Tap the empty joint." if turn==0 else "Turn the piece upright."),x,end-98,199,15)
 for i in 2:
  var id="left" if i==0 else "right"
  _button(h,a,id,x-99+i*102,end-72,96,47,_t("Left" if i==0 else "Right"),MINT,id,15)

func _show(h,a,x,end):
 var picked=a.target if a.target>=0 else a.selected
 if a.target<0 and a.message=="correct": picked=-1
 var symbol="check" if picked<0 else PARTS[picked+a.book.model if picked==7 else picked]
 _illustration(h,x,105+(end-310)*.39,symbol,clampf((end-260)/205.,.9,1.7))
 if picked>=0: _selected(h,a,x,end-224,picked)
 else: _line(h,_t("Every part found!"),x,end-215,204,18,TEAL)
 _line(h,_t("Tap a bone to see its name." if a.target<0 else "Tap it on the skeleton."),x,end-153,202,15)
 h.line(x-92,end-132,x+92,end-132,BRASS,1)
 _line(h,"← "+_t("Reconstruction"),x-32,end-106,140,15,TEAL)
 h.box(x+45,end-119,55,26,SAND,10)
 _line(h,str(roundi(a.zoom*100))+"%",x+72,end-106,51,15,INK)
 for i in 4:
  var id=["left","right","minus","plus"][i]
  _button(h,a,id,x-99+i*51,end-75,46,48,"",MINT,id)

func _ring(h,p,r,color):
 h.ui.draw_arc(p,r,0.,TAU,48,h.ink("213e3d93"),4,true)
 h.ui.draw_arc(p,r,0.,TAU,48,h.ink(color),2,true)

func _marks(h,a):
 var b=a.book
 var pulse=sin(a.elapsed*4.)
 for i in 8:
  var key=("slot:" if b.phase=="build" else "part:")+str(i)
  if not a.hot.has(key): continue
  var p=a.hot[key].get_center()
  if not a.area.grow(-10).has_point(p): continue
  match b.phase:
   "dig":
    if b.depth[i]==5: continue
    if i==a.selected:
     _ring(h,p,35.+pulse*2.,GOLD)
    else:
     var mark=p-Vector2(0,29)
     h.dot(mark.x,mark.y,6,PINE)
     h.dot(mark.x,mark.y,3,MINT if b.depth[i]==4 else GOLD)
   "build":
    if b.slots&(1<<i): continue
    var show=a.hint and i==a.selected
    if show: _ring(h,p,16.+pulse*2.,GOLD)
    _ring(h,p,8.,GOLD if show else PAPER)
    h.dot(p.x,p.y,3,PINE)
   "show":
    if a.hint and a.target==i: _ring(h,p,18.+pulse*2.,GOLD)
    elif i==a.selected: _ring(h,p,11.,MINT)
 if b.phase=="build" and a.drag!=Vector2(-1,-1) and a.selected>=0:
  h.dot(a.drag.x,a.drag.y,22,GOLD)
  var piece=int(a.pressed.get_slice(":",1)) if a.pressed.begins_with("part:") else a.selected
  _plates.draw(h,a.drag,1.,PARTS[piece+b.model if piece==7 else piece],INK,GOLD)

func _dialog(h,a):
 var center=a.field.get_center()
 var x=center.x
 var y=center.y
 h.ui.draw_rect(a.field,h.ink("102728c4"))
 h.box(x-221,y-100,442,200,PAPER,21)
 _line(h,_t("Exhibit data damaged" if a.blocked else "Start this exhibit over?"),x,y-54,409,23)
 _line(h,_t("The original record has been kept." if a.blocked else "Only this dinosaur will lose its progress."),x,y-10,408,17)
 a.hot.clear()
 if a.blocked:
  _button(h,a,"exit",x-100,y+23,200,52,_t("Gallery"),GOLD)
 else:
  _button(h,a,"no",x-196,y+23,184,52,_t("Cancel"),MINT)
  _button(h,a,"yes",x+12,y+23,184,52,_t("Start over"),ROSE)

func draw(h,a):
 _zh=a.zh
 _marks(h,a)
 _header(h,a)
 _footer(h,a)
 var x=a.area.end.x+122
 var end=a.field.end.y
 _heading(h,a,x)
 match a.book.phase:
  "kit": _kit(h,a,x,end)
  "dig","sort": _work(h,a,x,end)
  "build": _build(h,a,x,end)
  "show": _show(h,a,x,end)
 if a.confirm or a.blocked: _dialog(h,a)
