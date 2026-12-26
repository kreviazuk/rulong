extends RefCounted

const PAGE="screen/legend"
const Actor=preload("res://scripts/features/legend_actor.gd")
const Book=preload("res://scripts/features/legend_book.gd")
const UI=preload("res://scripts/features/legend_ui.gd")
const SEAT=Vector3(3.26,.08,2.10)
const PARK_BLOCK=[Actor.POINT,.58*.58]
const WATCH=["Watch the replay. He hit the eight too hard.","Watch · replay · hard"]
const OFFER=["I'd play it off the rail. Want to see how?","Play · off · see"]
const MEET=["Meet me by the pool table at Maple Arcade.","Meet · by · arcade"]
const BOOKED=["Three shots. Then I'll tell you who won.","Three · shots · won"]
const PRAISE=[["Nice and easy. Now try a cut shot.","Nice · easy · shot"],
 ["That's it. Ready for the shot in the video?","That's · ready · video"],
 ["That's the shot that won me the Bay Cup.","That's · shot · cup"]]
const STORY=[
 [["That's me in the video, missing the eight.","That's · video · eight"],["But you won. How?","But you won. How?"]],
 [["My brother missed too. I got one more shot.","Brother · missed · shot"],["You played your brother?","Played · brother"]],
 [["In the final! He handed me his blue chalk.","Final · handed · chalk"],["What did he say?","What did he say?"]],
 [["“Easy now. Just like we practiced.”","“Relax. Just like we practiced.”"],["And you made the bank shot.","Made · bank · shot"]],
 [["He cheered louder than anyone. Here, it's yours.","Cheered · louder · yours"],["Thanks, Walter.","Thanks, Walter."]]]
var actor
var outdoors=false
var mode=""
var translated=false
var level=0
var attempts=0
var help=0
var assisted=false
var note=[]
var page=0
var practice=false

func register(v):
 v.legend=self
 v.add_screen("legend",draw,back,command)

func park(g,c):
 actor=null
 if not g.sim.is_solo() or Book.stage(g.s)>0:return
 actor=Actor.build()
 c.stage.add_child(actor)
 actor.position=Vector3(Actor.POINT.x,c.stage.ground_height(Actor.POINT),Actor.POINT.y)
 actor.rotation.y=-.48
 c.stage.obstacles.append(PARK_BLOCK)

func arcade(g,hall):
 actor=null
 if Book.stage(g.s)==0:return false
 actor=Actor.build()
 hall.add_child(actor)
 actor.position=SEAT
 actor.rotation.y=-.36
 return true

func hall_visible(value):
 if is_instance_valid(actor):actor.visible=value

func hit(eye,dir):
 if not is_instance_valid(actor) or not actor.visible:return false
 for h in [.55,1.37]:
  if not Geometry3D.segment_intersects_sphere(eye,eye+dir*18.,actor.global_position+Vector3.UP*h,.52).is_empty():return true
 return false

func present(g,c):
 return g.sim.is_solo() and c.active and c.mode=="walk" and c.guide.destination<0 and is_instance_valid(actor) and actor.visible and actor.get_parent()==c.stage

func near(g,c):
 return present(g,c) and c.point.distance_to(Actor.POINT)<1.46

func pick(g,c,pixel):
 if not present(g,c) or c.point.distance_to(Actor.POINT)>5.:return false
 var cam=c.stage.cam
 if not bubble_box(g,c).has_point(pixel*g.view/Vector2(c.stage.viewport.size)) and not hit(cam.project_ray_origin(pixel),cam.project_ray_normal(pixel)):return false
 if near(g,c):meet(g)
 else:c.next_point=Actor.POINT+Actor.POINT.direction_to(c.point)*.98
 return true

func bubble_box(g,c):
 if not present(g,c) or c.point.distance_to(Actor.POINT)>4.6 or near(g,c):return Rect2()
 var p=actor.global_position+Vector3.UP*2.12
 if not c.stage.cam.is_position_in_frustum(p):return Rect2()
 var pos=c.stage.cam.unproject_position(p)*g.view/Vector2(c.stage.viewport.size)
 if pos.x<g.margin+140 or pos.x>g.view.x-g.margin-94 or pos.y<55 or pos.y>g.view.y-100:return Rect2()
 return g.rect(pos.x-91,pos.y-41,182,36)

func bubble(g,c):
 var box=bubble_box(g,c)
 if not box.has_area():return
 var pos=box.get_center()
 g.card(box,g.PAPER,16,3)
 g.txt("Watch the eight...",pos.x,pos.y-1,16,g.INK,1,167)

func meet(g):
 var c=g.venues.coast
 if g.page!=c.PAGE or not near(g,c):return
 c.next_point=null
 c.stage.family.set_visible(false)
 outdoors=true
 translated=false
 show(g,"watch",WATCH)

func lobby(g,f):
 var stage=Book.stage(g.s)
 if stage==0:return
 var badge=("Red chalk" if f.translated else "Blue chalk") if stage==4 else "%d / 3"%stage
 g.button(421,13,239,44,"Walter   ·   "+badge,"screen/pool/walter",g.GOLD,"",17)

func at_table(g):
 var pool=g.venues.pool
 var stage=Book.stage(g.s)
 if g.page!=pool.PAGE or pool.mode!="lobby" or stage==0 or not is_instance_valid(actor):return
 outdoors=false
 translated=pool.translated
 practice=false
 level=stage-1
 if stage==4:keepsake(g)
 elif stage==1:show(g,"intro",BOOKED)
 else:brief(g)

func brief(g):
 attempts=0
 assisted=false
 help=0
 show(g,"brief",Book.LESSONS[level])

func start(g):
 if outdoors or level not in range(3) or (not practice and Book.stage(g.s)!=level+1):return
 if practice and not Book.chalk(g.s):return
 release(g)
 var pool=g.venues.pool
 pool.translated=translated
 pool.lesson(g,level)

func hint(g,pool):
 help=mini(2,help+1)
 assisted=true
 if help==1:g.say_english(pool.game.hint[0])
 else:
  var plan=pool.game.recommended()
  pool.aim=plan.dir
  pool.power=plan.power

func settle(g,game):
 attempts+=1
 translated=g.venues.pool.translated
 if game.winner!=0:
  show(g,"miss",game.note())
  return
 if practice:
  show(g,"practice",game.note())
  return
 Book.pass_shot(g.sim,level,attempts,assisted)
 show(g,"won",PRAISE[level])

func story(g):
 page=0
 show(g,"story",STORY[page][0])

func keepsake(g):
 show(g,"chalk",["A little blue chalk goes a long way.","Little · blue · way"])

func show(g,state,line):
 mode=state
 note=line
 g.display(PAGE)
 g.say_english(note[0])
 focus(g)

# Keep the real park or the arcade in view during Walter's dialogue.
func focus(g):
 var c=g.venues.coast
 var cam=c.stage.cam if outdoors else g.cam
 if not outdoors:
  # At dialogue distance Walter comes around to the player's side.
  g.hero.node.visible=false
  actor.position=Vector3(2.61,.08,5.23)
 var face=actor.global_position+Vector3.UP*1.05
 var front=actor.global_basis.z
 var right=actor.global_basis.x
 var depth=2.94 if outdoors else 3.03
 var offset=right*(depth*tan(deg_to_rad(cam.fov*.5))*UI.shift(g))
 cam.position=face+front*depth+offset+Vector3.UP*(.24 if outdoors else .35)
 cam.look_at(face+offset)
 var head=actor.get_node("Head")
 head.rotation.x=-.055+.037*sin(g.time*2.6)
 head.rotation.y=atan(offset.length()/depth)+.04*sin(g.time*1.4)
 if outdoors and c.stage.lens_filter:c.stage.lens_filter.set_shader_parameter("focus_m",depth-.3)

func release(g):
 mode=""
 actor.get_node("Head").rotation=Vector3.ZERO
 if outdoors:
  var c=g.venues.coast
  if Book.stage(g.s)>0:
   actor.visible=false
   c.stage.obstacles.erase(PARK_BLOCK)
   c.guide.grid=null
  c.show(g,"walk")
  c.stage.update(0.,c.point,c.heading,false,true)
 else:
  actor.position=SEAT
  g.hero.node.visible=true
  g.venues.arcade.camera(g,1.)

func back(g):
 if g.page!=PAGE:return
 release(g)
 if not outdoors:
  g.venues.pool.translated=translated
  g.venues.pool.show(g,"lobby")

func command(g,op):
 if g.page!=PAGE or not is_instance_valid(actor):return
 if op=="translate":translated=not translated
 elif op=="listen":g.say_english(note[0])
 elif mode=="watch" and op=="ask":show(g,"offer",OFFER)
 elif mode=="offer" and op=="invite" and Book.invite(g.sim):show(g,"meet",MEET)
 elif mode=="meet" and op=="go":
  back(g)
  var c=g.venues.coast
  c.guide.start(g,c,c.guide.ARCADE)
 elif mode=="intro" and op=="begin":brief(g)
 elif mode=="brief" and op=="play":start(g)
 elif mode=="miss" and op=="retry":start(g)
 elif mode=="won" and op=="next":
  if level==2:story(g)
  else:
   level+=1
   brief(g)
 elif mode=="story" and op=="reply"+str(page):
  page+=1
  if page==STORY.size():keepsake(g)
  else:show(g,"story",STORY[page][0])
 elif mode=="chalk" and op=="remember":story(g)
 elif mode=="chalk" and op in ["try0","try1","try2"]:
  level=int(op.right(1))
  practice=true
  brief(g)
 elif mode=="practice" and op=="keepsake":keepsake(g)

func tick(g,_dt):
 if g.page!=PAGE or not is_instance_valid(actor):return
 if outdoors:g.venues.coast.stage.resize(g.view)
 focus(g)

func draw(g):
 UI.dialog(g,self)

func draw_lesson(g,pool):
 UI.lesson(g,self,pool)
