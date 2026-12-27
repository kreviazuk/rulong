extends RefCounted

# Each stop has a comprehension prompt, a real drive and a parent-child reply.
const PAGE="screen/outing"
const CMD=PAGE+"/"
var stops=JSON.parse_string(FileAccess.get_file_as_string("res://data/outings.json"))
var album=preload("res://scripts/features/album.gd").new()
var id=""
var phase=""
var callback=Callable()
var options=[]
var wrong=-1
var translated=false
var audio_only=false
var fresh=false
var target=-1
func register(v):
 album.stops=stops
 v.install(album)
 v.add_screen("outing",draw,close,command)
 v.occurred.connect(observe)
func state(g):
 var s=g.sim.extension_state("outings")
 if not s.get("completed") is Array:s.completed=[]
 return s
func progress_label(g):
 var n=0
 var done=state(g).completed
 for code in stops:
  if code in done:n+=1
 return "%d / %d"%[n,stops.size()]
func choose(g,origin):
 var s=state(g)
 var last=stops.keys().find(s.get("last",""))
 var candidates=[]
 for i in stops.size():
  var code=stops.keys()[posmod(last+1+i,stops.size())]
  if stops[code].place==g.Life.KEY[origin]:continue
  if code not in s.completed:return code
  candidates.append(code)
 return candidates.front()
func open(g,origin,begin:Callable):
 callback=begin
 translated=false
 audio_only=false
 var s=state(g)
 # An unrelated trip may have parked us at a clue we had not solved.
 var current=stops.get(s.get("id",""),{})
 if current.is_empty() or s.get("phase","") not in ["guess","ride","reply"] or (s.phase!="reply" and current.place==g.Life.KEY[origin]):
  s.id=choose(g,origin)
  s.phase="guess"
  g.sim.save()
 resume(g)
func resume(g):
 var s=state(g)
 id=s.id
 target=g.Life.KEY.find(stops[id].place)
 phase=s.get("phase","guess")
 if phase=="guess":
  var candidates=range(g.Life.KEY.size())
  candidates.erase(target)
  candidates.shuffle()
  options=[target,candidates[0],candidates[1]]
  options.shuffle()
 elif phase=="reply":
  options=[1,2,3]
  options.shuffle()
 wrong=-1
 g.display(PAGE)
func close(g):
 album.release()
 callback=Callable()
 g.display("screen/motors")
func observe(g,place,event,details):
 if event!="parked":return
 var s=g.s.extensions.get("outings",{})
 if not stops.has(s.get("id","")) or s.get("phase","")!="ride":return
 if place==stops[s.id].place and details.get("segments",0)>0:
  s.phase="reply"
  g.sim.dirty=true
func line():
 var item=stops[id]
 return item.question if phase=="reply" else item.ask
func command(g,op):
 if phase=="done":
  if op=="next":
   album.release()
   open(g,int(g.sim.extension_state("motors").parked),callback)
  elif op=="town":
   album.release()
   callback=Callable()
   g.display("")
  elif op=="listen":g.speak(stops[id].diary)
  elif op=="ruby":g.speak(stops[id].question[0])
  elif op=="alex":g.speak(stops[id].reply[1])
  elif op=="cn":album.caption=not album.caption
  return
 match op:
  "listen":g.speak(line()[0])
  "cn":
   translated=not translated
   audio_only=false
  "audio":
   audio_only=not audio_only
   if audio_only:
    translated=false
    g.speak(line()[0])
  "drive":
   if phase=="ride" and callback.is_valid():callback.call(g,target)
  "pick0","pick1","pick2":
   if phase not in ["guess","reply"]:return
   var i=int(op.right(1))
   if options[i]!=(target if phase=="guess" else 1):
    wrong=i
    g.focus=-1
    return
   var s=state(g)
   if phase=="guess":
    s.phase="ride"
    resume(g)
   else:
    fresh=id not in s.completed
    if fresh:
     s.completed.append(id)
     g.s.xp+=15
     g.sim.reward(16,3)
    album.record(g,id)
    g.sim.event(stops[id].diary)
    s.last=id
    s.erase("id")
    s.erase("phase")
    phase="done"
    album.caption=g.s.cn
    album.compose(g,id)
    audio_only=false
    g.display(PAGE)
    g.venues.emit_event(g,"outing_completed",{"id":id,"first":fresh},target)
   g.sim.save()
func draw(g):
 if phase=="done":
  g.panel(864,457,"New photo    ·    "+progress_label(g) if fresh else "Relive your trip    ·    "+progress_label(g),"book")
  g.txt("Ruby bond +3    XP +15" if fresh else "Added to the family album",620,35,17,g.TEAL,2)
  g.button(654,14,122,44,"Hints "+("On" if album.caption else "Off"),CMD+"cn",g.PAPER,"",16)
  album.postcard(g,id,CMD)
  g.button(22,381,370,54,"Stay here",CMD+"town",g.PAPER)
  g.button(407,381,435,54,"Next stop",CMD+"next",g.GOLD)
  return
 var child=stops[id]
 var detail=line()
 g.panel(814,449,"Ruby's Ride List    "+progress_label(g),"cab")
 g.button(496,13,119,45,"Show text" if audio_only else "Audio only",CMD+"audio",g.PAPER,"",16)
 g.button(626,13,109,45,"Hide hints" if translated else "Show hint",CMD+"cn",g.MINT,"",16)
 g.card(g.rect(21,77,772,116),g.NAVY,16,2)
 g.txt("RUBY",42,99,15,g.GOLD)
 g.raw_txt(g.language.display("Tap the speaker to replay. Say it yourself.") if audio_only else detail[0],42,131,22,g.WHITE,0,643)
 if translated:g.txt(detail[1],42,169,16,g.MINT,0,642)
 g.button(718,106,56,56,"",CMD+"listen",g.GOLD,"sound")
 if phase in ["guess","reply"]:
  var guess=phase=="guess"
  var title="1    ·    Hear Ruby's wish and pick a destination." if guess else "3    ·    "+child.reply[0]
  g.txt(title,25,223,18,g.INK,0,751)
  for i in 3:
   var n=options[i]
   var label=child.reply[n] if not guess else g.Life.EN[n]+("   ·   "+g.language.display(g.Life.ZH[n]) if translated else "")
   g.button(22,250+54*i,770,48,label,CMD+"pick"+str(i),Color("ffcab9") if wrong==i else g.PAPER,"",19,true)
  g.txt("Think about what Ruby said." if wrong>=0 else "Try saying it before you see the choices.",407,426,15,g.CORAL if wrong>=0 else g.SLATE,1)
 elif phase=="ride":
  g.txt("2    ·    Take Ruby here",407,231,17,g.SLATE,1)
  g.txt(g.Life.EN[target]+"   ·   "+g.Life.ZH[target],407,276,27,g.TEAL,1)
  g.txt("Park when you arrive, then talk to Ruby.",407,320,17,g.INK,1)
  g.button(23,362,768,60,"Go",CMD+"drive",g.GOLD,"cab",20)
