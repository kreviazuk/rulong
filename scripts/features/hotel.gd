extends RefCounted

const Support=preload("res://scripts/features/hotel_support.gd")
const DeskUI=preload("res://scripts/features/hotel_ui.gd")
const ID="shift.hotel"
const PAGE="screen/"+ID
const CMD=PAGE+"/"
const CUSTOMERS=3
const NUM=["zero","one","two","three","four","five","six"]
const BED=["double","twin"]
const BED_CN=["Double","Twin"]
const VIEW=["a garden view","a sea view"]
const VIEW_CN=["Garden","Sea"]
var finish=Callable()
var level=0
var guest=0
var correct=0
var rooms=[]
var wanted={}
var selected=-1
var nights=1
var keys=1
var breakfast=false
var clean=true
var translated=false
var audio_only=false
var stage=""
var line=""
var translation=""
var problem=""
var issued_at=0.0
var coach

func register(venues):
 venues.add_screen(ID,paint,close,command)

func start(game,rank:int,on_finish:Callable,assessment=false):
 finish=on_finish
 level=clampi(rank,0,3)
 guest=0
 correct=0
 translated=false
 audio_only=false
 wanted={}
 coach=Support.new(assessment,Support.Book.read(game.s)) if game.sim.is_solo() else null
 if coach!=null and assessment:
  stage="brief"
  game.display(PAGE)
 else:new_arrival(game)

func close(game):
 if coach!=null and coach.checking_help:
  coach.command(game,self,"cancel")
  return
 finish=Callable()
 coach=null
 stage=""
 rooms=[]
 wanted={}
 game.display("screen/jobs")

func nights_en(number):
 return NUM[number]+(" night" if number==1 else " nights")

func keys_en(number):
 return NUM[number]+(" key card" if number==1 else " key cards")

func room_name(room):
 return BED_CN[room.bed]+"  ·  "+VIEW_CN[room.view]

func new_arrival(game):
 reset_form()
 var layout=randi_range(0,3)
 if wanted.get("layout",-1)==layout:layout=(layout+randi_range(1,3))%4
 wanted={"bed":layout%2,"view":layout/2,"layout":layout,
  "nights":1 if level==0 else randi_range(1,2+level),
  "keys":1 if level<2 else randi_range(1,2),
  "breakfast":level==3 and randi_range(0,1)==1}
 var rate=55+randi_range(0,5)*5
 var choices=[0,1,2,3]
 if level>=2:choices.append_array([layout,layout])
 choices.shuffle()
 var duplicate=0
 var floor=(guest+1)*100
 for i in choices.size():
  var n=choices[i]
  var price=randi_range(11,19)*5
  var occupied=false
  if n==layout:
   price=rate
   if duplicate==1:occupied=true
   if duplicate==2:
    occupied=level==2
    price+=randi_range(2,6)*5
   duplicate+=1
  rooms.append({"bed":n%2,"view":n/2,"rate":price,"occupied":occupied})
 rooms.shuffle()
 for i in rooms.size():
  rooms[i].number=floor+i+1
 var type=BED[wanted.bed]+" room with "+VIEW[wanted.view]
 var reserved=coach!=null and guest==0 and coach.cases[0] in ["early","checkin"]
 line=["I'd like a %s.","Could I book a %s?","Do you have a %s?"][guest]%type
 if reserved:line="I booked a %s."%type
 translation=("Booked · " if reserved else "Request · ")+VIEW_CN[wanted.view]+" view, "+BED_CN[wanted.bed]+" room."
 if level>=1:
  line+=" "+first_cap(nights_en(wanted.nights))
  if level>=2:line+=", "+keys_en(wanted.keys)
  line+=", please."
  translation+=" Nights %d."%wanted.nights
  if level>=2:translation+=" Keys %d."%wanted.keys
 if level==3:
  line=("I booked your cheapest %s." if reserved else "Your cheapest %s, please.")%type
  line+=" "+first_cap(nights_en(wanted.nights))+", "+keys_en(wanted.keys)
  line+=", with breakfast." if wanted.breakfast else ", no breakfast."
  translation=("Booked cheapest " if reserved else "Cheapest ")+VIEW_CN[wanted.view]+" view, "+BED_CN[wanted.bed]+" room, nights %d, keys %d, "%[wanted.nights,wanted.keys]
  translation+="with breakfast." if wanted.breakfast else "no breakfast."
 stage="book"
 if coach!=null:coach.prepare(game,self)
 else:game.display(PAGE)

func first_cap(text):
 return text.left(1).to_upper()+text.substr(1)

func reset_form():
 rooms=[]
 selected=-1
 nights=1
 keys=1
 breakfast=false
 clean=true
 problem=""

func best_room():
 var best=-1
 for i in rooms.size():
  var r=rooms[i]
  if r.occupied or r.has("hold") or r.bed!=wanted.bed or r.view!=wanted.view:continue
  if best<0 or r.rate<rooms[best].rate:best=i
 return best

func check_in(game):
 if selected<0:
  problem="Select an open room on the left"
  return
 var room=rooms[selected]
 if room.occupied or room.has("hold"):
  problem="Occupied. Pick an open room."
 elif room.bed!=wanted.bed:
  problem="Double means one large bed. Twin means two singles."
 elif room.view!=wanted.view:
  problem="Sea or garden? Listen again."
 elif coach!=null and guest==2 and room.rate!=coach.original.rate:
  problem="Keep the original rate of $%d per night."%coach.original.rate
 elif selected!=best_room():
  problem="Cheapest means the lowest nightly rate that meets the request."
 elif nights!=wanted.nights:
  problem="Check the number before nights."
 elif keys!=wanted.keys:
  problem="Check how many key cards they need."
 elif breakfast!=wanted.breakfast:
  problem="Confirm breakfast."
 else:
  if clean:correct+=1
  stage="review"
  issued_at=game.time
  var room_en=NUM[room.number/100]+" oh "+NUM[room.number%100]
  line=("Here's your key card" if keys==1 else "Here are your key cards")+" for room "+room_en+"."
  line+=" Breakfast starts at seven." if breakfast else " Enjoy your stay!"
  translation="Keys for room "+str(room.number)+". "+("Breakfast from 7." if breakfast else "Enjoy your stay!")
  if coach!=null and guest==1:
   line="I've updated your reservation. "+line
   translation="Booking updated. "+translation
  if coach!=null and guest==2:
   line="Your new room is "+room_en+". Your old key won't work anymore."
   translation="Moved from %d to %d. Old keys disabled."%[coach.original.number,room.number]
   var previous=rooms[coach.source]
   previous.occupied=false
   previous.hold="Clean" if coach.cases[2]=="noise" else "Repair"
  if coach!=null:room.occupied=true
  problem=""
  game.display(PAGE)
  return
 clean=false
 if coach!=null:coach.record_error(guest)

func toggle_audio(game,prompt):
 audio_only=not audio_only
 if audio_only:
  translated=false
  game.say_english(prompt)

func can_edit_nights():
 return level>=1 or (coach!=null and coach.cases[guest]=="extend")

func command(game,op):
 if stage=="" or game.page!=PAGE:return
 if coach!=null and coach.command(game,self,op):return
 if op=="listen":
  game.say_english(line)
  return
 if op=="zh":
  translated=not translated
  return
 if op=="audio":
  toggle_audio(game,line)
  return
 if stage=="review":
  if op!="next":return
  guest+=1
  if guest<CUSTOMERS:new_arrival(game)
  else:
   var done=finish
   finish=Callable()
   stage=""
   if done.is_valid():done.call(game,correct,CUSTOMERS)
   else:game.display("screen/jobs")
   coach=null
  return
 if op=="checkin":
  check_in(game)
  return
 if op.begins_with("room:"):
  var fragment=op.trim_prefix("room:")
  if not fragment.is_valid_int():return
  var i=int(fragment)
  if i<0 or i>=rooms.size() or rooms[i].occupied or rooms[i].has("hold"):return
  selected=i
 elif op in ["night-","night+"] and can_edit_nights():
  nights=clampi(nights+(1 if op=="night+" else -1),1,2+level)
 elif op in ["key-","key+"] and level>=2:
  keys=clampi(keys+(1 if op=="key+" else -1),1,2)
 elif op=="meal" and level>=3:
  breakfast=not breakfast
 else:return
 problem=""

func paint(g):
 if stage=="":return
 if stage=="brief":
  DeskUI.brief(g,self)
  return
 if coach!=null and coach.checking_help:
  DeskUI.confirm_help(g,self)
  return
 if coach!=null and not coach.question.is_empty():
  DeskUI.question(g,self)
  return
 var title="Hotel desk" if coach==null else Support.Book.TOPICS[guest]
 g.panel(876,468,title+"    ·    Guest %d / %d"%[guest+1,CUSTOMERS],"keyring")
 g.txt("First try   %d"%correct,492,35,17,g.TEAL,2,138)
 g.button(517,14,131,43,"Show text" if audio_only else "Audio only",CMD+"audio",g.MINT if audio_only else g.PAPER,"",16)
 g.button(658,14,137,43,"Hide hints" if translated else "Hints",CMD+"zh",g.MINT if translated else g.PAPER,"",16)
 g.card(g.rect(20,69,836,82),g.PAPER,14,1)
 var wrap=not audio_only and line.length()>67
 if wrap:
  var br=line.find(" ",line.length()/2)
  g.txt(line.left(br),37,84,18,g.INK,0,733)
  g.txt(line.substr(br+1),37,107,18,g.INK,0,733)
 else:g.txt("Tap the speaker to listen" if audio_only else line,37,94,21,g.INK,0,733)
 var cue="Choose a room on the left. Check details on the right."
 if coach!=null and guest>0:
  var old=coach.original
  cue="Original   %d  ·  %s  ·  $%d/night  ·  Nights %d  ·  Keys %d  ·  %s"%[old.number,room_name(old),old.rate,old.nights,old["keys"],"Breakfast" if old.breakfast else "No breakfast"]
 if stage=="review":cue="Say it aloud as you hand over the key."
 var original=coach!=null and guest>0 and stage=="book"
 g.txt(cue if original or not translated else translation,37,132 if wrap else 128,16,g.SLATE,0,736)
 g.button(783,82,57,54,"",CMD+"listen",g.GOLD,"sound")
 draw_plan(g)
 draw_registration(g)
 var note=["Default · One night, one key","Use + and − to change nights","Gray rooms are occupied","Compare rates. Check breakfast and keys."][level]
 if stage=="review":note="First try! Service +1" if clean else "Corrected. Keep practicing."
 if coach!=null and stage=="book":
  g.button(20,398,153,53,"Ask Olivia",CMD+"help",g.MINT,"chat",17)
  if original:note=translation if translated else ("Change only the requested detail." if guest==1 else "Match the original room type and rate.")
  if coach.help[guest]:note=coach.hint(self)
  g.txt(problem if problem!="" else note,186,423,16,g.CORAL if problem!="" else g.TEAL,0,387)
  g.button(581,398,275,53,["Check in & issue keys","Rebook & issue keys","Move & replace keys"][guest],CMD+"checkin",g.TEAL)
 else:
  g.txt(problem if problem!="" else note,26,423,18,g.CORAL if problem!="" else g.TEAL,0,500)
  if stage=="book":g.button(540,398,316,53,"Check in & issue keys",CMD+"checkin",g.TEAL)
  else:g.button(540,398,316,53,"Next guest" if guest<2 else "End shift",CMD+"next",g.TEAL)

func draw_plan(g):
 var cols=2 if rooms.size()==4 else 3
 var stride=246 if cols==2 else 164
 g.card(g.rect(20,162,512,222),g.NAVY,16,2)
 for i in rooms.size():
  var room=rooms[i]
  var x=32+(i%cols)*stride
  var y=173+(i/cols)*104
  var w=stride-6
  var bg=g.MINT if selected==i else g.PAPER
  var assigned=coach!=null and stage=="review" and selected==i
  var blocked=(room.occupied and not assigned) or room.has("hold")
  if blocked:bg=Color("b7c7c4")
  var active=not blocked and stage=="book"
  g.button(x,y,w,97,"",CMD+"room:"+str(i) if active else "",bg)
  g.txt(str(room.number),x+10,y+17,18,g.INK)
  var prior=coach!=null and coach.source==i
  if prior and stage=="book":g.txt("Old",x+w-9,y+17,16,g.INK,2)
  elif room.has("hold"):g.txt(room.hold,x+w-9,y+17,15,g.SLATE,2)
  elif assigned:g.txt("New" if guest==2 else "Done",x+w-9,y+17,16,g.TEAL,2)
  elif room.occupied:g.txt("Taken",x+w-9,y+17,16,g.SLATE,2)
  else:g.txt("$%d/night"%room.rate,x+w-9,y+17,16,g.TEAL,2)
  draw_room(g,x+w*.5,y+50,room)
  var label=room_name(room)
  if room.get("quiet",false):label+=" · Quiet"
  g.txt(label,x+w*.5,y+79,16,g.SLATE if blocked else g.INK,1,w-12)

func draw_room(g,x,y,room):
 # One wide bed or two singles, beside a miniature sea/garden window.
 var sea=room.view==1
 var left=x-61
 g.card(g.rect(left,y-14,43,29),Color("93dceb"),4,0)
 g.ui.draw_circle(g.origin+Vector2(left+32,y-6),5,g.GOLD)
 g.card(g.rect(left,y,43,14),Color("348eb2") if sea else Color("8ac151"),3,0)
 if sea:
  for j in 2:
   g.ui.draw_line(g.origin+Vector2(left+6+j*10,y+4+j*5),g.origin+Vector2(left+23+j*10,y+4+j*5),g.WHITE,2,true)
 else:
  for j in 2:
   var trunk=left+10+j*15
   g.card(g.rect(trunk,y-1,3,11),Color("915832"),1,0)
   g.ui.draw_circle(g.origin+Vector2(trunk+1,y-j*4),7-j,g.TEAL)
 var beds=1+room.bed
 for i in beds:
  var bx=x-8+i*35
  var w=65 if beds==1 else 30
  g.card(g.rect(bx,y-14,w,29),Color("865441"),4,0)
  g.card(g.rect(bx+2,y-11,w-4,23),Color("f4cb8a"),4,0)
  for j in 3-beds:
   g.card(g.rect(bx+5+j*29,y-11,w*.5-9 if beds==1 else 20,8),g.WHITE,3,0)
  g.card(g.rect(bx+1,y-2,w-2,12),Color("f07462"),3,0)

func draw_registration(g):
 var edit=stage=="book"
 var number="No room" if selected<0 else str(rooms[selected].number)+" selected"
 g.card(g.rect(544,162,312,222),g.PAPER,14,2)
 var label="Check-in" if edit else "Checked in"
 if coach!=null and guest==1:label="Edit booking" if edit else "Updated"
 if coach!=null and guest==2:label="Room move" if edit else "Moved"
 g.txt(label,561,183,18,g.TEAL)
 g.txt(number,837,183,18,g.INK,2)
 if not edit:
  var motion=clampf((g.time-issued_at)/.40,0.,1.)
  var offset=roundf((1.-motion)*(1.-motion)*34.)
  g.origin.y+=offset
  g.card(g.rect(558,208,284,101),g.TEAL,12,2)
  g.txt("HARBOR INN",573,229,17,g.CREAM)
  g.card(g.rect(559,249,282,19),g.NAVY,1,0)
  g.txt("Room %d"%rooms[selected].number,573,288,22,g.WHITE)
  g.txt("× "+str(keys),824,287,19,g.GOLD,2)
  g.origin.y-=offset
  if motion>.15:g.txt("Nights %d  ·  %s"%[nights,"Breakfast" if breakfast else "No breakfast"],700,343,20,g.TEAL,1)
  return
 for i in 2:
  var y=205+i*52
  g.txt("Nights" if i==0 else "Keys",560,y+21,16,g.SLATE)
  var command_name="night" if i==0 else "key"
  if (can_edit_nights() if i==0 else level>=2):
   g.button(671,y,46,43,"-",CMD+command_name+"-",g.PALE,"",22)
   g.button(789,y,46,43,"+",CMD+command_name+"+",g.PALE,"",22)
  g.txt(str(nights if i==0 else keys),752,y+21,21,g.INK,1)
 if level==3:
  g.button(558,312,284,54,"Breakfast   ·   "+("Yes" if breakfast else "No"),CMD+"meal",g.MINT if breakfast else g.PALE)
 else:
  g.card(g.rect(558,312,284,54),g.PALE,12,0)
  var charge="Room   $%d"%(rooms[selected].rate*nights) if selected>=0 else "Select room for total"
  g.txt(charge,700,338,18,g.TEAL,1)
