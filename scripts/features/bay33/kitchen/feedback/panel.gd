extends RefCounted

const Tips=preload("res://scripts/features/bay33/kitchen/feedback/recipes.gd")
const Learner=preload("res://data/zh/bay33.json")

const FamilyArt=preload("res://scripts/features/lights/family_art.gd")
const ZH=preload("res://assets/coast/bay33/kitchen/feedback/recipe.tres")
const Recipes=preload("res://scripts/features/bay33/kitchen/rules/session.gd").RECIPES
const INK="203e41"
const GREEN="206b5e"
const MINT="cdeadd"
const CREAM="fff8e8"
const OAT="f3e5cc"
const GOLD="ffcb69"
const CORAL="b5432f"
const SHADE="153739e8"
const PREP={
 "3":"Slice the carrots for the soup.","party":"Chop the zucchini for the stew.",
 "bake":"Slice the berries for the cake.","31":"Cut the dough into rounds.",
 "steak":"Slice the mushrooms for the steak.","breakfast":"Slice the tomato for breakfast."}
const ERRORS={
 "dish":"Choose another recipe.","chef":"Choose a chef who's home.","stove":"Check your stove or oven.",
 "age":"Chefs must be at least 12.","food":"Get more food from the fridge.",
 "busy":"Finish the current job first.","broken":"Repair the appliance first.",
 "energy":"Rest to regain energy.","path":"Clear a path to the kitchen.",
 "late":"It's too late to start today.","home":"Check your home layout.",
 "save":"Could not save. Try again.","gone":"Your guest left. Serve without them?",
 "stir":"Wait for the next stir mark.","remove":"Keep baking until the marker reaches green.",
 "invite":"Your guest can't come right now.","turn":"Cook both sides before plating."}
var zh=false
var pressed=""
var phase=""
var start=Vector2.ZERO
var end=Vector2.ZERO
var candidate=0

func cancel():
 pressed=""
 phase=""

func _hit(m,p):
 for id in m.hot:
  if m.hot[id].has_point(p):return id
 return ""

func input(h,m,kind,p):
 if kind=="cancel":return cancel()
 if kind=="down":
  phase=m.state.phase
  start=p
  end=p
  pressed=_hit(m,p)
  if pressed=="" and m.field.has_point(p) and phase in ["prep","pan"]:pressed="field"
  return
 if pressed=="":return
 end=p
 if kind!="up":return
 var id=pressed
 var valid=phase==m.state.phase
 cancel()
 if not valid:return
 var d=p-start
 if id=="field":
  if not m.field.has_point(p):return
  var vertical=absf(d.y)>maxf(38.,absf(d.x)*.8)
  if m.state.phase=="prep":
   if vertical:m.command(h,"cut")
  elif m.state.turn=="stir" and absf(d.x)>maxf(42.,absf(d.y)):m.command(h,"stir")
  elif m.state.turn=="remove" and vertical and d.y>0.:m.command(h,"remove")
  elif m.state.turn=="toss" and vertical and d.y<0.:m.command(h,"toss")
  elif m.state.turn=="flip" and d.length()<20.:m.command(h,"flip")
 elif id==_hit(m,p):
  if id=="next":candidate=posmod(candidate+1,m.state.guests.size())
  else:m.command(h,id)

func _primary(s):
 match s.phase:
  "menu":return "start"
  "prep":return "cut"
  "pan":return s.turn
  "burnt":return "retry"
  "plate":return "plate"
  "ready":return "serve"
 return "back"

func key(h,m,code):
 cancel()
 var s=m.state
 if code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:m.command(h,_primary(s))
 elif code==KEY_L:m.command(h,"language")
 elif code==KEY_A:m.command(h,"auto")
 elif code>=KEY_0 and code<=KEY_3 and s.phase=="pan":m.command(h,"heat:"+str(code-KEY_0))
 elif s.phase=="menu":
  if code in [KEY_LEFT,KEY_RIGHT] and not s.dishes.is_empty():
   var n=s.dishes.find(s.dish)+(1 if code==KEY_RIGHT else -1)
   m.command(h,"dish:"+s.dishes[posmod(n,s.dishes.size())])
  elif code==KEY_C:
   var names=s.members.keys()
   m.command(h,"chef:"+names[(names.find(s.chef)+1)%names.size()])

func _t(line):
 if not zh:return line
 if Tips.WORDS.has(line):return Tips.WORDS[line]
 var text=String(ZH.get_message(line))
 return line if text.is_empty() else text

# The recipe strip always keeps its English sentence. Draw directly to
# avoid a second translation by the global Home Life labels.
func _text(h,line,x,y,px,color,width):
 var font=h.FONT
 var w=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w>width:
  px=maxi(10,floori(px*width/w))
  w=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var at=Vector2(x-w*.5,y+(font.get_ascent(px)-font.get_descent(px))*.5)
 h.ui.draw_string(font,at.round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

func _button(h,m,id,line,x,y,w,height,bg=GREEN,px=18):
 m.hot[id]=Rect2(x,y,w,height)
 var down=pressed==id and m.hot[id].has_point(end)
 h.box(x,y+3,w,height,"132b3938",13)
 if down:y+=2
 h.box(x,y,w,height,bg,13)
 h.box(x+6,y+2,w-12,2,"ffffff36",1)
 _text(h,line,x+w*.5,y+height*.5,px,CREAM if bg in [GREEN,INK,SHADE,CORAL] else INK,w-14)

# Children's portrait seeds select FamilyArt variants, not adult atlas IDs.
func _portrait(h,who,x,y,size):
 if who.id==16:FamilyArt.actor(h,x,y+size*.45,who.portrait,size/110.,.4)
 else:h.face(who.id,x,y,size)

func _chef(h,m,s):
 var x=13
 for key in s.members:
  var current=key==s.chef
  if s.phase!="menu" and not current:continue
  var who=s.members[key]
  var w=153 if current else 43
  h.box(x,7,w,41,SHADE if current else CREAM,20)
  h.dot(x+21,27,18,GOLD if current or pressed=="chef:"+key else MINT)
  _portrait(h,who,x+21,27,34)
  if current:_text(h,who.name,x+94,27,17,CREAM,99)
  if s.phase=="menu":m.hot["chef:"+key]=Rect2(x,7,w,41)
  x+=w+6
 if s.phase=="menu" and s.guest>0:
  h.box(410,7,277,41,SHADE,20)
  h.face(s.guest,431,27,34)
  var likes=_t("Likes %s")%_t(Recipes[s.preferred].name)
  _text(h,s.guest_name+"  ·  "+likes,565,27,16,GOLD if s.matched else CREAM,221)
 if s.phase not in ["menu","served"]:
  _button(h,m,"auto",_t("Auto"),585,7,102,41,SHADE,17)

# Miniatures share the serving plate, with a different silhouette for
# each recipe. This keeps the menu legible without imported thumbnails.
func _dish(h,id,x,y):
 h.dot(x,y+1,17,"b99974")
 h.dot(x,y,17,"fffdf3")
 h.dot(x,y,14,"e9e6d6")
 match id:
  "3","party":
   h.dot(x,y,13,"ed8a36" if id=="3" else "a34a32")
   for i in 5:
    h.dot(x+cos(i*2.5)*(4+i),y+sin(i*2.5)*(4+i),3,["fff2b2","73a14d","ffb059"][i%3])
  "31":
   for i in 3:
    var a=x+sin(i*2.1)*7
    var b=y-cos(i*2.1)*7
    h.dot(a,b,7,"d99545")
    h.dot(a,b-1,6,"ffc971")
    for n in 3:h.dot(a+sin(n*2.)*3,b+cos(n*2.)*3,1.3,"713628")
  "bake":
   h.box(x-12,y-6,24,16,"d49051",5)
   h.box(x-12,y,24,3,"fff3cd",1)
   h.oval(x,y-6,12,5,"fff5df")
   for i in [-1,0,1]:h.dot(x+i*6,y-7,3,"db443f")
  "steak":
   h.oval(x-4,y,9,11,"8c422b")
   h.oval(x+4,y+2,8,8,"ad5134")
   for i in 3:h.line(x-11+i*5,y+4,x-5+i*5,y-7,"612e24",2)
   h.dot(x+6,y-5,3,"ffcd64")
   h.oval(x+9,y-8,3,4,"529240")
  "breakfast":
   h.box(x-12,y-10,21,20,"c17336",5)
   h.box(x-10,y-8,17,16,"f7bc60",4)
   h.oval(x-2,y+2,10,8,"fffdf5")
   h.dot(x-2,y+1,5,"ffb319")
   h.dot(x+9,y-7,4,"db443f")

func _menu(h,m,s):
 var stride=mini(68,247/maxi(1,s.dishes.size()))
 for i in s.dishes.size():
  var id=s.dishes[i]
  var selected=id==s.dish
  var y=69+i*stride
  m.hot["dish:"+id]=Rect2(716,y,268,stride-5)
  var bg=GREEN if selected else (GOLD if pressed=="dish:"+id else OAT)
  h.box(716,y,268,stride-5,bg,12)
  var cy=y+(stride-5)*.5
  _dish(h,id,741,cy)
  _text(h,_t(Recipes[id].name),858,cy,18,CREAM if selected else INK,185)
  if selected:_text(h,"✓",966,cy,18,GOLD,25)
 var enough=s.food>=s.required
 h.box(716,322,268,45,MINT if enough else "ffd1b4",13)
 _text(h,_t("Food %d / %d")%[s.food,s.required],785,345,17,GREEN if enough else CORAL,125)
 h.line(849,334,849,356,"73977b",1.)
 _text(h,_t("%d min")%s.total,916,345,18,INK,116)
 _button(h,m,"start",_t("Start"),823,383,161,50,GREEN,20)

func _steps(h,s):
 var step=0 if s.phase=="prep" else (1 if s.phase in ["pan","burnt"] else 2)
 var cook="Simmer" if s.turn=="stir" else ("Bake" if s.turn=="remove" else "Cook")
 for i in 3:
  var x=717+i*90
  var active=step==i
  _text(h,_t(["Prep",cook,"Serve"][i]),x+43,84,16,GREEN if active else INK,84)
  h.box(x,101,86,6,GREEN if i<step else (GOLD if active else OAT),3)

func _prep(h,m,s):
 _dish(h,s.dish,850,155)
 _text(h,_t("Swipe down"),850,208,23,GREEN,253)
 _text(h,"%d / %d"%[s.cuts,s.need],850,247,21,INK,252)
 var width=244./s.need
 for i in s.need:
  var tint=GREEN if i<s.cuts else (GOLD if i==s.cuts else OAT)
  h.box(728+i*width+3,275,width-6,14,tint,7)
  if i==s.cuts:h.dot(728+(i+.5)*width,282,3+2*s.beat,INK)
 _text(h,_t("%d min")%s.minutes+"  /  "+_t("%d min")%s.total,850,342,17,GREEN,250)
 _button(h,m,"cut",_t("Slice"),823,383,161,50,GREEN,20)

func _threshold(s):
 # For a two-toss recipe, give the first cue halfway to the target.
 return s.target*.5 if s.turn_need==2 and s.turns==0 else s.target

func _turn_now(s):
 return s.sides[s.side]>=_threshold(s)

func _cook(h,m,s):
 var pot=s.turn=="stir"
 var warn=Tips.danger(s)
 var ready=Tips.ready(s)
 _text(h,_t(Tips.status(s)),850,134,21,CORAL if warn else GREEN,258)
 # The simmering pot waits at each spoon mark. Baked goods keep
 # browning past the green section until the tray is removed.
 var x=730.
 var w=240.
 h.box(x,166,w,14,OAT,7)
 if pot:
  h.box(x,166,w*s.cooked/s.target,14,GREEN,7)
  for i in s.turn_need:
   var marker=x+w*(i+1.)/(s.turn_need+1.)
   h.dot(marker,173,9,GREEN if i<s.turns else INK)
   h.dot(marker,173,4+3*s.beat if ready and i==s.turns else 4,CREAM if i<s.turns else GOLD)
 else:
  h.box(x,166,w*s.target,14,"efbf79",6)
  h.box(x+w*s.target,166,w*(s.max_target-s.target),14,"4fb883")
  h.box(x+w*s.max_target,166,w*(1.-s.max_target),14,"df5f47",5)
  h.box(x+w*s.cooked-4,161,8,24,INK,4)
 h.box(718,198,80,38,MINT,12)
 _text(h,"%d°C"%roundi(s.temp),758,217,18,GREEN,75)
 if pot:
  _text(h,_t("Foam"),836,217,15,INK,65)
  h.box(868,211,104,12,OAT,6)
  if s.boil>0.:h.box(868,211,104*s.boil,12,CORAL if warn else "e39938",6)
 else:_text(h,_t("Bake at %d°C")%int(s.oven[s.ideal]),891,217,17,INK,172)
 _text(h,_t("Heat" if pot else "Oven"),850,252,15,GREEN,250)
 for i in 4:
  var label=_t(["Off","Low","Med","High"][i]) if pot or not i else "%d°C"%int(s.oven[i])
  _button(h,m,"heat:"+str(i),label,716+i*68,268,63,43,GOLD if i==s.heat else OAT,16)
 var gesture=_t("Swipe sideways")+"   %d / %d"%[s.turns,s.turn_need] if pot else _t("Pull down")
 _text(h,gesture,850,346,18,INK,263)
 _button(h,m,s.turn,_t("Stir" if pot else "Take out"),823,383,161,50,GOLD if ready else GREEN,20)

func _pan(h,m,s):
 if s.turn in ["stir","remove"]:return _cook(h,m,s)
 var flip=s.turn=="flip"
 var hot=s.sides[s.side]>=s.max_target
 var turn=_turn_now(s)
 var warn=hot and s.heat>0
 var msg=_t("Heat off" if not s.heat else (("Flip now" if flip else "Toss now") if turn else "Cooking"))
 if warn:msg+="   %.1f s"%s.grace
 _text(h,msg,850,134,20,CORAL if warn else GREEN,262)
 for i in 2:
  var y=169+i*41
  var active=i==s.side
  h.dot(736,y,15,GREEN if active else OAT)
  _text(h,["A","B"][i],736,y,16,CREAM if active else INK,26)
  var left=761
  var w=213
  h.box(left,y-7,w,14,"efbf79",7)
  h.box(left+w*s.target,y-7,w*(s.max_target-s.target),14,"4fb883")
  h.box(left+w*s.max_target,y-7,w*(1.-s.max_target),14,"df5f47",5)
  var x=left+s.sides[i]*w
  h.box(x-4,y-12,8,24,INK,4)
  if active:
   h.dot(x,y,3,CREAM)
   # The first toss can come before the green finish line. The pointer
   # marks that exact instant and pulses once the action is due.
   var stop=left+_threshold(s)*w
   var top=y-10.-(3.*s.beat if turn else 0.)
   h.poly([Vector2(stop-6,top-6),Vector2(stop+6,top-6),Vector2(stop,top)],CORAL if warn else INK)
 _text(h,_t("Heat"),850,250,16,GREEN,250)
 for i in 4:
  _button(h,m,"heat:"+str(i),_t(["Off","Low","Med","High"][i]),716+i*68,268,63,43,GOLD if i==s.heat else OAT,16)
 var label="Tap the pan" if flip else "Swipe up"
 _text(h,_t(label)+"   %d / %d"%[s.turns,s.turn_need],850,346,18,INK,263)
 _button(h,m,s.turn,_t("Flip" if flip else "Toss"),823,383,161,50,GOLD if turn else GREEN,20)

func _table(h,m,s):
 if s.phase=="served":
  var heads=s.diners.size()
  _text(h,_t("Meal complete"),850,158,22,GREEN,262)
  for i in heads:
   var key=s.diners[i]
   var who=s.members.get(key,{"id":s.guest})
   _portrait(h,who,850+(i-(heads-1)*.5)*44,219,42)
  _text(h,_t("Dinner for one") if heads==1 else _t("Party of %d")%heads,850,271,19,INK,252)
  _text(h,_t("Food used  %d")%s.required,850,328,17,GREEN,252)
  return
 _text(h,_t("Ready to serve"),850,146,22,GREEN,265)
 if s.guest>0 or not s.guests.is_empty():
  var here=s.guest>0
  candidate=clampi(candidate,0,maxi(0,s.guests.size()-1))
  var guest={"id":s.guest,"name":s.guest_name,"taste":s.taste} if here else s.guests[candidate]
  var dish=m.FAVORITES[guest.taste]
  h.face(guest.id,850,203,66)
  _text(h,_t("%s is here")%guest.name if here else guest.name,850,261,20,INK,254)
  _text(h,_t("Likes %s")%_t(Recipes[dish].name),850,294,17,GREEN,254)
  if not here:
   var many=s.guests.size()>1
   _button(h,m,"invite:"+str(guest.id),_t("Invite %s  ·  15 min")%guest.name,716,319,214 if many else 268,44,MINT,16)
   if many:_button(h,m,"next","›",938,319,46,44,OAT,23)
 else:
  _dish(h,s.dish,850,221)
  _text(h,_t("No guests available"),850,290,17,INK,263)
 _button(h,m,"serve",_t("Serve"),823,383,161,50,GREEN,20)

func _caption(h,s):
 var line=PREP[s.dish]
 var hint="Choose a recipe to get started."
 var bg=SHADE
 match s.phase:
  "menu":
   if s.members.size()>1:hint="Tap a portrait to choose a chef."
  "prep":hint="Swipe down to cut."
  "pan":
   if s.turn in ["stir","remove"]:
    line=Tips.line(s)
    hint="Swipe sideways to stir the pot." if s.turn=="stir" else "Pull the tray down when the bar turns green."
    if hint==line:hint=Recipes[s.dish].name
    if Tips.danger(s):bg=CORAL
   else:
    line="Let this side brown."
    if not s.heat:line="Turn the heat back on to continue."
    elif s.sides[s.side]>=s.max_target:
     line="Almost burnt! Turn it now!"
     bg=CORAL
    elif _turn_now(s):line="Time to flip the steak!" if s.turn=="flip" else "Give the pan a toss!"
    hint="Keep both sides in the green."
    if _turn_now(s):hint="Tap the pan to flip." if s.turn=="flip" else "Swipe up to toss."
  "burnt":
   line="The pot boiled over. Let's try again!" if s.turn=="stir" else "Too hot! Let's try again."
   hint="Retry with the same ingredients."
   bg=CORAL
  "plate":
   line=Tips.done(s)
   hint=Recipes[s.dish].name
  "ready":
   line="Would you like to join me for dinner?" if not s.guests.is_empty() else "Let's eat while it's hot!"
   hint=Recipes[s.dish].name
  "served":
   line="Just the way I like it!" if s.matched else ("Thanks for cooking for us!" if s.diners.size()>1 else "That was delicious!")
   hint=Recipes[s.dish].name
 if s.error!="":
  bg=CORAL
  line=ERRORS.get(s.error,"Check your home layout.")
  hint=Recipes[s.dish].name
 h.box(47,391,606,53,bg,17)
 _text(h,line,350,407,19,CREAM,580)
 _text(h,_t(line) if zh else hint,350,430,16,"fff1c2" if bg==CORAL else GOLD,578)

func draw(h,m):
 var s=m.state
 zh=s.zh
 h.box(700,0,300,450,CREAM)
 h.box(700,0,4,450,"dda869")
 _chef(h,m,s)
 var title="Cook along" if s.phase=="menu" else Recipes[s.dish].name
 _text(h,_t(title),808,32,22,GREEN,180)
 _button(h,m,"language","English" if zh else Learner.data.language,906,10,78,42,OAT,17)
 h.line(717,60,984,60,"e0ceb3",2)
 if s.phase=="menu":_menu(h,m,s)
 else:
  _steps(h,s)
  match s.phase:
   "prep":_prep(h,m,s)
   "pan":_pan(h,m,s)
   "ready","served":_table(h,m,s)
   "burnt","plate":
    var bad=s.phase=="burnt"
    _dish(h,s.dish,850,188)
    var failure="Boiled over" if s.turn=="stir" else "Burnt"
    _text(h,_t(failure if bad else "Just right"),850,245,24,CORAL if bad else GREEN,253)
    _text(h,_t("Retry with the same ingredients." if bad else Tips.done(s)),850,307,16,INK,255)
    _button(h,m,"retry" if bad else "plate",_t("Try again" if bad else "Plate up"),823,383,161,50,GREEN,20)
 var done=s.phase=="served"
 _button(h,m,"back",_t("Home" if done else ("Back" if s.phase=="menu" else "Queue")),716,383,268 if done else 99,50,GREEN if done else OAT)
 _caption(h,s)
 if pressed=="field" and m.field.has_point(end):
  h.line(start.x,start.y,end.x,end.y,"fff7e0cc",4)
  h.dot(end.x,end.y,7,GOLD)
  if end.distance_to(start)>15:
   var v=start.direction_to(end)
   var a=end-v*12.
   h.line(end.x,end.y,a.x-v.y*8.,a.y+v.x*8.,GOLD,5.)
   h.line(end.x,end.y,a.x+v.y*8.,a.y-v.x*8.,GOLD,5.)
