extends RefCounted

# Coordinates in the book catalogs are in PDF points, independent of texture
# resolution. Hold only the current page in memory, even for a split key.
const Book=preload("res://scripts/features/word_park_book.gd")
const C="screen/word_park/"
const FRAME=Rect2(15,65,770,386)
const PAPER=Vector2(768,1033.5)
const TABS=["Lesson","Exercises","Answer key"]
var archive
var texture
var sections=[]
var highlight_tab=0
var marker=Rect2()
var tab=0
var part=0
var zoom=1
var offset=Vector2.ZERO
var pointer=-1
var last=Vector2.ZERO
var unit=0
var page=0
var history={}

func close():
 if archive!=null:archive.close()
 archive=null
 texture=null
 pointer=-1
 history.clear()

func open(book,word,selected):
 close()
 unit=book.levels[book.owner[word[Book.ID]]].zone+1
 var number=int(word[Book.SOURCE])
 sections=[[[number,0,1004]],[[number+1,0,1004]],book.areas[unit-1].answers]
 var box=word[Book.BOX]
 marker=Rect2()
 highlight_tab=1 if selected and box.size()==5 else 0
 if selected and box.size()>=4:
  marker=Rect2(box[0],box[1],box[2]-box[0],box[3]-box[1]).grow(2)
 var path="res://assets/viu_"+book.course+".zip"
 if not FileAccess.file_exists(path):return false
 archive=ZIPReader.new()
 if archive.open(path)!=OK or not _load(highlight_tab,0):
  close()
  return false
 return true

func _load(section,index,from_bottom=false):
 var piece=sections[section][index]
 var number=int(piece[0])
 var image=Image.new()
 if image.load_jpg_from_buffer(archive.read_file(str(number)+".jpg"))!=OK:return false
 texture=ImageTexture.create_from_image(image)
 page=number
 tab=section
 part=index
 pointer=-1
 zoom=1
 offset=Vector2.ZERO
 if from_bottom:offset.y=_limit().y
 elif tab==highlight_tab and marker.has_area():offset=marker.get_center()-_visible()*.5
 _clamp()
 return true

func _height():
 var piece=sections[tab][part]
 return float(piece[2]-piece[1])

func _scale():
 if zoom==0:return minf(FRAME.size.x/PAPER.x,FRAME.size.y/_height())
 return FRAME.size.x/PAPER.x*(1.55 if zoom==2 else 1.)

func _visible():
 return (FRAME.size/_scale()).min(Vector2(PAPER.x,_height()))

func _limit():
 return Vector2(PAPER.x,_height())-_visible()

func _clamp():
 offset=offset.clamp(Vector2.ZERO,_limit())

func _scroll(g,sign_):
 if sign_>0 and offset.y>=_limit().y-.1 and part+1<sections[tab].size():
  if not _load(tab,part+1):g.notice("Page unavailable. You can keep using the cards.")
 elif sign_<0 and offset.y<.1 and part>0:
  if not _load(tab,part-1,true):g.notice("Page unavailable. You can keep using the cards.")
 else:
  offset.y+=sign_*_visible().y*.84
  _clamp()
 g.ui.queue_redraw()

func command(g,op):
 match op:
  "lesson","exercise","key":
   var section=["lesson","exercise","key"].find(op)
   if section==tab:return
   history[tab]=[part,zoom,offset]
   var state=history.get(section)
   if not _load(section,0 if state==null else state[0]):
    g.notice("Page unavailable. You can keep using the cards.")
    return
   if state!=null:
    zoom=state[1]
    offset=state[2]
  "zoom":
   var center=offset+_visible()*.5
   zoom=(zoom+1)%3
   offset=center-_visible()*.5
   _clamp()
  "up":_scroll(g,-1)
  "down":_scroll(g,1)
 g.ui.queue_redraw()

func capture(g,event):
 var frame=Rect2(g.origin+FRAME.position,FRAME.size)
 if event is InputEventScreenTouch or event is InputEventMouseButton:
  var touch=event is InputEventScreenTouch
  var id=event.index if touch else 99
  if not touch:
   if event.device==-1:return false
   if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and frame.has_point(event.position):
    if event.pressed:_scroll(g,1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
    return true
   if event.button_index!=MOUSE_BUTTON_LEFT:return false
  if event.pressed and pointer<0 and frame.has_point(event.position):
   last=event.position
   pointer=id
   return true
  if not event.pressed and pointer==id:
   pointer=-1
   return true
 elif event is InputEventScreenDrag or event is InputEventMouseMotion:
  if pointer<0 or pointer!=(event.index if event is InputEventScreenDrag else 99):return false
  offset+=(last-event.position)/_scale()
  last=event.position
  _clamp()
  g.ui.queue_redraw()
  return true
 return false

func draw(g,f):
 g.panel(936,466,"","book",C+"exit")
 g.raw_txt("U%d   ·   p. %d"%[unit,page],67,34,20,g.INK,0,171)
 for i in TABS.size():
  g.button(243+137*i,12,130,44,TABS[i],C+["lesson","exercise","key"][i],g.TEAL if tab==i else g.PALE,"",17)
 g.button(749,12,112,44,"Back","back",g.PAPER,"",17)
 var viewport=Rect2(g.origin+FRAME.position,FRAME.size)
 g.card(viewport.grow(3),g.NAVY,8,0)
 var visible=_visible()
 var origin=offset+Vector2(0,sections[tab][part][1])
 var source=Rect2(origin,visible)
 var scale=_scale()
 var dest=Rect2(viewport.get_center()-visible*scale*.5,visible*scale)
 var ratio=texture.get_size()/PAPER
 g.ui.draw_texture_rect_region(texture,dest,Rect2(origin*ratio,visible*ratio))
 if tab==highlight_tab and marker.has_area() and source.intersects(marker):
  var focus=marker.intersection(source)
  var frame=Rect2(dest.position+(focus.position-origin)*scale,focus.size*scale)
  g.ui.draw_rect(frame,Color(1.,.77,.05,.32))
  g.ui.draw_rect(frame,Color("e29216"),false,1.5)
 var x=801
 var label=["Fit width","Zoom in","Full page"][zoom]
 g.button(x,65,119,48,label,C+"zoom",g.GOLD,"",16)
 g.button(x,124,119,48,"Scroll up",C+"up",g.PAPER,"",16)
 var total=sections[tab].size()
 var portion=1.0 if _limit().y<.1 else offset.y/_limit().y
 g.raw_txt("%d / %d"%[part+1,total] if total>1 else "%d%%"%roundi(portion*100),860,201,16,g.SLATE,1,115)
 g.bar(x+4,222,111,(part+portion)/total)
 g.button(x,249,119,48,"Scroll down",C+"down",g.PAPER,"",16)
 if tab==highlight_tab:
  var word=f.cards[maxi(f.spoken,0)][Book.EN].get_slice("[",0).strip_edges()
  if g.FONT.get_string_size(word,0,-1,10).x>116:
   word=word.left(15)+"…"
  g.raw_txt(word,860,340,16,g.INK,1,116)
  g.button(x,382,119,54,"Listen",C+"listen",g.TEAL,"sound",16)
