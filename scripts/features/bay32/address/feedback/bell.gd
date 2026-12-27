extends RefCounted

# The street owns the interaction and the visit. This sheet only draws the
# current exchange and registers touch targets, never a second timer or save.
const Visit=preload("res://scripts/features/lights/visit_book.gd")
const Faces=preload("res://assets/coast/friend_portraits.png")
const Words=preload("res://scripts/features/bay32/address/feedback/bell_zh.tres")
const WIDTH=336
const SEA=Color("205359")
const IVORY=Color("fff8e8")
const PEACH=Color("ffdfc1")

# Each exchange is [greeting, player's purpose, host's reply]. The second
# purpose leads into the same personal hobby found inside Open House.
const TOPICS=[
 ["I'm on the last chapter!", "Did you solve the mystery?", "Come in. I found a clue!"],
 ["Look at all this mint!", "How's your garden doing?", "Come see the new shoots!"],
 ["My car's ready to race!", "Can I see your new tires?", "Sure! I fitted them myself."],
 ["Smell the cinnamon?", "What are you baking?", "Maple tarts! Come try one."],
 ["The tide's coming in.", "Any news from the beach?", "Come see what I found!"]
]
const TEA=["Can I join you for tea?", "Of course! I'll get two cups."]
const RAIN=["You're soaked!", "Can I wait out the rain?", "Sure. Hang your coat here."]
const PACKING=["Mind the boxes!", "Need a break from packing?", "Yes! I just found the kettle."]
const MOVED=["You found the new place!", "How are you settling in?", "Come in. I'll show you around!"]
const FAMILY=["The baby's asleep.", "Is this a good time?", "Yes, let's talk quietly."]
const RETURN=["Welcome back!", "Can we pick up where we left off?", "Of course. I saved your seat."]
const REASONS={
 "night":["The house is quiet.", "Visiting hours   08:00 - 21:00"],
 "away":["No one answers.", "Out for now. Try again later."],
 "friendship":["Let's get to know each other.", "Reach %d friendship or trust."],
 "guest":["You have a visitor.", "See your guest off at home first."],
 "hurt":["Not today, please.", "Make up with your friend first."],
 "used":["No more visits today.", "Try again tomorrow."],
 "together":["You already live together.", "Meet at your own home."],
 "invalid":["No one answers.", "Check the address again."]
}

static func _local(g,line):
 return Words.get_meta("zh")[line] if g.language.chinese else line

static func _topic(g,row,free):
 if free:return RETURN
 if row.packing:return PACKING
 if row.moved and g.s.day-row.move_day<=1:return MOVED
 if g.venues.coast.stage.rain:return RAIN
 if row.phase==3:return FAMILY
 return TOPICS[Visit.personality(g.s,row.id)]

static func _header(g,row,available):
 var i=Visit.IDS.find(row.id)
 var w=Faces.get_width()/5
 var center=g.origin+Vector2(43,42)
 g.ui.draw_circle(center,29,g.MINT if available else PEACH,true,-1,true)
 if i>=0:
  g.ui.draw_texture_rect_region(Faces,g.rect(14,13,58,58),Rect2(i%5*w,i/5*w,w,w))
 g.raw_txt(row.name,83,29,23,SEA,0,183)
 g.raw_txt(row.unit+"  ·  "+row.street,83,54,16,g.SLATE,0,186)
 g.close_btn(WIDTH-56,18,"address:close")

# Always retain the English utterance, with its meaning beneath in Chinese.
static func _speech(g,line,y,fill,cmd=""):
 var box=g.rect(14,y,WIDTH-28,61)
 g.card(box,fill,15,2 if cmd!="" else 0)
 var dark=fill==SEA
 var cn=g.language.chinese
 g.raw_txt(line,WIDTH/2,y+(19 if cn else 30),18,g.WHITE if dark else g.INK,1,WIDTH-46)
 if cn:g.raw_txt(_local(g,line),WIDTH/2,y+43,15,g.MINT if dark else g.SLATE,1,WIDTH-46)
 if cmd!="":g.hit(box,cmd)

static func _later(g,y,wide):
 g.button(14,y,WIDTH-28 if wide else 139,50,_local(g,"Another time"),"address:later",g.PALE,"",17,true)

static func _notice(g,line,hint,later,answered=false):
 _speech(g,line,84,g.MINT if later else PEACH)
 var dy=71 if answered else 0
 if answered:_speech(g,"Of course. See you next time!",155,SEA)
 g.raw_txt(hint,WIDTH/2,173+dy,17,g.SLATE,1,WIDTH-44)
 if not later:_later(g,201,false)
 g.button(14 if later else 163,201+dy,WIDTH-28 if later else 159,50,_local(g,"Back to the street"),"address:close",g.MINT,"",17,true)

static func _greeting(row,topic):
 if not row.get("reminded",false) or topic==RETURN:return topic[0]
 if topic==MOVED:return "You found me at my new place!"
 if topic==PACKING:return "Welcome back! Mind the boxes."
 if topic==RAIN:return "You came back in this rain!"
 if topic==FAMILY:return "Welcome back! Baby's asleep."
 return "I'm so glad you came back!"

static func _welcome(g,row,eligibility,intent):
 var topic=_topic(g,row,eligibility.free)
 var first=["May I come back in?", "Please do!"] if eligibility.free else TEA
 if intent<0:
  _speech(g,_greeting(row,topic),84,SEA)
  _speech(g,first[0],158,g.GOLD,"address:intent:0")
  _speech(g,topic[1],229,g.MINT,"address:intent:1")
  _later(g,303,true)
  return
 _speech(g,first[0] if intent==0 else topic[1],84,g.MINT)
 _speech(g,first[1] if intent==0 else topic[2],155,SEA)
 var hint=_local(g,"Visit · 30 min   /   Return within 2 h")
 if eligibility.free:
  var end=int(eligibility.until)
  hint=_local(g,"Free to return until %02d:%02d")%[end/60,end%60]
 g.raw_txt(hint,WIDTH/2,247,16,g.SLATE,1,WIDTH-42)
 _later(g,274,false)
 g.button(163,274,159,50,_local(g,"Step inside"),"address:enter",g.GOLD,"",18,true)

static func draw(g,row,eligibility,intent:int,later:bool):
 var old=g.origin
 var height=369 if intent<0 else 339
 if later or not eligibility.ok:height=337 if later and eligibility.ok else 266
 g.origin=Vector2(g.view.x-g.margin-WIDTH,(g.view.y-height)*.5).round()
 g.card(g.rect(0,0,WIDTH,height),IVORY,23,7,g.PAPER,2)
 _header(g,row,eligibility.ok)
 if later:
  _notice(g,"I'll come by another time.",_local(g,"Marked in Contacts for this walk."),true,eligibility.ok)
 elif not eligibility.ok:
  var lines=REASONS.get(eligibility.reason,REASONS.invalid)
  var hint=_local(g,lines[1])
  if eligibility.reason=="friendship":hint=hint%eligibility.goal
  _notice(g,lines[0],hint,false)
 else:_welcome(g,row,eligibility,intent)
 g.origin=old
