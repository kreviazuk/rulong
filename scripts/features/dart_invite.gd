extends "res://scripts/features/street_dialogue.gd"

const Record=preload("res://scripts/features/dart_record.gd")
const Guard=preload("res://scripts/features/trade_guards.gd")
var board=preload("res://scripts/features/dart_board.gd").new()
var who=-1
var choice=-1
var settled=false
var reward=""

func menu(g):
 var r=Record.read(g.s)
 var partner=g.Life.PEOPLE[Record.partner(g.s)]
 var label=partner+" invites you to darts"
 if r.get("choice",-1)==2 and r.asked==g.s.day-1:label="With "+partner+" today"
 elif r.get("played",0)==g.s.day:label="Play again    ·    Best %d"%int(r.best)
 var box=g.rect(351,248,248,113)
 g.card(box,Color("195650"),19,4)
 g.txt("After work  ·  3 throws",370,270,15,g.MINT,0,155)
 g.txt("Darts",370,299,22,g.WHITE)
 g.txt(label,370,334,16,g.GOLD,0,204)
 var center=g.origin+Vector2(557,295)
 for i in 5:g.ui.draw_circle(center,23.-i*5.,[g.PAPER,g.CORAL,g.PAPER,g.TEAL,g.GOLD][i],true,-1.,true)
 g.hit(box,"screen/coast/darts")

func open(g,c):
 if not c.active or not g.sim.is_solo() or g.page!=c.PAGE:return
 if g.s.time+Record.MINUTES>1439:
  g.notice("Under five minutes to midnight. Try tomorrow.")
  return
 c.show(g,"walk")
 var f=g.venues.learning
 f.suspended={}
 f.origin=c.PAGE
 f.cn=g.s.cn
 speaking=true
 choice=-1
 who=Record.partner(g.s)
 var pair=Record.invite(g,who)
 line={"en":pair[0],"zh":pair[1],"options":Record.OPTIONS}
 present(g,f,who,11,false,"After work    ·    Darts","5 minutes    ·    First daily win earns a drink")

func _match_reply(text):
 var s=Guard.clean(text)
 if Guard._has(s,"\\b(not tomorrow|can't tomorrow|don't want to|do not want to)\\b"):return 1
 if Guard._has(s,"\\b(tomorrow|another day|next time|rain check)\\b"):return 2
 if Guard._has(s,"\\b(no|nope|pass|sorry|not today|not now|can't|cannot|too busy|too tired)\\b"):return 1
 if Guard._has(s,"^(yes|yeah|yep|sure|okay|ok|of course|sounds good|why not|absolutely|i'm in|i am in|count me in|let's (play|go)|i'd love to|i would love to)\\b"):return 0
 return -1

func _choose(g,f,index):
 if g.time<block_until or f.voice.pending!="" or choice>=0 or index not in [0,1,2]:return
 if not g.sim.is_solo() or Record.partner(g.s)!=who:return
 choice=index
 Record.choose(g,who,choice,speaking and not helped)
 if choice==0:
  portrait.release()
  _start(g,f)
  return
 line={"en":"No worries. See you around!","zh":"No worries. See you later!"} if choice==1 else {"en":"Tomorrow it is! I'll bring the darts.","zh":"Tomorrow it is! I'll bring darts."}
 present(g,f,who,11,false,"After work    ·    Darts","")

func _ending(g,_f):
 g.txt("Tomorrow, open Time and find "+name+" again." if choice==2 else "Declining won't affect your bond.",244,226,18,g.TEAL,0,615)
 var phrase=Record.OPTIONS[choice]
 g.card(g.rect(22,279,882,86),g.PAPER,14,2)
 g.pic("sound",64,322,32)
 g.txt(phrase.en,104,306,21,g.INK)
 g.txt(phrase.zh,104,341,17,g.SLATE)
 g.hit(g.rect(22,279,882,86),C+"phrase")
 g.button(22,387,882,56,"Keep walking",C+"done",g.TEAL)

func _result_command(g,f,op):
 if op=="phrase":g.speak(Record.OPTIONS[choice].en)
 else:super._result_command(g,f,op)

func _start(g,f):
 if g.s.time+Record.MINUTES>1439:return
 var best=Record.read(g.s).get("best",0)
 board.reset(name,2 if best>=100 else (1 if best>=60 else 0))
 reward=""
 settled=false
 f.show(g,"darts")

func advance(g,dt):
 board.tick(dt)
 if board.finished and not settled:
  settled=true
  reward=Record.finish(g,who,board)
  g.speak("Nice throwing! You win!" if board.score>board.rival_score else ("It's a tie!" if board.score==board.rival_score else "Good game! Want a rematch?"))

func play_command(g,f,op):
 if not settled:return
 if op=="again":_start(g,f)
 elif op=="done":close(g,f)

func paint_board(g):
 g.ui.draw_texture_rect(g.venues.coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 board.paint(g)
 if not settled:return
 g.txt(reward,718,380,17,g.TEAL,1,366)
 if g.s.time+Record.MINUTES<=1439:
  g.button(530,399,150,49,"Keep walking",C+"done",g.PAPER,"",17)
  g.button(690,399,216,49,"Rematch · 5 min",C+"again",g.GOLD,"",17)
 else:g.button(530,399,376,49,"Tomorrow",C+"done",g.GOLD)

func close(g,f):
 board.stage.release()
 super.close(g,f)
