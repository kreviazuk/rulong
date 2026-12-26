extends RefCounted

const Pool=preload("res://scripts/features/pool_ui.gd")
const Art=preload("res://scripts/features/pool_art.gd")
const Book=preload("res://scripts/features/legend_book.gd")
const C="screen/legend/"
const P="screen/pool/"
const WIDTH=538.
const NAMES=[["Straight shot","Straight"],["Cut shot","Cut shot"],["Bank shot","Bank shot"]]
const REPLIES={
 "watch":["How would you play it?","Play","ask"],
 "offer":[Book.INVITE[0],Book.INVITE[1],"invite"],
 "meet":["Walk to Maple Arcade","Walk to Maple Arcade","go"],
 "intro":["Show me the first shot.","Show · first · shot","begin"],
 "brief":["Take the shot","Take a shot","play"],
 "miss":["Let me try again.","Let me try again.","retry"],
 "won":["What's next?","What's next?","next"],
 "practice":["Back to the chalk box","Back to the chalk box","keepsake"]}

static func shift(g):
 # Keep the face centred in the part of the scene beside the dialogue.
 return (WIDTH+g.margin-16.)/g.view.y

static func chalk(g,x,y):
 var a=g.origin+Vector2(x,y)
 var lid=PackedVector2Array([a+Vector2(-29,-13),a+Vector2(3,-24),a+Vector2(30,-12),a+Vector2(-2,0)])
 g.ui.draw_colored_polygon(lid,Color("7bd7ff"))
 g.ui.draw_colored_polygon(PackedVector2Array([lid[0],lid[3],lid[3]+Vector2.DOWN*29,lid[0]+Vector2.DOWN*29]),Color("307dca"))
 g.ui.draw_colored_polygon(PackedVector2Array([lid[3],lid[2],lid[2]+Vector2.DOWN*29,lid[3]+Vector2.DOWN*29]),Color("244c95"))
 g.ui.draw_set_transform(a-Vector2(0,12),0.,Vector2(1,.43))
 Art.dot(g,Vector2.ZERO,13.,Color("346dbc"))
 Art.dot(g,Vector2.DOWN*3.,10.,Color("519de5"))
 g.ui.draw_set_transform(Vector2.ZERO)
 g.txt("W",x-15,y+8,16,g.CREAM,1)

static func dialogue_text(g,text,x,y,w,size,ink):
 var lines=[""]
 for word in text.split(" "):
  var line=lines[-1]
  var longer=word if line=="" else line+" "+word
  if g.FONT.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:lines.append(word)
  else:lines[-1]=longer
 for i in lines.size():g.txt(lines[i],x,y+(i-(lines.size()-1)*.5)*32,size,ink,0,w)

static func dialog(g,f):
 var zh=f.translated
 if f.outdoors:
  g.ui.draw_texture_rect(g.venues.coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 var done=f.mode=="chalk"
 var h=414 if done else 356
 g.origin=Vector2(g.view.x-WIDTH-g.margin-14,(g.view.y-h)*.5).round()
 g.card(g.rect(0,0,WIDTH,h),Color("fffaec"),24,7,Color("fffdf9"),2)
 var title="Walter"
 if not f.outdoors:title+="   ·   "+("The Retired Champ" if zh else "The Bay Cup")
 g.txt(title,23,36,23,g.NAVY,0,303)
 g.button(328,14,52,44,"",C+"listen",g.GOLD,"sound")
 g.button(390,14,66,44,"EN" if zh else "Hints",C+"translate",g.MINT,"",16)
 g.close_btn(475,15)
 var small="Maple Park" if zh else "Maple Park"
 if f.mode=="meet":small="Meet at the arcade" if zh else "Maple Arcade"
 elif f.mode=="story":small=("The Final" if zh else "The final")+"   ·   %d / %d"%[f.page+1,f.STORY.size()]
 elif done:small="Walter's Blue Chalk" if zh else "Walter's blue chalk"
 elif not f.outdoors:
  small="%d / 3   ·   "%(f.level+1)+NAMES[f.level][int(zh)]
  if f.mode=="miss":small+="   ·   "+(("Attempt %d" if zh else "Attempt %d")%f.attempts)
  elif f.mode in ["won","practice"]:small+="   ·   "+("Success" if zh else "Cleared")
 g.txt(small,24,87,17,g.TEAL)
 g.card(g.rect(20,112,498,120),g.WHITE,16,1)
 dialogue_text(g,f.note[0],36,157 if zh else 171,464,22,g.INK)
 if zh:g.txt(f.note[1],36,209,16,g.SLATE,0,465)
 if done:
  chalk(g,470,82)
  for i in 3:
   var record=Book.read(g.s).cleared[i]
   var x=20+168*i
   g.button(x,254,160,50,NAMES[i][int(zh)],C+"try"+str(i),g.MINT,"",16)
   var tries=("Shots · %d" if zh else "Shots  %d")%record.shots
   if record.assisted:tries+=" · "+("Hint" if zh else "Hint")
   g.txt(tries,x+80,325,15,g.SLATE,1,154)
  g.button(20,349,498,48,"Replay the story" if zh else "Hear the story again",C+"remember",g.TEAL)
  return
 var reply=REPLIES.get(f.mode)
 if f.mode=="story":reply=f.STORY[f.page][1]+["reply"+str(f.page)]
 if f.mode=="won" and f.level==2:reply=["Tell me about the final.","Tell · final","next"]
 g.button(20,253,498,58,reply[0],C+reply[2],g.TEAL,"",20)
 if zh:g.txt(reply[1],269,332,16,g.TEAL,1,480)
 elif f.mode=="miss":g.txt("Tap Line up to see the angle." if f.help>0 else "Tap Hint for a tip, then Line up to see the angle.",269,332,15,g.SLATE,1)
 elif f.mode in ["watch","offer","meet"]:g.txt("You can come back later.",269,332,15,g.SLATE,1)

static func paused(g,f,pool):
 var zh=pool.translated
 var shot=pool.game
 g.panel(710,328,"Paused  ·  Walter" if zh else "Paused  ·  Walter")
 Pool.translate(g,pool,573,13)
 g.txt(shot.instruction[int(zh)],355,98,21,g.TEAL,1,654)
 g.txt("One shot per try. Hit the marked ball first. Don't sink the cue ball." if zh else "One shot. Hit the called ball first and keep the cue ball out.",355,147,18,g.INK,1,656)
 g.txt("Tap Hint for advice. Tap again to turn on aim assist." if zh else "Tap Hint for a tip, then Line up for help aiming.",355,183,18,g.INK,1)
 g.txt("Completed stages stay unlocked." if zh else "Cleared shots are saved.",355,222,17,g.SLATE,1)
 g.button(22,256,322,51,"Lobby" if zh else "Leave table",P+"leave")
 g.button(362,256,326,51,"Continue" if zh else "Resume",P+"resume",g.TEAL)

static func lesson(g,f,pool):
 if pool.mode=="rules":
  paused(g,f,pool)
  return
 var shot=pool.game
 var zh=pool.translated
 var box=Pool.cloth(g)
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Pool.NIGHT)
 Art.draw(g,pool,box)
 var y=box.position.y-53
 Art.ball(g,Vector2(box.position.x,y),15.,shot.target)
 g.txt("%d / 3"%(shot.level+1),box.position.x+27,y,17,g.GOLD)
 g.txt(shot.instruction[int(zh)],box.position.x+91,y,19,g.PAPER,0,box.size.x-88)
 var t=shot.table
 var scale=box.size.x/t.SIZE.x
 var ring=box.position+t.POCKETS[shot.pocket]*scale
 g.ui.draw_circle(ring,t.POCKET_R*scale-1.,g.GOLD,false,3.6,true)
 if not t.moving:
  var p=box.position+t.pos[shot.target]*scale
  g.ui.draw_circle(p,t.R*scale+5.,g.GOLD,false,1.6,true)
  if shot.level==2:
   var a=box.position+Vector2(box.size.x*.55,-5.)
   g.ui.draw_dashed_line(a,a+Vector2(box.size.x*.40,0),g.GOLD,3.,8.)
 var msg="Tap the table to aim at the ball in the gold ring." if zh else "Aim at the ball in gold."
 if f.help>0:msg=shot.hint[int(zh)]
 if t.moving:msg=shot.note()[int(zh)]
 g.txt(msg,box.position.x-12,box.end.y+47,16,g.CREAM,0,box.size.x-132)
 g.txt(("Shot %d" if zh else "Attempt %d")%(f.attempts+1),box.end.x+12,box.end.y+47,16,Pool.LIGHT,2)
 var hint="Hint" if zh else "Hint"
 if f.help>0:hint="Aim assist" if zh else "Line up"
 Pool.side(g,pool,box,hint)
