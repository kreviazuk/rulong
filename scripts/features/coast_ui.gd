extends RefCounted

const District=preload("res://scripts/features/coast_town_ui.gd")
const C="screen/coast/"
const SEA=Color("10293be6")
const LIGHT=Color("fffcf3f4")
const LINE=Color("ffffff47")
const SKY=["Daytime","Sunset","Rainy night"]
const LEVEL=["Smooth","High","Ultra"]

func pill(g,x,y,w,text,id,icon="",gold=false):
 var box=g.rect(x,y,w,44)
 g.card(box,g.GOLD if gold else SEA,22,2,LINE)
 if icon!="":g.pic(icon,x+23,y+22,27)
 if text!="":
  var offset=14 if icon!="" else 0
  g.txt(text,x+w*.5+offset,y+21,16,g.INK if gold else g.WHITE,1,w-18-offset*2)
 g.hit(box,C+id)

func draw(g,f):
 if f.mode=="commons":return f.commons.draw(g,f)
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 if f.mode in ["walk","sky_watch","motor"] and f.preview<0 and (f.stage.rain or f.stage.front==2):g.air.draw(g,true)
 if f.mode=="motor":return f.motor.draw(g,f)
 if f.mode=="sky_watch":return f.sky_watch.draw(g,f)
 if f.mode in ["photo","detail"]:return
 if District.overlay(g,f):return
 if f.mode=="night":
  f.night_walk.Menu.draw(g,f.night_walk)
  return
 if f.mode=="guide":
  f.guide.draw(g,f)
  return
 if f.mode=="bay32":return bay_menu(g,f)
 if f.mode=="bay34":return f.holiday.draw(g,f)
 if f.mode=="bay33":return f.more.draw(g,f)
 if f.mode=="airport":return f.transport.draw_airport(g,f)
 if f.mode in g.experiences.outdoor.MENUS:return g.experiences.outdoor.menu(g,f)
 if f.mode=="menu":
  menu(g,f)
  return
 if f.mode=="options":
  options(g,f)
  return
 if f.mode=="lodging":
  lodging(g)
  return
 if f.mode!="walk":
  practice(g,f)
  return
 if not g.sim.with_ruby():
  g.quiet.clock_button(g,C+"menu")
  if f.stroll.active():f.stroll.controls(g,f)
  elif f.commons.on_site:f.commons.controls(g,f)
  if f.show_fps:
   g.card(g.rect(g.margin+126,23,79,32),SEA,16,0)
   g.txt(f.fps_label(),g.margin+165,38,14,g.PAPER,1,65)
  g.quiet.stick(g)
  if g.sim.is_solo() and f.neighbors.hello!="" and g.time<f.neighbors.hello_until:
   var center=g.view.x*.5
   var max_width=minf(606.,g.view.x-2.*(g.margin+210))
   var text=f.neighbors.hello
   var width=minf(max_width,g.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40)
   g.card(g.rect(center-width*.5,19,width,42),SEA,21,1,LINE)
   g.txt(text,center,40,17,g.WHITE,1,width-30.)
  g.venues.legend.bubble(g,f)
  g.venues.dawn.bubble(g,f)
  _pier_speaker(g,f)
  f.patrol.hud(g,f)
  var wood=f.stage.district.forest
  if wood.riding:
   pill(g,g.view.x-g.margin-137,16,122,"下马" if g.language.chinese else "Dismount","woods:down")
   wood.lap.hud(g,f,wood)
  var item=f.action_info(g)
  var action=item.get("id","")
  if item.has("label") and action!="":g.quiet.action_button(g,item.label,C+action,item.get("icon","chat"))
  elif action=="airport":g.quiet.action_button(g,"At the airport",C+action,"compass")
  elif action=="walk_resume":g.quiet.action_button(g,"Continue to "+f.guide.NAMES[f.stroll.site],C+action,"compass")
  elif action=="walk_scene":g.quiet.action_button(g,"School gate" if f.stroll.school else "Take a photo",C+action,"stories")
  elif action=="stop":
   var route=f.companions.route_label(g,f)
   var harbor=f.stage.district.harbor
   if f.guide.story.begins_with(harbor.PREFIX):route="Stop · "+harbor.LABELS[f.guide.story.trim_prefix(harbor.PREFIX)]
   if f.guide.story.begins_with("coast:"):
    var place={"coast:woods":["Maple Woods","枫林马厩"],"coast:swim":["White Beach","白沙滩泳区"],"coast:rov_post":["ROV station","水下搜寻站"]}.get(f.guide.story,["Meet on the beach","上岸会合"])
    route=("停止带路 · " if g.language.chinese else "Stop · ")+place[int(g.language.chinese)]
   g.quiet.action_button(g,route if route!="" else "Stop · "+f.guide.NAMES[f.guide.destination],C+action,"compass")
  elif action=="beach_date":g.quiet.action_button(g,"Date with "+g.Life.PEOPLE[g.Life.FirstDate.active(g.s).who],C+action,"chat")
  elif action=="walter":g.quiet.action_button(g,"Talk pool",C+action,"chat")
  elif action=="dawn":g.quiet.action_button(g,g.venues.dawn.label(),C+action,"chat")
  elif action=="sun":g.quiet.action_button(g,f.guide.NAMES[20] if g.experiences.outdoor.Climb.can_enter(g) else g.venues.sun.label(g,f),C+action,"compass")
  elif action=="camp":g.quiet.action_button(g,"Go to camp",C+action,"moon")
  elif action=="picnic":g.quiet.action_button(g,"Join picnic",C+action,"cupcake")
  elif action=="news":g.quiet.action_button(g,f.bulletin.TITLES.get(f.bulletin.site(g,f),"Bay Gazette"),C+action,"chat")
  elif action=="fair":g.quiet.action_button(g,f.commons.label(g,f),C+action,"chat")
  elif action=="pastime":g.quiet.action_button(g,g.venues.pastimes.near(f),C+action,"compass")
  elif action=="night_meet":
   var row=f.night_walk.Lines.ROWS[f.night_walk.active]
   g.quiet.action_button(g,g.Life.PEOPLE[row.who]+" · "+row.title,C+action,"moon")
  elif action=="short_ride":g.quiet.action_button(g,"Talk to Ben",C+action,"chat")
  elif action=="cafe":g.quiet.action_button(g,"Enter café",C+action,"cup")
  elif action=="drive":g.quiet.action_button(g,"Drive",C+action,"compass")
  elif action.begins_with("quay:"):
   var id=int(action.substr(5))
   g.quiet.action_button(g,"Enter "+f.guide.NAMES[id],C+action,"play_stars")
  elif action=="word_park":g.quiet.action_button(g,"Enter Word Park",C+action,"book")
  elif action.begins_with("passer:"):g.quiet.action_button(g,"Say hello",C+action,"chat")
  elif action=="cross":g.quiet.action_button(g,"Cross street",C+action)
  elif action.begins_with("door:"):
   var id=int(action.get_slice(":",1))
   var closed=f.night_walk.Book.closed(g,id)!=""
   var shop=f.guide.NAMES[id] if id>=f.guide.PARK else g.Life.ZH[id]
   g.quiet.action_button(g,"Enter "+shop+(" · Closed" if closed else ""),C+action)
  elif action.begins_with("neighbor:"):
   g.quiet.action_button(g,f.neighbors.label(int(action.get_slice(":",1))),C+action,"chat")
  elif action.begins_with("meet:"):
   var who=int(action.get_slice(":",1))
   g.quiet.action_button(g,"Talk to "+f.town.Data.PEOPLE[who].name,C+action,"chat")
  return
 family_walk(g,f)

# Keep the entry at the door. The speech tag belongs to the resident,
# so talking never replaces the cafe, post office or food truck action.
func _pier_speaker(g,f):
 var tale=g.venues.breakwater
 if tale==null:return
 var speaker=tale.speaker(g)
 if speaker=="":return
 var head=tale.anchor()
 var cam=f.stage.cam
 if not cam.is_position_in_frustum(head):return
 var pos=cam.unproject_position(head)*g.view/Vector2(f.stage.viewport.size)
 if pos.y<65 or pos.y>g.view.y-94:return
 var x=clampf(pos.x,g.margin+61.,g.view.x-g.margin-61.)
 var y=pos.y-25.
 var box=g.rect(x-42,y-15,84,30)
 if box.position.y<66 and box.end.x>g.view.x*.5-320 and box.position.x<g.view.x*.5+320 and g.time<f.neighbors.hello_until:return
 if box.position.y<68 and box.position.x<g.margin+217:return
 g.card(box,Color("173c43dc"),14,0)
 g.raw_txt(speaker,x,y-1,16,g.PAPER,1,75)

func _pier_menu(g):
 var tale=g.venues.breakwater
 if tale!=null:
  var box=g.rect(351,436,287,44)
  g.card(box,Color("6c3544"),15,3,LINE)
  g.pic("envelope",374,458,26)
  g.raw_txt(tale.title(g),395,457,16,g.GOLD,0,91)
  g.raw_txt(tale.label(g),625,457,15,g.PAPER,2,133)
  g.hit(box,C+"breakwater")
 var p=g.venues.passport
 if p!=null:
  var x=647 if tale!=null else 351
  var box=g.rect(x,436,860-x,44)
  g.card(box,g.NAVY,15,3,LINE)
  g.pic("play_stars",x+22,458,24)
  g.txt("Bay Passport",x+42,457,16,g.PAPER,0,104)
  g.raw_txt("★ %d/24"%p.Book.total_stars(g.s),846,457,15,g.GOLD,2,62)
  g.hit(box,C+"passport")

func family_walk(g,f):
 var x=g.margin
 var r=g.view.x-x
 var y=g.view.y-72
 var light=f.stage.hours
 var box=g.rect(x,16,177,44)
 g.card(box,SEA,22,2,LINE)
 g.pic("rain" if f.stage.rain else ("moon" if light==2 else "sun"),x+23,38,27)
 g.txt(g.sim.time_label() if f.preview<0 else SKY[light],x+66,37,17,g.PAPER,1,59)
 g.ui.draw_line(Vector2(x+99,29),Vector2(x+99,47),LINE,1.)
 g.txt(LEVEL[f.quality],x+127,37,16,g.PAPER,1,44)
 g.ui.draw_polyline(PackedVector2Array([Vector2(x+151,36),Vector2(x+156,41),Vector2(x+161,36)]),g.WHITE,1.7,true)
 g.hit(box,C+"menu")
 pill(g,x+186,16,96,"Home","home","house",true)
 pill(g,x+291,16,84,"Neighbors","people")
 pill(g,x+384,16,84,"Explore","shops")
 if f.show_fps:
  g.card(g.rect(x,69,91,31),SEA,15,0)
  g.txt(f.fps_label(),x+45,84,14,g.PAPER,1,72)
 pill(g,r-44,16,44,"","reset","compass")
 var eye=g.rect(r-98,16,44,44)
 g.card(eye,SEA,22,2,LINE)
 var center=eye.get_center()
 for sign_ in [-1,1]:
  var stroke=PackedVector2Array()
  for i in 21:
   var u=i*.1-1.
   stroke.append(center+Vector2(u*13,sign_*8.4*(1.-u*u)))
  g.ui.draw_polyline(stroke,g.PAPER,2.,true)
 g.ui.draw_circle(center,4.,g.PAPER,true,-1,true)
 g.hit(eye,C+"eye")
 g.quiet.stick(g)
 if f.at_cafe():
  pill(g,r-90,y,90,"Enter","cafe","cup",true)
  pill(g,r-195,y,96,"Order","order")
  r-=204.
 pill(g,r-117,y,117,"With Ruby","ruby","ruby",not f.at_cafe())

 District.prompt(g,f,r-128,y)

const SHORTCUTS=[
 ["guide","Town Map","map"],["people","Neighbors","chat"],["shops","Explore","grocery"],
 ["lodging","Lodging","house"],["english","Daily Chat","book"],["settings","View & Walk","compass"]
]

func menu(g,f):
 var today=g.venues.first_day.available(g)
 var review=g.venues.learning.Progress.due(g.s)
 var cafe=f.at_cafe()
 var extra=58 if today or cafe or review>=0 else 0
 var w=338
 var h=385+extra
 g.origin=Vector2(g.margin,16)
 g.card(g.rect(0,0,w,h),g.quiet.SHEET,22,5)
 if g.sim.is_solo():
  f.ride.menu(g)
  f.night_walk.Menu.menu(g)
  f.darts.menu(g)
  g.venues.friend_stories.menu(g,C+"friend_stories")
  g.venues.first_date.menu(g,C+"first_date")
  g.venues.daily.menu(g,C+"daily")
  g.button(351,372,119,58,"Chat",C+"casual",g.MINT,"",17)
  g.button(612,372,119,58,g.venues.camp.label(g).replace("  ·  ","·"),C+"camp",g.PAPER,"",17)
  g.button(741,372,119,58,"Bay Festival",C+"festival",g.CORAL,"",17)
  g.button(480,372,119,58,g.venues.friend_plans.label(g),C+"friends",g.GOLD,"",17)
  _pier_menu(g)
 if f.integrated and g.sim.is_solo():g.button(14,10,155,44,"Bay Life",C+"bay32",g.TEAL,"compass",18)
 else:g.txt(f.stage.district.name_at(f.point),21,32,22,g.INK,0,155)
 g.hit(g.rect(174,0,100,62),C+"menu")
 g.pic("rain" if f.stage.rain else ("moon" if f.stage.hours==2 else "sun"),194,32,24)
 g.txt(g.sim.time_label() if f.preview<0 else SKY[f.stage.hours],239,31,16,g.SLATE,1,62)
 g.close_btn(282,12,C+"back")
 if today:g.button(14,67,151 if cafe else 310,46,"New in Town",C+"first_day",g.NAVY,"planner",16)
 elif review>=0:
  var shop=f.guide.NAMES[review]
  g.button(14,67,151 if cafe else 310,46,"Review · "+shop,C+"order_review",g.NAVY,"book",16)
 if cafe:
  var split=today or review>=0
  g.button(173 if split else 14,67,151 if split else 310,46,"Order",C+"order",g.MINT,"cup",16)
 for i in SHORTCUTS.size():
  var item=SHORTCUTS[i]
  var x=14+(i%3)*105
  var y=70+extra+(i/3)*86
  var box=g.rect(x,y,100,78)
  g.card(box,g.quiet.SOFT,15,0)
  g.pic(item[2],x+50,y+25,30)
  g.txt("Home & Lodging" if item[0]=="lodging" and g.sim.is_solo() else item[1],x+50,y+58,15,g.INK,1,90)
  g.hit(box,C+item[0])
 for i in 3:
  var style=["walk","run","bike"][i]
  var text=["Walk","Run","Bike" if g.s.bike else "Garage"][i]
  g.button(14+i*105,h-121,100,43,text,C+style,g.TEAL if f.stage.travel==style else g.MINT,"",16)
 g.ui.draw_line(g.origin+Vector2(19,h-72),g.origin+Vector2(w-19,h-72),Color("183a4329"),1)
 g.button(14,h-60,85,45,"Photo",C+"eye",g.PALE,"",16)
 g.button(107,h-60,109,45,"Reset view",C+"reset",g.PALE,"",16)
 g.button(224,h-60,100,45,g.language.next_label(),C+"language",g.GOLD,"",17,true)

func bay_menu(g,f):
 var has_pass=g.venues.passport!=null and g.sim.is_solo()
 var panel_h=478 if has_pass else 426
 g.origin=((g.view-Vector2(824,panel_h))*.5).round()
 g.card(g.rect(0,0,824,panel_h),g.quiet.SHEET,24,5)
 g.txt("Bay Life",26,36,27,g.INK)
 g.button(213,11,258,48,"More adventures",C+"bay33",g.MINT,"compass",18)
 g.button(482,11,264,48,f.holiday.title(g),C+"bay34",g.TEAL,"sun",18)
 g.close_btn(760,14,C+"back")
 var rows=[
  ["address","Visit a neighbor","Find a door and ring the bell","chat","address"],
  ["pets","Pet companions","Meet a pet or go for a walk","cupcake","pets"],
  ["go_liner","Luxury cruise","Walk to Lantern Hall · 32","moon","liner"],
  ["go_yacht","Sail a yacht","Walk to Harbor Dash · 27","compass","yacht"],
  ["go_villa","Seaside courtyard","Open Build a Home, then Courtyard","house","build"],
  ["reduce_motion","Reduce motion","Motion reduced" if f.reduced_motion else "Full motion","sun",""]]
 for i in rows.size():
  var r=rows[i]
  var x=22+(i%2)*396
  var y=74+(i/2)*112
  var box=g.rect(x,y,384,100)
  var highlight=i==5 and f.reduced_motion
  g.card(box,g.MINT if highlight else g.quiet.SOFT,18,2)
  g.pic(r[3],x+37,y+49,38)
  g.txt(r[1],x+72,y+33,21,g.INK,0,264)
  g.txt(r[2],x+72,y+68,16,g.SLATE,0,290)
  if has_pass and g.venues.passport.enforced(g) and g.venues.passport.Book.requires_license(r[4]):
   var open=g.venues.passport.unlocked(g,r[4])
   var req=int(g.venues.passport.Book.GATES[r[4]][1])
   g.raw_txt("✓" if open else "★".repeat(req),x+368,y+24,15,g.TEAL if open else g.CORAL,2,48)
  g.hit(box,C+r[0])
 if has_pass:
  var stars=g.venues.passport.Book.total_stars(g.s)
  var passes=g.venues.passport.Book.read_state(g.s).passes
  g.button(22,414,780,48,"Bay Passport   ·   ★ %d / 24   ·   Day Passes %d"%[stars,passes],C+"passport",g.GOLD,"play_stars",17)

func lodging(g):
 var w=600
 var h=298 if g.sim.is_solo() else 228
 g.origin=Vector2((g.view.x-w)*.5,g.view.y-h-22).round()
 g.card(g.rect(0,0,w,h),SEA,23,4,LINE)
 g.pic("house",37,35,32)
 g.txt("Stay tonight",64,34,21,g.PAPER,0,146)
 g.txt("Walk there first. Decide on arrival.",219,35,15,g.MINT,0,313)
 g.close_btn(w-56,14,C+"back")
 if g.sim.is_solo():
  var title="Home  ·  Decorate" if g.sim.housed() else "Showroom  ·  Try it free"
  g.button(22,222,270,54,title,C+"home",g.GOLD,"house",18)
  g.txt("Furniture layouts save automatically." if g.sim.housed() else "Rent or buy to save your layout.",308,249,17,g.PAPER,0,270)
 var rent=g.sim.lease_label()
 if not g.sim.housed():
  rent="$%d a week"%g.s.rate
  if g.Life.LEASE_EVENT not in g.s.done:rent+="   ·   $80 deposit"
 var inn="Free tonight   ·   First 3 nights free" if g.s.day<=3 else "$24 a night"
 for i in 2:
  var x=22+i*286
  var target=g.rect(x,70,270,136)
  g.card(target,g.PAPER,15,2)
  g.txt("Bayview Apartments" if i==0 else "Harbor Inn",x+18,98,20,g.INK,0,191)
  g.txt("Rent or buy" if i==0 else "Overnight stays",x+18,124,15,g.SLATE)
  g.txt(rent if i==0 else inn,x+18,165,16,g.TEAL,0,237)
  g.txt("Go",x+248,98,16,g.SLATE,2)
  g.hit(target,C+("apartment" if i==0 else "inn"))

func options(g,f):
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("06182b55"))
 g.origin=Vector2((g.view.x-604.)*.5,(g.view.y-367.)*.5).round()
 g.card(g.rect(0,0,604,367),LIGHT,26,6,g.PAPER,2)
 g.txt("Coast Avenue",26,36,24)
 g.txt("Display & Travel",224,38,16,g.SLATE)
 g.close_btn(544,15,C+"back")
 g.txt("Graphics",27,104,17,g.SLATE)
 for i in 3:g.button(104+i*157,80,148,48,LEVEL[i],C+"level:"+str(i),g.TEAL if i==f.quality else g.PAPER)
 g.txt("Lighting",27,165,17,g.SLATE)
 for i in 4:g.button(104+i*118,141,109,48,"Auto" if i==0 else SKY[i-1],C+"light:"+str(i-1),g.TEAL if i-1==f.preview else g.PAPER,"",16)
 g.txt("Walk",27,226,17,g.SLATE)
 for i in f.STOPS.size():g.button(104+i*118,202,109,48,f.STOPS[i][0],C+"stop:"+str(i),g.PALE,"",16)
 g.txt("Drag to look around. Pinch to zoom. Time keeps running during light previews.",27,274,15,g.SLATE,0,542)
 g.button(24,301,147,45,"FPS  "+(f.fps_label() if f.show_fps else "Off"),C+"fps",g.MINT if f.show_fps else g.PAPER,"",15)
 g.button(182,301,195,45,g.language.next_label(),C+"language",g.MINT,"",17,true)
 g.button(388,301,190,45,"Keep walking",C+"back",g.GOLD,"",17)

func option(g,label,x,y,w,wrong,index,action="answer"):
 var box=g.rect(x,y,w,64)
 g.card(box,Color("ffd1b6") if wrong else g.PAPER,14,1)
 var split=label.rfind(" ",floori(label.length()*.60))
 if split<=0 or g.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<w-16:
  g.txt(label,x+w*.5,y+32,16,g.INK,1,w-18)
 else:
  g.txt(label.left(split),x+w*.5,y+21,16,g.INK,1,w-18)
  g.txt(label.substr(split+1),x+w*.5,y+43,16,g.INK,1,w-18)
 g.hit(box,C+action+":"+str(index))

func practice(g,f):
 var done=f.mode=="done"
 var choose=f.mode in ["child","respond"]
 var h=330 if choose else 198
 var line=g.sim.talks[f.deck][f.row]
 g.origin=Vector2((g.view.x-598.)*.5,g.view.y-h-20).round()
 g.card(g.rect(0,0,598,h),SEA,23,4,LINE)
 var paired=f.deck==15
 g.pic("ruby" if paired else "chat",35,32,37)
 var label="Parent asks, child replies"
 if choose:
  label="Ruby's turn" if paired else g.Life.ZH[f.deck]+"   ·   Pick a reply"
  if f.wrong>=0:label="Listen again and try another reply."
 if done:
  label="Reviewed this line with Ruby" if paired else "Review complete"
  if f.fresh:label="Saved to your journal"
 g.txt(label,62,31,17,g.GOLD)
 g.close_btn(540,11,C+"back")
 g.raw_txt(line[3 if done else 0],26,78,21,g.WHITE,0,536)
 if g.s.cn and line[2 if done else 1]!=line[3 if done else 0]:g.raw_txt(g.language.hint(line[3 if done else 0],line[2 if done else 1]),26,109,16,g.MINT)
 if choose:
  for i in 3:
   g.button(20,135+52*i,558,46,line[f.choices[i]],C+"answer:"+str(i),g.CORAL if f.wrong==i else g.PAPER,"",17,true)
  g.txt("Hear question",299,307,15,g.PAPER,1)
  g.hit(g.rect(211,287,176,42),C+"listen")
 else:
  g.button(23,135,146,45,"Listen again",C+"listen",g.MINT,"sound",16)
  g.button(348,135,226,45,"Keep walking" if done else "Child's turn",C+("back" if done else "child"),g.GOLD,"",17)
