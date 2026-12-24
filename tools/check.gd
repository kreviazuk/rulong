extends SceneTree
var fail=0
var checks=0
var g
func check(ok,text):
 checks+=1
 if not ok:
  fail+=1
  printerr("FAIL ",text)
func _init():run.call_deferred()
func go(id):
 g.activate("go:"+str(id))
 for j in 700:
  if g.room==id:break
  g.move_player(.045,Vector2.ZERO)
  if g.arrived>=0:g.enter(g.arrived)
 check(g.room==id and g.page=="site","arrive "+str(id))
func talk_correct():
 g.activate("answer:"+str(g.options.find(3)))
 check(g.answer_ok,"correct reply")
 g.activate("next")
func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 await process_frame
 var l=g.sim
 var s=l.s
 check(not l.local and g.testing and s.cash==500,"safe isolated game")
 var n=0
 for a in 15:
  for b in 15:
   if a==b:continue
   g.pos=g.doorstep(a)
   g.walk_to(g.doorstep(b),b)
   for t in 600:
    if g.arrived>=0 or g.path.is_empty():break
    g.move_player(.043,Vector2.ZERO)
   check(g.arrived==b,"walking from "+str(a)+" to "+str(b)+" at "+str(g.pos))
   n+=1
 print("Checked ",n," door routes. Failures ",fail)
 g.stop_walk()
 g.pos=Vector2(1.8,3.15)
 g.activate("use")
 check(g.room==0 and g.page=="site","initial cafe")
 g.activate("apply")
 check(g.page=="talk" and g.sequence=="hire","interview starts")
 g.activate("answer:"+str(g.options.find(4)))
 check(not g.answer_ok and g.wrong>=0,"bad answer")
 for j in 3:talk_correct()
 check(s.employed and g.page=="result","hired")
 g.activate("resultback")
 g.activate("work")
 for j in 3:
  g.activate("serve")
  check(not g.check_result,"blank order")
  for k in 4:g.activate("mix:"+str(k*2+((g.recipe[k]+(1 if j==2 else 0))%2)))
  g.activate("serve")
  check(g.was_correct==(j<2),"served")
  g.activate("serve")
 check(s.cash==551 and s.shift==1 and s.orders==3,"wage expected 45+6")
 g.activate("resultback")
 g.activate("talk")
 g.activate("answer:"+str(g.options.find(5)))
 check(s.bad.has("0-0"),"mistake added")
 g.back()
 g.activate("book")
 g.activate("mistakes")
 check(g.records_list.size()==1,"review page")
 g.activate("review:0")
 talk_correct()
 check(s.talk==1 and s.book.has("0-0") and not s.bad.has("0-0"),"corrected")
 g.activate("learned")
 g.activate("review:0")
 talk_correct()
 check(s.talk==1,"review does not inflate progress")
 g.back()
 go(1)
 g.activate("bargain")
 for j in 3:talk_correct()
 check(s.rate==70 and s.deal,"haggle")
 g.activate("resultback")
 g.activate("rent")
 check(l.housed() and s.rent==7 and s.cash==401,"lease with deposit")
 l.rent()
 check(s.cash==401,"no double pay")
 go(2)
 g.activate("buy:0")
 check(s.meals==2 and s.cash==389,"groceries")
 go(1)
 g.activate("cook")
 check(s.meals==1 and s.energy==100,"dinner")
 g.activate("resultback")
 g.activate("family")
 check(g.conversation==15,"family class")
 for j in 5:talk_correct()
 check(s.talk==6 and s.friends.has("16"),"family success")
 g.activate("resultback")
 g.activate("duo")
 for turn_index in 5:
  check(g.parent_mode and g.exchange[3]==l.talks[15][5+turn_index][0],"parent asks")
  talk_correct()
  check(not g.parent_mode and s.talk==6+turn_index and g.exchange[0]==l.talks[15][5+turn_index][0],"child hears question")
  talk_correct()
 check(g.page=="result" and s.talk==11,"five family turns")
 g.activate("resultback")
 g.activate("sleep")
 g.activate("restnight")
 check(s.day==2 and s.diary[0].earned==51 and s.time==480 and s.shift==0,"next day")
 go(12)
 g.activate("accept")
 check(s.route>=0 and s.route!=12,"parcel")
 go(s.route)
 g.activate("deliver")
 check(s.cash==409 and s.route==-1 and s.posts==1,"deliver")
 go(8)
 g.activate("deposit")
 check(s.bank==50 and s.cash==359,"bank")
 g.activate("withdraw")
 check(s.bank==0 and s.cash==409,"withdraw")
 go(14)
 g.activate("ride")
 g.activate("bus:7")
 check(g.nearest()==7 and s.cash==406 and g.room<0,"bus")
 g.activate("use")
 g.activate("buy:3")
 check(s.bike and s.cash==226,"bike")
 g.activate("leave")
 check(g.cycling(),"cycle outdoors")
 g.activate("bicycle")
 check(not g.cycling(),"dismount")
 g.activate("bicycle")
 g.activate("recall")
 go(0)
 check(not g.cycling(),"walk into cafe")
 g.activate("talk")
 g.activate("answer:"+str(g.options.find(3)))
 check(g.hidden and not g.answer_ok,"recall hides choices")
 g.activate("hide")
 check(not g.hidden,"recall reveal")
 g.activate("recall")
 g.back()
 g.activate("leave")
 for i in 15:
  go(i)
  g.activate("talk")
  check(g.conversation==i and g.exchange.size()==6,"scene "+str(i))
  g.back()
  g.activate("leave")
  await process_frame
 check(s.visit.size()==15,"all locations")
 for i in 16:
  for j in l.talks[i].size():l.mastered(i,j)
 check(s.talk==500 and s.book.size()==500,"all dialogues")
 var f="user://qa-"+str(Time.get_ticks_usec())+".json"
 l.path=f
 l.local=true
 l.save()
 check(l.saved,"persist")
 s.cash+=1
 l.save()
 l.local=false
 var reopen=g.Life.new(true,f)
 check(reopen.s.cash==227 and reopen.s.book.size()==500 and reopen.s.bike and reopen.housed(),"restore")
 var dir=DirAccess.open("user://")
 var broken=FileAccess.open(f,FileAccess.WRITE)
 broken.store_string('{"version":1,"state":{"home":[null,2],"route":999}}')
 broken.close()
 var recovered=g.Life.new(true,f)
 check(recovered.fallback and recovered.s.cash==226,"invalid primary")
 dir.remove(f)
 var saved=g.Life.new(true,f)
 check(saved.s.cash==226 and saved.fallback,"backup")
 dir.remove(f+".bak")
 print("Maple Bay tests: ",checks," checks, failures=",fail)
 quit(mini(1,fail))
