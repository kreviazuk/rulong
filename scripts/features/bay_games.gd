extends RefCounted

const Book=preload("res://scripts/features/bay_game_book.gd")
const Board=preload("res://scripts/features/bay_board.gd")
const Mahjong=preload("res://scripts/features/bay_mahjong.gd")
const UI=preload("res://scripts/features/bay_games_ui.gd")
const PAGE="screen/bay_games"
const C=PAGE+"/"
var mode=""
var kind=""
var index=0
var player=1
var hard=false
var board=Board.new()
var stage=preload("res://scripts/features/bay_games_stage.gd").new()
var mj=Mahjong.new()
var moves=[]
var selected=-1
var undo=[]
var think=0.
var anim=0.
var outcome=""
var summary=""
var rewards=[]

func register(v):
 v.bay_games=self
 v.add_screen("bay_games",draw,close,command)

func open(g):
 var visit=g.venues.visit
 if not g.sim.is_solo() or g.page!=visit.PAGE or not visit.at_game_table(g):return
 show(g,"hub")

func show(g,state):
 mode=state
 if state not in ["play","pause","help","review"]:stage.release()
 g.display(PAGE)

func leave(g):
 stage.release()
 mode=""
 undo.clear()
 g.venues.visit.resume_walk(g)

func close(g):
 match mode:
  "hub":leave(g)
  "play":show(g,"pause")
  "help","pause":show(g,"play")
  "review":show(g,"result")
  _:show(g,"hub")

func start(g):
 if not g.venues.visit.at_game_table(g):return
 if g.s.time+Book.MINUTES[index]>1439:
  g.notice("Not enough time before midnight. Come back tomorrow.")
  return
 undo.clear()
 selected=-1
 outcome=""
 summary=""
 rewards=[]
 if kind=="mahjong":mj.start()
 else:
  board.start(kind)
  turn_changed()
 show(g,"play")

func turn_changed():
 moves=board.legal()
 selected=-1
 think=.50 if board.passed==0 else .92
 anim=.26

func place(g,cell):
 if cell not in moves:return
 var mine=board.turn==player
 if mine:undo.append(board.snapshot())
 if not board.play(cell):
  if mine:undo.pop_back()
  return
 turn_changed()
 if board.winner<0:return
 var text="Black %d   ·   White %d"%[board.cells.count(1),board.cells.count(2)]
 if kind=="gomoku":text="Move %d   ·   "%(board.cells.size()-board.cells.count(0))+["Board full","Five black stones in a row","Five white stones in a row"][board.winner]
 finish(g,"draw" if board.winner==0 else ("win" if player==board.winner else "loss"),text)

func finish(g,result,text):
 if mode!="play" or outcome!="":return
 anim=0.
 selected=-1
 outcome=result
 summary=text
 rewards=Book.finish(g.sim,kind,result)
 g.venues.update_clock(g)
 undo.clear()
 show(g,"result")

func tick(g,dt):
 if g.page!=PAGE or mode!="play":return
 if kind=="mahjong":
  mj.tick(dt)
  if mj.outcome()!="":finish(g,mj.outcome(),mj.summary())
  return
 anim=maxf(0.,anim-dt)
 if board.turn==player:return
 think-=dt
 if think<=0.:place(g,board.best(hard))

func command(g,op):
 if not g.sim.is_solo():return
 if op=="back":
  close(g)
  return
 match mode:
  "hub":
   if op in Book.KINDS:
    kind=op
    index=Book.KINDS.find(op)
    show(g,"setup")
  "setup":
   if op=="start":start(g)
   elif op=="tip":g.speak(Book.TIPS[index][0])
   elif kind!="mahjong":
    if op in ["black","white"]:player=1 if op=="black" else 2
    elif op in ["easy","hard"]:hard=op=="hard"
  "play":
   if op=="help":
    show(g,"help")
    return
   if kind=="mahjong":
    if op.begins_with("mj:"):
     mj.command(op.substr(3))
     if mj.outcome()!="":finish(g,mj.outcome(),mj.summary())
    return
   if op=="undo" and not undo.is_empty():
    board.restore(undo.pop_back())
    turn_changed()
    return
   if board.turn!=player:return
   if op=="hint":selected=board.best(true)
   elif op=="place":place(g,selected)
   elif op.begins_with("cell:"):
    var token=op.substr(5)
    if not token.is_valid_int() or int(token) not in moves:return
    if selected==int(token):place(g,selected)
    else:selected=int(token)
  "help":
   if op=="tip":g.speak(Book.TIPS[index][0])
   elif op=="pause":show(g,"pause")
  "pause":
   if op=="abandon":show(g,"hub")
  "result":
   if op=="again":start(g)
   elif op=="review":show(g,"review")
   elif op=="tip":g.speak(Book.TIPS[index][0])

func draw(g):
 UI.draw(g,self)
