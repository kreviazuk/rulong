extends RefCounted

const Rules=preload("rules/rules.gd")
const Faces=preload("res://assets/coast/friend_portraits.png")
const Words=preload("directory_zh.tres")
const PAPER=Color("fff8e8")
const INK=Color("205359")
const SOFT=Color("f5ebd6")
const SKY=Color("d8efe7")
const TINT=[Color("fbd8b4"),Color("c6e4ed"),Color("ecdbed"),Color("d8efba")]
const STATUS={"ready":"Ready for a visit","night":"Visiting hours · 08:00 - 21:00","away":"Out for now",
 "used":"Another day","hurt":"Make up first","guest":"See your guest off first","together":"You live together"}

static func tr_text(g,line):
 if not g.language.chinese:return line
 return Words.get_meta("zh").get(line,g.language.display(line))

static func _face(g,id,x,y,size):
 var i=Rules.Residents.IDS.find(id)
 if i<0:return
 var w=Faces.get_width()/5
 g.ui.draw_texture_rect_region(Faces,g.rect(x-size*.5,y-size*.5,size,size),Rect2(i%5*w,i/5*w,w,w))

static func _status(g,check):
 if check.free:
  var end=int(check.until)
  return tr_text(g,"Come back by %02d:%02d")%[end/60,end%60]
 if check.reason=="friendship":return tr_text(g,"Friendship or trust · %d")%check.goal
 return tr_text(g,STATUS.get(check.reason,"Another day"))

static func _detail(g,row,marked):
 var check=Rules.eligibility(g,row.id)
 g.card(g.rect(577,77,295,355),INK,18,0)
 g.ui.draw_circle(g.origin+Vector2(724,133),41,TINT[row.home],true,-1,true)
 _face(g,row.id,724,132,83)
 g.raw_txt(row.name,724,197,26,g.WHITE,1,269)
 var street=tr_text(g,row.street)
 var label=street if row.with_player else row.unit+"  ·  "+street
 g.raw_txt(label,724,233,20,g.GOLD,1,268)
 var home=tr_text(g,"Your place" if row.with_player else Rules.Residents.HOMES[row.home])
 g.raw_txt(home,724,260,17,SKY,1,263)
 var note=""
 if marked:note=tr_text(g,"Visit another time")
 elif row.packing:note=tr_text(g,"Packing for a move")
 elif row.moved:note=tr_text(g,"Day %d · Moved from %s")%[row.move_day,tr_text(g,Rules.Residents.HOMES[row.previous_home])]
 elif row.family.size()>1:
  var peer=row.family[1] if row.family[0]==row.id else row.family[0]
  note=tr_text(g,"Family · %s")%g.sim.PEOPLE[peer]
 else:note=g.language.display(Rules.Visit.TASTES[Rules.Visit.personality(g.s,row.id)])
 g.raw_txt(note,724,293,16,PAPER,1,265)
 g.ui.draw_line(g.origin+Vector2(598,313),g.origin+Vector2(851,313),Color("ffffff38"),1.)
 g.raw_txt(_status(g,check),724,339,17,g.MINT if check.ok else PAPER,1,264)
 if not row.with_player:
  g.button(592,366,265,51,tr_text(g,"Walk to the door"),"address:go:"+str(row.id),g.GOLD,"compass",19,true)

static func draw_contacts(g,rows,who,reminders):
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("08292d4f"))
 g.origin=((g.view-Vector2(892,452))*.5).round()
 g.card(g.rect(0,0,892,452),PAPER,26,7,g.PAPER,2)
 g.pic("house",43,40,37)
 g.raw_txt(tr_text(g,"Contacts"),75,39,25,INK,0,224)
 g.raw_txt(tr_text(g,"Choose a neighbor"),558,40,17,g.SLATE,2,248)
 g.button(728,17,89,43,g.language.next_label(),"address:language",g.MINT,"",16,true)
 g.close_btn(830,17,"address:close")
 var i=0
 for row in rows.values():
  var x=19+i%5*110
  var y=77+i/5*91
  var box=g.rect(x,y,101,82)
  var chosen=row.id==who
  g.card(box,g.GOLD if chosen else SOFT,15,1)
  g.ui.draw_circle(g.origin+Vector2(x+50,y+29),23,TINT[row.home],true,-1,true)
  _face(g,row.id,x+50,y+29,49)
  g.raw_txt(row.name,x+50,y+65,17,g.INK,1,92)
  if reminders.has(row.id):g.ui.draw_circle(g.origin+Vector2(x+89,y+12),5,g.CORAL,true,-1,true)
  g.hit(box,"address:select:"+str(row.id))
  i+=1
 g.raw_txt("%02d / %02d"%[Rules.Residents.IDS.find(who)+1,rows.size()],509,392,18,g.SLATE,1,95)
 if rows.has(who):_detail(g,rows[who],reminders.has(who))

static func draw_units(g,door):
 var count=door.people.size()
 var cols=2 if count>4 else 1
 var w=224*cols+28
 var h=91+79*ceili(float(count)/cols)
 g.origin=Vector2(g.view.x-w-g.margin,(g.view.y-h)*.5).round()
 g.card(g.rect(0,0,w,h),PAPER,22,6,g.WHITE,2)
 g.raw_txt(tr_text(g,"Who are you visiting?"),18,38,19,INK,0,w-77)
 g.close_btn(w-57,15,"address:close")
 for i in count:
  var row=door.people[i]
  var x=18+i%cols*224
  var y=73+i/cols*79
  var box=g.rect(x,y,216,70)
  g.card(box,SKY,16,2)
  _face(g,row.id,x+37,y+34,57)
  g.raw_txt(row.unit+"   "+row.name,x+76,y+22,18,INK,0,132)
  g.raw_txt(tr_text(g,"Ring"),x+76,y+47,16,g.TEAL,0,132)
  g.hit(box,"address:ring:"+str(row.id))
