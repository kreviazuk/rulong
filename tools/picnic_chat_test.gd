extends SceneTree

const Life=preload("res://scripts/life.gd")
const Social=preload("res://scripts/features/social_chat.gd")
const Picnic=Social.Picnic
const Friends=Social.Friends
var g
var n
var checks=0
var failures=0

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func celebrate(who,gift):
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 g.s=g.sim.s
 g.s.pace=false
 g.s.time=540
 for value in range(1,10000):
  g.s.extensions.seasons={"seed":value}
  if Picnic.Events.today(g.s)==[Picnic.LETTER,who]:break
 check(Picnic.reply(g.sim,"yes")=="" and Picnic.gift(g.sim,gift)=="" and Picnic.finish(g.sim)=="","party with "+Life.PEOPLE[who])
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 check(g.sim.valid(g.s) and Picnic.memory(g.s,who)==gift,"valid party after reload")

func profiles():
 for who in Picnic.Events.PEOPLE:
  var gift=who%3
  celebrate(who,gift)
  var pair=Social.THANKS[gift]
  n.who=who
  var before=g.s.duplicate(true)
  check(n.has_memory(g,who) and n.echo(g)==pair,"thank-you on profile "+str(who))
  check(not n.has_memory(g,16) and not n.has_memory(g,1 if who!=1 else 2),"no other resident owns it")
  if who<16:check(Social.opener(g,who-1)==pair,"zero-based chat ID "+str(who))
  check(g.s==before,"read-only preview")
 # Lily has the shared encounter screen but no casual chat channel.
 g.room=n.home(g)
 n.profile(g,20)
 n.command(g,"listen")
 n.command(g,"go")
 n.close(g)
 check(n.mode=="profile" and n.prompt(g)==Social.THANKS[2] and not Picnic.recalled(g.s,20),"cancel keeps Lily's note")
 n.command(g,"go")
 n.command(g,"choose:0")
 check(n.mode=="result" and Picnic.recalled(g.s,20) and g.sim.greet(20)==5,"ten-minute chat uses the note and normal points")
 n.close(g)
 n.close(g)
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 g.s.day+=2
 check(g.sim.valid(g.s) and not n.has_memory(g,20) and Picnic.memory(g.s,20)==2,"one thank-you across days and reload")

func casual():
 var chat=g.venues.learning.chat
 for gift in 3:
  celebrate(1,gift)
  g.s.day+=2
  chat.begin(g,0,true)
  check(chat.opening==Social.THANKS[gift][0] and chat.line[1]!="","English and hint")
  check(not Social.complete(g,0,"...",false) and not Picnic.recalled(g.s,1),"empty answer keeps note")
  chat.last="I'm glad you liked it."
  chat._reply(g,["Thanks!","Thanks"],false,false)
  check(chat.credited and Picnic.recalled(g.s,1) and not n.has_memory(g,1),"shared receipt")
  chat._reply(g,["Thanks!","Thanks"],false,false)
  check(not chat.credited and g.sim.greet(1)==3,"no extra chat points")
  g.s.day+=1
  check(Social.opener(g,0)!=Social.THANKS[gift] and g.sim.valid(g.s),"no repeat tomorrow")
 celebrate(1,0)
 chat.begin(g,0,true)
 chat.change_topic(g)
 chat.last="I like sunny days."
 chat._reply(g,["Me too!","Same here"],false,false)
 check(not Picnic.recalled(g.s,1),"conversation changed topic")
 g.s.day+=1
 g.s.extensions.learning.people={"0":{"day":1,"plan":"go fishing","plan_day":1}}
 check("go fishing" in Social.opener(g,0)[0],"yesterday's plan takes precedence")
 Social.complete(g,0,"I went fishing.",false)
 g.s.day+=1
 check(Social.opener(g,0)==Social.THANKS[0],"deferred thank-you")

func outings():
 celebrate(1,1)
 check(Friends.plan(g.sim,1,1,1) and not Friends.finish(g.sim,1,1,10,false).is_empty(),"outing after the picnic")
 g.s.day+=1
 n.who=1
 var line=Friends.Lines.memory(1,1)
 check(n.echo(g)==line and Social.opener(g,0)==line,"yesterday's outing comes first")
 Social.complete(g,0,"I had fun.",false)
 g.s.day+=1
 var offer=Friends.offer(g.s)
 check(offer.get("who")==1 and Social.opener(g,0)==Friends.Returns.invite(1,offer.previous,offer.index),"unread invitation comes first")
 Social.complete(g,0,"Thanks for asking.",false)
 g.s.day+=1
 check(Social.opener(g,0)==Social.THANKS[1] and g.sim.valid(g.s),"the gift is still remembered")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 n=g.venues.people.neighbors
 check(not n.has_memory(g,1) and not g.s.extensions.has(Picnic.KEY),"old save")
 profiles()
 casual()
 outings()
 g.queue_free()
 await process_frame
 print("Picnic chat: ",checks," checks, failures=",failures)
 quit(mini(1,failures))
