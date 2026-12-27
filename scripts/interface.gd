extends "res://scripts/city.gd"

var language=preload("res://scripts/features/language.gd").new()
const FONT=preload("res://assets/maple.ttf")
const INK=Color("183a43")
const NAVY=Color("163f46")
const SLATE=Color("48686a")
const CREAM=Color("fff4d9")
const PAPER=Color("fffdf5")
const GOLD=Color("ffca52")
const PALE=Color("f4e6ca")
const CORAL=Color("d75539")
const MINT=Color("c5efd5")
const TEAL=Color("14756b")
const WHITE=Color("ffffff")
var ui=Control.new()
var hitboxes=[]
var styles={}
var imgs={}
var page=""
var focus=-1
var origin=Vector2.ZERO
var message=""
var expires=0.0
var margin=22.0
var site=0
var site_page=0
var phone_page=0
var speaker=""
var page_number=0
var records_list=[]
var book_mode=0
var ride=false
var diary_id=0
var hint=false
var quiet=preload("res://scripts/quiet_ui.gd").new()
var air=preload("res://scripts/features/weather_fx.gd").new()
var scenic=false
var site_expanded=false
var hello_until=0.0

func toggle_language():
 var saved=language.toggle()
 if not saved:notice("Language changed for this session only.")
 hitboxes.clear()
 ui.queue_redraw()

func setup_ui():
 ui.set_meta("maple_language",language)
 ui.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(ui)
 ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.draw.connect(Callable(self,"paint"))
func rect(x,y,w,h):return Rect2(origin+Vector2(x,y),Vector2(w,h))
func card(box,bg,rad=15,drop=3,stroke=null,border=1):
 var id=[bg,rad,drop,stroke,border]
 if not styles.has(id):
  var sb=StyleBoxFlat.new()
  sb.bg_color=bg
  sb.set_corner_radius_all(rad)
  sb.corner_detail=8
  sb.shadow_color=Color(.046,.125,.155,.28)
  sb.shadow_offset=Vector2(0,drop)
  sb.shadow_size=drop
  if stroke!=null:
   sb.set_border_width_all(border)
   sb.border_color=stroke
  styles[id]=sb
 ui.draw_style_box(styles[id],box)
func txt(value,x,y,size=18,col=INK,align=0,width=520):
 raw_txt(language.display(value),x,y,size,col,align,width)
func raw_txt(t,x,y,size=18,col=INK,align=0,width=520):
 var w=FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if w>width:
  size=maxi(10,floori(size*width/w))
  w=FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var pos=origin+Vector2(x-w*.5*align,y+(FONT.get_ascent(size)-FONT.get_descent(size))*.5)
 ui.draw_string(FONT,pos.round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func pic(key,x,y,sz=32):
 if not imgs.has(key):imgs[key]=load(Venues.icon_path(key))
 ui.draw_texture_rect(imgs[key],rect(round(x-sz/2),round(y-sz/2),sz,sz),false)
func hit(box,id):
 if id!="":hitboxes.append([box,id])
func get_hit(point):
 for j in range(hitboxes.size()-1,-1,-1):
  if hitboxes[j][0].has_point(point):return hitboxes[j][1]
 return ""
func button(x,y,w,h,label,id,bg=PAPER,icon="",sz=18,verbatim=false):
 var box=rect(x,y,w,h)
 var ink=CREAM if bg in [TEAL,NAVY,CORAL] else INK
 card(box,bg,mini(15,int(h/2)),3,Color(.1,.2,.22,.07))
 var c=Vector2(x+w*.5,y+h*.5)
 var pad=13 if icon!="" else 0
 if icon!="":
  if label=="":pic(icon,c.x,c.y,mini(36,h-7))
  else:pic(icon,x+24,c.y,28)
 if label!="":raw_txt(label if verbatim else language.display(label),c.x+pad,c.y-1,sz,ink,1,w-17-pad*2)
 hit(box,id)
func bar(x,y,w,val,bg=TEAL):
 card(rect(x,y,w,8),Color("e8dcc2"),4,0)
 if val>0:card(rect(x,y,maxf(8,w*minf(val,1)),8),bg,4,0)
func close_btn(x,y,id="back"):
 card(rect(x,y,42,42),Color("f0e6d0"),21,0)
 for sign_ in [-1,1]:
  ui.draw_line(origin+Vector2(x+14,y+21+7*sign_),origin+Vector2(x+28,y+21-7*sign_),INK,3,true)
 hit(rect(x-1,y-1,44,44),id)
func panel(w,h,title,icon="",id="back",shade=true):
 if shade:ui.draw_rect(Rect2(Vector2.ZERO,view),Color(.027,.096,.13,.48 if sim.has_child() else .30))
 origin=((view-Vector2(w,h))*.5).round()
 if sim.has_child():card(rect(0,0,w,h),CREAM,23,7,Color("fffaf0"),2)
 else:card(rect(0,0,w,h),quiet.SHEET,22,5)
 if icon!="":pic(icon,39,35,38)
 txt(title,69 if icon!="" else 24,34,24,INK,0,w-155)
 close_btn(w-59,14,id)
func notice(value):
 message=value
 expires=time+2.9
func joy_origin():return Vector2(margin+56,view.y-68) if s.compact or not sim.has_child() else Vector2(margin+78,view.y-85)
func joystick():
 var c=joy_origin()
 ui.draw_circle(c,62,Color(.035,.16,.18,.34),true,-1,true)
 ui.draw_circle(c,61,Color(1,1,.93,.76),false,2,true)
 for i in 4:
  var dir=Vector2.from_angle(i*PI/2)
  var p=c+dir*51
  ui.draw_polyline(PackedVector2Array([p-dir*5+dir.orthogonal()*6,p,p-dir*5-dir.orthogonal()*6]),PAPER,2.6,true)
 var k=c+finger_axis*36
 ui.draw_circle(k+Vector2(0,3),27,Color(.07,.16,.2,.35),true,-1,true)
 ui.draw_circle(k,26,Color("fff6dc"),true,-1,true)
 ui.draw_circle(k,20,Color("ffe7a8"),true,-1,true)
func draw_hud():
 if not sim.has_child():
  quiet.stroll(self)
  return
 if s.compact:
  quiet.world(self)
  return
 var right=view.x-margin
 var w=view.x
 var h=view.y
 var left=margin
 card(rect(left,16,183,61),PAPER,20,4)
 air.icon(self,left+32,46,43)
 txt(sim.day_label(),left+61,33,14,SLATE)
 txt(sim.time_label(),left+61,57,22)
 txt(sim.weather(),left+162,57,13,TEAL,2)
 hit(rect(left,16,183,61),"settings")
 card(rect(left+193,17,117,44),PAPER,18,3)
 pic("cash",left+215,39,35)
 txt("$"+str(s.cash),left+266,38,18,INK,1,71)
 hit(rect(left+193,17,117,44),"bag")
 card(rect(left+319,17,89,44),PAPER,18,3)
 pic("bolt",left+340,39,30)
 txt(str(s.energy),left+379,38,18,INK,1,43)
 hit(rect(left+319,17,89,44),"bag")
 var menu=["map","book","phone"]
 for j in 3:
  var x=right-54-(2-j)*65
  button(x,16,54,54,"",menu[j],GOLD if j==2 else PAPER,menu[j])
 if s.bad.size()>0:ui.draw_circle(Vector2(right-68,20),6,CORAL)
 var q=sim.quest()
 var travel=auto_id>=0
 if room<0:
  var task="Go to "+Life.ZH[auto_id] if travel else q[1]
  card(rect(left,89,221,49),Color("153f47ee"),16,3)
  pic("compass",left+24,113,31)
  txt(task,left+48,112,16,PAPER,0,162)
  hit(rect(left,89,221,49),"stop" if travel else "go:"+str(q[0]))
  if travel:txt("Tap the task to stop",left+108,156,15,INK,1)
  draw_pins()
  for feature in venues.overlays:feature.world_draw(self)
  if not travel:
   button(left,148,221,48,"Ruby's list" if not sim.tasks.missing().is_empty() else "Cook with Ruby","guide",GOLD,"chat",16)
 else:
  card(rect(left,90,210,46),NAVY,15,2)
  txt(Life.EN[room],left+105,112,18,PAPER,1,190)
  var kind=venues.kind(room)
  button(left,146,210,48,"Shop with a cart" if kind=="market" else ("Shared kitchen" if kind=="kitchen" else "Errands"),"mission",GOLD,"compass",17)
  button(right-134,84,134,47,"Leave","leave",PAPER,"house",17)
 if venues.apps.has("jobs"):
  button(left,205,106,46,"Career","quick:jobs",MINT,"briefcase",17)
 if venues.apps.has("messages"):
  button(left+115,205,106,46,"Messages","quick:messages",PAPER,"envelope",17)
  draw_badge("messages",Vector2(left+211,208))
 if venues.apps.has("motors"):
  var y=82 if room<0 else 143
  button(right-195,y,93,46,"Drive" if s.extensions.get("motors",{}).get("active","")!="" else "Garage","quick:motors",MINT,"cab",16)
  button(right-94,y,94,46,"Home","quick:rent",PAPER,"keyring",16)
 joystick()
 var near=nearest()
 var action_at=Vector2(right-61,h-81)
 var id="use" if near>=0 else "go:"+str(q[0])
 ui.draw_circle(action_at+Vector2(0,4),53,Color(.1,.12,.13,.4),true,-1,true)
 ui.draw_circle(action_at,53,CREAM,true,-1,true)
 ui.draw_circle(action_at,48,GOLD,true,-1,true)
 pic(("chat" if room>=0 else "house") if near>=0 else "compass",action_at.x,action_at.y-15,39)
 txt(("Interact" if room>=0 else "Enter") if near>=0 else "Directions",action_at.x,action_at.y+19,20,INK,1)
 hit(Rect2(action_at-Vector2.ONE*54,Vector2.ONE*108),id)
 if near>=0:
  var bar_width=235
  var bx=(w-bar_width)*.5
  card(rect(bx,h-65,bar_width,44),Color("173e46e9"),21,3)
  txt((Life.PEOPLE[room+1]+"   ·   Talk") if room>=0 else Life.EN[near],w/2,h-44,16,PAPER,1,211)
  hit(rect(bx,h-65,bar_width,44),"use")
 if room<0:
  button(right-184,h-75,54,49,"","camera",PAPER,"compass")
  if s.bike:button(right-209,h-135,80,47,"Get out" if cycling() else "Ride","bicycle",PAPER,"",17)
  if s.day==1 and not s.employed and time<13 and not s.extensions.get("motors",{}).get("active",""):
   card(rect(w/2-169,h-115,338,35),Color("143843da"),17,1)
   txt("Tap a building to walk there. Swipe up to look up. Pinch to zoom.",w/2,h-98,15,WHITE,1,316)
func draw_pins():
 var goal=sim.quest()[0]
 for i in placements.size():
  if not signs[i][0].visible:continue
  var b=placements[i]
  if b.distance_to(pos)>13:continue
  var marked=i==goal
  if not marked and b.distance_to(pos)>8.7:continue
  var pin=at(b+Vector2(0,2.96),2.14 if marked else 2.35)
  if cam.is_position_behind(pin):continue
  var p=cam.unproject_position(pin)
  if p.y<84 or p.y>view.y-125 or p.x<margin+51 or p.x>view.x-margin-51:continue
  if marked:
   p.y+=sin(time*3)*3
   ui.draw_circle(p,17,INK,true,-1,true)
   ui.draw_circle(p,15,GOLD,true,-1,true)
   txt("!",p.x,p.y-1,21,INK,1)
   hit(Rect2(p-Vector2.ONE*23,Vector2.ONE*46),"go:"+str(i))
  elif nearest()!=i:
   card(Rect2(p-Vector2(45,16),Vector2(90,32)),PAPER,15,2)
   txt(Life.ZH[i],p.x,p.y-1,15,INK,1,82)
   hit(Rect2(p-Vector2(46,19),Vector2(92,38)),"go:"+str(i))
func draw_map():
 panel(888,461,"Maple Bay   ·   "+("Take a bus" if ride else "Town Map"),"map")
 txt("Fare $3   ·   10 min" if ride else "Pick a destination to walk to the door",805,34,16,TEAL,2,350)
 var q=sim.quest()[0]
 card(rect(17,72,854,316),Color("98d2c1"),17,0)
 for r in 3:
  var y=84+r*100
  for c in 5:
   var i=GRID[r][c]
   var x=29+c*167
   var active=i==q
   var color=GOLD if active else (MINT if s.visit.has(str(i)) else PAPER)
   button(x,y,155,86,"","bus:"+str(i) if ride else "go:"+str(i),color)
   txt(Life.ZH[i],x+77,y+26,18,INK,1,143)
   txt(Life.JOB[i],x+77,y+54,14,SLATE,1,146)
   if nearest()==i:
    ui.draw_circle(origin+Vector2(x+13,y+12),7,TEAL)
    ui.draw_circle(origin+Vector2(x+13,y+12),4,PAPER)
 if not ride and venues.apps.has("motors"):
  txt("Gold = suggested    ·    Green dot = you    ·    Mint = visited",36,422,16,SLATE,0,559)
  button(634,398,235,48,"Travel & Directions","motor_map",GOLD,"cab")
 else:txt("Gold = suggested    ·    Green dot = you    ·    Mint = visited",444,419,16,SLATE,1,807)
func draw_page_buttons(x,y,w,op,index,count):
 var bw=minf((w-94)*.5,170)
 button(x,y,bw,44,"Previous",op+":-1",MINT,"",16)
 button(x+w-bw,y,bw,44,"Next",op+":1",MINT,"",16)
 txt(str(index+1)+" / "+str(count),x+w*.5,y+22,16,TEAL,1,w-2*bw-10)
func draw_badge(app_id,p):
 var number=venues.unread(self,app_id)
 if number<=0:return
 ui.draw_circle(origin+p,12,CORAL,true,-1,true)
 txt(str(mini(99,number)),p.x,p.y-1,14,WHITE,1,22)
const PHONE_CAPACITY=15
func draw_phone():
 if not sim.has_child():
  quiet.town_menu(self)
  return
 if s.compact:
  quiet.phone(self)
  return
 panel(782,468,"My Phone","phone")
 button(154,12,141,46,"Family Theater","playhouse",GOLD,"play_meadow",16)
 button(303,12,141,46,"Ruby's Day","ruby",Color("ffdfbb"),"ruby",16)
 var apps=venues.phone_apps(self)
 var count=maxi(1,ceili(apps.size()/float(PHONE_CAPACITY)))
 phone_page=posmod(phone_page,count)
 var start=phone_page*PHONE_CAPACITY
 var paged=count>1
 button(452,12,124,46,"Seasons","seasons",MINT,"planner",16)
 button(584,12,128,46,"Language Log","learning",GOLD,"book",16)
 var dy=87 if paged else 105
 for j in mini(PHONE_CAPACITY,apps.size()-start):
  var a=apps[start+j]
  var x=21+j%5*150
  var y=70+j/5*dy
  var color=MINT if a[2] in ["app/jobs","app/motors"] else (GOLD if a[2] in ["app/messages","app/stories"] else PAPER)
  if a[2]=="app/stall":color=Color("ffdcc4")
  button(x,y,140,dy-9,"",a[2],color)
  pic(a[0],x+70,y+(23 if paged else 30),36 if paged else 43)
  txt(a[1],x+70,y+(57 if paged else 72),17,INK,1,128)
  if a[2].begins_with("app/"):draw_badge(a[2].trim_prefix("app/"),Vector2(x+111,y+20))
 if paged:draw_page_buttons(21,335,739,"page_phone",phone_page,count)
 button(21,391,493,56,"Today   ·   "+sim.quest()[1],"go:"+str(sim.quest()[0]),TEAL,"compass",18)
 button(524,391,238,56,"Errands  "+str(sim.tasks.completed())+" / "+str(sim.tasks.total_jobs()),"logbook",GOLD,"book",17)
func draw_bag():
 panel(622,403,"Backpack   ·   $"+str(s.cash),"cash")
 if sim.is_solo():
  button(252,13,144,45,"Groceries","market_bag",MINT,"play_market",16)
  button(405,13,145,45,"Snack bag ×%d"%Life.CafeItems.total(s),"pastries",CREAM,"cupcake",16)
 else:button(359,13,185,45,"Snack bag  ×%d"%Life.CafeItems.total(s),"pastries",CREAM,"cupcake",16)
 var items=["Savings    $"+str(s.bank),"Energy   "+str(s.energy)+" / 100","Meal kits    "+str(s.meals)+" kits","Bread    "+str(s.bread)+" pcs","Flowers    "+str(s.flowers)+" bunches","Bike    "+("Owned" if s.bike else "Not owned"),"Served    "+str(s.orders)+" guests","Today's pay    $"+str(s.pay)]
 if s.extensions.has(Life.CafePaths.KEY):items[6]="Café shifts    %d"%sim.careers.record("barista").shifts
 for j in items.size():
  var x=22+j%2*295
  var y=77+j/2*54
  card(rect(x,y,283,47),PAPER,12,0)
  txt(items[j],x+16,y+23,17,INK)
 txt(sim.lease_label() if sim.housed() else "First three nights free at the inn. Then $24 a night.",311,313,16,TEAL,1)
 button(23,338,185,46,"Eat bread  +15 energy","eat",GOLD)
 button(218,338,212,46,"Drink  ×%d  +12 energy"%s.coffee,"sip",MINT,"cup",16)
 button(440,338,160,46,"Back","close",TEAL)
func draw_settings():
 panel(716,418,"Settings & Help","compass")
 button(284,12,128,46,language.next_label(),"language",GOLD,"",17,true)
 button(423,12,217,46,("Layout   " if sim.has_child() else "Task tips   ")+("Minimal" if s.compact else "Full"),"compact",MINT if s.compact else PAPER)
 var guide=["Walk with the stick or tap a spot. Swipe to look around and pinch to zoom.","Tap a task, then an object. Tap the speaker for audio. Progress saves automatically.","Tap the eye or press H to hide controls. Tap to restore. Open More for activities." if s.compact else "Press H to hide controls and tap to restore. Minimal hides street shortcuts.","Arrows to move, A / Space to select, B / Esc to go back, X for map, Y for phone.","Work up to two shifts. Cook at home or sleep at the inn. Time stops at 23:00."]
 if not sim.has_child():
  guide[1]="Tap the clock for the map, your bag or a trip to the coast."
  guide[2]="In shops, tap More for activities. Press H or open Travel for a clear view."
 for i in guide.size():txt(guide[i],27,93+i*36,16,SLATE,0,662)
 button(22,275,218,51,"Hints   "+("On" if s.cn else "Off"),"cn",MINT if s.cn else PAPER)
 button(249,275,218,51,"Clock   "+("On" if s.pace else "Off"),"pace",MINT if s.pace else PAPER)
 button(476,275,216,51,"Try first   "+("On" if s.recall else "Off"),"recall",MINT if s.recall else PAPER)
 button(22,343,174,53,"Wardrobe","wardrobe",GOLD,"ruby" if sim.has_child() else "house",17)
 button(207,343,214,53,"Sound · "+["Off","Nature","Nature & music"][int(s.soundscape)],"soundscape",MINT,"sound",16)
 button(432,343,260,53,"Save & continue","save",TEAL)
func draw_diary():
 panel(720,426,"My Journal","house")
 if sim.has_child():
  var shows=venues.people.playhouse.book.yesterday(sim)
  button(203,12,189,47,"Yesterday's Show" if not shows.is_empty() else "Family Theater","playhouse",GOLD,"play_meadow",16)
  button(405,12,229,47,"Ruby's Thoughts" if not venues.people.ruby.book.memories(sim).is_empty() else "Ruby's Day","ruby",Color("ffdfbb"),"ruby",16)
 var count=s.diary.size()
 var live=diary_id==count
 var data={"day":s.day,"lines":s.today,"cash":s.cash,"earned":s.pay} if live else s.diary[diary_id]
 card(rect(22,76,676,258),PAPER,14,1)
 txt("Day "+str(int(data.day))+"     ·     Maple Bay",46,104,23,TEAL)
 txt("Pay $%d   ·   Cash $%d"%[data.earned,data.cash],672,105,15,SLATE,2)
 var lines=data.lines
 if not lines.size():txt("A new day begins by the sea.",47,174,21)
 for j in mini(lines.size(),7):txt(lines[lines.size()-mini(lines.size(),7)+j],46,144+j*26,17,INK,0,626)
 button(22,351,149,53,"Previous","journal:-1")
 txt("Today" if live else str(diary_id+1)+" / "+str(count),360,377,18,TEAL,1)
 button(549,351,149,53,"Next","journal:1")
func draw_friends():venues.people.directory(self)
