extends RefCounted

# Spoken and typed street conversations share one editor, one microphone
# and one character stage. Story subclasses own the decisions and rewards.
const C="screen/learning/"
var portrait=preload("res://scripts/features/coast_neighbor_portrait.gd").new()
var line={}
var speaking=true
var helped=false
var hints=false
var block_until=0.
var heading=""
var prompt=""
var name=""

func present(g,f,who,place,celebrate,title,question):
 f.street=self
 f.show(g,"street")
 heading=title
 prompt=question
 name=g.Life.PEOPLE[who]
 hints=false
 helped=not speaking
 block_until=g.time+.28
 portrait.compose(g,g.Life.KEY[place],who,"",celebrate)
 if speaking and line.has("options"):f.make_input(g)
 g.speak(line.en)

func _match_reply(_text):return -1
func _choose(_g,_f,_index):pass
func _ending(_g,_f):pass
func _result_command(g,f,op):
 if op=="done":close(g,f)

func submit(g,f,text):
 if not speaking or not line.has("options"):return
 var index=_match_reply(text)
 if index<0:
  f.message="I didn't catch that. Try again or tap Choices."
  return
 _choose(g,f,index)

func close(g,f):
 portrait.release()
 f.street=null
 f.leave(g)

func command(g,f,op):
 if f.voice.pending!="":return
 if op=="listen":
  g.speak(line.en)
  return
 if op=="cn":
  f.cn=not f.cn
  return
 if not line.has("options"):
  _result_command(g,f,op)
  return
 if op=="switch":
  speaking=not speaking
  helped=true
  f.message=""
  if speaking:f.make_input(g)
  else:f.close_input()
 elif op=="hints" and speaking:
  hints=not hints
  helped=true
  f.message=""
 elif not speaking and op in ["pick:0","pick:1","pick:2"]:
  _choose(g,f,int(op.right(1)))

func draw(g,f):
 var c=g.venues.coast
 g.ui.draw_texture_rect(c.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 var question=line.has("options")
 g.panel(926,466,heading,"chat")
 g.button(723,12,121,46,"Hide hints" if f.cn else "Hints",C+"cn",g.MINT,"",16)
 if question:g.button(578,12,134,46,"Choices" if speaking else "Speak",C+"switch",g.GOLD,"",17)
 g.card(g.rect(20,69,204,192),g.PAPER,14,2)
 portrait.draw(g,25,74,194,182)
 g.card(g.rect(237,69,668,119),g.NAVY,16,2)
 g.txt(name,255,88,16,g.GOLD)
 f.ui.lines(g,line.en,255,122 if f.cn else 134,562,19,g.WHITE)
 if f.cn:g.txt(line.zh,255,165,16,g.MINT,0,568)
 g.button(836,102,52,52,"",C+"listen",g.GOLD,"sound")
 if not question:
  _ending(g,f)
  return
 g.txt(prompt,244,212,18,g.TEAL)
 var meanings=[]
 var words=[]
 for option in line.options:
  meanings.append(option.zh.trim_suffix("."))
  words.append(option.hint)
 g.txt("   /   ".join(meanings),244,246,17,g.INK,0,650)
 if speaking:
  f.ui.input_controls(g,f,276)
  var note="Reply to "+name+". Edit your words, then tap Send."
  if not f.voice.has_mic():note="Type a reply and tap Send."
  if hints:note="    /    ".join(words)
  if f.message!="":note=f.message
  if f.voice.pending=="listening":note="Listening. Pause or tap Done to stop."
  g.txt(note,26,363,17,g.TEAL,0,865)
  g.button(22,391,197,53,"Hide keywords" if hints else "Keywords",C+"hints",g.MINT,"",17)
  g.txt("Tap Choices at the top to pick a reply.",241,418,16,g.SLATE,0,650)
 else:
  for i in line.options.size():
   var option=line.options[i]
   var y=272+i*59
   g.card(g.rect(22,y,882,51),g.PAPER,14,2)
   g.txt(str(i+1),46,y+25,17,g.TEAL,1)
   g.txt(option.en,74,y+25,19,g.INK,0,536 if f.cn else 805)
   if f.cn:g.txt(option.zh,881,y+25,16,g.SLATE,2,253)
   g.hit(g.rect(22,y,882,51),C+"pick:"+str(i))
