extends RefCounted
# These IDs are stable, independent of JSON object order. Child names use
# the same persistent keys as Family Tree, even when displayed in English.
const Kids=preload("res://scripts/features/lights/kids.gd")
const Daily=preload("res://scripts/features/ruby_book.gd")
const Growth=preload("res://scripts/features/growth_book.gd")
const English=preload("res://scripts/features/legacy_english.gd")
const ORDERS=preload("res://scripts/features/birthday_stage.gd").ORDERS
const DAYS=[
 "red_socks","pencil_portrait","fox_story","teddy_breakfast","library_page","teddy_blanket",
 "shoe_loops","bag_pockets","soft_pass","morning_pack","apple_sticker","apple_sharing",
 "map_pencil","team_pass","milk_pour","rainy_train","bear_show","tidy_shoes","sun_hat","carton_boat","hat_tricks"]
const FIRST=21 # Three entries per year: the birthday and two episodes.
const SCHOOL=48
const LETTER=54
# New stories pair a practical English prompt with two possible outcomes.
# Each choice stores a different reply for the next day.
const POST=[
 [6,"The empty lunchbox","A new classmate forgot lunch. What could I say?",
  ["Would you","like to share","my sandwich?"],"kindness",
  ["Share at the bench","We found two seats under a maple.","We packed an extra pear together."],
  ["Invite them to our table","I'll introduce my friends, too.","Now we save a seat for each other."]],
 [7,"Our reading corner","Our team wants to open a tiny library. Where do we start?",
  ["Sort the books","by topic","before lunch."],"art",
  ["Draw labels","A paper dragon can guard the stories.","The little ones followed my dragon to the shelf."],
  ["Ask a friend to help","Jo knows all the animal books!","We made a sign for every shelf together."]],
 [8,"High tide","Our class is visiting the rock pools. What should we check?",
  ["Read the tide chart","before we","leave school."],"nature",
  ["Sketch the shore","I'll mark the path as we walk.","We saw crabs in the pool on my map."],
  ["Keep a field diary","I'll write down the water level.","Our notes helped the next class plan a safe visit."]],
 [9,"The wind fair","Our paper turbine hardly turns. How do we test it?",
  ["Change just","one thing","at a time."],"science",
  ["Change the blades","Let's try a wider blade.","The wide blades spun even in a light breeze."],
  ["Move the fan","I'll measure the distance.","My graph won a spot on the wall!"]],
 [10,"Backstage jitters","My friend forgot a line. How can I help without taking over?",
  ["Whisper the first word","and wait","for a nod."],"kindness",
  ["Make cue cards","I'll write big enough for both of us.","We finished our scene without a pause!"],
  ["Rehearse together","We can switch parts for fun.","My friend helped me remember my lines, too."]],
 [12,"The last bell","Our class is moving on. What shall we leave for the next group?",
  ["Write a note","for the next","class to find."],"art",
  ["Leave a map","I'll mark the best shady spots.","The new class found our secret reading corner."],
  ["Paint a mural","Let's give everyone a brush.","I spotted a tiny portrait of us by the gate."]],
 [18,"A spare key","My first place feels a bit empty tonight. Are you free?",
  ["I'll call you","when I get","back home."],"kindness",
  ["Cook over the phone","I'll prop the phone up by the kettle.","My soup tasted just like yours."],
  ["Read an old story","Start with the one about Teddy.","I fell asleep before we reached the last page."]],
 [18,"A window garden","My mint is drooping. Which window did we use at home?",
  ["Try the window","that faces","the morning sun."],"nature",
  ["Send a photo","I remember that blue pot.","The leaves have perked right up."],
  ["Save a cutting","I'll take it home next weekend.","A tiny root appeared in the glass."]],
 [18,"The silent clock","I brought our old clock with me. The hands have stopped.",
  ["Check the battery","before taking","the clock apart."],"science",
  ["Repair it together","Let's look at it on a video call.","It woke me up for my first shift!"],
  ["Find a local workshop","I noticed one near the pier.","The owner showed me how to clean the gears."]],
 [18,"Sunday train","I have one day off next weekend. How shall we spend it?",
  ["Meet me","at the station","after breakfast."],"art",
  ["Pack the sketchbooks","I still have my first set of paints.","I mailed you a sketch of our old street."],
  ["Bring the family album","Let's take a new photo in the same spot.","I put both photos side by side on my wall."]]]
const TOTAL=58
# These callbacks only look backwards in this child's own album.
const POST_ECHO={
 48:[28,"I saved a seat, just like you taught me on my first day.","I asked everyone to make room, just like we practiced."],
 52:[41,"Our cue cards had tiny raindrops from my first show.","We did our old rain sound to calm our nerves."],
 54:[23,"I left my little lamp on while the soup was cooking.","Teddy still sleeps next to the little lamp you left on."],
 55:[38,"I marked the water level, just like we did when I was nine.","A new root grew over the mark we made on our old jar."],
 57:[46,"I drew Teddy peeking out of the train window this time.","I found the first page of my picture book between two photos."]}

static func age_for(id):
 if id<FIRST:return 3
 if id<SCHOOL:return 4+(id-FIRST)/3
 return POST[id-SCHOOL][0]

static func birthday(id):
 return id>=FIRST and id<SCHOOL and (id-FIRST)%3==0

static func row(id):
 if id<FIRST:return Daily.stories[DAYS[id]]
 if id>=SCHOOL:return POST[id-SCHOOL]
 var chapter=Growth.chapter(age_for(id))
 return chapter if birthday(id) else chapter.episodes[(id-FIRST)%3-1]

static func title(id):
 var r=row(id)
 return r[1] if id>=SCHOOL else r.title

static func pieces(id):
 if birthday(id):return []
 return row(id)[3] if id>=SCHOOL else row(id).say

static func limit(id):
 if birthday(id):return 4
 return pieces(id).size()+int(id<FIRST)

static func prompt(id):
 var r=row(id)
 if id>=SCHOOL:return r[2]
 return r.opening[0] if birthday(id) else r.ask[0]

static func personalize(text,child_name):
 var t=text.replace("Ruby",English.display(child_name)).replace("Daddy's Smile","A Family Portrait").replace(", Daddy","").replace(", Dad","")
 if text.contains("Ruby") and text.begins_with("I "):t=t.replace(" she "," they ").replace(" her "," their ")
 if t.begins_with("Daddy, "):
  t=t.substr(7)
  t=t.left(1).to_upper()+t.substr(1)
 return t

static func option(id,choice):
 var r=row(id)
 if id<FIRST:return r[Daily.BRANCHES[choice]].line[0]
 if id>=SCHOOL:return r[5+choice][0]
 if birthday(id):return r.wishes[choice].en
 return " ".join(r.say)

static func interest(id,choice):
 if id<FIRST:return ""
 if id>=SCHOOL:return row(id)[4]
 return row(id).wishes[choice].tag if birthday(id) else row(id).tag

static func fresh(k):
 return {"born":int(k.born),"log":[],"work":{}}

static func index_of(profile,id):
 for j in profile.log.size():
  if profile.log[j][0]==id:return j
 return -1

# Chronology matters: finishing a younger chapter later must not rewrite
# a birthday conversation that already happened.
static func recall(profile,index):
 var entry=profile.log[index]
 var id=int(entry[0])
 if POST_ECHO.has(id):
  var old=POST_ECHO[id][0]
  var prior=index_of(profile,old)
  return old if prior>=0 and prior<index else -1
 if id<FIRST or id>=SCHOOL:return -1
 var r=row(id).wishes[int(entry[2])] if birthday(id) else row(id)
 if not r.has("memory"):return -1
 var pair=r.memory.requires.split("-")
 var older=FIRST+(int(pair[0])-4)*3+1+int(pair[1])
 var pos=index_of(profile,older)
 return older if pos>=0 and pos<index else -1

static func reply(profile,index,later):
 var entry=profile.log[index]
 var id=int(entry[0])
 var choice=int(entry[2])
 var r=row(id)
 if id<FIRST:
  var branch=r[Daily.BRANCHES[choice]]
  return branch.later[0] if later else branch.reaction[0]
 if id>=SCHOOL:
  if later and recall(profile,index)>=0:return POST_ECHO[id][1+choice]
  return r[5+choice][2 if later else 1]
 if birthday(id):r=r.wishes[choice]
 if later:return r.diary if birthday(id) else r.tomorrow[0]
 return r.memory.reply[0] if recall(profile,index)>=0 else r.reply[0]

static func slot(id):
 if id<FIRST:return id%3
 if id>=SCHOOL:return 3 if id<LETTER else 4
 return -1

static func locked(p,k,s,id):
 if Kids.Years.age(s,k.born)<age_for(id):return "Opens at age %d"%age_for(id)
 if not Kids.at_home(s,k) and id<LETTER:return "Visit together on the weekend"
 if id>=FIRST and id<SCHOOL and not birthday(id) and index_of(p,id-(id-FIRST)%3)<0:return "Choose the birthday wish first"
 var group=slot(id)
 if group>=0:
  for entry in p.log:
   if entry[1]==s.day and slot(int(entry[0]))==group:return "Another "+["morning","afternoon","evening","school story","letter"][group]+" tomorrow"
 return ""

static func cost(id):
 return 20 if birthday(id) else 10

static func valid(data,s):
 if not data is Dictionary or data.size()>3:return false
 if data.is_empty():return true
 if not Kids.valid(Kids.stored(s),s):return false
 var profiles={}
 for k in Kids.profiles(s):profiles[k.name]=k
 for key in data:
  if not profiles.has(key):return false
  var k=profiles[key]
  var p=data[key]
  if not p is Dictionary or p.size()!=3 or p.get("born")!=k.born:return false
  if not p.get("log") is Array or p.log.size()>TOTAL or not p.get("work") is Dictionary or p.work.size()>TOTAL:return false
  var seen={}
  var dates={}
  var last=int(k.born)
  for entry in p.log:
   if not entry is Array or entry.size()!=3:return false
   if not Kids.Num.integer(entry[0],0,TOTAL-1) or not Kids.Num.integer(entry[1],last,s.day):return false
   var id=int(entry[0])
   last=int(entry[1])
   if seen.has(id) or Kids.Years.age(s,k.born,last)<age_for(id):return false
   if id>=FIRST and id<SCHOOL and not birthday(id):
    if not seen.has(id-(id-FIRST)%3) or entry[2]!=0:return false
   if not Kids.Num.integer(entry[2],0,1):return false
   var group=slot(id)
   if group>=0:
    if dates.get(group)==last:return false
    dates[group]=last
   seen[id]=true
  for text in p.work:
   if not text is String or not text.is_valid_int():return false
   var id=int(text)
   if id<0 or id>=TOTAL or str(id)!=text or seen.has(id):return false
   if Kids.Years.age(s,k.born)<age_for(id):return false
   if id>=FIRST and id<SCHOOL and not birthday(id) and not seen.has(id-(id-FIRST)%3):return false
   var w=p.work[text]
   if not w is Array or w.size()!=2 or not Kids.Num.integer(w[0],1,limit(id)):return false
   if not Kids.Num.integer(w[1],0,1 if birthday(id) else 0):return false
 return true
