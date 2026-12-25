extends "res://scripts/features/street_dialogue.gd"

const Book=preload("res://scripts/features/short_ride_book.gd")
const Lines=Book.Lines
const Ticket=preload("res://scripts/features/short_ride_ticket.gd")
const TITLE="全镇最短的一单"
var branch=-1
var fresh=false

# The ordinary station and florist doors remain available throughout.
func location(g,c):
 if not g.sim.is_solo():return -1
 var place=Book.target(g.s)
 if place==Book.FLOWERS and c.guide.story=="ben" and c.guide.destination==place:return -2
 if place==Book.STATION and Book.read(g.s).is_empty():
  if c.point.distance_squared_to(c.stage.district.door(place))>400. and c.guide.story!="ben":return -1
 return place

func menu(g):
 var r=Book.read(g.s)
 var box=g.rect(351,0,248,113)
 g.card(box,g.NAVY,19,4)
 g.txt("城市的秘密    /    01",370,22,15,g.MINT)
 g.txt(TITLE,370,51,22,g.WHITE)
 g.txt(Book.label(g.s),370,86,16,g.GOLD,0,188)
 g.pic("book" if r.has("reunited") else "compass",571,85,25)
 g.hit(box,"screen/coast/short_ride")

# Only a trip started by the player through the story opens a conversation
# automatically. Ordinary map routes still end outside the venue.
func go(g,c):
 if not g.sim.is_solo() or not c.active or g.page!=c.PAGE:return
 var dest=Book.target(g.s)
 c.guide.clear()
 c.show(g,"walk")
 if dest==-1 or g.nearest()==dest:
  meet(g,c)
  return
 c.guide.start(g,c,dest,false,"ben")

func meet(g,c):
 if not g.sim.is_solo() or g.page!=c.PAGE or not c.active:return
 var dest=Book.target(g.s)
 if dest>=0 and g.nearest()!=dest:return
 c.guide.clear()
 c.show(g,"walk")
 var f=g.venues.learning
 f.origin=c.PAGE
 f.suspended={}
 f.cn=g.s.cn
 speaking=true
 fresh=false
 if dest==Book.FLOWERS:Book.arrive(g)
 elif dest==Book.STATION:fresh=Book.reunite(g)
 _open(g,f)

func _open(g,f):
 var r=Book.read(g.s)
 branch=int(r.get("branch",-1))
 var ticket=r.has("reunited")
 if ticket:line=Lines.reunion(branch,int(r.detail))
 elif r.has("arrived"):line=Lines.arrival(branch,int(r.detail))
 else:line=Lines.turn(branch)
 var question=line.has("options")
 var title="车站重逢" if ticket else ("花店门前" if not question else ("海滨车站" if branch==-1 else ["排练邀约","一起走吧","车上的卡片"][branch]))
 present(g,f,Book.BEN,Book.FLOWERS if r.has("arrived") and not ticket else Book.STATION,ticket,TITLE+"    ·    "+title,"第 %d / 2 轮    ·    你想怎么帮他？"%(1 if branch<0 else 2))

func _match_reply(text):return Lines.match_reply(branch,text)

func _choose(g,f,index):
 if g.time<block_until or not line.has("options") or f.voice.pending!="":return
 var c=g.venues.coast
 if g.nearest()!=Book.STATION:return
 if not Book.choose(g,branch,index,speaking and not helped):return
 if branch<0:
  _open(g,f)
  return
 # The cab is a story transition. No car, fare, taxi shift or inventory
 # transaction is involved. On foot Ben follows the guided pavement route.
 close(g,f)
 if branch==2:
  g.sim.advance(5)
  c.at_door(Book.FLOWERS)
  c.stage.orbit=c.lens_state[0]
  c.stage.elevation=c.lens_state[1]
  c.stage.zoom=c.lens_state[2]
  c.sync_light(g)
  c.stage.update(0.,c.point,c.heading,false,true)
  meet(g,c)
 else:
  go(g,c)

func _result_command(g,f,op):
 if op in ["phrase:0","phrase:1"]:
  var r=Book.read(g.s)
  g.speak(Lines.turn(-1).options[branch].en if op=="phrase:0" else Lines.turn(branch).options[int(r.detail)].en)
 else:super._result_command(g,f,op)

func _ending(g,_f):
 var r=Book.read(g.s)
 var ticket=r.has("reunited")
 var status="次日再去车站问问 Ben。"
 if ticket:status="Ben 送来一张车票  ·  友好度 +3" if fresh else "第 %d 天  ·  Ben 的纪念车票"%int(r.reunited)
 g.txt(status,245,214,20,g.TEAL,0,648)
 g.txt("独立回答 %d / 2    ·    点下面的英文再听一遍。"%int(r.solo),245,246,16,g.SLATE,0,650)
 var w=467 if ticket else 882
 if ticket:Ticket.draw(g,504,283,branch,int(r.detail),int(r.arrived))
 var answers=[Lines.turn(-1).options[branch],Lines.turn(branch).options[int(r.detail)]]
 for i in 2:
  var option=answers[i]
  var y=276+i*58
  g.button(22,y,w,50,option.en,C+"phrase:"+str(i),g.PAPER,"sound",17)
 g.button(22,393,w,51,"收好车票" if ticket else "祝他好运",C+"done",g.TEAL,"",18)
