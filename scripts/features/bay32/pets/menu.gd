extends RefCounted

const Words=preload("menu_zh.tres")

static func tr_text(g,text):
 return Words.get_meta("zh").get(text,text) if g.language.chinese else text

static func draw(g,f,pets,portrait):
 var choices=pets.options(g,f)
 var state=pets.snapshot()
 var aim=choices.any(func(item):return item.id=="pets:fetch")
 var hint="Choose a command."
 if pets._vehicle(g,f):hint="Walk on foot to bring your pet along."
 elif choices.is_empty():hint="Adopt a cat or dog in Pet Families."
 elif not state.visible:hint="Choose a pet to walk with you."
 elif f.stage.district.name_at(f.point) not in pets.PARKS:hint="Visit the park to play with toys."
 if aim:choices.append({"id":"pets:aim","label":tr_text(g,"Aim a throw")})
 var rows=ceili(choices.size()*.5)
 var w=398
 var h=166+rows*51
 g.origin=Vector2(g.view.x-g.margin-w,(g.view.y-h)*.5).round()
 g.card(g.rect(0,0,w,h),g.quiet.SHEET,23,5,g.PAPER,2)
 var title=tr_text(g,"Pet walk")
 if state.visible:title+="  ·  "+state.name
 g.raw_txt(title,18,32,22,g.INK,0,w-83)
 g.close_btn(w-57,12,f.CMD+"pets:close")
 g.raw_txt(tr_text(g,hint),18,70,17,g.SLATE,0,w-36)
 for i in choices.size():
  var item=choices[i]
  var color=g.GOLD if item.id in ["pets:fetch","pets:wand","pets:aim"] else g.MINT
  if item.id=="pets:end":color=g.PALE
  g.button(14+(i%2)*189,93+(i/2)*51,181,44,item.label,f.CMD+item.id,color,"",17,true)
 var y=h-61
 g.button(14,y,181 if state.visible else 370,46,tr_text(g,"Pet Families"),f.CMD+"pets:book",g.TEAL,"house",17,true)
 if state.visible:
  g.button(203,y,181,46,tr_text(g,"Street camera" if portrait else "Pet camera"),f.CMD+"pets:lens",g.PALE,"",17,true)
 g.origin=Vector2.ZERO
 if is_instance_valid(g.quest.groom):g.quest.groom.draw_entry()

static func cue(g,f,note):
 if note=="":return
 var w=minf(g.view.x-2.*(g.margin+210.),maxf(195.,g.FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+38.))
 var box=g.rect((g.view.x-w)*.5,16,w,44)
 if (f.neighbors.hello!="" and g.time<f.neighbors.hello_until
  or box.grow(6).intersects(g.venues.legend.bubble_box(g,f))
  or box.grow(6).intersects(g.venues.dawn.bubble_box(g,f))):
  box.position.y=g.view.y-73.
 g.card(box,Color("173c44ed"),22,2,Color("fff4d956"))
 g.raw_txt(note,g.view.x*.5,box.position.y+21,18,g.CREAM,1,w-24.)
