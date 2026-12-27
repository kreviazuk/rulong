extends RefCounted

const Token=preload("res://scripts/features/coast_home_tokens.gd")
const C="screen/coast/"
const DEEP=Color("173d3ef0")
const PAPER=Color("fffaebfa")
const ACCENT=Color("e9844c")
const LEAF=Color("277971")
const BORDER=Color("ffffff58")
var bar=preload("res://scripts/features/coast_ui.gd").new()

func draw(g,h):
 g.ui.draw_texture_rect(h.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 match h.mode:
  "design","sleep","fridge":h.living.panel(g,h)
  "furnish":h.editor.draw(g,h)
  "words":h.words.draw(g,h)
  "quiet":return
  "roam":explore(g,h)
  "list":tasks(g,h)
  "ask","done","story":conversation(g,h)
  "place":place(g,h)

func explore(g,h):
 var l=g.margin
 var r=g.view.x-l
 var count=h.Book.total(g.s)
 if h.selected<0 and h.stage.furniture==null:
  var centers=[]
  for i in h.SPOTS.size():
   var dest=h.stage.screen(g,h.SPOTS[i][0])
   if dest.y<90 or dest.y>g.view.y-43 or dest.x<l+26 or dest.x>r-26:continue
   if dest.distance_to(g.joy_origin())<103:continue
   var overlap=false
   for prev in centers:
    if prev.distance_to(dest)<58:overlap=true
   if overlap:continue
   centers.append(dest)
   var complete=h.Book.done(g.s,i)
   var size=11. if complete else 13.+sin(g.time*2.8+i)*1.3
   g.ui.draw_circle(dest,size+4,Color("19323148"),true,-1,true)
   g.ui.draw_circle(dest,size,g.PAPER,true,-1,true)
   if complete:g.txt("✓",dest.x,dest.y,16,LEAF,1,21)
   else:g.ui.draw_circle(dest,6.,ACCENT,true,-1,true)
   g.hit(Rect2(dest-Vector2(25,25),Vector2(50,50)),C+"act:"+str(i))
 if h.selected>=0:
  bar.pill(g,g.view.x*.5-108,g.view.y-78,216,"Go to · "+h.Book.ACTS[h.selected].label+"   ×","stop")
 elif not h.paths[0].is_empty():
  var marker=h.stage.screen(g,h.stage.view_at(h.paths[0][-1]))
  g.ui.draw_arc(marker,11.,0.,TAU,28,g.PAPER,2.,true)
 var text=g.sim.time_label() if h.preview<0 else ["Daytime","Sunset","Night"][h.preview]
 bar.pill(g,l,16,112,text,"time",["sun","sun","moon"][h.stage.hours])
 bar.pill(g,r-104,16,104,"Go out","back","compass")
 bar.pill(g,r-205,16,92,"View","view")
 if h.stage.furniture==null:
  bar.pill(g,r-170,g.view.y-72,170,"Family Time   %d/%d"%[count,h.SPOTS.size()],"list","ruby",true)
 else:
  bar.pill(g,r-154,g.view.y-72,154,"Try layout" if h.editor.trial else "Decorate","furnish","house",true)
  bar.pill(g,r-359,16,145,"Room English","words","stories")
  if h.editor.trial:
   g.card(g.rect(l+123,16,193,44),DEEP,22,0)
   g.txt("Showroom  ·  Move in to save",l+219,38,15,g.WHITE,1,177)
  else:
   if h.pulse_id!="" and h.pulse_until>g.time:feedback(g,h)
   bar.pill(g,l+121,16,127,"My Life","daily","house")
   bar.pill(g,l+257,16,126,"Remodel","design","house")
   if g.s.extensions.has("festival"):
    bar.pill(g,l,69,126,"Collection","cabinet","parcel")
   if h.stage.guest_id>0:
    bar.pill(g,l+392,16,172,"Talk to "+g.Life.PEOPLE[h.stage.guest_id],"guest","chat")
   elif g.venues.social33!=null and g.sim.is_solo() and l+564<r-363:
    bar.pill(g,l+392,16,172,"Visitors & invites","visitors","envelope")
   if h.paths[0].is_empty():
    var id=h.nearby()
    if id!="":bar.pill(g,r-388,g.view.y-72,225,h.living.label(id),"use")
    if h.by_fridge():bar.pill(g,r-530,g.view.y-72,133,"Open fridge","fridge","grocery")
    elif id=="bed":bar.pill(g,r-530,g.view.y-72,133,"Sleep till morning","sleep","moon")
 g.quiet.stick(g)
 if h.balcony:h.balcony.draw()

func feedback(g,h):
 var id=h.pulse_id
 var center=Vector3(-4.1,1.24,-3.2)
 if id in h.editor.items:
  var model=h.stage.furniture.pieces[id]
  center=model.position+Vector3.UP*(model.get_aabb().end.y*model.scale.y+.06)
 var p=h.stage.screen(g,center)
 var age=1.65-(h.pulse_until-g.time)
 for i in 5:
  var t=(age-i*.134)/1.1
  if t<.01 or t>.99:continue
  var x=p.x+sin(i*2.13+t)*27.
  var y=p.y-t*69.
  var radius=sin(PI*t)*7.
  if id in ["bath","toilet","tank"]:
   Token._bubble(g.ui,x,y,radius)
  elif id=="piano":
   g.ui.draw_circle(Vector2(x,y),radius,g.GOLD,true,-1.,true)
   g.ui.draw_line(Vector2(x+radius*.7,y),Vector2(x+radius*.7,y-radius*3.),g.GOLD,3.,true)
  elif id in h.editor.Layout.KITCHEN or id=="kitchen":
   g.ui.draw_circle(Vector2(x,y),radius*1.77,Color(1.,.96,.9,.52*(1.-t)),true,-1.,true)
  else:Token._star(g.ui,x,y,radius*1.6,g.GOLD if i%2 else g.MINT)

func tasks(g,h):
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("11282650"))
 g.origin=Vector2((g.view.x-688)*.5,(g.view.y-384)*.5).round()
 g.card(g.rect(0,0,688,384),PAPER,24,5,Color.WHITE,2)
 g.txt("Home Sweet Home",27,38,25,g.INK)
 g.txt("Home, Sweet Home",154,40,16,LEAF)
 g.txt("Day %d   ·   %d / 6"%( [int(g.s.day),h.Book.total(g.s)] ),598,38,16,g.SLATE,2,168)
 g.close_btn(628,16,C+"back")
 for i in h.SPOTS.size():
  var data=h.Book.ACTS[i]
  var done=h.Book.done(g.s,i)
  var x=24+216*(i%3)
  var y=76+129*floori(i/3.)
  var panel=g.rect(x,y,207,119)
  g.card(panel,Color("d8eee2") if done else Color("f6ead0"),17,1)
  Token.draw(g,i,panel.get_center()+Vector2(0,-25),52)
  g.txt(data.label,x+103,y+77,18,g.INK,1,188)
  g.txt(data.name,x+103,y+100,14,LEAF,1,188)
  if done:g.txt("✓",x+179,y+21,21,LEAF,1,30)
  g.hit(panel,C+"act:"+str(i))
 g.txt("Pick an activity and walk there with Ruby. Replay it anytime.",344,351,16,g.SLATE,1,635)

func conversation(g,h):
 var line=h.Book.row(g.s,h.selected)
 var ask=h.mode=="ask"
 var tale=h.mode=="story"
 var data=h.TALE[h.page] if tale else []
 var top=h.Book.ACTS[h.selected].label
 var title="Alex  ·  "+top if ask else ("Ruby  ·  "+("Done today" if h.fresh else "Practice complete"))
 if h.wrong>=0 and ask:title="Listen again and try another answer."
 if tale:title=data[0]+"  ·  A Little Whale in the Bay  "+str(h.page+1)+" / "+str(h.TALE.size())
 var english=data[1] if tale else line[0 if ask else 2]
 var cn=data[2] if tale else line[1 if ask else 3]
 var w=minf(g.view.x-g.margin*2,890. if ask else 730.)
 var tall=188. if ask else 152.
 if not g.s.cn:tall-=23.
 g.origin=Vector2((g.view.x-w)*.5,g.view.y-tall-14.).round()
 g.card(g.rect(0,0,w,tall),DEEP,22,4,BORDER)
 g.txt(title,24,26,16,g.GOLD,0,w-246)
 bar.pill(g,w-177,8,113,"Replay audio","listen","sound")
 g.close_btn(w-55,8,C+"back")
 g.txt(english,23,61,21,g.WHITE,0,w-50)
 if g.s.cn:g.txt(cn,24,88,16,g.MINT,0,w-50)
 if ask:
  var column=(w-48.)/3.
  for j in 3:bar.option(g,line[h.options[j]],14+j*(column+10),tall-78,column,h.wrong==j,j)
 elif tale:
  g.button(w-171,tall-51,151,40,"Next page" if h.page<3 else "Finish",C+"next",g.GOLD,"",16)
 elif h.selected==3:
  g.button(w-329,tall-51,142,40,"Keep walking",C+"back",g.MINT,"",16)
  g.button(w-176,tall-51,155,40,"Read the whale story",C+"read",g.GOLD,"",16)
 else:
  var all_done=h.Book.total(g.s)==h.SPOTS.size()
  g.txt("All six activities done today!" if all_done else "Family Time   %d / 6"%h.Book.total(g.s),23,tall-31,15,g.PAPER)
  g.button(w-307,tall-51,134,40,"Family Time",C+"list",g.MINT,"",16)
  g.button(w-163,tall-51,142,40,"Keep walking",C+"back",g.GOLD,"",16)

func place(g,h):
 var row=h.SPOTS[h.selected]
 var w=620
 var l=(g.view.x-w)*.5
 var box=g.rect(l,15,w,66)
 g.card(box,DEEP,21,4,BORDER)
 g.txt(row[3],l+24,37 if g.s.cn else 48,19,g.WHITE,0,410)
 if g.s.cn:g.txt(row[4],l+24,62,15,g.MINT,0,410)
 bar.pill(g,l+w-186,25,117,"Replay audio","listen","sound")
 g.close_btn(l+w-56,25,C+"back")
 var p=h.start(g)
 var q=h.target(g)
 if not h.carrying:
  for j in range(1,11):
   var pos=p.lerp(q,j/11.)
   g.ui.draw_circle(pos,3.,Color("ffffffb9"),true,-1,true)
 g.ui.draw_circle(q,36.,Color("1769569c"),true,-1,true)
 g.ui.draw_arc(q,33.+2.*sin(g.time*4.),0.,TAU,60,g.GOLD,4.,true)
 g.ui.draw_circle(q,7.,g.PAPER,true,-1,true)
 g.hit(Rect2(q-Vector2(38,38),Vector2(76,76)),C+"drop")
 var cursor=h.held_at if h.carrying else p
 if h.carrying:cursor.y-=27.
 g.ui.draw_circle(cursor+Vector2(0,3),40,Color("34231d39"),true,-1,true)
 g.ui.draw_circle(cursor,39.,g.PAPER,true,-1,true)
 Token.draw(g,h.selected,cursor,56.)
 g.card(g.rect(p.x-126,g.view.y-34,252,29),DEEP,14,0)
 g.txt("Try again. Aim for the gold circle." if h.slip>0 else "Drag the item or tap the gold circle.",p.x,g.view.y-20,14,g.PAPER,1,234)
