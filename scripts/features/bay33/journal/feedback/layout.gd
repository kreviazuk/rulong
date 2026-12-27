extends RefCounted

const Learner=preload("res://data/zh/bay33.json")

const FONT = preload("res://assets/maple.ttf")
const WORDS = preload("words.tres")
const INK = Color("173b41")
const DARK = Color("0c2a35e8")
const SEA = Color("167469")
const PAPER = Color("fff8e7")
const WHITE = Color("fffdf7")
const MINT = Color("d4ebdd")
const GOLD = Color("ffcc69")
const FADED = Color("536c6b")
const RED = Color("b84931")
const GLASS = Color("ffffff69")
const WRAP = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
var _styles = {}
var _ui
var _hot
var _down
var _zh
var _w
var _h
var _edge

func paint(j,g):
 _ui = j.canvas
 _hot = j.hot
 _down = j.controls.pressed
 _zh = g.language.chinese
 _w = _ui.size.x
 _h = _ui.size.y
 _edge = maxf(20.,g.margin)
 match j.page:
  "camera": _camera(j,g)
  "album","edit": _journal(j)
  "review","delete","full": _proof(j)
  "large":
   _ui.draw_rect(Rect2(0,0,_w,_h),Color("0e2028"))
   _photo(j.photo(j.index),Rect2(0,0,_w,_h))
   _button("back",Rect2(_edge,16,88,46),"Back")
 if j.message != "" and j.page not in ["album","edit"]:
  var value = _word(j.message)
  var width = minf(_w-2.*_edge,FONT.get_string_size(value,0,-1,18).x+52.)
  var box = Rect2((_w-width)*.5,75,width,43)
  _card(box,DARK,21,GLASS)
  _label(value,box,18,WHITE)
 _ui = null
 _hot = null

func _word(s):
 return WORDS.get_meta("zh").get(s,s) if _zh else s

func _card(rect,color,radius=12,border=Color.TRANSPARENT,shadow=0):
 var key = [color,radius,border,shadow]
 if not _styles.has(key):
  var style = StyleBoxFlat.new()
  style.bg_color = color
  style.set_corner_radius_all(radius)
  style.corner_detail = 9
  if border.a:
   style.border_color = border
   style.set_border_width_all(1)
  if shadow:
   style.shadow_color = Color("081c2555")
   style.shadow_offset = Vector2(0,shadow)
   style.shadow_size = shadow
  _styles[key] = style
 _ui.draw_style_box(_styles[key],rect)

func _label(text,box,sz=18,ink=INK,left=false):
 var width = FONT.get_string_size(text,0,-1,sz).x
 if width > box.size.x-8:
  sz = maxi(11,floori(sz*(box.size.x-8.)/width))
  width = FONT.get_string_size(text,0,-1,sz).x
 var x = box.position.x if left else box.get_center().x-width*.5
 var y = box.get_center().y+(FONT.get_ascent(sz)-FONT.get_descent(sz))*.5
 _ui.draw_string(FONT,Vector2(x,y).round(),text,0,box.size.x,sz,ink)

func _paragraph(value,box,sz,ink):
 while sz>12 and FONT.get_multiline_string_size(value,0,box.size.x,sz,-1,WRAP).y>box.size.y:
  sz-=1
 var at = box.position+Vector2(0,FONT.get_ascent(sz))
 _ui.draw_multiline_string(FONT,at.round(),value,0,box.size.x,sz,-1,ink,WRAP)

func _press(id,box):
 _hot["journal:"+id]=box
 return _down == "journal:"+id

func _button(id,box,text,bg=DARK,sz=18):
 var held = _press(id,box)
 var outline = GLASS if bg==DARK else Color.TRANSPARENT
 _card(box,bg.lightened(.18) if held else bg,mini(23,int(box.size.y*.5)),outline)
 _label(_word(text),box.grow(-4),sz,WHITE if bg in [SEA,DARK,RED] else INK)

func _lang(x):
 _button("lang",Rect2(x,16,82,46),"English" if _zh else Learner.data.language,DARK,17)

func _camera(j,g):
 var mid = _w*.5
 var right = _w-_edge
 if j.grid and j.countdown < 0.:
  for step in [1.,2.]:
   var x = roundf(_w*step/3.)
   var y = roundf(_h*step/3.)
   for delta in [1.,0.]:
    var color = Color("09243044") if delta else Color("ffffff80")
    _ui.draw_line(Vector2(x+delta,0),Vector2(x+delta,_h),color,1.)
    _ui.draw_line(Vector2(0,y+delta),Vector2(_w,y+delta),color,1.)
 var center = Vector2(right-48,_h*.5)
 _ui.draw_circle(center,46,DARK,true,-1,true)
 if j.countdown>=0.:
  _ui.draw_arc(center,39,-PI*.5,TAU*j.countdown/3.-PI*.5,90,GOLD,5,true)
  _label(str(ceili(j.countdown)),Rect2(center-Vector2(36,36),Vector2(72,72)),41,WHITE)
  _button("back",Rect2(right-104,center.y+59,104,46),"Cancel")
  return
 _button("back",Rect2(_edge,16,86,46),"Close")
 var place_width = minf(245,mid-186-_edge-96)
 var location = Rect2(_edge+94,16,place_width,46)
 _card(location,DARK,23)
 _label(j.place,location.grow(-5),17,WHITE)
 _card(Rect2(mid-172,12,344,54),DARK,27,GLASS)
 for n in 3:
  var id = ["scene","selfie","pair"][n]
  var rect = Rect2(mid-167+n*112,17,110,44)
  var pressed = _press(id,rect)
  var active = j.mode==id
  if active or pressed: _card(rect,GOLD if active else SEA,22)
  _label(_word(["View","Selfie","Together"][n]),rect,18,INK if active else WHITE)
 _lang(right-82)
 _button("timer",Rect2(right-188,16,98,46),"3 sec" if j.timer else "Timer",GOLD if j.timer else DARK)
 _button("grid",Rect2(right-276,16,80,46),"Grid",MINT if j.grid else DARK,17)
 var held = _press("shutter",Rect2(center-Vector2(46,46),Vector2(92,92)))
 _ui.draw_circle(center,39,WHITE,false,3.,true)
 _ui.draw_circle(center,29 if held else 33,GOLD if held else WHITE,true,-1,true)
 var caption = Rect2(center.x-44,center.y+53,88,32)
 _card(caption,DARK,16)
 _label(_word("Shutter"),caption,16,WHITE)
 var base = _h-74
 _card(Rect2(mid-101,base,202,54),DARK,27,GLASS)
 for step in [-1,1]:
  var p = Vector2(mid+step*73,base+27)
  if _press("in" if step>0 else "out",Rect2(p-Vector2(25,25),Vector2(50,50))):
   _ui.draw_circle(p,22,SEA)
  _ui.draw_line(p-Vector2(10,0),p+Vector2(10,0),WHITE,3)
  if step>0: _ui.draw_line(p-Vector2(0,10),p+Vector2(0,10),WHITE,3)
 _label("%.2fx"%j.rig.zoom,Rect2(mid-48,base,96,54),20,GOLD)
 _button("album",Rect2(_edge,base,157,54),_word("Album")+"   %d / 10"%j.album.size())
 if j.mode=="pair" and j.rig.who>0:
  var buddy = Rect2(right-165,base,165,54)
  _card(buddy,DARK,26)
  _label(" +  "+g.Life.PEOPLE[int(j.rig.who)],buddy,20,GOLD)

func _fit(texture,box):
 if not texture: return box
 var size = texture.get_size()
 size *= minf(box.size.x/size.x,box.size.y/size.y)
 return Rect2(box.get_center()-size*.5,size)

# A strip of patterned paper holds down the print, clear of the photograph.
func _tape(center,angle):
 _ui.draw_set_transform(center,angle)
 _ui.draw_rect(Rect2(-47,-8,94,16),Color("f5c15abf"))
 for i in range(-40,42,10):
  _ui.draw_line(Vector2(i-3,7),Vector2(i+3,-7),Color("fff3c57b"),3.,true)
 _ui.draw_set_transform(Vector2.ZERO)

# In the spare paper below a short entry, hand-stamp the bay's skyline.
func _stamp(center):
 _ui.draw_set_transform(center,-.14)
 var ink = Color("2b80759c")
 for r in [36,40]: _ui.draw_arc(Vector2.ZERO,r,0,TAU,64,ink,1.7,true)
 _label("MAPLE BAY",Rect2(-35,4,70,24),11,ink)
 _ui.draw_circle(Vector2(15,-15),5.,ink,true,-1.,true)
 _ui.draw_polyline(PackedVector2Array([Vector2(-29,2),Vector2(-9,-19),Vector2(2,-7),Vector2(7,-12),Vector2(22,2)]),ink,2.,true)
 for n in 3:
  var line = PackedVector2Array()
  for i in 46:
   line.append(Vector2(-130+i*2,n*8-9+sin(i*.3)*3))
  _ui.draw_polyline(line,ink,1.5,true)
 _ui.draw_set_transform(Vector2.ZERO)

func _photo(texture,box):
 if not texture:
  _card(box,Color("d0dcd4"),6)
  if box.size.x>110: _label(_word("Photo unavailable"),box,18,FADED)
  return box
 var frame = _fit(texture,box)
 _ui.draw_texture_rect(texture,frame,false)
 return frame

func _backdrop():
 _ui.draw_rect(Rect2(0,0,_w,_h),Color("174c52"))
 for i in 9:
  _ui.draw_arc(Vector2(_w+22,_h+43),200.+i*28.,PI,PI*1.5,48,Color("c6e7cf16"),2.,true)
  _ui.draw_arc(Vector2(-38,-20),228.+i*23.,0.,PI*.5,48,Color("c6e7cf16"),2.,true)

func _date(row):
 return (_word("Day %d")%row[0])+"   ·   %02d:%02d"%[int(row[1])/60,int(row[1])%60]

func _journal(j):
 _backdrop()
 var edit = j.page=="edit"
 var mid = _w*.5
 var top = 80.
 var bottom = _h-24.
 var left = maxf(_edge,mid-550)
 var right = _w-left
 var width = mid-left-62.
 _button("back",Rect2(left,16,92,46),"Cancel" if edit else "Back")
 if j.message != "":
  _label(_word(j.message),Rect2(mid-234,12,468,54),20,GOLD)
 else:
  _label(_word("Travel journal"),Rect2(mid-176,12,352,54),28,PAPER)
 _lang(right-82)
 if not edit:
  _button("camera",Rect2(right-212,16,120,46),"Camera",GOLD)
 var book = Rect2(left,top,right-left,bottom-top)
 _card(book.grow(4),Color("d69456"),18,Color.TRANSPARENT,6)
 _card(book,PAPER,15)
 if j.album.is_empty():
  _label(_word("Take your first photo"),Rect2(left,_h*.5-43,right-left,54),31,SEA)
  _label(_word("Keep a photo, then write about it in English."),Rect2(left,_h*.5+22,right-left,42),20,FADED)
  return
 _card(Rect2(left,top,mid-left,bottom-top),Color("f8edd3"),15)
 _ui.draw_line(Vector2(mid,top),Vector2(mid,bottom),Color("ddcfb3"),2.)
 for n in 7:
  var p = Vector2(mid,top+40+(bottom-top-80)*n/6.)
  for step in [-13,13]: _ui.draw_circle(p+Vector2(step,0),5.,Color("81694d"),true,-1.,true)
  _ui.draw_line(p-Vector2(14,-2),p+Vector2(14,2),Color("926a38"),6.,true)
  _ui.draw_line(p-Vector2(14,0),p+Vector2(14,0),Color("e4b364"),4.,true)
 var row = j.album[j.index]
 var big = Rect2(left+27,top+26,width,bottom-top-110)
 var texture = j.photo(j.index)
 var print_box = _fit(texture,big)
 var extra = big.size.y - print_box.size.y
 if extra > 80.:
  print_box.position.y -= (extra-50.)*.23
 if not is_zero_approx(j.turn): _ui.draw_set_transform(Vector2(j.turn*12.,0.))
 var mat = print_box.grow(9.)
 if extra>40.: mat.size.y += 27.
 _card(mat,WHITE,5,Color.TRANSPARENT,3)
 var visible = _photo(texture,print_box)
 if extra>40.:
  _label(row[3]+"   ·   "+row[4],Rect2(mat.position.x+10.,visible.end.y+1,mat.size.x-20.,32),16,FADED)
 _tape(Vector2(mat.get_center().x,mat.position.y),-.036)
 _ui.draw_set_transform(Vector2.ZERO)
 if not edit and texture:
  _press("enlarge",visible)
  _card(Rect2(visible.end.x-46,visible.end.y-34,42,30),DARK,11)
  var lens = visible.end-Vector2(28,22)
  _ui.draw_circle(lens,7.,WHITE,false,2.,true)
  _ui.draw_line(lens+Vector2(5,5),lens+Vector2(12,12),WHITE,2.,true)
 var center = big.get_center().x
 var footer = bottom-67
 _label("%02d   /   %02d"%[j.index+1,j.album.size()],Rect2(center-57,footer,114,48),18,FADED)
 if not edit and j.album.size()>1:
  var span = (width-114)*.5
  for dir in [-1,1]:
   if j.index+dir < 0 or j.index+dir >= j.album.size(): continue
   var id = "prev" if dir<0 else "next"
   var rect = Rect2(big.position.x if dir<0 else big.end.x-span,footer,span,48)
   var held = _press(id,rect)
   _card(rect,GOLD if held else WHITE,10)
   var thumb = j.photo(j.index+dir)
   _photo(thumb,Rect2(rect.position.x+5 if dir<0 else rect.end.x-63,footer+4,58,40))
   _label(_word("Newer" if dir<0 else "Older"),Rect2(rect.position.x+(65 if dir<0 else 0),footer,span-65,48),16)
 _entry(j,row,Rect2(mid+34,top+20,width,bottom-top-40))

func _entry(j,row,box):
 var x = box.position.x
 var y = box.position.y
 var width = box.size.x
 var bottom = box.end.y
 _label(_date(row),Rect2(x,y,width-109,37),17,SEA,true)
 _button("hint",Rect2(box.end.x-110,y-2,110,44),"Hide hints" if j.hints else Learner.data.hints,GOLD if j.hints else MINT,16)
 _label(row[4],Rect2(x,y+38,width,46),31,INK,true)
 _ui.draw_line(Vector2(x,y+91),Vector2(box.end.x,y+91),Color("d2c7ad"),1.)
 var text_box = Rect2(x,y+107,width,box.size.y-178-(36 if j.hints else 0))
 if j.hints:
  _label(j.clue,Rect2(x,bottom-97,width,30),18,SEA,true)
 if j.page=="edit":
  _editor(j.editor,text_box)
  _button("suggest",Rect2(x,bottom-48,width*.43,48),"Try another",MINT)
  _button("save",Rect2(x+width*.46,bottom-48,width*.54,48),"Save entry",SEA)
 else:
  var blank = j.note == ""
  var body = _word("Write a line in English. Start with a suggestion or use your own words.") if blank else j.note
  var sz = 20 if blank else 23
  var written = FONT.get_multiline_string_size(body,0,width,sz,-1,WRAP).y
  if text_box.size.y-written > 85.:
   _stamp(text_box.end-Vector2(45,40))
  if not is_zero_approx(j.turn): _ui.draw_set_transform(Vector2(j.turn*12.,0.))
  _paragraph(body,text_box,sz,FADED if blank else INK)
  _ui.draw_set_transform(Vector2.ZERO)
  _button("delete",Rect2(x,bottom-48,width*.29,48),"Delete",Color("f4d9ca"))
  _button("edit",Rect2(x+width*.32,bottom-48,width*.68,48),"Write entry" if j.note=="" else "Edit entry",SEA)

func _editor(edit,box):
 if not edit.has_theme_font_override("font"):
  edit.add_theme_font_override("font",FONT)
  edit.add_theme_font_size_override("font_size",19)
  edit.add_theme_color_override("font_color",INK)
  edit.add_theme_color_override("caret_color",SEA)
  edit.add_theme_color_override("selection_color",GOLD)
  var style = StyleBoxFlat.new()
  style.bg_color = WHITE
  style.border_color = Color("8cb5a6")
  style.set_border_width_all(2)
  style.set_corner_radius_all(10)
  style.set_content_margin_all(8)
  edit.add_theme_stylebox_override("normal",style)
  edit.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
 edit.position=box.position
 edit.size=box.size
 var count = edit.text.length()
 _label("%d / 160"%count,Rect2(box.end.x-82,box.end.y,82,22),14,RED if count>160 else FADED)

func _proof(j):
 _backdrop()
 var full = j.page=="full"
 var erase = j.page=="delete"
 var mid = _w*.5
 var row = j.album[j.index] if erase else j.pending
 var slot = j.index if erase else -1
 var prompt = "Delete this photo and its journal entry?" if erase else "Save this photo?"
 if full: prompt="Replace the oldest photo and its journal entry?"
 _label(_word(prompt),Rect2(_edge,9,_w-_edge*2,52),25,PAPER)
 var frame = Rect2(_edge+12,82,_w-2*(_edge+12),_h-211)
 if full: frame.size.x-=mid+10.
 for n in (2 if full else 1):
  if n==1:
   frame.position.x=mid+24.
   slot=j.album.size()-1
   row=j.album[slot]
  var texture = j.photo(slot)
  var print_box = _fit(texture,frame)
  _card(print_box.grow(10),PAPER,8,Color.TRANSPARENT,4)
  _photo(texture,print_box)
  _tape(Vector2(print_box.get_center().x,print_box.position.y-10.),.032 if n else -.032)
  var line = _date(row)+"   ·   "+row[4]
  if full:
   line=_word("Oldest photo" if n else "New photo")+"     "+line
  _label(line,Rect2(frame.position.x,frame.end.y+12,frame.size.x,42),18,WHITE)
 var y = _h-68
 if full:
  _label(_word("Album full")+"   10 / 10",Rect2(_edge,y,177,48),17,GOLD)
  _button("back",Rect2(mid-218,y,206,48),"Keep original")
  _button("replace",Rect2(mid+12,y,206,48),"Replace oldest",RED)
 elif erase:
  _button("delete_cancel",Rect2(mid-218,y,206,48),"Cancel")
  _button("confirm",Rect2(mid+12,y,206,48),"Delete photo",RED)
 else:
  _button("back",Rect2(mid-274,y,148,48),"Cancel")
  _button("retake",Rect2(mid-112,y,202,48),"Retake",MINT)
  _button("keep",Rect2(mid+104,y,170,48),"Keep photo",GOLD)
