extends RefCounted

# Practice tickets belong to the shift, never to the player's own purchases.
# Only the shared barista settlement can alter time, wages and career points.
const Menu=preload("res://scripts/features/cafe_items.gd")
const ID="cafe_shift"
const PAGE="screen/"+ID
const CMD=PAGE+"/"
const TITLES=["柜台点单","临时改口","售后处理"]
const TOTAL=3
const FACES={"Sam":9,"Lena":4,"Dev":3,"Kim":6,"Robin":14,"Ava":7,"Iris":10,"Jules":20,"Max":8}
const MILK=Color("fff2d7")
const BROWN=Color("935635")
const ROSE=Color("ffded3")
# Drink and pastry IDs match the illustrated menu. The second and third
# tickets put an earlier or incorrect item on the tray before the repair.
const CASES=[
 [
  {"guest":"Sam","en":"A latte and a blueberry muffin, please. Can I get them to go?",
   "zh":"一杯拿铁和一个蓝莓松饼，可以打包吗？","goal":[0,7],
   "say":[["Of course. I'll pack them for you.","当然，我给您打包。"],["I'll bring them to your table.","我送去您的桌上。"],["Just the muffin, then?","那只要松饼吗？"]]},
  {"guest":"Lena","en":"Tea and a slice of strawberry cake, please. Could we have two forks?",
   "zh":"一杯茶和一块草莓蛋糕，能给我们两把叉子吗？","goal":[5,8],
   "say":[["Sure, I'll get you two forks.","好的，我拿两把叉子来。"],["Two slices of cake, coming up.","两块蛋糕，马上好。"],["One fork and two teas, right?","一把叉子、两杯茶，对吗？"]]},
  {"guest":"Dev","en":"A cold brew and a croissant, please. I'll have them here.",
   "zh":"一杯冷萃和一个牛角包，在店里吃。","goal":[6,9],
   "say":[["Great. I'll bring them to your table.","好，我给您送到桌上。"],["I'll wrap everything to go.","我会全部打包。"],["Would you like another cold brew instead of food?","把点心换成另一杯冷萃吗？"]]}
 ],
 [
  {"guest":"Kim","en":"Actually, could I switch my coffee to a mocha? I'll keep the cookie.",
   "zh":"能把咖啡换成摩卡吗？曲奇照旧。","goal":[2,10],"tray":[4,10],
   "say":[["A mocha instead of coffee. Got it.","咖啡换摩卡，明白了。"],["Just coffee and a cookie, then.","那就咖啡和曲奇。"],["Sure. I'll take the cookie off.","好，我把曲奇去掉。"]]},
  {"guest":"Robin","en":"On second thought, a cinnamon roll instead of the croissant. Same tea, please.",
   "zh":"想了想，牛角包换肉桂卷吧。茶不变。","goal":[5,11],"tray":[5,9],
   "say":[["I'll swap the pastry and keep the tea.","我给您换点心，茶不变。"],["Two pastries and no tea, right?","两份点心，不要茶，对吗？"],["Of course. I'll swap the tea for coffee.","好的，茶换成咖啡。"]]},
  {"guest":"Ava","en":"Make that a cappuccino, not a latte. I'd still like the strawberry cake.",
   "zh":"拿铁改成卡布奇诺。草莓蛋糕还要。","goal":[1,8],"tray":[0,8],
   "say":[["One cappuccino. The cake stays.","一杯卡布奇诺，蛋糕照旧。"],["A latte without the cake, then.","那就一杯拿铁，不要蛋糕。"],["A cappuccino and a latte, right?","一杯卡布奇诺和一杯拿铁，对吧？"]]}
 ],
 [
  {"guest":"Iris","en":"Excuse me, my Americano came without the blueberry muffin I ordered.",
   "zh":"打扰了，我只拿到了美式，还少一个蓝莓松饼。","goal":[3,7],"tray":[3,-1],
   "say":[["Sorry about that. I'll get your muffin now.","抱歉，我这就给您补上松饼。"],["I'll make you a second Americano.","我再给您做一杯美式。"],["Would you like to pay for another muffin?","想再买一份松饼吗？"]]},
  {"guest":"Jules","en":"This is a latte. I ordered a cold brew. The cinnamon roll is right.",
   "zh":"这是拿铁，我点的是冷萃。肉桂卷没错。","goal":[6,11],"tray":[0,11],
   "say":[["My mistake. Let me replace the drink.","是我弄错了，我给您换饮料。"],["Let me replace the cinnamon roll.","我给您换一份肉桂卷。"],["Here's another latte for you.","再给您一杯拿铁。"]]},
  {"guest":"Max","en":"Sorry, I got cake instead of a croissant. The cappuccino is lovely.",
   "zh":"不好意思，我点的牛角包拿成了蛋糕。卡布奇诺很好喝。","goal":[1,9],"tray":[1,8],
   "say":[["I'm sorry. I'll bring the croissant right over.","抱歉，马上给您送牛角包。"],["I'll take the cappuccino back.","我把卡布奇诺收回去。"],["So you'd like a second slice?","您还想再要一块蛋糕吗？"]]}
 ]
]

var origin=""
var step=""
var number=0
var correct=0
var row={}
var cn=false
var clean=true
var warning=""
var choices=[]
var tray=[]
var goods=[]
var handled=[]
var receipt={}
var portrait:SubViewport
var prompt_size=19

func register(v):
 v.cafe_shift=self
 v.add_screen(ID,paint,close,command)
 v.add_action("cafe","service_shift","店员接待  ·  3 位顾客",start,eligible)

func eligible(g):
 return g.room==0 and g.s.employed

func start(g):
 if g.page==PAGE:return
 if g.room!=0:
  g.notice("到咖啡馆柜台才能接待顾客。")
  return
 if not g.s.employed:
  g.notice("先找 Mia 参加咖啡师面试。")
  return
 var reason=g.sim.careers.blocked()
 if reason!="":
  g.notice(reason)
  return
 origin=g.page if g.page in ["site",""] else "site"
 cn=false
 number=0
 correct=0
 handled=[]
 receipt={}
 _customer(g)

func _customer(g):
 row=CASES[number].pick_random()
 _portrait(g)
 prompt_size=19
 while prompt_size>16 and g.FONT.get_multiline_string_size(row.en,HORIZONTAL_ALIGNMENT_LEFT,267,prompt_size).y>93:
  prompt_size-=1
 clean=true
 warning=""
 choices=[0,1,2]
 choices.shuffle()
 tray=row.get("tray",[-1,-1]).duplicate()
 goods=[]
 for i in 2:
  var ids=[row.goal[i]]
  if tray[i]>=0 and tray[i]!=ids[0]:ids.append(tray[i])
  var pool=range(7) if i==0 else range(7,12)
  pool.shuffle()
  for id in pool:
   if ids.size()==3:break
   if id not in ids:ids.append(id)
  ids.shuffle()
  goods.append_array(ids)
 step="reply"
 g.display(PAGE)
 g.speak(row.en)

func _portrait(g):
 # Only the head and shirt mesh are needed. Render once per customer,
 # without animating a second scene behind the counter.
 _release_portrait()
 portrait=SubViewport.new()
 portrait.size=Vector2i(128,128)
 portrait.own_world_3d=true
 portrait.transparent_bg=true
 portrait.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(portrait)
 var lens=Camera3D.new()
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.position=Vector3(0,1.34,2.)
 lens.size=.98
 lens.far=4.
 var sky=Environment.new()
 sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.ambient_light_color=Color("fff5ea")
 sky.ambient_light_energy=.67
 sky.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 lens.environment=sky
 portrait.add_child(lens)
 lens.current=true
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-32,-27,0)
 light.light_energy=.48
 portrait.add_child(light)
 g.model("p%d_body"%FACES[row.guest],portrait,Vector3.ZERO,1.,.14)

func _release_portrait():
 if is_instance_valid(portrait):portrait.queue_free()
 portrait=null

func close(g):
 _release_portrait()
 step=""
 g.display(origin if g.room==0 else "")

func _answer(g,index):
 if index!=0:
  clean=false
  warning=["再听一下，顾客还有一个小要求。","听听顾客想改什么、保留什么。","先听清顾客拿错了什么或少了什么。"][number]
  return
 step="tray"
 warning=""
 g.display(PAGE)
 g.speak(row.say[0][0])

func _serve(g):
 if -1 in tray:
  warning="先选齐一杯饮品和一份点心。"
  return
 if tray!=row.goal:
  clean=false
  warning="再核对一下饮品和点心。"
  if tray[0]==row.goal[0]:warning="饮品没错，再确认一下点心。"
  elif tray[1]==row.goal[1]:warning="点心没错，再确认一下饮品。"
  return
 handled.append([row.guest,tray.duplicate(),clean])
 if clean:correct+=1
 warning=""
 if number+1<TOTAL:
  step="next"
  g.display(PAGE)
  g.speak("That's perfect. Thank you!")
  return
 # Enter a terminal state before the callback emits shift events. No
 # close, replay or second Serve command can issue another payroll.
 step="paid"
 _release_portrait()
 receipt=g.settle_shift("barista",correct,TOTAL)
 if receipt.is_empty():
  close(g)
  g.notice("班次未能结算，请核对上班条件。")
  return
 g.display(PAGE)
 g.speak("Thanks for your help today!")

func command(g,op):
 if g.page!=PAGE or step=="" or not eligible(g):return
 if step=="paid":
  if op=="done":close(g)
  return
 if op=="listen":g.speak(row.en)
 elif op=="cn":cn=not cn
 elif op=="next" and step=="next":
  number+=1
  _customer(g)
 elif op=="serve" and step=="tray":_serve(g)
 elif op in ["say:0","say:1","say:2"] and step=="reply":
  _answer(g,choices[int(op.right(1))])
 elif op.begins_with("item:") and step=="tray" and op.substr(5).is_valid_int():
  var i=int(op.substr(5))
  if i in range(goods.size()):
   tray[i/3]=goods[i]
   warning=""

func paint(g):
 g.panel(926,466,"店员接待","cup")
 if step=="paid":
  _slip(g)
  return
 g.txt("第 %d / 3 位    ·    "%(number+1)+TITLES[number],237,34,18,g.TEAL,0,295)
 g.button(577,12,134,45,"收起中文" if cn else "看中文",CMD+"cn",g.MINT,"",16)
 g.button(721,12,123,45,"再听",CMD+"listen",g.GOLD,"sound",17)
 g.card(g.rect(20,67,317,379),g.PAPER,17,2)
 g.card(g.rect(28,75,301,202),g.NAVY,14,0)
 var badge=g.rect(40,81,60,60)
 g.card(badge,[MILK,g.MINT,ROSE][number],13,0)
 if is_instance_valid(portrait):g.ui.draw_texture_rect(portrait.get_texture(),badge,false)
 g.txt(row.guest,114,111,22,g.GOLD)
 g.txt("顾客  0%d"%(number+1),306,111,15,g.MINT,2)
 g.ui.draw_multiline_string(g.FONT,g.origin+Vector2(46,163),row.en,HORIZONTAL_ALIGNMENT_LEFT,267,prompt_size,-1,g.WHITE)
 if cn:g.txt(row.zh,178,255,15,g.MINT,1,274)
 g.txt("当前托盘",39,305,17,g.INK)
 g.txt("小费  $%d"%(correct*3),316,305,16,g.TEAL,2)
 for i in 2:
  var x=36+i*145
  var id=tray[i]
  g.card(g.rect(x,324,139,110),MILK,12,0)
  if id<0:
   g.txt("饮品" if i==0 else "点心",x+69,383,17,BROWN,1)
  else:
   Menu.draw(g,id,x+29,327,80,80)
   g.txt(Menu.ITEMS[id].zh if cn else Menu.ITEMS[id].en,x+69,418,15,BROWN,1,129)
 if step=="reply":_replies(g)
 elif step=="tray":_selection(g)
 else:_success(g)

func _replies(g):
 g.txt("先回应顾客，再准备托盘",358,92,20,g.INK)
 for i in 3:
  var y=120+i*87
  var option=row.say[choices[i]]
  var box=g.rect(354,y,551,77)
  g.card(box,g.PAPER,13,2)
  g.ui.draw_circle(g.origin+Vector2(385,y+38),18.,g.MINT,true,-1.,true)
  g.txt(str(i+1),385,y+38,17,g.TEAL,1)
  g.txt(option[0],419,y+(24 if cn else 38),18,g.INK,0,467)
  if cn:g.txt(option[1],419,y+54,16,g.SLATE,0,467)
  g.hit(box,CMD+"say:"+str(i))
 g.txt(warning if warning!="" else "每单首次处理正确可得 $3 小费。中途退出不结算。",358,416,16,g.CORAL if warning!="" else g.SLATE,0,543)

func _selection(g):
 g.txt("点图换餐品    ·    饮品与点心各一份",360,87,17,g.INK)
 for i in 6:
  var id=goods[i]
  var chosen=tray[i/3]==id
  var x=354+(i%3)*185
  var y=110+(i/3)*133
  var box=g.rect(x,y,179,126)
  g.card(box,g.MINT if chosen else g.PAPER,13,1,g.TEAL if chosen else null,2)
  Menu.draw(g,id,x+45,y+6,88,88)
  var label=Menu.ITEMS[id].zh if cn else Menu.ITEMS[id].en
  g.txt(label,x+89,y+109,16,g.INK,1,167)
  if chosen:
   g.ui.draw_circle(g.origin+Vector2(x+152,y+23),13.,g.TEAL,true,-1.,true)
   g.txt("✓",x+152,y+23,16,g.WHITE,1)
  g.hit(box,CMD+"item:"+str(i))
 g.txt(warning if warning!="" else "核对左边的托盘，再交给顾客。",357,414,16,g.CORAL if warning!="" else g.SLATE,0,319)
 g.button(682,385,221,60,"交给 "+row.guest,CMD+"serve",g.TEAL,"",18)

func _success(g):
 g.card(g.rect(354,67,551,379),MILK,18,1)
 g.txt("That's perfect. Thank you!",630,138,25,BROWN,1,515)
 g.txt("一次就做对了，收到 $3 小费。" if clean else "已经帮顾客处理好了，下一单再接再厉。",630,195,18,g.TEAL,1,516)
 g.card(g.rect(381,239,496,70),g.PAPER,12,1)
 g.txt(row.say[0][0],629,274,19,g.INK,1,475)
 g.button(380,353,498,64,"接待下一位",CMD+"next",g.TEAL)

func _slip(g):
 g.txt("本班完成    ·    3 小时    ·    体力 −18",835,34,17,g.TEAL,2,448)
 for i in TOTAL:
  var record=handled[i]
  var y=69+100*i
  g.card(g.rect(21,y,545,92),g.PAPER,15,2)
  Menu.draw(g,record[1][0],38,y+8,76,76)
  Menu.draw(g,record[1][1],119,y+8,76,76)
  g.txt(record[0],217,y+28,20,g.INK)
  g.txt(Menu.ITEMS[record[1][0]].zh+"  ·  "+Menu.ITEMS[record[1][1]].zh,217,y+65,16,g.SLATE,0,313)
  g.txt("小费 +$3" if record[2] else "已补救",542,y+29,16,g.TEAL if record[2] else BROWN,2,145)
 g.card(g.rect(580,69,324,292),g.NAVY,16,2)
 g.txt("工资已到账",742,105,20,g.MINT,1)
 g.txt("$%d"%receipt.wage,742,162,43,g.GOLD,1)
 g.txt("底薪 $%d   +   小费 $%d"%[receipt.wage-receipt.bonus,receipt.bonus],742,214,18,g.WHITE,1)
 g.txt("首次处理正确   %d / 3"%correct,742,260,17,g.MINT,1)
 var note="晋升为"+g.sim.careers.promoted("barista") if receipt.promoted else "职业积分  %d"%int(g.sim.careers.record("barista").points)
 g.txt(note,742,318,19,g.GOLD,1,291)
 g.button(21,382,883,63,"下班",CMD+"done",g.TEAL)
