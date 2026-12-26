extends RefCounted

const C="screen/learning/voice_"
const WRAP=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
const MILK=Color("fff2d7")
const ROAST=Color("88552d")
const STATUS={"preparing":"Preparing audio","speaking":"Mia is speaking","thinking":"Mia is thinking","paused":"Chat paused"}

# Fit a full turn even when the recognizer revises word boundaries mid-sentence.
static func _caption(g,text,box,size,ink):
 var dims=g.FONT.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,box.size.x,size,-1,WRAP)
 while dims.y>box.size.y and size>11:
  size-=1
  dims=g.FONT.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,box.size.x,size,-1,WRAP)
 var baseline=box.position+Vector2(0,(box.size.y-dims.y)*.5+g.FONT.get_ascent(size))
 g.ui.draw_multiline_string(g.FONT,baseline.round(),text,HORIZONTAL_ALIGNMENT_LEFT,box.size.x,size,-1,ink,WRAP)

# A recording indicator, not a simulated sound level. Only appear after
# the native recorder has reported that it actually started.
static func _mic(g,at):
 var pulse=.5+.5*sin(g.time*4.)
 var glow=g.CORAL
 glow.a=.12+.10*pulse
 g.ui.draw_circle(at,14.+3.*pulse,glow,true,-1.,true)
 g.ui.draw_line(at+Vector2(0,-7),at,g.CORAL,6.,true)
 for y in [-7,0]:g.ui.draw_circle(at+Vector2(0,y),3.,g.CORAL,true,-1.,true)
 g.ui.draw_arc(at,7.,0.,PI,16,g.CORAL,2.,true)
 g.ui.draw_line(at+Vector2(0,7),at+Vector2(0,10),g.CORAL,2.,true)

static func draw(g,f,v):
 var listening=v.phase=="listening" and f.voice.pending=="listening"
 var status="Listening" if listening else STATUS.get(v.phase,"Preparing mic")
 g.panel(926,466,"Café    ·    Voice order","cup")
 g.card(g.rect(328,13,227,43),MILK if listening else g.PAPER,22,0)
 if listening:_mic(g,g.origin+Vector2(361,35))
 elif v.phase=="speaking":
  for i in 5:
   var center=g.origin+Vector2(351+5*i,35)
   var height=3.+6.*pow(sin(g.time*6.+i*.78),2)
   g.ui.draw_line(center-Vector2(0,height),center+Vector2(0,height),g.TEAL,3.,true)
 else:g.ui.draw_circle(g.origin+Vector2(361,35),5.,g.SLATE if v.phase=="paused" else g.GOLD,true,-1.,true)
 g.txt(status,458,34,17,ROAST if listening else g.TEAL,1,174)
 g.button(584,12,126,46,"Hide hints" if v.cn else "Hints",C+"cn",g.MINT,"",16)
 var ordered=not f.chat.order.is_empty()
 g.button(721,12,123,46,"Check order" if ordered else "Use text",C+"stop",g.GOLD if ordered else g.PAPER,"",16)

 g.card(g.rect(19,66,394,380),g.PAPER,16,3)
 f.stage.draw(g,25,72,382,368)
 g.card(g.rect(427,66,480,147),g.NAVY,17,2)
 g.txt("Mia",447,89,18,g.GOLD)
 if ordered:
  g.txt("Review    $%d"%f.chat.order.cost,884,89,15,g.MINT,2,224)
 elif f.chat.field!="" and not f.chat.cafe.draft.is_empty():
  g.txt(f.chat.cafe.draft.drink.capitalize(),884,89,15,g.MINT,2,224)
 var pair=f.chat.line
 var translated=v.cn and pair[1]!=""
 _caption(g,pair[0],g.rect(447,104,440,74 if translated else 98),21,g.WHITE)
 if translated:g.txt(pair[1],447,192,16,g.MINT,0,440)

 g.card(g.rect(427,224,480,123),g.PAPER,17,2,g.GOLD if listening else null,2)
 g.txt("You",447,246,17,g.TEAL)
 if not f.chat.world.is_empty():g.txt(f.chat.World.status(g.s),887,246,15,g.SLATE,2,380)
 if v.heard!="":
  _caption(g,v.heard,g.rect(447,260,440,78),19,g.INK)
 else:
  var prompt="Speak, then pause to send." if listening else "Wait for Mia to finish."
  if v.phase=="paused":prompt="Tap Resume to continue."
  g.txt(prompt,447,296,18,g.SLATE,0,440)

 g.txt(v.hint,667,370,16,g.SLATE,1,473)
 var action=listening or v.phase=="speaking"
 if v.phase!="preparing":
  g.button(427,393,208 if action else 480,53,"Resume" if v.phase=="paused" else "Pause",C+"pause",g.GOLD if v.phase=="paused" else g.PAPER)
 if listening:g.button(646,393,261,53,"Done",C+"finish",g.TEAL)
 elif v.phase=="speaking":g.button(646,393,261,53,"Skip audio",C+"skip",g.MINT)
