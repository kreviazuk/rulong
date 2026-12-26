extends "res://tools/lights_pocket_test.gd"
func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 for id in [0,1,2,3,6,7,8,9,10]:
  check(Phone.Memory.LINES[id][0].begins_with("We "),"family progress shared across generations")
 var sim=fresh()
 open(sim)
 check(Phone.Memory.topics(h.s).is_empty(),"no invented events")
 h.game.act(h,"share",null)
 h.game.act(h,"send",0)
 check(not h.data.has("shared"),"locked event")
 h.game.back(h)
 h.s.extensions.lights.lanes={"best":[9,0,0],"plays":[1,0,0],"outing":0}
 var time=h.s.time
 press("share")
 press("send",0,true)
 check(h.s.time==time+5 and not h.game.sharing,"one send")
 reload(sim)
 var line=Phone.Memory.answer(h.s,1)
 check(line==Phone.Memory.LINES[0][1] and Phone.Memory.answer(h.s,2)=="","contact isolation")
 check(Context.answer(h,0,"Do you remember my news?").pair[0]==line,"in-person news")
 press("share")
 h.game.act(h,"send",0)
 check(h.s.time==time+5,"daily cap")
 h.s.day+=1
 check(Context.answer(h,0,"What did I share?").pair[0]==Phone.Memory.LINES[0][2],"follow-up")
 for bad in [null,[],{"0":[1,0]},{"1":[1,1000]},{"2":[50,1]},{"16":[1,0]},{"2":"hello"}]:
  var copy=h.data.duplicate(true)
  copy.shared=bad
  check(not Phone.valid(copy,h.s),"reject malformed shared topic")
 print("Real events: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)
