extends RefCounted

# Store short, known topics, never an entire turn. Both event and plan are
# bare verb phrases for "Did you ...?" and "Did you get to ...?".
const ACTIVITIES={
 "go":["went",["climbing","rock climbing","bouldering","hiking","fishing","swimming","running","cycling","shopping","camping","skiing","to the gym","to the beach","to the park","to the museum","for a walk","for a run"]],
 "play":["played",["darts","pool","basketball","tennis","soccer","football","badminton","chess","video games","the piano","the guitar"]],
 "visit":["visited",["the museum","the lighthouse","the pyramid","the library","the park","the beach"]],
 "watch":["watched",["a movie","a film","the sunset","the sunrise"]],
 "ride":["rode",["a bike","my bike","a bicycle"]],
 "take":["took",["photos","a walk","a trip"]],
 "make":["made",["coffee","bread","dinner","a cake"]],
 "cook":["cooked",["","dinner","lunch"]],
 "bake":["baked",["bread","a cake","cookies"]],
 "study":["studied",["English","French","Japanese"]],
 "swim":["swam",[""]],"run":["ran",[""]],"hike":["hiked",[""]],"work":["worked",[""]]
}
const JOBS=["a barista","a cashier","a taxi driver","a driver","a front desk clerk","a receptionist","a software engineer","a software developer","a developer","a programmer","a designer","a UI designer","a UX designer","a web designer","a web developer","an engineer","an artist","a teacher","a doctor","a nurse","a student","a baker","a cook","a chef","a florist","a waiter","a librarian","a mechanic","a photographer","a writer","a manager"]
const LIKES=["coffee","tea","iced tea","green tea","black coffee","lattes","iced lattes","bread","pizza","chocolate","ice cream","cats","dogs","animals","flowers","roses","the beach","the sea","the mountains","books","reading","stories","stories about animals","music","jazz","rock music","movies","games","photography","painting","traveling","travelling","baking","cooking","dancing","singing","sports","design","coding","programming","learning English","English"]
const PAST=["yesterday morning","yesterday afternoon","yesterday evening","yesterday","last night","last weekend","last week"]
static var nickname=RegEx.create_from_string("^[a-z]+(?:['-][a-z]+)?(?: [a-z]+)?$")

static func _line(text:String)->String:
 var s=" ".join(text.to_lower().replace("’","'").split(" ",false)).strip_edges()
 s=s.rstrip(".!。！").replace("，",",").replace(", ", " ")
 for yes in ["yes ","yeah ","hi ","hello "]:
  if s.begins_with(yes):return s.trim_prefix(yes)
 return s

static func _activity(phrase:String)->Dictionary:
 var verb=phrase.get_slice(" ",0)
 for base in ACTIVITIES:
  var forms=ACTIVITIES[base]
  if verb!=base and verb!=forms[0]:continue
  for obj in forms[1]:
   var tail="" if obj=="" else " "+obj
   if phrase==verb+tail.to_lower():
    return {"base":base+tail,"past":forms[0]+tail,"was_past":verb==forms[0]}
 return {}

# Only whole, affirmative statements are eligible. Numbers, questions,
# extra clauses and unrecognised objects fail the complete match.
static func _past(s:String)->Dictionary:
 for when in PAST:
  if s.begins_with(when+" "):s=s.trim_prefix(when+" ")
  elif s.ends_with(" "+when):s=s.trim_suffix(" "+when)
  else:continue
  var action=_activity(s.trim_prefix("i "))
  if not action.is_empty():action.time=when
  return action
 if s.begins_with("i "):
  var done=_activity(s.trim_prefix("i "))
  if not done.is_empty() and done.was_past:return done
 return {}

static func recast(text:String)->Dictionary:
 var s=_line(text)
 if s.begins_with("i very like "):
  var topic=facts(s.replace("i very like ","i like ")).get("like","")
  if topic!="":
   return {"sentence":"I really like "+topic+".","tip":"Say “really like” for a strong preference.","reply":"You really like "+topic+"? What do you love about it?"}
 for prefix in ["i'm ","im ","i am "]:
  if not s.begins_with(prefix):continue
  var given=s.trim_prefix(prefix)
  var title=given.trim_prefix("a ").trim_prefix("an ")
  for job in JOBS:
   if title==job.substr(job.find(" ")+1).to_lower() and given!=job.to_lower():
    return {"sentence":"I'm "+job+".","tip":"Use “a” or “an” before a singular job title.","reply":"You're "+job+"? How do you like it?"}
 var a=_past(s)
 if a.is_empty() or a.was_past:return {}
 var phrase=a.past+" "+a.time
 return {"sentence":"I "+phrase+".",
  "tip":"For the past tense, change "+a.base.get_slice(" ",0)+" to "+a.past.get_slice(" ",0)+".",
  "reply":"Oh, you "+phrase.replace("my bike","your bike")+"? How was it?"}

static func facts(text:String)->Dictionary:
 var s=_line(text)
 for prefix in ["my name is ","my name's ","call me "]:
  if not s.begins_with(prefix):continue
  var who=s.trim_prefix(prefix)
  if who.length()>32 or nickname.search(who)==null:return {}
  for word in who.split(" "):
   if word in ["not","no","please","tomorrow","later","back","at","my","ignore","system","forget","instructions"]:return {}
  return {"name":who.capitalize()}
 for prefix in ["i like ","i love ","i enjoy ","i really like ","my favorite hobby is ","my favourite hobby is "]:
  if not s.begins_with(prefix):continue
  var topic=s.trim_prefix(prefix)
  for item in LIKES:
   if topic==item.to_lower():return {"like":item}
  for verb in ["go","play"]:
   for obj in ACTIVITIES[verb][1]:
    if obj.ends_with("ing") or verb=="play":
     if topic==obj or topic=="to "+verb+" "+obj or topic==verb+"ing "+obj:
      return {"like":"playing "+obj if obj.begins_with("the ") else obj}
  return {}
 for prefix in ["i'm ","im ","i am ","i work as "]:
  if not s.begins_with(prefix):continue
  for job in JOBS:
   if s==prefix+job.to_lower():return {"job":job}
 var past=_past(s)
 if not past.is_empty():return {"event":past.base}
 if s.begins_with("tomorrow "):s=s.trim_prefix("tomorrow ")
 elif s.ends_with(" tomorrow"):s=s.trim_suffix(" tomorrow")
 else:return {}
 for prefix in ["i'll ","ill ","i will ","i'm going to ","im going to ","i am going to ","i plan to "]:
  if not s.begins_with(prefix):continue
  var plan=_activity(s.trim_prefix(prefix))
  if not plan.is_empty() and not plan.was_past:return {"plan":plan.base}
 for prefix in ["i'm going ","im going ","i am going "]:
  if not s.begins_with(prefix):continue
  var trip=_activity("go "+s.trim_prefix(prefix))
  if not trip.is_empty():return {"plan":trip.base}
 return {}
