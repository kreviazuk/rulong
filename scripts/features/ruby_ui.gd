extends RefCounted
const Book=preload("res://scripts/features/ruby_book.gd")
const C="screen/ruby/"
const PEACH=Color("ffdcc0")
const HOUR_COLORS=[Color("ffdf8b"),Color("abe4d6"),Color("d9ceff")]
const TIMES=["早晨","午后","傍晚"]
var shelf

func bubble_hud(g,pair):
 var x=g.margin+420
 var w=minf(375.,g.view.x-g.margin-197-x)
 if w<116:return
 g.card(g.rect(x,16,w,57),Color("fff2da"),21,3,g.WHITE,2)
 g.pic("ruby",x+29,44,45)
 g.txt("Ruby 的一天",x+59,32,15,g.TEAL,0,w-71)
 var line=pair[0] if g.FONT.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<w-70 or not g.s.cn else pair[1]
 g.txt(line,x+59,56,16,g.INK,0,w-72)
 g.hit(g.rect(x,16,w,57),"ruby")

func draw(g,f):
 var title={"hub":"Ruby 的一天","wait":"家庭日程","say":"告诉 Ruby 在哪里","ready":"轮到你说了","choose":"和 Ruby 商量","done":"今天的小进步","memory":"我们的回忆","album":"Ruby 的成长册"}[f.mode]
 if f.practice:title+="    ·    重练"
 g.panel(926,466,title,"ruby")
 if f.mode=="album":
  album(g,f)
  return
 if f.mode=="hub":
  g.button(223,12,125,46,"小剧场",C+"playhouse",g.GOLD,"play_meadow",16)
  g.button(356,12,117,46,"成长之路",C+"grow",g.MINT,"cupcake",16)
  if not f.memories.is_empty():
   var text="昨天的事" if f.echo_index<0 else ("回到今天" if f.echo_index==f.memories.size()-1 else "再听一件")
   g.button(481,12,172,46,text,C+"echo",PEACH,"chat",17)
  else:g.txt("第 %d 天   "%g.s.day+g.sim.time_label(),567,35,16,g.TEAL,1,163)
  g.button(663,12,182,46,"成长册  %d / 21"%f.book.records(g.sim).size(),C+"album",g.MINT,"book",17)
 elif f.mode!="wait":
  if f.mode in ["say","choose"]:g.button(583,12,137,46,"显示原文" if f.language=="audio" else "只听英语",C+"audio",g.PAPER,"",17)
  g.button(730,12,114,46,"中文 "+("开" if f.language=="cn" else "关"),C+"cn",g.MINT,"",16)
 g.card(g.rect(18,69,350,378),g.PAPER,17,2)
 f.stage.draw(g,25,76,336,323)
 var cap=f.row().title+"    ·    "+g.Life.ZH[g.Life.KEY.find(f.target(g))]
 if f.mode=="memory":cap="第 %d 天    ·    "%f.record(g).day+f.row().title
 if f.mode=="hub" and f.echo_index>=0:cap="Ruby 还记得昨天的"+TIMES[Book.ROOMS.find(Book.stories[f.memories[f.echo_index]].room)]
 elif f.mode=="hub":cap="%d 岁    ·    "%g.Life.GrowthBook.age(g.s)+cap
 g.txt(cap,193,424,17,g.INK,1,327)
 match f.mode:
  "hub":hub(g,f)
  "wait":wait_page(g,f)
  "say":say(g,f)
  "ready":ready(g,f)
  "choose":choose(g,f)
  "done":done(g,f)
  "memory":memory(g,f)

func lines(g,text,x,y,w,size,color):
 if g.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=w:
  g.txt(text,x,y,size,color,0,w)
  return
 var cut=0
 for i in text.length():
  if text[i]==" " and abs(text.length()/2-i)<abs(text.length()/2-cut):cut=i
 if cut==0:g.txt(text,x,y,size,color,0,w)
 else:
  g.txt(text.left(cut),x,y-12,size,color,0,w)
  g.txt(text.substr(cut+1),x,y+12,size,color,0,w)
func bubble(g,f,pair,y,h,op="listen",dad=false):
 var zh=f.language=="cn"
 g.card(g.rect(382,y,525,h),g.PAPER if dad else g.NAVY,17,2)
 if f.language=="audio" and not dad:g.txt("听听 Ruby 说了什么。",401,y+h*.5,18,g.MINT)
 else:
  lines(g,pair[0],400,y+h*.5-(15 if zh else 0),422,20,g.INK if dad else g.WHITE)
  if zh:g.txt(pair[1],400,y+h-20,16,g.SLATE if dad else g.MINT,0,423)
 g.button(839,y+h*.5-24,51,48,"",C+op,g.MINT if dad else g.GOLD,"sound")
func hub(g,f):
 bubble(g,f,f.speech,69,99)
 for i in 3:
  var key=f.book.current(g.sim,i)
  var row=Book.stories[key]
  var y=180+i*55
  var done=f.book.finished(g.sim,i)
  var avail=f.book.available(g.sim,i)
  var paused=not f.book.pending(g.sim,row.room).is_empty()
  var h="%02d:00"%Book.HOURS[i]
  var state="✓ 完成" if done else ("继续" if paused else ("可开始" if avail else h))
  var chosen=f.index==i
  g.card(g.rect(382,y,525,49),g.PAPER if not chosen else HOUR_COLORS[i],14,2,g.TEAL if chosen else null,2)
  g.pic("moon" if i==2 else "sun",409,y+24,27)
  g.txt(TIMES[i],434,y+24,16,g.INK)
  g.txt(row.title,495,y+24,17,g.INK,0,165)
  g.txt(g.Life.ZH[g.Life.KEY.find(f.book.place(g.sim,row.room))],679,y+24,15,g.SLATE,0,116)
  g.txt(state,885,y+24,16,g.TEAL,2,85)
  g.hit(g.rect(382,y,525,49),C+"slot:"+str(i))
 var n=f.index
 var label="去找 Ruby"
 var note="听她说，帮她找东西，再用英语接话。"
 if f.book.finished(g.sim,n):
  label="打开这段回忆"
  note="完成啦！可以在成长册里再练一次。"
 elif not f.book.available(g.sim,n):
  label="前往"+TIMES[n]+"    ·    %02d:00"%Book.HOURS[n]
  note="可以等小镇时间自然流逝，或跳到下个时段。"
 elif not f.progress(g).is_empty():
  label="接着上次玩"
  note="已经存到"+{"find":"寻找物品","say":"描述位置","choose":"亲子接话"}[f.progress(g).phase]+"这一步。"
 elif f.where(g)==f.target(g):label="和 Ruby 一起找"
 else:label="前往"+g.Life.ZH[g.Life.KEY.find(f.target(g))]+"找 Ruby"
 if f.echo_index>=0:note="这是昨天的回忆，点时段可以听今天的请求。"
 g.txt(note,645,361,16,g.TEAL,1,508)
 g.button(382,387,525,60,label,C+"go",g.GOLD,"ruby",19)

func wait_page(g,f):
 var end=Book.HOURS[f.index]
 g.card(g.rect(382,69,525,259),g.NAVY,16,2)
 g.pic("sun" if end==12 else "moon",645,122,60)
 g.txt(g.sim.time_label()+"    →    %02d:00"%end,645,202,32,g.GOLD,1)
 g.txt("小镇时间会一起跳过，其他安排也可能受影响。",645,252,17,g.WHITE,1,488)
 g.txt("不扣现金和体力，跳过后不能倒退。",645,291,16,g.MINT,1)
 g.button(382,379,214,67,"先不跳过",C+"cancel",g.PAPER)
 g.button(608,379,299,67,"确认到 %02d:00"%end,C+"wait",g.GOLD,"planner")

func reveal(g,f,label):
 g.card(g.rect(382,204,525,157),g.PAPER,17,2)
 g.txt("先试着自己说一遍",645,254,24,g.INK,1)
 g.txt(label,645,312,17,g.SLATE,1,494)
 g.button(382,390,525,57,"显示英语选项",C+"show",g.GOLD,"chat")
func say(g,f):
 var r=f.row()
 bubble(g,f,r.ask,69,99)
 if f.hidden:
  reveal(g,f,r.zh if f.language=="cn" else "Tell Ruby where it is.")
  return
 g.txt(r.zh if f.language=="cn" else "想想刚刚是在哪里找到的。",390,193,17,g.TEAL,0,500)
 var text=[]
 for n in f.chosen:text.append(r.say[n])
 var line=" ".join(text)
 if line=="":line="再试一次，先选开头。" if f.wrong else "点选短语，告诉 Ruby 在哪里。"
 elif f.wrong:line+="   …   从这里再试试。"
 g.card(g.rect(382,215,525,52),PEACH if f.wrong else g.PAPER,13,1)
 g.txt(line,645,240,19,g.INK,1,498)
 for i in f.pieces.size():
  var n=f.pieces[i]
  var taken=n in f.chosen
  var color=g.PALE if taken else (g.GOLD if f.hint and n==f.chosen.size() else g.MINT)
  var w=525 if i==2 and f.pieces.size()==3 else 257
  g.button(382+(i%2)*268,276+i/2*55,w,47,"✓ "+str(f.chosen.find(n)+1) if taken else r.say[n],"" if taken else C+"tile:"+str(n),color,"",18)
 var ready_now=f.pieces.size()==f.chosen.size()
 g.button(382,393,109,54,"撤销",C+"undo")
 g.button(501,393,109,54,"提示",C+"hint")
 g.button(620,393,287,54,"说出回答" if ready_now else "还差 %d 个短语"%(f.pieces.size()-f.chosen.size()),C+"submit" if ready_now else "",g.GOLD if ready_now else g.PALE)
func ready(g,f):
 g.txt("轮流说    ·    让孩子问，家长来回答",386,104,19,g.TEAL,0,516)
 bubble(g,f,f.row().ask,139,100,"ask")
 bubble(g,f,[" ".join(f.row().say),f.row().zh],250,108,"listen",true)
 g.button(382,387,525,60,"继续听 Ruby 说",C+"continue",g.GOLD,"chat")
func choose(g,f):
 bubble(g,f,f.speech,69,99)
 if f.hidden:
  reveal(g,f,"你会和她一起做，还是让她自己试试？")
  return
 g.txt("两种回应都可以，Ruby 会记得你的选择。",387,191,16,g.TEAL,0,512)
 for j in 2:
  var key=Book.BRANCHES[j]
  var pair=f.row()[key].line
  var y=212+j*122
  g.button(382,y,459,111,"",C+key,g.MINT if j==0 else PEACH)
  g.txt("一起做" if j==0 else "自己试",397,y+18,14,g.TEAL)
  lines(g,pair[0],397,y+(53 if f.language=="cn" else 64),429,18,g.INK)
  if f.language=="cn":g.txt(pair[1],397,y+91,15,g.SLATE,0,430)
  g.button(851,y+23,56,64,"",C+"hear:"+key,g.PAPER,"sound")
func done(g,f):
 var b=f.receipt
 bubble(g,f,f.row()[f.branch].line,69,97,"mine",true)
 bubble(g,f,f.speech,175,99)
 g.txt("不用提示，独立完成！" if b.clean else "记在成长册里，随时可以重练。",645,306,18,g.TEAL,1,515)
 var msg="重练不改变当时的决定，也不花时间。"
 if not f.practice:
  msg="经验 +%d     亲密 +%d     快乐 +%d     独立 +%d"%[b.xp,b.bond,b.joy,b.independence]
 g.txt(msg,645,348,17,g.SLATE,1,510)
 g.button(382,390,216,57,"成长册",C+"album",g.MINT,"book")
 g.button(610,390,297,57,"回到回忆" if f.practice else "看看今天的日程",C+"next",g.GOLD,"ruby")

func memory(g,f):
 var r=f.row()
 var rec=f.record(g)
 var route=r[rec.branch]
 var pairs=[r.ask,[" ".join(r.say),r.zh],r.question,route.line,route.reaction,route.later]
 var buttons=["ask","mine","question","line","reaction","later"]
 for i in pairs.size():
  var pair=pairs[i]
  var y=67+i*55
  var speaker="爸爸" if i in [1,3] else ("次日" if i==5 else "Ruby")
  g.card(g.rect(382,y,525,51),g.MINT if i in [1,3] else (PEACH if i==5 else g.PAPER),11,1)
  g.txt(speaker,393,y+26,14,g.TEAL,0,40)
  if i==5 and rec.day==g.s.day:
   g.txt("睡一晚，明天再来听 Ruby 怎么说。",438,y+26,16,g.INK,0,436)
   continue
  g.txt(pair[0],438,y+(15 if f.language=="cn" else 25),16,g.INK,0,408)
  if f.language=="cn":g.txt(pair[1],438,y+37,14,g.SLATE,0,408)
  g.button(854,y+3,47,44,"",C+buttons[i],g.PAPER,"sound")
 g.txt("重练 %d 次"%rec.reviews,390,424,16,g.SLATE)
 g.button(539,400,368,49,"重练这段日常",C+"again",g.GOLD,"ruby",17)

# One pre-rendered transparent layer for the whole album, reusing the room meshes.
func release():
 if is_instance_valid(shelf):shelf.free()
 shelf=null
func collection(g,f):
 release()
 shelf=SubViewport.new()
 shelf.own_world_3d=true
 shelf.size=Vector2i(1680,510)
 shelf.transparent_bg=true
 shelf.msaa_3d=Viewport.MSAA_2X
 shelf.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(shelf)
 var cam=Camera3D.new()
 shelf.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=5.1
 cam.position.z=7.
 cam.current=true
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-32,-24,0)
 light.light_energy=1.1
 shelf.add_child(light)
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=g.WHITE
 env.ambient_light_energy=.77
 var scene=WorldEnvironment.new()
 scene.environment=env
 shelf.add_child(scene)
 var grey=StandardMaterial3D.new()
 grey.albedo_color=Color("dbd0b8")
 grey.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var records=f.book.records(g.sim)
 for i in 3:
  for j in 7:
   var id=f.book.by_room[Book.ROOMS[i]][j+1]
   var model=MeshInstance3D.new()
   model.mesh=f.room.prop(Book.stories[id].item)
   shelf.add_child(model)
   if not records.has(id) or (f.filter and not records[id].retry):model.material_override=grey
   var box=model.mesh.get_aabb()
   model.rotation=Vector3(.25,-.32,-.06)
   model.scale=Vector3.ONE*(.87/maxf(box.size.y,box.size.x*.64))
   model.position=Vector3((j-3)*2.4,(1-i)*1.7+.20,0)-model.basis*box.get_center()
func album(g,f):
 g.button(278,12,153,47,"亲子小剧场",C+"playhouse",g.GOLD,"play_meadow",16)
 var stats=f.book.growth(g.sim)
 var records=f.book.records(g.sim)
 g.button(441,12,174,47,"成长之路 · %d 岁"%g.Life.GrowthBook.age(g.s),C+"grow",g.MINT,"cupcake",16)
 g.button(626,12,218,47,"全部日常" if f.filter else "只看待练  %d"%stats.retry,C+"filter",g.MINT,"book",17)
 g.card(g.rect(19,68,888,64),g.NAVY,15,2)
 var items=[["快乐",stats.joy],["亲密",stats.bond],["独立",stats.independence],["独立答对",stats.english]]
 for n in 4:
  var x=40+n*221
  g.txt(items[n][0],x,89,16,g.MINT)
  g.txt(str(items[n][1])+(" / 21" if n==3 else ""),x+177,89,18,g.WHITE,2)
  g.bar(x,111,177,float(items[n][1])/(21 if n==3 else 100),g.GOLD)
 for i in 3:
  var y=145+i*85
  g.card(g.rect(18,y,43,78),HOUR_COLORS[i],12,1)
  for n in 2:g.txt(TIMES[i][n],40,y+26+n*25,18,g.INK,1)
  for j in 7:
   var key=f.book.by_room[Book.ROOMS[i]][j+1]
   var rec=records.get(key,{})
   var own=not rec.is_empty() and (not f.filter or rec.retry)
   var x=69+j*120
   var label="第 %d 天"%(j+1)
   if own:label=Book.stories[key].title
   g.card(g.rect(x,y,112,78),g.PAPER if own else g.PALE,13,2)
   g.txt(label,x+56,y+64,14,g.INK if own else g.SLATE,1,106)
   if own:
    g.hit(g.rect(x,y,112,78),C+"view:"+key)
    if rec.retry:g.ui.draw_circle(g.origin+Vector2(x+99,y+14),5.2,g.CORAL)
 if is_instance_valid(shelf):g.ui.draw_texture_rect(shelf.get_texture(),g.rect(65,145,840,255),false)
 var line="每次完成一个新故事，留下当时的小物件。点亮后可以重听和重练。"
 if f.filter:line="带红点的日常可以再练一次。" if stats.retry>0 else "没有待练的日常，明天继续吧！"
 g.txt(line,463,429,17,g.TEAL,1,840)
