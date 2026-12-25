extends RefCounted

# A chance encounter never becomes a resident, a scheduled event or a save entry.
const PAGE="screen/coast_passer"
const CMD=PAGE+"/"
# Question, suitable answer, reply to a different question, farewell, listening hint.
const MEETINGS=[
 [["Excuse me, do you know this area?","打扰一下，你熟悉这一带吗？"],
  ["A little. What are you looking for?","有点熟。你在找什么？"],["About ten minutes on foot.","走路大概十分钟。"],
  ["The flower shop. I can smell the roses already!","我在找花店，已经闻到玫瑰香了！"],"问你熟不熟悉这里，可以接着问对方想找什么。"],
 [["Would you mind taking a photo of me?","能帮我拍张照吗？"],
  ["Not at all. Just tell me when you're ready.","没问题。准备好了就告诉我。"],["I left the photos at home.","我把照片放家里了。"],
  ["Thanks! We'll get the whole street in the picture.","谢谢！这样整条街都能拍进去了。"],"对方想请你拍照，Not at all 表示不介意。"],
 [["Hi! Is there a good place to see some art?","你好！哪里适合看画呀？"],
  ["Try the gallery. It's one of my favorite spots.","去美术馆看看吧。我很喜欢那里。"],["Two tickets, please.","请给我两张票。"],
  ["Perfect. I've got my sketchbook with me.","太好了，我正好带着速写本。"],"对方在打听地点，推荐美术馆就好。"],
 [["I'm new here. What do people do for fun?","我刚来这里，大家平常都玩什么？"],
  ["You could try a game of darts.","可以试试飞镖。"],["It takes about an hour to get here.","到这里大概要一小时。"],
  ["Darts! I haven't played in years. Thanks for the idea.","飞镖！好多年没玩了，谢谢你的主意。"],"听到 for fun，想想有哪些好玩的活动。"],
 [["Sorry, am I in your way?","抱歉，我挡着你了吗？"],
  ["You're fine. There's plenty of room.","没事，地方很宽。"],["It's my first time here.","我是第一次来这里。"],
  ["Thanks. I was looking up at the rooftops!","谢谢，我刚才光顾着看屋顶了！"],"in your way 是说挡住了你的路。"],
 [["Do you prefer the beach or the park?","你更喜欢沙滩还是公园？"],
  ["The beach. I love the sound of the waves.","沙滩。我喜欢听海浪。"],["At the next corner.","在下一个街角。"],
  ["Me too! I could listen to them all day.","我也是！海浪声我能听一整天。"],"问的是个人喜好，可以选一个地方再说原因。"],
 [["I'm looking for a quiet place to read.","我想找个安静的地方看书。"],
  ["How about the library?","图书馆怎么样？"],["I finished that book last week.","我上周读完了那本书。"],
  ["Good idea. I might pick up a new book there too.","好主意，还能顺便找本新书。"],"quiet 和 read 提醒你，对方想找看书的地方。"],
 [["I can't decide what flowers to get a friend.","我拿不准该给朋友买什么花。"],
  ["What's their favorite color?","你朋友最喜欢什么颜色？"],["Just put the flowers by my door.","把花放在我门口就好。"],
  ["Yellow! A bunch of sunflowers would be perfect.","黄色！一束向日葵正合适。"],"帮人挑礼物时，可以先问问收礼人的喜好。"],
 [["Do you ever walk by the sea at sunset?","你会在日落时到海边散步吗？"],
  ["Sometimes. The sky turns pink over the bay.","有时候。海湾上空会变成粉色。"],["It's a short walk from here.","从这里走过去很近。"],
  ["That's my favorite time to take pictures.","那是我最喜欢拍照的时候。"],"Do you ever 问平时会不会做这件事。"],
 [["Any ideas for a rainy day?","下雨天有什么好去处吗？"],
  ["How about visiting the art gallery?","去美术馆看看怎么样？"],["Yes, it's my umbrella.","对，这是我的伞。"],
  ["That sounds nice. Great art and dry shoes!","听着不错，能看画，鞋也不会湿！"],"对方在问雨天的去处，可以推荐室内活动。"]
]

var index=-1
var correct=0
var wrong=false
var done=false
var cn=false

var actor
var hidden=[]
var moment=0.

func register(v):
 v.add_screen("coast_passer",draw,back,command)

func clear():
 actor=null
 hidden.clear()
 index=-1

func open(g,id,yaw):
 var c=g.venues.coast
 var street=c.neighbors.crowd
 var stage=c.stage
 actor=street.active[id]
 var pos=street.people[id].pos
 c.town._portrait(stage,pos,yaw)
 stage.family.set_visible(false)
 # The existing coast camera is enough. No extra world or copied models.
 for group in [street.active.values(),stage.family.crowd,c.town.actors,c.neighbors.actors.values(),[stage.mia]]:
  for other in group:
   if other!=actor and other.body.visible and other.body.position.distance_squared_to(stage.cam.position)<15.:
    hidden.append(other.body)
    other.body.visible=false
 actor.body.rotation.y=yaw
 actor.rig.set_bone_pose_rotation(actor.bone[stage.family.ROOT],Quaternion.IDENTITY)
 moment=0.
 index=(id+int(g.s.day))%8
 if stage.rain and id%2==0:index=9
 elif stage.hours==1 and id%2==1:index=8
 correct=(int(g.s.day)+id+int(id/3))%2
 wrong=false
 done=false
 cn=g.s.cn
 g.display(PAGE)
 tick(g,0.)

func tick(g,dt):
 if not actor:return
 if g.page!=PAGE:
  _restore(g)
  return
 var motion=g.venues.coast.stage.family
 moment+=dt
 var nod=sin(moment*7.)*exp(-moment*1.7)
 var wave=1.-smoothstep(.57,1.42,moment)
 motion._pose(actor,0.,true,true,.042*sin(moment*1.6),.15*nod+.026*sin(moment*2.7))
 actor.rig.set_bone_pose_rotation(actor.bone[motion.L_ARM],Quaternion(Vector3.FORWARD,wave*1.36)*Quaternion(Vector3.RIGHT,.41*wave))
 actor.rig.set_bone_pose_rotation(actor.bone[motion.L_ARM+1],Quaternion(Vector3.FORWARD,wave*(1.03+.31*sin(moment*8.))))

func _restore(g):
 var c=g.venues.coast
 for body in hidden:body.visible=true
 c.stage.family.set_visible(true)
 c.stage._camera(c.point,c.heading,0.)
 c.neighbors.crowd.update(g,c,0.)
 clear()

func back(g):
 _restore(g)
 g.display(g.venues.coast.PAGE)

func command(g,op):
 if g.page!=PAGE or index<0:return
 var row=MEETINGS[index]
 match op:
  "cn":cn=not cn
  "listen":g.speak(row[3 if done else 0][0])
  "repeat":
   if done:g.speak(row[1][0])
  "pick:0","pick:1":
   if done:return
   done=op=="pick:"+str(correct)
   wrong=not done
   if done:moment=0.
  "leave":back(g)

func draw(g):
 var c=g.venues.coast
 g.ui.draw_texture_rect(c.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 var row=MEETINGS[index]
 var pair=row[3 if done else 0]
 var w=minf(g.view.x-2.*g.margin,910.)
 var h=204. if cn else 167.
 g.origin=Vector2((g.view.x-w)*.5,g.view.y-h-13.).round()
 g.card(g.rect(0,0,w,h),Color("102b3bf5"),22,4,Color("ffffff49"))
 var heading="街头英语    ·    "+c.stage.district.name_at(c.point)
 g.txt(row[4] if wrong else heading,22,29,17,g.GOLD,0,w-311)
 g.button(w-288,9,108,42,"只看英文" if cn else "显示中文",CMD+"cn",g.PAPER,"",16)
 g.button(w-168,9,97,42,"重听",CMD+"listen",g.GOLD,"sound",16)
 g.close_btn(w-55,9)
 g.txt(pair[0],22,68,23,g.WHITE,0,w-44)
 if cn:g.txt(pair[1],23,95,17,g.MINT,0,w-46)
 var y=h-(89. if cn else 78.)
 var height=h-y-13.
 if done:
  g.card(g.rect(14,y,w-221,height),g.MINT,15,0)
  g.txt(row[1][0],32,y+(23 if cn else 32),21,g.INK,0,w-315)
  if cn:g.txt(row[1][1],32,y+51,17,g.SLATE,0,w-315)
  g.button(w-278,y+(height-48)*.5,58,48,"",CMD+"repeat",g.PAPER,"sound")
  g.button(w-195,y,181,height,"道别，继续散步",CMD+"leave",g.GOLD,"",18)
  return
 var width=(w-40.)*.5
 for i in 2:
  var option=row[1 if i==correct else 2]
  var x=14+(width+12)*i
  var box=g.rect(x,y,width,height)
  var missed=wrong and i!=correct
  g.card(box,Color("ffdacb") if missed else g.PAPER,15,2)
  g.card(g.rect(x+12,y+height*.5-17,34,34),g.CORAL if missed else g.MINT,17,0)
  g.txt("AB"[i],x+29,y+height*.5-1,18,g.CREAM if missed else g.INK,1)
  g.txt(option[0],x+56,y+(23 if cn else 32),20,g.INK,0,width-68)
  if cn:g.txt(option[1],x+56,y+51,16,g.SLATE,0,width-68)
  g.hit(box,CMD+"pick:"+str(i))
