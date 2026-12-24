extends RefCounted

# Preview the two casts in the live street. No change to the simulation or
# its save is made until the player explicitly accepts the starting story.
const PAGE="screen/opening"
const C=PAGE+"/"
var selected="solo"

var lens=[]
var switching=false
var active_mode=""
var other_day=0

func register(v):
 v.add_screen("opening",draw,back,command)

func switch_preview(g):
 if g.slots==null or not g.sim.local:return
 var dest=g.Life.new(true,g.slots.alternate(g.sim),true)
 if dest.source=="blocked" or (not dest.choosing and dest.is_solo()==g.sim.is_solo()):
  g.notice("另一个存档无法读取，原文件已保留")
  return
 other_day=0 if dest.choosing else dest.s.day
 switching=true
 active_mode="solo" if g.sim.is_solo() else "family"
 selected="family" if g.sim.is_solo() else "solo"
 var stage=g.venues.coast.stage
 lens=[stage.orbit,stage.zoom,stage.elevation]
 start(g)

func start(g):
 if g.sim.choosing or switching:
  var f=g.venues.coast
  f.open(g)
  f.stage.orbit=-.39
  f.stage.zoom=3.65
  f.stage.elevation=.03
  preview(g)
 g.display(PAGE)

func preview(g):
 var f=g.venues.coast
 f.stage.set_companion(selected=="family")
 update(g,0.)

func update(g,dt):
 if not g.sim.choosing and not switching:return
 var f=g.venues.coast
 var stage=f.stage
 stage.resize(g.view)
 stage.cam.h_offset=-1.30
 if stage.mirror:stage.mirror.h_offset=stage.cam.h_offset
 stage.update(dt,f.STOPS[0][1],PI-.74,false,dt==0.)
 f.town.update(g,f,dt)

func back(g):
 if switching:
  switching=false
  var f=g.venues.coast
  var stage=f.stage
  stage.cam.h_offset=0.
  if stage.mirror:stage.mirror.h_offset=0.
  stage.set_companion(g.sim.with_ruby())
  stage.orbit=lens[0]
  stage.zoom=lens[1]
  stage.elevation=lens[2]
  stage.update(0.,f.point,f.heading,false,true)
  f.show(g,"walk")
  return
 # Leaving before accepting a choice must leave an empty slot empty.
 if not g.testing:g.get_tree().quit()

func command(g,op):
 if g.sim.source=="blocked":
  if op=="exit":back(g)
  if op=="retry" and not g.testing:g.get_tree().reload_current_scene()
  return
 if not g.sim.choosing and not switching:return
 if op=="back":
  back(g)
  return
 if op in ["solo","family"] and selected!=op:
  selected=op
  preview(g)
 elif op=="begin" and switching:
  if selected==active_mode:
   back(g)
  elif not g.slots.switch_to(g.sim):g.notice("切换失败，当前进度已保留")
  elif not g.testing:
   g.venues.coast.close(g)
   g.get_tree().reload_current_scene()
 elif op=="begin" and g.sim.choose_start(selected):
  if g.sim.source=="blocked":return
  var f=g.venues.coast
  f.stage.cam.h_offset=0.
  if f.stage.mirror:f.stage.mirror.h_offset=0.
  g.venues.people.sync(g)
  f.jump(g,0)

func draw(g):
 if g.sim.source=="blocked":
  g.panel(610,286,"暂时无法读取进度","book",C+"exit")
  g.txt("没有找到可正常读取的存档。",30,107,21)
  g.txt("已暂停自动保存，原文件会保留。请检查存储空间或恢复备份。",30,153,16,g.SLATE,0,552)
  g.button(26,206,268,54,"退出游戏",C+"exit",g.PAPER)
  g.button(310,206,272,54,"重新读取",C+"retry",g.GOLD)
  return
 var stage=g.venues.coast.stage
 g.ui.draw_texture_rect(stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 # Soft falloff on the left keeps the shop and the people in full daylight.
 var dark=Color("092537f7")
 var clear=Color("09253700")
 var h=g.view.y
 var x=g.margin+27
 var edge=x+306
 g.ui.draw_rect(Rect2(0,0,edge,h),dark)
 g.ui.draw_polygon(PackedVector2Array([Vector2(edge,0),Vector2(edge+245,0),Vector2(edge+245,h),Vector2(edge,h)]),PackedColorArray([dark,clear,clear,dark]))
 g.origin=Vector2(x,(h-428)*.5).round()
 g.txt("M A P L E   B A Y",2,17,16,g.GOLD)
 g.ui.draw_line(g.origin+Vector2(154,18),g.origin+Vector2(225,18),Color("ffca5299"),1.5,true)
 g.txt("枫叶湾",0,65,49,g.PAPER)
 if switching:g.close_btn(304,3,C+"back")
 g.txt("两份存档，分别保存进度" if switching else "第一天，想怎样开始？",2,119,19,Color("d9e9e8"))
 option(g,155,"solo","人生模式","独自来到小镇，找工作、租房、学英语。")
 option(g,245,"family","家庭模式","牵着女儿 Ruby 的手，一起逛街、回家。")
 var action="开始生活"
 if switching:
  if selected==active_mode:action="返回当前存档"
  elif other_day>0:action="继续游戏"
  else:action="创建独立存档"
 g.button(0,348,346,56,action+"    →",C+"begin",g.GOLD,"",21)
 g.txt("切换会自动保存。下次接着上次的存档玩。" if switching else "确认后自动保存，下次直接继续。",173,424,14,Color("c1d5da"),1,344)

func option(g,y,key,title,caption):
 var on=key==selected
 var box=g.rect(0,y,346,78)
 g.card(box,g.PAPER if on else Color("244354df"),17,2,g.GOLD if on else Color("ffffff44"),2 if on else 1)
 var center=g.origin+Vector2(27,y+39)
 g.ui.draw_circle(center,10,g.TEAL if on else Color("9abac3"),false,2,true)
 if on:g.ui.draw_circle(center,5.5,g.TEAL,true,-1,true)
 g.txt(title,51,y+24,21,g.INK if on else g.WHITE)
 if switching:
  var tag="当前  ·  第 %d 天"%g.s.day if key==active_mode else ("新存档" if other_day==0 else "第 %d 天"%other_day)
  g.txt(tag,326,y+25,15,g.TEAL if on else g.GOLD,2,148)
 g.txt(caption,51,y+54,15,g.SLATE if on else Color("d9e9e8"),0,282)
 g.hit(box,C+key)
