extends RefCounted
const C="screen/playhouse/"
const WINE=Color("66223d")
const PLUM=Color("402039")
const APRICOT=Color("ffe0ac")
const BERRY=Color("b33d52")
const SAND=Color("f7dfb7")
const PAPER=Color("fff5dc")
const PEARL=Color("fffaf0")
const LILAC=Color("eadffa")
const LEAF=Color("b5e6d3")
const SHORT={
 "socks":"red socks","shoes":"shoes","teddy":"Teddy","book":"book","pencil":"pencil",
 "hat":"hat","milk":"milk","ball":"ball","apple":"apple","bag":"backpack"}
const STAGE=Rect2(14,65,606,306)
var strip

func release():
 if is_instance_valid(strip):strip.free()
 strip=null
func rack(g,f):
 release()
 strip=SubViewport.new()
 strip.own_world_3d=true
 strip.transparent_bg=true
 strip.msaa_3d=Viewport.MSAA_2X
 strip.size=Vector2i(432,144)
 strip.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(strip)
 var cam=Camera3D.new()
 strip.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=1.
 cam.position.z=5.
 cam.current=true
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-32,-32,0)
 sun.light_energy=.94
 strip.add_child(sun)
 var ambient=Environment.new()
 ambient.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 ambient.ambient_light_color=g.WHITE
 ambient.ambient_light_energy=.79
 var env=WorldEnvironment.new()
 env.environment=ambient
 strip.add_child(env)
 for i in 3:
  var obj=MeshInstance3D.new()
  obj.mesh=f.stage.room.prop(f.items[i])
  strip.add_child(obj)
  var box=obj.mesh.get_aabb()
  obj.rotation=Vector3(.26,-.38,-.04)
  obj.scale=Vector3.ONE*(.78/maxf(box.size.x,box.size.y))
  obj.position=Vector3(i-1,0,0)-obj.basis*box.get_center()

func sprite(g,f,key,x,y,sz):
 if not is_instance_valid(strip):return
 var box=g.rect(x-sz*.5,y-sz*.5,sz,sz)
 g.ui.draw_texture_rect_region(strip.get_texture(),box,Rect2(f.items.find(key)*144,0,144,144))
func stars(g,x,y,mask,step=23,sz=18,unlit=Color("b8a28b")):
 for j in 3:
  var col=Color("eb921f") if (int(mask)&(1<<j)) else unlit
  g.txt("★",x+(j-1)*step,y,sz,col,1)
func draw(g,f):
 if f.mode!="lobby" and g.s.get("compact",true):
  compact_stage(g,f)
  return
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("240e2bba"))
 g.origin=((g.view-Vector2(944,470))*.5).round()
 g.card(g.rect(0,0,944,470),PAPER,21,5,APRICOT,3)
 g.card(g.rect(3,3,938,55),WINE,18,0)
 g.close_btn(888,9,"back")
 var lobby=f.mode=="lobby"
 g.pic("play_"+("meadow" if lobby else f.id),36,30,46)
 g.txt("Ruby's Theater" if lobby else f.row().title,70,30,23,PAPER,0,203)
 if lobby:
  programme(g,f)
  return
 var caption=""
 match f.mode:
  "opening":caption="Curtain up    ·    "+f.cast_name(f.p.cast)
  "end":caption="Final act    ·    Your choice"
  "done":caption="Curtain call    ·    "+("Encore" if f.encore else "Premiere")
  "watch":caption="Replay    ·    Ending "+["A","B"][f.ending]
  _:
   var n=f.index()+(0 if f.mode=="ready" else 1)
   caption=("Replay   " if f.encore else "")+"Act %d / 3    ·    "%n+{"prop":"Set props","say":"Dad's turn","ready":"Take turns"}[f.mode]
 g.txt(caption,274,31,17,APRICOT,0,279)
 for j in 3:
  var value=["cn","en","audio"][j]
  g.button(589+j*95,9,87,42,["Hints","Text","Audio"][j],C+value,g.GOLD if f.language==value else PAPER,"",16)
 g.card(g.rect(11,62,612,312),PLUM,6,2)
 f.stage.draw(g,14,65,606,306)
 match f.mode:
  "opening":opening(g,f)
  "prop":prop(g,f)
  "say":say(g,f)
  "ready":ready(g,f)
  "end":end(g,f)
  "done":done(g,f)
  "watch":watch(g,f)

func programme(g,f):
 var stats=f.book.stats(g.sim)
 var records=f.book.records(g.sim)
 var pending=f.book.pending(g.sim)
 g.txt("Tickets %d / 7       Stars %d / 21       Endings %d / 14"%[stats.tickets,stats.stars,stats.endings],292,30,17,PAPER,0,402)
 if f.memories.size()>0:
  g.button(699,9,167,42,"Yesterday's show" if f.echo_index<0 else "Next prop" if f.memories.size()>1 else "Replay",C+"echo",g.GOLD,"chat",16)
 for j in 7:
  var x=16+j*131
  var key=f.Book.PLAYS[j]
  var chosen=f.id==key
  var open=f.book.unlock(g.sim,key)
  var r=records.get(key,{})
  var bg=APRICOT if chosen else (PEARL if open else Color("f1e4ce"))
  g.card(g.rect(x,71,124,162),bg,13,2,BERRY if chosen else SAND,3 if chosen else 1)
  g.pic("play_"+key,x+62,125,97)
  if not open:
   g.ui.draw_circle(g.origin+Vector2(x+62,125),48,Color("eee5ca71"),true,-1,true)
  g.txt(f.Book.shows[key].title,x+62,187,16,WINE if open or chosen else g.SLATE,1,114)
  if not r.is_empty():stars(g,x+62,214,r.stars)
  else:
   var status="Resume" if pending.has(key) else ("Ready" if open else "Locked")
   g.txt(status,x+62,213,14,g.TEAL if open else g.SLATE,1)
  g.hit(g.rect(x,71,124,162),C+"select:"+key)
 var id=f.id
 var r=records.get(id,{})
 var open=f.book.unlock(g.sim,id)
 var title=f.row().name
 g.card(g.rect(15,245,914,208),PEARL,15,2,SAND,2)
 for j in 18:g.ui.draw_circle(g.origin+Vector2(607,259+j*10.6),2.65,SAND,true,-1,true)
 for y in [245,453]:g.ui.draw_circle(g.origin+Vector2(607,y),10,PAPER,true,-1,true)
 g.txt(title,33,275,23,WINE,0,390)
 var status=f.cast_name(f.book.cast_for(g.sim,id))
 if f.echo_index>=0:status="Ruby remembers"
 elif not r.is_empty():status="Debut on day %d"%int(r.day)
 g.txt(status,581,276,16,g.TEAL,2,154)
 g.card(g.rect(30,302,557,96),PLUM,15,1)
 var pair=f.poster_line(g)
 wrap_lines(g,pair[0],45,334,461,19,22,PEARL)
 if f.language=="cn":g.txt(pair[1],45,378,16,APRICOT,0,460)
 g.button(520,325,52,48,"",C+"listen",g.GOLD,"sound")
 var prompt="Place props, say your lines and choose an ending with Ruby."
 if not open:prompt=f.book.condition(g.sim,id)
 elif pending.has(id):prompt="Progress saved. Resume anytime."
 elif not r.is_empty():prompt="Replay for stars and a new ending. Ruby keeps the original memory."
 if not g.s.get("compact",true) or not open or pending.has(id):
  g.txt(prompt,34,425,16,g.TEAL,0,554)
 if not open:
  g.txt("Unlock early",768,288,22,WINE,1)
  g.txt("Play or act together",768,333,17,g.SLATE,1)
  g.button(626,367,281,64,"Find Ruby",C+"daily",g.MINT,"ruby")
 elif r.is_empty():
  g.txt("Gallery    ·    20 min",767,287,20,WINE,1)
  g.txt("Free debut    ·    XP +18",767,331,16,g.TEAL,1)
  var label="Resume" if pending.has(id) else "Curtain up"
  if g.room!=f.VENUE:label="To gallery · "+("Resume" if pending.has(id) else "Debut")
  g.button(626,367,281,64,label,C+"go",g.GOLD,"play_"+id)
 else:
  g.txt("Endings %d / 2    ·    Shows %d"%[f.book.star_count(r.seen),r.visits],766,276,17,WINE,1)
  g.button(626,306,281,55,"Watch",C+"watch",LILAC,"play_"+id)
  g.button(626,374,281,59,"Encore",C+"go",g.GOLD,"ruby")

func wrap_lines(g,line,x,y,width,size,step,color,maximum=3):
 var result=[]
 var part=""
 for word in line.split(" "):
  var add=word if part=="" else part+" "+word
  if part!="" and result.size()<maximum-1 and g.FONT.get_string_size(add,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
   result.append(part)
   part=word
  else:part=add
 result.append(part)
 for i in result.size():g.raw_txt(result[i],x,y+step*(i-(result.size()-1)*.5),size,color,0,width)
func split_zh(line):
 var half=ceili(line.length()*.5)
 for d in 6:
  for cut in [half-d,half+d]:
   if cut>=line.length()-3 or cut<4:continue
   if line[cut-1] in ",.?!… " and line[cut] not in ",.?!…”":return cut
 return half+1 if line[half] in ",.?!…” " else half
func bubble(g,f,pair,y,h,speaker="Ruby",op="listen",dad=false):
 var ink=WINE if dad else PEARL
 g.card(g.rect(633,y,297,h),LEAF if dad else PLUM,16,2)
 g.txt(speaker,649,y+24,16,g.TEAL if dad else APRICOT)
 g.button(869,y+7,48,43,"",C+op,PAPER if dad else g.GOLD,"sound")
 var cn=f.language=="cn"
 var line=pair[0] if f.language!="audio" else g.language.display("Listen and repeat.")
 var room=h-50-(49 if cn and pair[1].length()>16 else (35 if cn else 4))
 var size=clampi(floori(room/3.),15,19)
 wrap_lines(g,line,649,y+50+room*.5,264,size,size+2,ink)
 if cn:
  var zh=pair[1]
  if zh.length()>16:
   var cut=split_zh(zh)
   g.txt(zh.left(cut),649,y+h-37,15,g.INK if dad else LEAF,0,263)
   g.txt(zh.substr(cut),649,y+h-17,15,g.INK if dad else LEAF,0,263)
  else:g.txt(zh,649,y+h-25,16,g.INK if dad else LEAF,0,263)
func band(g,line,small="",bg=SAND,verbatim=false):
 g.card(g.rect(14,383,606,72),bg,14,1)
 g.raw_txt(line if verbatim else g.language.display(line),317,419 if small=="" else 406,19,WINE,1,578)
 if small!="":g.txt(small,317,437,15,g.SLATE,1,574)
func opening(g,f):
 band(g,f.row().name,"Dad and Ruby    ·    "+("Encore" if f.encore else "First show"))
 bubble(g,f,f.direction(f.p),65,195)
 g.txt("Listen, then place props",780,295,19,WINE,1)
 g.txt("Speak before looking at the options." if f.p.cast=="solo" or g.s.recall else "Then take turns saying your lines.",780,335,16,g.SLATE,1,289)
 g.button(633,389,297,66,"Start Act 1",C+"next",g.GOLD,"ruby")

func pads(g,f,stage):
 var a=f.cue()
 var factor=stage.size.x/STAGE.size.x
 for j in 3:
  var center=stage.position+Vector2(.22+.28*j,.78)*stage.size
  var here=g.rect(center.x-78*factor,center.y-60*factor,156*factor,98*factor)
  var used=false
  for k in f.index():
   if f.row().cues[k].spot==j:used=true
  if used:continue
  var glow=(f.hint and a.spot==j) or f.spot==j
  if glow or f.dragging:
   var pts=PackedVector2Array()
   for i in 45:
    var angle=i*TAU/44.
    pts.append(g.origin+center+Vector2(cos(angle)*64,sin(angle)*26)*factor)
   var recommended=f.hint and a.spot==j and g.s.get("compact",true)
   var color=g.TEAL if recommended else (g.GOLD if glow else g.WHITE)
   g.ui.draw_polyline(pts,color,5. if recommended else 3.4,true)
  g.hit(here,C+"put:"+str(j))
func props(g,f,left,y,width,h):
 var a=f.cue()
 for j in 3:
  var x=left+j*(width+9)
  var key=f.order[j]
  var used=key in f.items.slice(0,f.index())
  var chosen=key==f.selected
  var bg=SAND if used else (g.GOLD if chosen else PEARL)
  var col=g.TEAL if f.hint and key==a.item else (BERRY if chosen else SAND)
  g.card(g.rect(x,y,width,h),bg,14,1,col,3 if chosen or f.hint else 1)
  sprite(g,f,key,x+40,y+h*.5,h-4)
  var en=SHORT[key]
  g.txt("✓" if used else en,x+78,y+h*.5+1,18,g.SLATE if used else WINE,0,width-84)
  if not used:g.hit(g.rect(x,y,width,h),C+"take:"+key)
func prop(g,f):
 var a=f.cue()
 pads(g,f,STAGE)
 props(g,f,14,383,196,72)
 bubble(g,f,a.ask,65,195)
 var msg="Drag props onstage" if f.selected=="" else ("Tap a stage mark" if f.spot<0 else "Ready?")
 if f.error!="":msg=f.error
 elif f.hint:msg="Try "+SHORT[a.item]+"  ·  "+f.SPOTS[int(a.spot)]
 g.txt(msg,781,299,19,BERRY if f.error!="" else WINE,1,290)
 var note="Or tap a prop, then tap its spot."
 if f.hint:note="Earn the star next time by going solo."
 elif f.selected!="":note="Move or swap props before confirming."
 g.txt(note,781,340,16,g.SLATE,1,290)
 g.button(633,389,93,66,"Hint",C+"hint",APRICOT)
 g.button(736,389,194,66,"Confirm",C+"submit" if f.spot>=0 else "",g.GOLD if f.spot>=0 else SAND,"",19)
 held_prop(g,f)
func held_prop(g,f):
 if f.dragging:
  var at=f.finger-g.origin+Vector2(0,-32)
  g.ui.draw_circle(at+g.origin,35,Color("fff9eed8"),true,-1,true)
  sprite(g,f,f.selected,at.x,at.y,74)
func prompt(g,f,line):
 g.card(g.rect(633,65,297,310),PLUM,15,1)
 g.pic("ruby",781,124,71)
 g.txt("Try saying it first",781,203,22,g.GOLD,1)
 g.txt(line,781,256,17,PAPER,1,269)
 g.button(707,295,149,52,"Replay",C+"listen",LEAF,"sound",16)
 g.button(633,389,297,66,"Show choices",C+"show",g.GOLD)
func say(g,f):
 var a=f.cue()
 var words=[]
 for j in f.picks:words.append(a.reply[j])
 var line=" ".join(words)
 var zh=a.zh if f.language=="cn" else "Your turn, Daddy!"
 if f.hidden:
  band(g,"Dad's turn to reply.",zh)
  prompt(g,f,"Speak before viewing phrases.")
  return
 band(g,line if line!="" else "Use the phrases on the right",f.error if f.error!="" else zh,APRICOT if f.error!="" else LEAF,line!="")
 g.card(g.rect(633,65,297,117),PLUM,14,1)
 g.button(871,102,46,44,"",C+"listen",g.GOLD,"sound")
 if f.language=="audio":g.txt("Listen to Ruby again.",647,123,18,PEARL)
 else:wrap_lines(g,a.ask[0],647,124,217,17,22,PEARL,4)
 for j in 3:
  var value=f.tiles[j]
  var used=value in f.picks
  var color=SAND if used else (g.GOLD if f.hint and value==f.picks.size() else PEARL)
  var label="✓  "+str(f.picks.find(value)+1) if used else a.reply[value]
  g.button(633,194+j*62,297,54,label,"" if used else C+"tile:"+str(value),color,"",19,true)
 g.button(633,389,79,66,"Undo",C+"undo",PEARL,"",16)
 g.button(719,389,78,66,"Hint",C+"hint",APRICOT,"",16)
 var ready_now=f.picks.size()==3
 g.button(804,389,126,66,"Say line" if ready_now else "%d / 3"%f.picks.size(),C+"submit" if ready_now else "",g.GOLD if ready_now else SAND)
func ready(g,f):
 var k=f.index()-1
 var clean=int(f.p.stars)&(1<<k)
 band(g,"★    Great work in Act %d!"%(k+1) if clean else "Act complete! Replay for stars.","Play Ruby and Dad. Tap a speaker to replay a line.")
 bubble(g,f,f.row().cues[k].ask,65,163,"Ruby","ask")
 bubble(g,f,f.response(k),237,143,"Dad","listen",true)
 g.button(633,391,297,64,"Choose ending" if k==2 else "Next act",C+"next",g.GOLD)
func end(g,f):
 band(g,"What happens next?","Try both endings. Ruby remembers the first one.")
 if f.hidden:
  prompt(g,f,"Or make up your own ending together.")
  return
 bubble(g,f,f.row().question,65,150)
 for j in 2:
  var y=225+j*119
  var line=f.row().endings[j].line
  g.card(g.rect(633,y,297,110),LEAF if j==0 else APRICOT,13,2)
  g.hit(g.rect(633,y,236,110),C+"choose:"+str(j))
  wrap_lines(g,line[0],644,y+(42 if f.language=="cn" else 55),220,17,20,WINE,4)
  if f.language=="cn":g.txt(line[1],645,y+90,15,g.INK,0,270)
  g.button(871,y+20,49,48,"",C+"hear:"+str(j),PEARL,"sound")
func done(g,f):
 var b=f.receipt
 var r=f.record(g)
 g.card(g.rect(14,383,606,72),APRICOT,14,1)
 g.pic("play_"+f.id,56,419,63)
 stars(g,142,418,r.stars,27,22)
 var label="Debut ticket    ·    XP +%d    Bond +%d"%[b.xp,b.bond]
 if not b.first:label=("New ending" if b.new_ending else "Encore")+"    ·    Stars %d"%b.gained
 g.txt(label,208,405,17,WINE,0,395)
 g.txt("Endings %d / 2    ·    New lines tomorrow."%f.book.star_count(r.seen) if b.first else "Replays take no time and keep your memories.",208,435,15,g.SLATE,0,392)
 var end=f.row().endings[b.ending]
 bubble(g,f,end.line,65,151,"Dad","mine",true)
 bubble(g,f,end.reaction,225,155)
 g.button(633,390,142,65,"Watch",C+"watch",LEAF)
 g.button(784,390,146,65,"Playbill",C+"next",g.GOLD)
func watch(g,f):
 var line=f.dialogue[f.cursor]
 var r=f.record(g)
 var n=f.cursor
 var total=f.dialogue.size()
 if f.my_turn() and not f.revealed:
  g.card(g.rect(633,65,297,210),PLUM,15,1)
  g.txt("Play "+("Dad" if f.role==2 else "Ruby")+"!",781,104,21,g.GOLD,1,269)
  g.txt(line[1][1] if f.language=="cn" else "Say a line first.",781,158,17,PEARL,1,270)
  g.button(680,207,204,50,"Listen",C+"listen",LEAF,"sound",17)
 else:bubble(g,f,line[1],65,210,line[0],"listen",line[0]=="Dad")
 g.txt("Line %d / %d"%[n+1,total],780,308,18,WINE,1)
 g.bar(648,339,268,(n+1.)/total,g.TEAL)
 for i in 3:
  g.button(14+i*205,385,196,68,["Listen together","I'm Ruby","I'm Dad"][i],C+"role:"+str(i),g.GOLD if f.role==i else LEAF,"ruby" if i==1 else "",17)
 if r.seen==3:g.button(633,354,297,43,"Switch to ending "+["B","A"][f.ending],C+"switch",APRICOT,"",16)
 else:g.txt("Replay to choose another ending.",781,375,16,g.SLATE,1,283)
 g.button(633,406,91,49,"Previous",C+"prev" if n>0 else "",PEARL if n>0 else SAND,"",16)
 g.button(731,406,101,49,"Pause" if f.playing else ("Replay" if n+1==total else ("Done" if f.my_turn() else "Play")),C+"pause",g.GOLD,"",17)
 g.button(839,406,91,49,"Next",C+"next" if n+1<total else "",PEARL if n+1<total else SAND,"",16)

# The stage keeps its native proportions. Place controls in the wings and
# below the footlights so neither the actors nor the drop zones are covered.
func compact_stage(g,f):
 g.origin=Vector2.ZERO
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),PLUM)
 var edge=g.margin
 var right=g.view.x-edge
 var space=g.view.y-74
 var ratio=1074./540.
 if f.stage_only:
  var h=minf(g.view.y,g.view.x/ratio)
  f.stage.draw(g,(g.view.x-h*ratio)*.5,(g.view.y-h)*.5,h*ratio,h)
  g.hit(Rect2(Vector2.ZERO,g.view),C+"full")
  return
 var w=minf(right-edge-116,space*ratio)
 var box=Rect2((g.view.x-w)*.5,(space-w/ratio)*.5,w,w/ratio)
 f.stage.draw(g,box.position.x,box.position.y,box.size.x,box.size.y)
 var left=(edge+box.position.x)*.5
 var side=g.view.x-left
 g.close_btn(side-21,12,"back")
 g.button(left-26,10,52,46,"Full screen",C+"full",PAPER,"",16)
 for j in 3:
  var value=["cn","en","audio"][j]
  g.button(side-26,86+j*54,52,46,["Hints","Text","Audio"][j],C+value,g.GOLD if f.language==value else PAPER,"",16)
 g.pic("play_"+f.id,left,109,48)
 if f.mode in ["prop","say","ready"]:
  var n=f.index()+(0 if f.mode=="ready" else 1)
  g.txt("%d / 3"%n,left,154,17,APRICOT,1)
  stars(g,left,184,int(f.p.stars)&((1<<f.index())-1),17,15)
 elif f.mode=="watch":
  g.txt("%d / %d"%[f.cursor+1,f.dialogue.size()],left,154,15,APRICOT,1)
  g.bar(left-25,174,50,(f.cursor+1.)/f.dialogue.size(),g.GOLD)
 var y=g.view.y-65
 match f.mode:
  "opening":
   subtitle(g,f,box,"Ruby",f.direction(f.p))
   g.txt(f.row().name,edge+7,y+27,23,PEARL,0,right-edge-236)
   g.button(right-208,y,208,55,"Start Act 1",C+"next",g.GOLD,"ruby")
  "prop":
   subtitle(g,f,box,"Ruby",f.cue().ask)
   pads(g,f,box)
   props(g,f,edge,y,(right-edge-325)/3.,56)
   g.button(right-297,y,80,56,"Hint",C+"hint",APRICOT)
   var label="Drag onstage" if f.selected=="" else ("Tap mark" if f.spot<0 else "Confirm")
   g.button(right-207,y,207,56,label if f.error=="" else f.error,C+"submit" if f.spot>=0 else "",g.GOLD if f.spot>=0 else SAND)
   held_prop(g,f)
  "say":
   var a=f.cue()
   subtitle(g,f,box,"Ruby",a.ask)
   if f.hidden:
    reveal(g,f,a.zh,y)
   else:pieces(g,f,y)
  "ready":
   var n=f.index()-1
   subtitle(g,f,box,"Ruby",f.row().cues[n].ask,"ask")
   response_line(g,f,f.response(n),y,right-edge-198,"listen")
   g.button(right-180,y,180,55,"Choose ending" if n==2 else "Next act",C+"next",g.GOLD)
  "end":
   subtitle(g,f,box,"Ruby",f.row().question)
   if f.hidden:reveal(g,f,"",y)
   else:finales(g,f,y)
  "done":
   var info=f.receipt
   var finale=f.row().endings[info.ending]
   subtitle(g,f,box,"Ruby",finale.reaction)
   response_line(g,f,finale.line,y,right-edge-285,"mine")
   stars(g,left,155,f.record(g).stars,17,15)
   var label="XP +%d   Bond +%d"%[info.xp,info.bond] if info.first else ("New ending" if info.new_ending else "Encore")+"   ★ +%d"%info.gained
   g.card(g.rect(g.view.x*.5-115,box.end.y-38,230,36),PLUM,12,0)
   g.txt(label,g.view.x*.5,box.end.y-20,17,g.GOLD,1,216)
   g.button(right-266,y,128,55,"Watch",C+"watch",LEAF)
   g.button(right-128,y,128,55,"Playbill",C+"next",g.GOLD)
  "watch":
   var line=f.dialogue[f.cursor]
   subtitle(g,f,box,line[0],line[1])
   playback(g,f,y)

func subtitle(g,f,box,who,pair,op="listen"):
 var turn=f.mode=="watch" and f.my_turn() and not f.revealed
 var en=g.language.display("Your turn") if turn else ("" if f.language=="audio" else pair[0])
 var cn=pair[1] if f.language=="cn" else ""
 var width=maxf(g.FONT.get_string_size(en,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x,g.FONT.get_string_size(cn,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)
 width=minf(width,box.size.x-158)
 var x=(g.view.x-width-124)*.5
 var y=box.position.y+6
 g.card(g.rect(x,y,width+124,54),Color(PLUM,.91),15,1)
 g.button(x+5,y+4,46,46,"",C+op,g.GOLD,"sound")
 g.txt(who,x+80,y+27,16,LEAF if who=="Dad" else APRICOT,1,48)
 if en!="":g.raw_txt(en,x+108,y+(16 if cn!="" else 27),20,PEARL,0,width)
 if cn!="":g.txt(cn,x+108,y+40,15,APRICOT,0,width)

func reveal(g,f,zh,y):
 var msg=zh if f.language=="cn" and zh!="" else "Try saying it first"
 g.txt(msg,g.margin+10,y+27,20,PEARL,0,g.view.x-g.margin*2-238)
 g.button(g.view.x-g.margin-208,y,208,55,"Show choices",C+"show",g.GOLD)

func pieces(g,f,y):
 var a=f.cue()
 var right=g.view.x-g.margin
 var parts=[]
 for pick in f.picks:parts.append(a.reply[pick])
 var line=" ".join(parts)
 if line=="":line=g.language.display(a.zh if f.language=="cn" else "Your turn, Daddy!")
 if f.error!="":line=g.language.display(f.error)+"   "+line
 var mid=g.view.x*.5
 var w=minf(g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+42,g.view.x-180)
 g.card(g.rect(mid-w*.5,y-46,w,38),APRICOT if f.error!="" else LEAF,13,1)
 g.raw_txt(line,mid,y-27,19,WINE,1,w-28)
 var step=(right-g.margin-288)/3.
 for j in 3:
  var value=f.tiles[j]
  var used=value in f.picks
  var color=SAND if used else (g.GOLD if f.hint and value==f.picks.size() else PEARL)
  var label="✓  "+str(f.picks.find(value)+1) if used else a.reply[value]
  g.button(g.margin+j*step,y,step-9,55,label,"" if used else C+"tile:"+str(value),color,"",18,true)
 g.button(right-288,y,76,55,"Undo",C+"undo",PEARL,"",16)
 g.button(right-203,y,76,55,"Hint",C+"hint",APRICOT,"",16)
 var complete=f.picks.size()==3
 g.button(right-118,y,118,55,"Say line" if complete else "%d / 3"%f.picks.size(),C+"submit" if complete else "",g.GOLD if complete else SAND)

func response_line(g,f,pair,y,w,op):
 var x=g.margin
 g.button(x,y,52,55,"",C+op,LEAF,"sound")
 g.txt("Dad",x+85,y+27,17,LEAF,1)
 if f.language=="audio":return
 g.raw_txt(pair[0],x+116,y+(15 if f.language=="cn" else 27),20,PEARL,0,w-116)
 if f.language=="cn":g.txt(pair[1],x+116,y+41,16,LEAF,0,w-116)

func finales(g,f,y):
 var w=(g.view.x-g.margin*2-12)*.5
 for j in 2:
  var x=g.margin+j*(w+12)
  var line=f.row().endings[j].line
  g.card(g.rect(x,y,w,56),LEAF if j==0 else APRICOT,14,1)
  g.hit(g.rect(x,y,w-60,56),C+"choose:"+str(j))
  g.raw_txt(line[0],x+12,y+(16 if f.language=="cn" else 28),18,WINE,0,w-76)
  if f.language=="cn":g.txt(line[1],x+12,y+41,15,g.INK,0,w-76)
  g.button(x+w-52,y+5,46,46,"",C+"hear:"+str(j),PEARL,"sound")

func playback(g,f,y):
 var right=g.view.x-g.margin
 var n=f.cursor
 var last=n+1==f.dialogue.size()
 var both=f.record(g).seen==3
 var step=(right-g.margin-320-(154 if both else 0))/3.
 for j in 3:
  g.button(g.margin+j*step,y,step-9,55,["Listen together","I'm Ruby","I'm Dad"][j],C+"role:"+str(j),g.GOLD if f.role==j else LEAF,"",17)
 if both:g.button(right-474,y,145,55,"Switch to ending "+["B","A"][f.ending],C+"switch",APRICOT,"",16)
 g.button(right-320,y,98,55,"Previous",C+"prev" if n>0 else "",PEARL if n>0 else SAND,"",16)
 g.button(right-213,y,106,55,"Pause" if f.playing else ("Replay" if last else ("Done" if f.my_turn() else "Play")),C+"pause",g.GOLD,"",17)
 g.button(right-98,y,98,55,"Next",C+"next" if not last else "",SAND if last else PEARL,"",16)
