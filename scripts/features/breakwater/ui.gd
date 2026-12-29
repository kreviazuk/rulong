extends RefCounted

const Story=preload("res://scripts/features/breakwater/story.gd")
const WIDTH=554
const HEIGHT=444
const C="screen/breakwater/"
const PAPER=Color("fff9e9")
const SEA=Color("12424a")
const STAMP=Color("b6432b")
const PLACE=[["Maple Café","枫叶咖啡馆"],["Post office","邮局"],["South Pier","南港栈桥"],["Maple Café","枫叶咖啡馆"]]

static func _rows(g,text,size,width,zh):
 var words=Array(text.split("" if zh else " "))
 var row=""
 var result=[]
 for word in words:
  var add=word if zh or row=="" else " "+word
  if row!="" and g.FONT.get_string_size(row+add,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
   result.append(row)
   row=word
  else:row+=add
 if row!="":result.append(row)
 return result

static func _speech(g,b):
 var en=b.lines[0]
 var zh=b.lines[1]
 var y=157.-(en.size()*26+zh.size()*21+(6 if zh else 0))*.5
 for row in en:
  g.raw_txt(row,38,y+13,20,g.WHITE,0,478)
  y+=26
 for row in zh:
  g.raw_txt(row,38,y+16,16,g.MINT,0,478)
  y+=21

static func _option(g,b,index,option):
 var top=259+index*84
 var box=g.rect(19,top,516,75)
 g.card(box,g.PAPER,15,2,Color("dfd6ba"))
 var circle=box.position+Vector2(30,37)
 g.ui.draw_circle(circle,17,g.MINT,true,-1,true)
 g.raw_txt("AB"[index],49,top+37,18,g.TEAL,1)
 g.raw_txt(option[0],80,top+(24 if b.hints else 37),19,g.INK,0,437)
 if b.hints:g.raw_txt(option[1],80,top+51,16,g.SLATE,0,437)
 g.hit(box,C+"choose:"+str(index))

static func _evidence(g,title,sub,seal):
 # The stamped strip carries the lead across locations, including after a reload.
 g.card(g.rect(19,259,516,93),Color("ffedc4"),13,1,Color("ebd6a9"))
 var hub=g.origin+Vector2(69,305)
 for radius in [27,22]:g.ui.draw_arc(hub,radius,0,TAU,48,STAMP,1.5,true)
 for j in [-1,1]:
  var pos=hub+Vector2(0,15*j)
  g.ui.draw_line(pos-Vector2(8,0),pos+Vector2(8,0),STAMP,1.5,true)
 g.raw_txt(seal,69,305,14,STAMP,1,37)
 g.raw_txt(title,116,288,21,g.INK,0,397)
 g.raw_txt(sub,116,322,16,g.SLATE,0,397)

static func draw(g,b):
 var f=g.venues.coast
 var zh=int(g.language.chinese)
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 g.origin=Vector2(g.view.x-WIDTH-g.margin-8,(g.view.y-HEIGHT)*.5).round()
 if b.mode=="memory":g.origin=((g.view-Vector2(WIDTH,HEIGHT))*.5).round()
 g.card(g.rect(0,0,WIDTH,HEIGHT),PAPER,24,7,g.PAPER,2)
 var place=PLACE[b.scene][zh]
 if b.mode=="memory":place=PLACE[2][zh]
 g.raw_txt(b.title(g)+"   /   "+place,23,23,15,g.TEAL,0,306)
 var name=b.NAMES[b.scene][zh]
 if b.mode=="ending":name=["The verdict","夜市的结果"][zh]
 elif b.mode=="memory":name=["Market journal","夜市手记"][zh]
 g.raw_txt(name,23,53,24,SEA,0,303)
 g.button(342,15,52,46,"",C+"listen",g.GOLD,"sound")
 g.button(404,15,80,46,"EN" if b.hints else "中文",C+"hints",g.MINT,"",16,true)
 g.close_btn(495,17,C+"back")
 g.card(g.rect(19,79,516,156),SEA,17,1)
 _speech(g,b)
 if b.mode=="talk":
  var evidence=Story.evidence(g.s)[zh] if b.scene>0 else ["A threat to Mia's stall","米娅的摊位遇到麻烦"][zh]
  g.raw_txt("%d / 3    ·    "%(b.scene+1)+evidence,23,247,14,g.TEAL,0,508)
  var choices=Story.options(g.s)
  for i in choices.size():_option(g,b,i,choices[i])
  return
 if b.mode=="answer":
  var next=b.label(g) if b.scene<2 else ["The night market has a new lease.","夜市有了新租约。"][zh]
  _evidence(g,Story.evidence(g.s)[zh],next,"%02d"%(b.scene+1))
  g.button(19,366,173,56,["Back to street","回到街道"][zh],C+"back",g.PALE,"",17,true)
  var label=[["Walk to the post office","步行前往邮局"],["Walk to South Pier","步行前往南港栈桥"],["See the outcome","查看夜市结局"]][b.scene][zh]
  g.button(203,366,332,56,label,C+("ending" if b.scene==2 else "route"),g.TEAL,"stories" if b.scene==2 else "compass",18,true)
  return
 var label=Story.market_title(g.s,zh==1)
 var note=["Night market bonus   +$%d per order","夜市每单多收 $%d"][zh]%Story.market_bonus(g.s)
 var action=["Back to street","回到街道"][zh]
 var op="back"
 if b.mode=="ending":
  label+="   ·   +%d XP"%Story.XP
  note+=["   ·   Café tomorrow","   ·   明天去咖啡馆找米娅"][zh]
 elif b.mode=="visit":
  action=["Accept Mia's coffee","收下米娅的咖啡"][zh]
  op="visit"
 elif b.mode=="thanks":
  note=["Coffee +1   ·   Mia +%d","咖啡 +1   ·   米娅好感 +%d"][zh]%b.gained
 elif not Story.revisited(g.s):
  note+=["   ·   Café tomorrow","   ·   明天去咖啡馆找米娅"][zh]
 _evidence(g,label,note,"BAY")
 g.button(19,366,516,56,action,C+op,g.TEAL,"cup" if op=="visit" else "",18,true)
