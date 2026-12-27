extends RefCounted
const C="screen/delivery/"
const Book=preload("res://scripts/features/delivery_book.gd")
const ARTS=preload("res://scripts/features/parcel_art.gd")
const PEACH=Color("ffd5bc")
var art=ARTS.new()

func draw(g,f):
 var name={"board":"Bay Delivery","album":"Stamp book","reply":"Reply","done":"Delivered","memory":"Stamp phrases"}[f.mode]
 if f.mode in ["reply","done"] and f.practice:name+="    ·    Review"
 elif f.mode=="board" and f.id!="":name+="    ·    "+f.row().title
 g.panel(926,466,name,"parcel")
 match f.mode:
  "board":
   g.button(638,12,205,46,"Stamps   %d / %d"%[f.book.records(g.sim).size(),f.book.rows.size()],C+"album",g.MINT,"book",17)
   g.txt("Today   %d / %d"%[f.book.count(g.sim),Book.LIMIT],612,34,17,g.TEAL,2,180)
   if f.id=="":
    rest(g,f)
    return
   picture(g,f)
   board(g,f)
  "reply":
   picture(g,f)
   g.button(596,12,126,46,"Show text" if f.audio_only else "Audio only",C+"audio",g.PAPER,"",16)
   translate(g,f)
   reply(g,f)
  "done":
   picture(g,f)
   translate(g,f)
   done(g,f)
  "album":album(g,f)
  "memory":
   translate(g,f)
   memory(g,f)

func translate(g,f):
 g.button(735,12,108,46,"Hints "+("on" if f.cn and not f.audio_only else "off"),C+"cn",g.MINT,"",16)

func person(g,f):return g.Life.PEOPLE[int(f.row().who)]
func place(g,f):return g.Life.ZH[g.Life.KEY.find(f.row().place)]
func picture(g,f):
 g.card(g.rect(18,70,350,377),g.PAPER,17,2)
 f.stage.draw(g,25,77,336,323)
 g.txt(person(g,f)+"    ·    "+place(g,f),193,424,18,g.INK,1,320)

func sentence(g,line,x,y,w,size,color):
 if g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=w:
  g.raw_txt(line,x,y,size,color,0,w)
  return
 var cut=0
 for i in line.length():
  if line[i]==" " and abs(line.length()/2-i)<abs(line.length()/2-cut):cut=i
 if cut==0:g.raw_txt(line,x,y,size,color,0,w)
 else:
  g.raw_txt(line.left(cut),x,y-12,size,color,0,w)
  g.raw_txt(line.substr(cut+1),x,y+12,size,color,0,w)
func bubble(g,f,pair,y,h,op="listen",mine=false):
 g.card(g.rect(383,y,524,h),g.PAPER if mine else g.NAVY,16,2)
 var translate_it=f.cn and not f.audio_only
 if f.audio_only:g.txt("Tap the speaker to replay.",402,y+h*.5,19,g.MINT)
 else:
  sentence(g,pair[0],402,y+h*.5-(16 if translate_it else 0),425,19,g.INK if mine else g.WHITE)
  if translate_it:g.txt(pair[1],402,y+h-20,16,g.SLATE if mine else g.MINT,0,425)
 g.button(840,y+h*.5-24,50,48,"",C+op,g.MINT if mine else g.GOLD,"sound")

func board(g,f):
 var p=f.book.pending(g.sim)
 var plan=f.plan
 var local=g.room==Book.Ledger.PLACE
 bubble(g,f,f.row().line,70,109)
 g.card(g.rect(383,190,524,142),g.PAPER,16,2)
 var text=""
 var go=""
 var disabled=false
 if not plan.is_empty():
  var why=f.book.reason(g.sim,plan)
  g.txt("Shop stock",403,216,19,g.TEAL)
  g.txt("Cash  $%d"%g.s.cash,885,216,17,g.INK,2,208)
  g.txt("Restock $%d     Goods $%d     Fee +$%d"%[plan.spent,plan.price,Book.FEE],403,258,19,g.INK,0,472)
  g.txt("Packing uses stock and restock fees, 20 min and 3 energy.",403,303,16,g.SLATE,0,485)
  disabled=local and why!=""
  text=why if disabled else "Kids pack, parents reply. Perfect orders earn a $3 tip."
  go=("Resume packing" if not p.is_empty() else "Accept & pack") if local else "Pick up at Seaside Station"
  if local and plan.spent>0:go+="    ·    Restock $%d"%plan.spent
  if disabled:go="Can't pack yet"
 else:
  var arrival=g.venues.key_at(g.room)==f.row().place
  var delivered=p.phase=="reply"
  g.pic("parcel",430,260,64)
  g.txt("Bag in place" if delivered else "Packed and ready!",481,220,20,g.TEAL)
  g.txt("Seaside Station    →    "+place(g,f),481,260,18,g.INK)
  g.txt("Restocked for $%d    ·    Resume any day"%p.spent,481,301,16,g.SLATE)
  text="Reply to finish the delivery." if delivered else "Listen on arrival and place the bag as directed."
  go=("Resume chat" if delivered else "Place bag") if arrival else "Deliver to "+place(g,f)
 g.txt(text,645,357,17,g.CORAL if disabled else g.TEAL,1,519)
 g.button(383,387,106,60,"Text" if f.audio_only else "Audio",C+"audio",g.PAPER,"",17)
 g.button(497,387,95,60,"Hints "+("on" if f.cn and not f.audio_only else "off"),C+"cn",g.PAPER,"",16)
 g.button(600,387,307,60,go,"" if disabled else C+"go",g.PALE if disabled else g.GOLD,"parcel" if local and not plan.is_empty() else "compass",18)

func rest(g,f):
 g.card(g.rect(20,72,886,373),g.PAPER,18,2)
 art.stamp(g,56,139,331,224,"station",true)
 g.txt("All deliveries done!",434,143,24,g.INK)
 g.txt("Sleep and return tomorrow for new orders.",434,204,18,g.SLATE)
 g.txt("Open the stamp book for free practice.",434,248,17,g.TEAL,0,446)
 g.button(434,312,422,68,"Open stamp book",C+"album",g.GOLD,"book",20)

func reply(g,f):
 var r=f.row()
 bubble(g,f,r.ask,70,102)
 g.txt(r.zh if f.cn and not f.audio_only else "Listen and try answering aloud.",387,194,17,g.TEAL,0,510)
 if f.hidden:
  g.card(g.rect(383,218,524,142),g.PAPER,17,2)
  g.txt("Say it yourself",645,266,24,g.INK,1)
  g.txt("Then ask your child to find the phrases.",645,319,17,g.SLATE,1)
  g.button(383,389,524,58,"Show phrases",C+"show",g.GOLD,"book")
  return
 var text=[]
 for n in f.chosen:text.append(r.say[n])
 var line=" ".join(text)
 if line=="":line=g.language.display("Pick the first phrase. " if f.wrong else "Tap phrases to build a reply.")
 elif f.wrong:line+=g.language.display("   …   Try another way.")
 g.card(g.rect(383,215,524,51),PEACH if f.wrong else g.PAPER,14,2)
 g.raw_txt(line,645,240,18,g.INK,1,492)
 for j in f.pieces.size():
  var idx=f.pieces[j]
  var used=idx in f.chosen
  var x=383+(j%2)*267
  var y=276+(j/2)*55
  var width=524 if j==2 and f.pieces.size()==3 else 257
  var bg=g.PALE if used else (g.GOLD if f.hint and idx==f.chosen.size() else g.MINT)
  g.button(x,y,width,47,("✓ "+str(f.chosen.find(idx)+1)) if used else r.say[idx],"" if used else C+"tile:"+str(idx),bg,"",17,true)
 g.button(383,393,106,54,"Undo",C+"undo",g.PAPER)
 g.button(499,393,106,54,"Hint",C+"hint",g.PAPER)
 var full=f.chosen.size()==f.pieces.size()
 g.button(615,393,292,54,"Say reply" if full else "%d phrases left"%(f.pieces.size()-f.chosen.size()),C+"submit" if full else "",g.GOLD if full else g.PALE)

func done(g,f):
 var b=f.receipt
 var r=f.row()
 g.txt("Free review" if f.practice else "Cash  $%d"%g.s.cash,703,34,18,g.TEAL,2,197)
 bubble(g,f,[" ".join(r.say),r.zh],70,96,"mine",true)
 bubble(g,f,r.thanks,175,96)
 art.stamp(g,384,282,140,95,r.place,true)
 var title="Stamp earned" if b.get("first",false) else "Delivered again"
 if f.practice:
  title="Mastered" if b.clean else "Try again"
  g.txt("Practice costs no stock, money or energy.",540,346,17,g.TEAL,0,355)
 else:
  g.txt("Goods $%d    Fee $%d    Tip $%d"%[b.price,b.fee,b.tip],540,332,17,g.INK,0,358)
  g.txt("XP +10    Ruby bond +1    Guest bond +2" if b.clean else "Saved to stamps. Practice free anytime.",540,362,16,g.TEAL,0,358)
 g.txt(title+"    ·    "+r.title,540,298,19,g.INK,0,358)
 g.button(383,389,215,58,"Stamp book",C+"album",g.MINT,"book")
 g.button(609,389,298,58,"Back to stamps" if f.practice else ("Finish" if f.book.count(g.sim)==Book.LIMIT else "Next order"),C+"next",g.GOLD,"parcel")

func album(g,f):
 var records=f.book.records(g.sim)
 var retry=0
 for key in records:
  if records[key].retry:retry+=1
 g.txt("Collected  %d / %d"%[records.size(),f.book.rows.size()],580,34,18,g.TEAL,2,211)
 g.button(610,12,232,46,"All stamps" if f.filter else "Practice   %d"%retry,C+"filter",g.MINT,"book",17)
 if f.keys.is_empty():
  g.txt("No deliveries need practice.",463,242,21,g.INK,1)
  return
 for j in mini(10,f.keys.size()-f.page_index*10):
  var key=f.keys[f.page_index*10+j]
  var r=f.book.rows[key]
  var owned=records.has(key)
  var x=18+j%5*180
  var y=69+j/5*160
  g.card(g.rect(x,y,169,150),g.PAPER if owned else g.PALE,14,2)
  art.stamp(g,x+10,y+6,149,102,r.place,owned)
  if owned:
   g.hit(g.rect(x,y,169,150),C+"view:"+key)
   if records[key].retry:
    g.card(g.rect(x+111,y+6,53,26),g.CORAL,13,1)
    g.txt("Review",x+137,y+19,14,g.WHITE,1)
  g.txt(r.title if owned else g.Life.ZH[g.Life.KEY.find(r.place)],x+85,y+128,16,g.INK if owned else g.SLATE,1,143)
 g.button(19,398,151,49,"Prev",C+"prev" if f.pages()>1 else "",g.PAPER)
 g.txt("Unlock stamps for replay and practice    ·    %d / %d"%[f.page_index+1,f.pages()],463,422,17,g.SLATE,1,509)
 g.button(756,398,151,49,"Next",C+"next" if f.pages()>1 else "",g.PAPER)

func memory(g,f):
 var r=f.row()
 var record=f.book.records(g.sim)[f.id]
 g.card(g.rect(19,70,301,377),g.PAPER,18,2)
 art.stamp(g,34,83,270,183,r.place,true)
 g.txt(r.title,169,291,21,g.INK,1)
 g.txt(person(g,f)+"   ·   "+place(g,f),169,326,17,g.TEAL,1,278)
 g.txt("Delivered %d times   ·   Practiced %d times"%[record.visits,record.reviews],169,358,16,g.SLATE,1,278)
 g.button(32,384,275,51,"Free practice",C+"again",g.GOLD,"parcel")
 var items=[r.line,r.drop,r.ask,[" ".join(r.say),r.zh],r.thanks]
 for i in items.size():
  var y=70+i*77
  var mine=i==3
  var pair=items[i]
  g.card(g.rect(334,y,573,69),g.MINT if mine else g.PAPER,13,2)
  g.raw_txt(pair[0],348,y+(20 if f.cn else 34),17,g.INK,0,487)
  if f.cn:g.txt(pair[1],348,y+47,15,g.SLATE,0,487)
  g.button(843,y+9,51,50,"",C+["listen","drop","ask","mine","thanks"][i],g.PAPER if mine else g.MINT,"sound")
