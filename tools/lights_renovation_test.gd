extends "res://tools/lights_architecture_test.gd"

const Studio=Build.Workshop.Studio
const Hearth=preload("res://scripts/features/lights/hearth_book.gd")
var game
var w
var tool
var life

func gesture(a,z,kind="up"):
 h.event("down",a)
 h.event("move",z)
 h.event(kind,z)

func studio():
 tap(Vector2(613,423))
 w=game.workshop
 tap(Vector2(848,32))
 tool=w.studio

func reset():
 life=load("res://scripts/life.gd").new(false)
 life.choose_start("solo")
 h.open(life,"build",Build)
 game=h.game
 studio()

func demo():
 reset()
 if not check(tool!=null,"studio via rooms and yard"):return
 var wall=Vector2(313,182)
 var limit=Vector2(601,182)
 gesture(wall,limit)
 if not check(not w.draft.is_empty(),"wall drawn"):return
 var rows=w.draft.rows
 for i in range(22,26):check(rows[i][2]==1,"continuous wall "+str(i))
 check(h.data.is_empty() and game.plan==P.create(0),"wall only in draft")
 check(w.draft.issue!="" and not tool.inaccessible.is_empty(),"closed room marked")
 tap(w.APPLY.get_center())
 check(h.data.is_empty(),"block closed room")
 check(tool.openings==2,"suggest two doors in the new wall")
 tap(Studio.CONNECT.get_center())
 check(w.draft.issue=="" and h.data.is_empty(),"automatic door plan stays in preview")
 check(w.draft.rows[19]==rows[19] and w.draft.rows[40]==rows[40],"preserve old partitions")
 tap(w.UNDO.get_center())
 check(w.draft.issue!="" and w.draft.rows==rows,"undo the repair")
 var saved=rows.duplicate(true)
 gesture(Vector2(97,129),Vector2(673,129),"cancel")
 check(not game.painting and w.draft.rows==saved,"touch cancel restores previous work")
 gesture(Vector2(97,129),Vector2(687,130))
 check(not game.painting and w.draft.rows==saved,"drag outside restores previous work")
 tap(Vector2(778,248))
 tap(Vector2(421,182))
 tap(Vector2(565,182))
 check(w.draft.rows[23][2]==2,"door in the wall")
 check(w.draft.issue=="","door reconnects room "+w.draft.issue)
 await screen("wall")
 tap(Vector2(848,88))
 tap(Vector2(421,130))
 check(tool.mode==1 and tool.area.size()==8,"flood fill between walls")
 check(w.draft.rows[23][0]==game.plan.cells[23][0],"fill respects doors")
 for i in [4,5,6,7,13,14,15,16]:check(w.draft.rows[i][0]==10,"cedar surface "+str(i))
 await screen("cedar")
 tap(Studio.RIGHT.get_center())
 tap(A.pos(14))
 check(w.draft.rows[23][2]==2 and w.draft.rows[22][2]==7 and w.draft.rows[4][2]==3,"brick finish keeps doors and panes")
 check(w.draft.issue=="","valid after trim")
 await screen("brick")
 tap(w.UNDO.get_center())
 check(w.draft.rows[22][2]==1 and w.draft.rows[4][0]==10,"undo just the trim")
 tap(Studio.REDO.get_center())
 check(w.draft.rows[22][2]==7,"redo trim")
 var fresh=w.draft.rows.duplicate(true)
 tap(Vector2(912,415))
 if not check(not h.data.is_empty(),"apply"):return
 check(h.data.cells.slice(0,54)==fresh and w.draft.is_empty(),"exact preview saved")
 check(game.edits.size()==1 and life.valid(JSON.parse_string(JSON.stringify(life.s))),"one transaction, valid JSON")
 var stage=Stage.new()
 stage.start(root)
 stage.sync(h.data.cells,0,[],{"theme":1},680.,0.)
 check(stage.world.mesh.get_surface_count()>0 and stage.furniture.size()>0,"3D house after combined renovation")
 stage.clear()
 await process_frame
 tap(w.UNDO.get_center())
 check(h.data.cells==P.create(0).cells,"undo whole session")
 tap(Studio.section(0).get_center())
 tap(Studio.edge_button(0).get_center())
 gesture(wall,limit)
 tap(w.DISCARD.get_center())
 check(w.draft.is_empty() and game.edits.is_empty(),"cancel preview")
 gesture(wall,limit)
 tap(Vector2(406,30))
 check(w.draft.is_empty() and tool.past.is_empty() and game.level==1,"new floor starts fresh")
 tap(Studio.edge_button(3).get_center())
 gesture(Vector2(673,394),Vector2(673,76))
 gesture(Vector2(25,394),Vector2(673,394))
 check(w.draft.issue=="" and w.draft.rows[53]==[5,0,5,0,6,6],"outside southeast corner "+str(w.draft.rows[53]))
 tap(Studio.edge_button(4).get_center())
 tap(Vector2(673,122))
 check(w.draft.rows[8][4]==6 and h.message.contains("door"),"outer door prevented")
 tap(w.APPLY.get_center())
 check(game.level==1 and h.data.cells[107].size()==6 and life.valid(life.s),"perimeter saved upstairs")
 tap(Studio.edge_button(5).get_center())
 gesture(Vector2(673,76),Vector2(673,394))
 gesture(Vector2(673,394),Vector2(25,394))
 check(w.draft.rows[53].size()==4,"compact rows restored")
 tap(w.APPLY.get_center())
 check(h.data.cells==P.create(0).cells,"reverse strokes on perimeter")
 tap(w.FIRST.get_center())
 check(w.studio==null and not w.spec.yard,"original room tools")
 tap(w.SECOND.get_center())
 check(w.spec.yard,"original yard tools")
 tap(w.EXIT.get_center())
 check(game.workshop==null,"tile editor")

func first_design():
 reset()
 tap(Studio.section(2).get_center())
 tap(A.pos(1))
 tap(Studio.TURN.get_center())
 check(tool.current.decor.turns=={"1":1} and not life.s.extensions.lights.has("hearth"),"rotate before first home visit")
 tap(w.APPLY.get_center())
 check(life.s.extensions.lights.get("hearth",{}).get("turns")=={"1":1} and life.valid(life.s),"store angle from blueprint")
 tap(w.UNDO.get_center())
 check(life.s.extensions.lights.hearth.turns.is_empty() and life.valid(life.s),"undo blueprint angle")

func move_items():
 reset()
 var home=Hearth.initial(life.s)
 home.actors["me"]=Hearth.new_actor("me",life.s.day,0,49)
 home.turns["1"]=1
 home.quality["1"]=2
 home.quality["2"]=1
 home.locks["1"]="me"
 life.s.extensions.lights.hearth=home
 var base=game.plan.duplicate(true)
 tap(Studio.section(2).get_center())
 gesture(A.pos(1),A.pos(2))
 check(w.draft.is_empty() and h.message.contains("Unlock"),"locked bed protected")
 home.locks.clear()
 tool.clear(game)
 home.actors.me.queue=[[1,"1",""]]
 gesture(A.pos(1),A.pos(2))
 check(w.draft.is_empty() and h.message.contains("plans"),"queued target protected")
 home.actors.me.queue=[]
 gesture(A.pos(1),A.pos(49))
 check(w.draft.is_empty() and h.message.contains("stairs"),"stairs protected")
 home.actors.me.cell=3
 gesture(A.pos(1),A.pos(3))
 check(w.draft.is_empty() and h.message.contains("person"),"actor protected")
 home.actors.me.cell=49
 gesture(A.pos(1),A.pos(2))
 check(w.draft.rows[1][1]==8 and w.draft.rows[2][1]==1,"swap bed and light")
 check(tool.current.decor.quality=={"1":1,"2":2} and home.quality=={"1":2,"2":1},"upgrades travel only in preview")
 tap(Studio.TURN.get_center())
 check(tool.current.decor.turns=={"2":2} and home.turns=={"1":1},"rotate")
 await screen("move")
 tap(w.APPLY.get_center())
 check(home.turns=={"2":2} and home.quality=={"1":1,"2":2} and life.valid(life.s),"applied furniture properties")
 tap(w.UNDO.get_center())
 check(home.turns=={"1":1} and home.quality=={"1":2,"2":1} and h.data==base,"restore original metadata")
 tap(Studio.RIGHT.get_center())
 tap(A.pos(2))
 tap(A.pos(3))
 check(w.draft.rows[3][1]==8 and w.draft.rows[2][1]==8 and not tool.current.decor.quality.has("3"),"copy without free upgrades")
 tap(w.DISCARD.get_center())
 check(h.data==base and life.valid(life.s),"copy cancelled")

func edges():
 for level in 3:
  for style in 8:
   var rows=P.create(style).cells.slice(level*54,(level+1)*54,1,true)
   for i in 54:
    var area=Studio.inside(rows,i)
    check(i in area,"paint seed")
    for dir in 4:
     var j=Room.neighbor(i,dir)
     if j==-1:continue
     var edge=Studio.finish_at(rows,i,dir)
     check(edge==Studio.finish_at(rows,j,(dir+2)%4),"edge agreement")
     if edge==0:check(j in area,"flood includes open neighbor")
 var cells=[]
 for j in 54:cells.append([0,0,0,0])
 for i in 54:
  for d in 4:
   var row=cells.duplicate(true)
   Room.edge(row,i,d,7)
   check(Studio.finish_at(row,i,d)==7,"trim all four sides")
   Room.edge(row,i,d,0)
   check(row==cells,"remove all four sides")

func run():
 edges()
 await demo()
 first_design()
 await move_items()
 print("Renovation: ",checks," checks, failures=",failures)
 quit(1 if failures else 0)
