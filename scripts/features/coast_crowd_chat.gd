extends RefCounted

# A chance encounter never becomes a resident, a scheduled event or a save entry.
const PAGE="screen/coast_passer"
const CMD=PAGE+"/"
# Question, suitable answer, reply to a different question, farewell, listening hint.
const MEETINGS=[
 [["Excuse me, do you know this area?","Do you know your way around here?"],
  ["A little. What are you looking for?","A bit. What do you need?"],["About ten minutes on foot.","It's a ten-minute walk."],
  ["The flower shop. I can smell the roses already!","The florist! I can smell the flowers."],"They want local advice. Ask what they need."],
 [["Would you mind taking a photo of me?","Could you take my picture?"],
  ["Not at all. Just tell me when you're ready.","Sure! Let me know when to start."],["I left the photos at home.","My pictures are at home."],
  ["Thanks! We'll get the whole street in the picture.","Thanks for getting the whole street in!"],"“Not at all” means you don't mind taking the photo."],
 [["Hi! Is there a good place to see some art?","Where can I see some paintings?"],
  ["Try the gallery. It's one of my favorite spots.","I love the art gallery."],["Two tickets, please.","I'd like two tickets."],
  ["Perfect. I've got my sketchbook with me.","Great! I brought my sketchbook."],"They need a place to visit. Suggest the gallery."],
 [["I'm new here. What do people do for fun?","What do locals enjoy doing?"],
  ["You could try a game of darts.","How about playing darts?"],["It takes about an hour to get here.","It's an hour away."],
  ["Darts! I haven't played in years. Thanks for the idea.","I haven't played darts in years!"],"“For fun” means they're looking for an activity."],
 [["Sorry, am I in your way?","Am I blocking your path?"],
  ["You're fine. There's plenty of room.","There's room to pass."],["It's my first time here.","I'm visiting for the first time."],
  ["Thanks. I was looking up at the rooftops!","Thanks! I was looking up at the roofs."],"“In your way” means blocking your path."],
 [["Do you prefer the beach or the park?","Which place do you like more?"],
  ["The beach. I love the sound of the waves.","The beach, for the sound of the sea."],["At the next corner.","At the next corner."],
  ["Me too! I could listen to them all day.","I could listen to the waves all day too!"],"Choose your favorite spot and give a reason."],
 [["I'm looking for a quiet place to read.","I need a peaceful place to read."],
  ["How about the library?","Try the library."],["I finished that book last week.","I finished it last week."],
  ["Good idea. I might pick up a new book there too.","Great! I'll find a new book too."],"“Quiet” and “read” point to a place with books."],
 [["I can't decide what flowers to get a friend.","Which flowers should I buy for a friend?"],
  ["What's their favorite color?","What color do they like best?"],["Just put the flowers by my door.","Leave them by the door."],
  ["Yellow! A bunch of sunflowers would be perfect.","Yellow! Sunflowers would be perfect."],"Find out what their friend likes."],
 [["Do you ever walk by the sea at sunset?","Do you take evening beach walks?"],
  ["Sometimes. The sky turns pink over the bay.","Sometimes. The sky turns pink."],["It's a short walk from here.","It's a short walk."],
  ["That's my favorite time to take pictures.","That's when I love taking photos."],"“Do you ever” asks whether you do this sometimes."],
 [["Any ideas for a rainy day?","Where can I go when it rains?"],
  ["How about visiting the art gallery?","Try the art gallery."],["Yes, it's my umbrella.","Yes, the umbrella is mine."],
  ["That sounds nice. Great art and dry shoes!","Great! I can enjoy art and stay dry."],"Suggest something to do indoors on a wet day."]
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
 var heading="Street Talk    ·    "+c.stage.district.name_at(c.point)
 g.txt(row[4] if wrong else heading,22,29,17,g.GOLD,0,w-311)
 g.button(w-288,9,108,42,"Hide hints" if cn else "Show hints",CMD+"cn",g.PAPER,"",16)
 g.button(w-168,9,97,42,"Replay",CMD+"listen",g.GOLD,"sound",16)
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
  g.button(w-195,y,181,height,"Say goodbye",CMD+"leave",g.GOLD,"",18)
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
