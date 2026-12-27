extends RefCounted

# Practice tickets belong to the shift, never to the player's own purchases.
# Only the shared barista settlement can alter time, wages and career points.
const Menu=preload("res://scripts/features/cafe_items.gd")
const Coach=preload("res://scripts/features/cafe_coaching.gd")
const CoachingUI=preload("res://scripts/features/cafe_coaching_ui.gd")
const SpecialOrder=preload("res://scripts/features/cafe_special_order.gd")
const ID="cafe_shift"
const PAGE="screen/"+ID
const CMD=PAGE+"/"
const TITLES=Coach.SKILLS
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
   "zh":"Latte and muffin to go.","goal":[0,7],
   "say":[["Of course. I'll pack them for you.","Pack both."],["I'll bring them to your table.","Serve at table."],["Just the muffin, then?","Muffin only?"]]},
  {"guest":"Lena","en":"Tea and a slice of strawberry cake, please. Could we have two forks?",
   "zh":"Tea and cake. Two forks.","goal":[5,8],
   "say":[["Sure, I'll get you two forks.","Bring two forks."],["Two slices of cake, coming up.","Bring two cakes."],["One fork and two teas, right?","One fork, two teas?"]]},
  {"guest":"Dev","en":"A cold brew and a croissant, please. I'll have them here.",
   "zh":"Cold brew and croissant for here.","goal":[6,9],
   "say":[["Great. I'll bring them to your table.","Serve at table."],["I'll wrap everything to go.","Pack both."],["Would you like another cold brew instead of food?","Swap snack for cold brew?"]]}
 ],
 [
  {"guest":"Kim","en":"Actually, could I switch my coffee to a mocha? I'll keep the cookie.",
   "zh":"Change coffee to mocha. Keep cookie.","goal":[2,10],"tray":[4,10],
   "say":[["A mocha instead of coffee. Got it.","Swap coffee for mocha."],["Just coffee and a cookie, then.","Coffee and cookie."],["Sure. I'll take the cookie off.","Remove cookie."]]},
  {"guest":"Robin","en":"On second thought, a cinnamon roll instead of the croissant. Same tea, please.",
   "zh":"Cinnamon roll instead. Keep tea.","goal":[5,11],"tray":[5,9],
   "say":[["I'll swap the pastry and keep the tea.","Swap snack only."],["Two pastries and no tea, right?","Two snacks, no tea?"],["Of course. I'll swap the tea for coffee.","Coffee instead of tea."]]},
  {"guest":"Ava","en":"Make that a cappuccino, not a latte. I'd still like the strawberry cake.",
   "zh":"Cappuccino instead. Keep cake.","goal":[1,8],"tray":[0,8],
   "say":[["One cappuccino. The cake stays.","Cappuccino and cake."],["A latte without the cake, then.","Latte only."],["A cappuccino and a latte, right?","Cappuccino and latte?"]]}
 ],
 [
  {"guest":"Iris","en":"Excuse me, my Americano came without the blueberry muffin I ordered.",
   "zh":"Americano received. Muffin missing.","goal":[3,7],"tray":[3,-1],
   "say":[["Sorry about that. I'll get your muffin now.","Bring muffin."],["I'll make you a second Americano.","Make another Americano."],["Would you like to pay for another muffin?","Sell another muffin?"]]},
  {"guest":"Jules","en":"This is a latte. I ordered a cold brew. The cinnamon roll is right.",
   "zh":"Wanted cold brew. Roll correct.","goal":[6,11],"tray":[0,11],
   "say":[["My mistake. Let me replace the drink.","Replace drink."],["Let me replace the cinnamon roll.","Replace roll."],["Here's another latte for you.","Another latte."]]},
  {"guest":"Max","en":"Sorry, I got cake instead of a croissant. The cappuccino is lovely.",
   "zh":"Cake instead of croissant. Drink fine.","goal":[1,9],"tray":[1,8],
   "say":[["I'm sorry. I'll bring the croissant right over.","Bring croissant."],["I'll take the cappuccino back.","Take cappuccino back."],["So you'd like a second slice?","More cake?"]]}
 ]
]

var origin=""
var step=""
var number=0
var correct=0
var row={}
var cn=false
var issue=""
var skill=0
var trained=-1
var missed=-1
var journal_from=""
var journal_skill=0
var warning=""
var choices=[]
var tray=[]
var goods=[]
var handled=[]
var receipt={}
var portrait:SubViewport
var prompt_size=19
var special

func register(v):
 v.cafe_shift=self
 v.add_screen(ID,paint,close,command)
 v.add_screen("cafe_journal",draw_journal,close_journal,journal_command)
 v.add_action("cafe","service_shift","Serve 3 guests",start,eligible)

func eligible(g):
 return g.room==0 and g.s.employed

func start(g):
 if g.page==PAGE:return
 if g.room!=0:
  g.notice("Go to the café counter first.")
  return
 if not g.s.employed:
  g.notice("Ask Mia for a barista interview.")
  return
 var reason=g.sim.careers.blocked()
 if reason!="":
  g.notice(reason)
  return
 origin=g.page if g.page in ["site","","screen/jobs"] else "site"
 cn=false
 number=0
 correct=0
 handled=[]
 special=null
 receipt={}
 trained=-1
 var prior=Coach.read(g.s)
 if g.sim.is_solo() and not prior.is_empty():
  _portrait(g,1)
  _practice(g,Coach.recommend(prior))
  return
 _customer(g)

func _practice(g,i):
 skill=i
 step="practice"
 missed=-1
 choices=[0,1,2]
 choices.shuffle()
 g.display(PAGE)
 g.speak(Coach.lesson(Coach.read(g.s),i).ask)

func _coach_command(g,op):
 var lesson=Coach.lesson(Coach.read(g.s),skill)
 if op=="begin":
  _customer(g)
 elif op=="cn":cn=not cn
 elif op=="listen":g.speak(lesson.ask)
 elif op=="repeat" and step=="ready":g.speak(lesson.answers[0][0])
 elif step=="practice":
  if op in ["skill:0","skill:1","skill:2"] and g.sim.careers.level("barista")>0:
   var i=int(op.right(1))
   if i!=skill:_practice(g,i)
  elif op in ["try:0","try:1","try:2"]:
   var choice=int(op.right(1))
   if choices[choice]!=0:
    missed=choice
    return
   trained=skill
   step="ready"
   g.display(PAGE)
   g.speak(lesson.answers[0][0])

func _customer(g):
 var tickets=CASES[number]
 var prior=Coach.read(g.s)
 if not prior.is_empty():
  tickets=tickets.filter(func(ticket):return ticket.guest!=prior.guests[number])
 row=tickets.pick_random()
 special=null
 var current=SpecialOrder.Special.current(g.s)
 if number==0 and current>=0:
  special=SpecialOrder.new(current)
  row=SpecialOrder.Lines.ticket(row,current)
 _portrait(g,FACES[row.guest])
 prompt_size=19
 while prompt_size>16 and g.FONT.get_multiline_string_size(row.en,HORIZONTAL_ALIGNMENT_LEFT,267,prompt_size).y>93:
  prompt_size-=1
 issue=""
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

func _portrait(g,person):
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
 g.model("p%d_body"%person,portrait,Vector3.ZERO,1.,.14)

func _release_portrait():
 if is_instance_valid(portrait):portrait.queue_free()
 portrait=null

func close(g):
 _release_portrait()
 special=null
 step=""
 g.display(origin if g.room==0 else "")

func _answer(g,index):
 if index!=0:
  issue="reply"
  warning=["Listen again for a special request.","Check what changes and what stays.","Listen for the missing or wrong item."][number]
  return
 step="tray"
 warning=""
 g.display(PAGE)
 g.speak(row.say[0][0])

func _serve(g):
 if special!=null and not special.check_tray(self):return
 if -1 in tray:
  warning="Choose a drink and a snack."
  return
 if tray!=row.goal:
  issue="both" if issue in ["reply","both"] else "tray"
  warning="Check both items again."
  if tray[0]==row.goal[0]:warning="Right drink. Check the snack."
  elif tray[1]==row.goal[1]:warning="Right snack. Check the drink."
  return
 handled.append({"guest":row.guest,"tray":tray.duplicate(),"issue":issue})
 if special!=null:handled.back().special=special.index
 if issue=="":correct+=1
 warning=""
 if number+1<TOTAL:
  step="next"
  g.display(PAGE)
  g.speak(SpecialOrder.Lines.feedback(special.index,issue)[0] if special!=null else "That's perfect. Thank you!")
  return
 # Enter a terminal state before the callback emits shift events. No
 # close, replay or second Serve command can issue another payroll.
 step="paid"
 _release_portrait()
 var on_pay=Coach.finish.bind(handled,trained) if g.sim.is_solo() else Callable()
 if handled[0].has("special"):on_pay=SpecialOrder.settle.bind(handled,trained)
 receipt=g.settle_shift("barista",correct,TOTAL,on_pay)
 if receipt.is_empty():
  close(g)
  g.notice("Couldn't finish the shift. Check the requirements.")
  return
 if receipt.get("coaching",{}).get("fresh",false) or receipt.get("special",{}).get("fresh",false):g.venues.estate.sync(g)
 g.display(PAGE)
 g.speak("Thanks for your help today!")

func command(g,op):
 if g.page!=PAGE or step=="" or not eligible(g):return
 if step=="paid":
  if op=="done":close(g)
  elif op=="journal":journal(g)
  elif op=="paths" and receipt.promoted and receipt.level==1:
   close(g)
   g.venues.cafe_paths.open(g)
  return
 if step in ["practice","ready"]:
  _coach_command(g,op)
  return
 if op=="listen":g.speak(row.en)
 elif op=="taste" and step=="next" and special!=null:g.speak(SpecialOrder.Lines.feedback(special.index,issue)[0])
 elif op=="cn":cn=not cn
 elif op=="next" and step=="next":
  number+=1
  _customer(g)
 elif op=="serve" and step=="tray":_serve(g)
 elif op in ["say:0","say:1","say:2"] and step=="reply":
  _answer(g,choices[int(op.right(1))])
 elif step=="tray" and special!=null:special.choose(self,op)
 elif op.begins_with("item:") and step=="tray" and op.substr(5).is_valid_int():
  var i=int(op.substr(5))
  if i in range(goods.size()):
   tray[i/3]=goods[i]
   warning=""

func paint(g):
 if step in ["practice","ready"]:
  CoachingUI.practice(g,self)
  return
 g.panel(926,466,"Counter shift","cup")
 if step=="paid":
  _slip(g)
  return
 var title="Guest %d / 3    ·    "%(number+1)+TITLES[number]
 if special!=null:title="Guest 1 / 3    ·    Daily special"
 if trained==number:title+="   ★ Practiced"
 g.txt(title,219,34,18,g.TEAL,0,346)
 g.button(577,12,134,45,"Hide hints" if cn else "Hints",CMD+"cn",g.MINT,"",16)
 g.button(721,12,123,45,"Listen" if special!=null else "Replay",CMD+"listen",g.GOLD,"sound",17)
 g.card(g.rect(20,67,317,379),g.PAPER,17,2)
 g.card(g.rect(28,75,301,202),g.NAVY,14,0)
 var badge=g.rect(40,81,60,60)
 g.card(badge,[MILK,g.MINT,ROSE][number],13,0)
 if is_instance_valid(portrait):g.ui.draw_texture_rect(portrait.get_texture(),badge,false)
 g.txt(row.guest,114,111,22,g.GOLD)
 g.txt("Guest  0%d"%(number+1),306,111,15,g.MINT,2)
 g.ui.draw_multiline_string(g.FONT,g.origin+Vector2(46,163),row.en,HORIZONTAL_ALIGNMENT_LEFT,267,prompt_size,-1,g.WHITE)
 if cn:g.txt(row.zh,178,255,15,g.MINT,1,274)
 g.txt("Tray",39,305,17,g.INK)
 g.txt("Tips  $%d"%(correct*3),316,305,16,g.TEAL,2)
 for i in 2:
  var x=36+i*145
  var id=tray[i]
  g.card(g.rect(x,324,139,110),MILK,12,0)
  if i==0 and special!=null and step!="reply":
   special.preview(g,self,x+69,366)
  elif id<0:
   g.txt("Drinks" if i==0 else "Snacks",x+69,383,17,BROWN,1)
  else:
   Menu.draw(g,id,x+29,327,80,80)
   g.txt(Menu.ITEMS[id].zh if cn else Menu.ITEMS[id].en,x+69,418,15,BROWN,1,129)
 if step=="reply":_replies(g)
 elif special!=null and step=="tray":special.draw(g,self)
 elif special!=null:special.tasting(g,self)
 elif step=="tray":_selection(g)
 else:_success(g)

func _replies(g):
 g.txt("Reply first, then prepare the tray",358,92,20,g.INK)
 for i in 3:
  var y=120+i*87
  var option=row.say[choices[i]]
  var box=g.rect(354,y,551,77)
  g.card(box,g.PAPER,13,2)
  g.ui.draw_circle(g.origin+Vector2(385,y+38),18.,g.MINT,true,-1.,true)
  g.txt(str(i+1),385,y+38,17,g.TEAL,1)
  g.raw_txt(option[0],419,y+(24 if cn else 38),18,g.INK,0,467)
  if cn:g.txt(option[1],419,y+54,16,g.SLATE,0,467)
  g.hit(box,CMD+"say:"+str(i))
 g.txt(warning if warning!="" else "Earn $3 for each perfect order. Finish the shift to get paid.",358,416,16,g.CORAL if warning!="" else g.SLATE,0,543)

func _selection(g):
 g.txt("Tap to swap    ·    One drink and one snack",360,87,17,g.INK)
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
 g.txt(warning if warning!="" else "Check the tray before serving.",357,414,16,g.CORAL if warning!="" else g.SLATE,0,319)
 g.button(682,385,221,60,"Serve "+row.guest,CMD+"serve",g.TEAL,"",18)

func _success(g):
 g.card(g.rect(354,67,551,379),MILK,18,1)
 g.txt("That's perfect. Thank you!",630,138,25,BROWN,1,515)
 g.txt("Perfect! $3 tip." if issue=="" else "Order fixed. On to the next one!",630,195,18,g.TEAL,1,516)
 g.card(g.rect(381,239,496,70),g.PAPER,12,1)
 g.raw_txt(row.say[0][0],629,274,19,g.INK,1,475)
 g.button(380,353,498,64,"Next guest",CMD+"next",g.TEAL)

func _slip(g):
 g.txt("Shift done    ·    3 hours    ·    Energy −18",835,34,17,g.TEAL,2,448)
 for i in TOTAL:
  var record=handled[i]
  var y=69+100*i
  g.card(g.rect(21,y,545,92),g.PAPER,15,2)
  var drink=Menu.ITEMS[record.tray[0]].zh
  if record.has("special"):
   var lab=SpecialOrder.Lab
   drink="Special   "+lab.TITLES[record.special]
   lab.sample(g,76,y+46,.46,record.special)
  else:Menu.draw(g,record.tray[0],38,y+8,76,76)
  Menu.draw(g,record.tray[1],119,y+8,76,76)
  g.txt(record.guest,217,y+28,20,g.INK)
  g.txt(drink+"  ·  "+Menu.ITEMS[record.tray[1]].zh,217,y+65,16,g.SLATE,0,313)
  var result={"":"Tip +$3","reply":"New reply","tray":"Tray fixed","both":"Reply and tray fixed"}
  g.txt(result[record.issue],542,y+29,16,g.TEAL if record.issue=="" else BROWN,2,175)
 g.card(g.rect(580,69,324,292),g.NAVY,16,2)
 g.txt("Paid",742,105,20,g.MINT,1)
 g.txt("$%d"%receipt.wage,742,162,43,g.GOLD,1)
 g.txt("Base $%d   +   Tips $%d"%[receipt.wage-receipt.bonus,receipt.bonus],742,214,18,g.WHITE,1)
 g.txt("First try   %d / 3"%correct,742,260,17,g.MINT,1)
 var note="Promoted to "+g.sim.careers.promoted("barista") if receipt.promoted else "Career points  %d"%int(g.sim.careers.record("barista").points)
 g.txt(note,742,300,19,g.GOLD,1,291)
 if receipt.has("coaching"):
  var pace=CoachingUI.progress(g)
  if receipt.has("special"):
   pace="Specials sold today %d"%SpecialOrder.Special.sold(g.s)
   if receipt.special.fresh:pace+="   ·   Tasting phrase +1"
  if receipt.promoted and receipt.level==1:pace="Choose a warm-up next shift"
  g.txt(pace,742,334,15,g.WHITE,1,292)
  g.button(21,382,212,63,"Mia's shift log",CMD+"journal",g.MINT,"book",17)
  if receipt.promoted and receipt.level==1:
   g.button(256,382,404,63,"Career path    ·    Design or management",CMD+"paths",g.GOLD,"cup",18)
  else:g.txt(CoachingUI.result(g,self),249,413,16,g.TEAL,0,421)
  g.button(684,382,220,63,"Clock out",CMD+"done",g.TEAL)
 else:g.button(21,382,883,63,"Clock out",CMD+"done",g.TEAL)

func journal(g):
 var r=Coach.read(g.s)
 if not g.sim.is_solo() or r.is_empty():return
 journal_from=g.page
 journal_skill=Coach.recommend(r)
 g.display("screen/cafe_journal")

func close_journal(g):
 g.display(journal_from)

func journal_ticket(g):
 var guest=Coach.read(g.s).guests[journal_skill]
 var index=SpecialOrder.journal_index(g.s,journal_skill)
 for ticket in CASES[journal_skill]:
  if ticket.guest==guest:return SpecialOrder.Lines.ticket(ticket,index) if index>=0 else ticket

func journal_command(g,op):
 if op in ["view:0","view:1","view:2"]:journal_skill=int(op.right(1))
 elif op=="listen":g.speak(journal_ticket(g).say[0][0])
 elif op=="order":g.speak(journal_ticket(g).en)

func draw_journal(g):
 CoachingUI.journal(g,self,journal_ticket(g))
