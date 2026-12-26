extends RefCounted

const LegacyEnglish=preload("res://scripts/features/legacy_english.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const Solo=preload("res://scripts/features/learning_solo.gd")
const Priority=preload("res://scripts/features/trade_priority.gd")
const CafeProgress=preload("res://scripts/features/cafe_progress.gd")
const AREAS=["cafe","home","market","inn","bakery","clinic","school","garage","bank","library","florist","diner","post","museum","station","beach","forest","airport","zoo","park","hospital","university","farm","mall","abroad"]
const ZH=["Café","Home","Market","Inn","Bakery","Clinic","School","Garage","Bank","Library","Florist","Diner","Post Office","Art Museum","Station","Beach resort","Forest camp","Airport","Zoo","Theme park","Hospital","Campus","Farm","Mall","Aquarium abroad"]
const CAP=200
const GOALS=[50,100,300,500,1000,3000,5000]
const PRIZES=["Furniture & decor","Private garden","Sea View Villa","Seaside diner","Mall","Travel Abroad","Private Island"]
const WAITS=[1,3,7,14,30]
static var catalog={}
static var index={}
static var legacy=[]
static var lexicon={}

static func load_data():
 if catalog.is_empty() and FileAccess.file_exists("res://data/expressions.json"):
  catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/expressions.json"))
static func read(s):return s.extensions.get("learning",{})
static func known(s):return read(s).get("known",{})
static func bonus(s):return read(s).get("bonus",{})
static func saved(s):return read(s).get("saved",[])
static func count_all(s):return s.book.size()+known(s).size()+bonus(s).size()
static func row(s,id):
 if id.is_valid_int():
  load_data()
  var num=int(id)
  var line=catalog[AREAS[num/CAP]][num%CAP]
  return line if LifePath.has_child(s) else Solo.practice(line)
 if id.begins_with("b:"):
  var p=id.substr(2).split("-")
  if legacy.is_empty():legacy=JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues.json"))
  var site=int(p[0])
  var slot=int(p[1])
  var line=legacy[site][slot]
  if not LifePath.has_child(s):line=Solo.TALKS.get(site,{}).get(slot,line)
  return [line[3],line[2],line[0],line[1]]
 var extra=bonus(s).get(id,[])
 if extra.size()==3:
  # The old bonus record holds the English phrase and a translated hint.
  # Derive a fresh prompt without rewriting its original contents.
  var hint=extra[1]
  if LegacyEnglish.han.search(hint):hint=extra[0].get_slice(" ",0)+" …"
  return [extra[0],hint,"How would you say it?","Try the saved phrase."]
 var own=read(s).get("custom",{}).get(id,[])
 if own.size()==2:return [own[0],own[1],"How would you say it?","Use the phrase you imported."]
 return []
static func canonical(text):
 var out=""
 for c in text.to_lower():
  if c>="a" and c<="z" or c>="0" and c<="9":out+=c
 return out
static func lookup(sim,en):
 var family=LifePath.has_child(sim.s)
 var by_text=index.get_or_add(family,{})
 if by_text.is_empty():
  load_data()
  for i in sim.talks.size():
   if i==15 and not family:continue
   for j in sim.talks[i].size():by_text[canonical(sim.talks[i][j][3])]="b:%d-%d"%[i,j]
  for i in AREAS.size():
   if not catalog.has(AREAS[i]):continue
   var deck=catalog[AREAS[i]]
   for j in deck.size():
    var line=deck[j] if family else Solo.practice(deck[j])
    by_text[canonical(line[0])]=str(i*CAP+j)
 return by_text.get(canonical(en),"")
static func has(s,id):
 if id.begins_with("b:"):return s.book.has(id.substr(2))
 return known(s).has(id) or bonus(s).has(id)
static func lock_in(sim,id,en,zh):
 if has(sim.s,id):return false
 if not id.is_valid_int() and not id.begins_with("b:"):
  var existing=lookup(sim,en)
  if existing!="":return lock_in(sim,existing,en,zh)
  var norm=canonical(en)
  for v in bonus(sim.s).values():
   if canonical(v[0])==norm:return false
 if id.begins_with("b:"):
  var parts=id.substr(2).split("-")
  return sim.mastered(int(parts[0]),int(parts[1]))
 var d=sim.extension_state("learning")
 if id.is_valid_int():d.get_or_add("known",{})[id]=sim.s.day
 else:d.get_or_add("bonus",{})[id]=[en,zh,sim.s.day]
 sim.dirty=true
 return true
static func span(s,area):
 var n=0
 var seen=known(s)
 for j in CAP:
  if seen.has(str(area*CAP+j)):n+=1
 return n
static func review(sim,id,clean):
 var d=sim.extension_state("learning").get_or_add("reviews",{})
 var before=d.get(id,[])
 var level=0
 if clean and not before.is_empty():
  level=mini(4,int(before[1])+(1 if before[0]<=sim.s.day else 0))
 d[id]=[sim.s.day+WAITS[level] if clean else sim.s.day,level]
 sim.dirty=true
static func due(s):
 var out=[]
 var reviews=read(s).get("reviews",{})
 for id in reviews:
  if reviews[id][0]<=s.day:out.append(id)
 for id in s.bad:out.append("b:"+id)
 return Priority.arrange(s,out)
static func report(s):
 var days=[0,0,0,0,0,0,0]
 for table in [known(s),bonus(s),read(s).get("bookdays",{})]:
  for value in table.values():
   var day=int(value[2] if value is Array else value)
   if s.day-day in range(7):days[6-(s.day-day)]+=1
 return days
static func pin(sim,id):
 var list=sim.extension_state("learning").get_or_add("saved",[])
 if id in list:list.erase(id)
 else:list.append(id)
 sim.dirty=true
 sim.save()
static func import_text(sim,text):
 var added=0
 var d=sim.extension_state("learning").get_or_add("custom",{})
 var seen={}
 for pair in d.values():seen[canonical(pair[0])]=true
 for pair in bonus(sim.s).values():seen[canonical(pair[0])]=true
 for line in text.left(35000).split("\n",false):
  var parts=line.replace("\t","|").split("|")
  if parts.size()!=2:continue
  var en=parts[0].strip_edges()
  var zh=parts[1].strip_edges()
  var norm=canonical(en)
  if norm.length()<2 or en.length()>76 or zh.is_empty() or zh.length()>35 or seen.has(norm) or lookup(sim,en)!="":continue
  if d.size()>=200:break
  d["own-"+str(d.size())]=[en,zh]
  added+=1
  seen[norm]=true
 if added>0:
  sim.dirty=true
  sim.save()
 return added

static func integer(v,lo,hi):return (v is int or v is float) and is_finite(v) and v==int(v) and v>=lo and v<=hi
static func base_id(id):
 if not id is String:return false
 var a=id.split("-")
 if a.size()!=2 or not a[0].is_valid_int() or not a[1].is_valid_int():return false
 var i=int(a[0])
 var j=int(a[1])
 return i>=0 and i<=15 and j>=0 and j<(50 if i==15 else 30) and id=="%d-%d"%[i,j]
static func valid_id(d,id):
 if not id is String:return false
 if id.is_valid_int():return int(id)>=0 and int(id)<AREAS.size()*CAP and str(int(id))==id
 if id.begins_with("b:"):return base_id(id.substr(2))
 return d.get("bonus",{}).has(id) or d.get("custom",{}).has(id)
static func valid(d,day):
 if not d is Dictionary or not d.get("saved",[]) is Array:return false
 if d.has(CafeProgress.KEY) and not CafeProgress.valid(d[CafeProgress.KEY],day):return false
 for k in ["known","bonus","bookdays","reviews","custom","people"]:
  if not d.get(k,{}) is Dictionary:return false
 if d.get("custom",{}).size()>200:return false
 for i in d.get("custom",{}).size():
  if not d.custom.has("own-"+str(i)):return false
 for id in d.get("known",{}):
  if not id is String or not id.is_valid_int() or not valid_id(d,id) or not integer(d.known[id],1,day):return false
 for id in d.get("bookdays",{}):
  if not base_id(id) or not integer(d.bookdays[id],1,day):return false
 for k in ["bonus","custom"]:
  for id in d.get(k,{}):
   var r=d[k][id]
   if not id is String or id.is_valid_int() or id.begins_with("b:") or id.length()>64:return false
   if not r is Array or r.size()!=(3 if k=="bonus" else 2) or not r[0] is String or not r[1] is String:return false
   if r[0].is_empty() or r[0].length()>160 or r[1].is_empty() or r[1].length()>96:return false
   if k=="bonus" and not integer(r[2],1,day):return false
 for id in d.get("reviews",{}):
  var r=d.reviews[id]
  if not valid_id(d,id) or not r is Array or r.size()!=2 or not integer(r[0],1,day+30) or not integer(r[1],0,4):return false
 for id in d.get("saved",[]):
  if not valid_id(d,id):return false
 var chat=d.get("chat_progress",{})
 if not chat is Dictionary or not integer(chat.get("mode",0),0,3) or not integer(chat.get("ease",0),0,12):return false
 if not chat.get("days",{}) is Dictionary:return false
 for id in chat.get("days",{}):
  if not id is String or not id.is_valid_int() or int(id) not in range(16) or not integer(chat.days[id],1,day):return false
 for id in d.get("people",{}):
  var p=d.people[id]
  if not id is String or not p is Dictionary or not integer(p.get("day"),1,day):return false
  for field in ["event","plan"]:
   if p.has(field)!=p.has(field+"_day"):return false
   if p.has(field) and not integer(p[field+"_day"],1,p.day):return false
  for field in ["like","name","order","job","event","plan"]:
   if not p.get(field,"") is String or p.get(field,"").length()>80:return false
 return true

# Keep dialogue IDs and the alternatives linked to each original answer.
static func adapt_solo_dialogues(talks):
 for site in Solo.TALKS:
  var replacements={}
  for slot in Solo.TALKS[site]:
   var line=talks[site][slot]
   var personal=Solo.TALKS[site][slot]
   replacements[line[3]]=personal[3]
   for i in 4:line[i]=personal[i]
  for line in talks[site]:
   for i in [4,5]:
    if replacements.has(line[i]):line[i]=replacements[line[i]]
