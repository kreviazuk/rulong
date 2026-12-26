extends SceneTree

# --headless --audio-driver Dummy -s tools/friend_schedule_test.gd -- --smoke
const Schedule=preload("res://scripts/features/friend_schedule.gd")
const DESTINATIONS=["diner","florist","museum"]
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if ok:return true
 failures+=1
 if failures<16:printerr("FAIL friend schedule ",label)
 return false

func all_friends():
 var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbors.json"))
 var seen=[{}, {}, {}]
 var covered=0
 for who in range(1,21):
  if who==16:continue
  var agenda=catalog[str(who)].agenda
  covered+=1
  for day in range(1,15):
   var offset=3 if day in [6,7,13,14] else 0
   for kind in 3:
    var w=Schedule.window(who,kind,day)
    var key="friend %d activity %d day %d "%[who,kind,day]
    if not check(w.get("slot",-1) in range(3),key+"slot"):continue
    var row=agenda[offset+w.slot]
    check(w.place==row[0] and w.activity==row[1],key+"source agenda")
    var target=DESTINATIONS[kind]
    for slot in 3:
     if agenda[offset+slot][0]==target:check(w.place==target,key+"same venue first")
    check(w.start is int and w.last is int and w.last-w.start>=60,key+"at least one hour to start")
    check(w.start>=480 and w.last+45<=[1380,1200,1320][kind],key+"within opening hours")
    check(w.start>=[480,720,1080][w.slot] and w.last+45<=[720,1080,1440][w.slot],key+"same slot at completion")
    check(w==Schedule.window(who,kind,day+7),key+"weekly repeat")
    seen[kind][w.slot]=true
 check(covered==19,"all eligible residents")
 for kind in 3:check(seen[kind].size()==3,"morning, afternoon and evening choices for "+DESTINATIONS[kind])

func changes():
 var friday=Schedule.window(20,2,5)
 var saturday=Schedule.window(20,2,6)
 check(friday.place=="museum" and friday.activity=="Paint a landscape" and friday.slot==2,"Lily paints at the museum on Friday")
 check(Schedule.label(friday)=="18:00 – 21:15","last start, not closing time")
 check(saturday.place=="florist" and saturday.activity=="Match bouquet colors" and saturday.slot==1,"Lily's weekend plan is recalculated")
 check(Schedule.label(saturday)=="14:00 – 17:15","Saturday exhibit")
 check(Schedule.window(20,2,7)==saturday and Schedule.window(20,2,8)==friday,"Sunday to Monday")
 check(Schedule.label(Schedule.window(18,0,1))=="09:00 – 11:15","Ivy can have breakfast after running")
 check(Schedule.window(2,2,1).place=="home","Arthur has free time at home")
 check(Schedule.window(13,2,1).slot==2,"June is delivering mail at the apartments in the afternoon")
 check(Schedule.window(11,1,1).slot==0 and Schedule.window(12,0,1).slot==1,"flowers before lunch, diner at lunchtime")
 friday.activity="changed"
 check(Schedule.window(20.0,2.0,5.0).activity=="Paint a landscape","JSON numbers and independent return values")

func invalid():
 for who in [-1,0,16,16.0,21,1.5,"2",null,true,NAN]:
  check(Schedule.window(who,1,1).is_empty(),"invalid participant "+str(who))
 for kind in [-1,3,0.5,false,"1",null,INF]:
  check(Schedule.window(1,kind,1).is_empty(),"invalid activity "+str(kind))
 for day in [-1,0,1.5,"1",false,null,INF]:
  check(Schedule.window(1,1,day).is_empty(),"invalid date "+str(day))
 check(Schedule.label({})=="" and Schedule.label(null)=="","empty window")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 check(Schedule.OPEN==480 and Schedule.LATEST==[1335,1155,1275],"shared activity hours")
 all_friends()
 changes()
 invalid()
 print("Friend schedule: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
