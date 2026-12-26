extends RefCounted

const Book=preload("res://scripts/features/dive_book.gd")
const Stage=preload("res://scripts/features/dive_stage.gd")
const C="screen/dive/"
const SEA=Color("0e4255")
const JADE=Color("116954")
const RUST=Color("a33c2a")
const PASTEL=[Color("c8eef0"),Color("d0eed8"),Color("d8def9")]
const DEEP=[Color("10536b"),Color("145b52"),Color("293e70")]

static func base(g,title,icon=""):
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),SEA)
 g.panel(952,466,title,icon,"back",false)

static func album(g,f):
 var n=Book.count(g.s)
 var done=Book.claimed(g.s)
 base(g,"Marine Guide    %d / 9"%n,"book")
 if done:g.button(673,12,195,46,"Brass Compass",C+"relic",g.GOLD,"compass",18)
 else:g.txt("Nine photos! Open the chest at Shipwreck Bay." if n==9 else "Photograph all nine creatures to open the chest.",870,34,17,g.TEAL,2,534)
 for zone in 3:
  g.txt(Book.ZONES[zone][1],169+zone*307,82,18,DEEP[zone],1,283)
 for id in Book.ROWS.size():
  var area=id/3
  var at=Stage.album_center(id)+Vector2(20,102)
  var box=g.rect(at.x-52,at.y-44,298,88)
  var date=Book.date(g.s,id)
  g.card(box,PASTEL[area] if date else Color("e9efe9"),15,2)
  g.ui.draw_circle(g.origin+at,36,Color("ffffff72"),true,-1,true)
  if date:
   g.txt(Book.ROWS[id][0],at.x+52,at.y-15,21,DEEP[area],0,180)
   g.txt("%s   ·   Day %d"%["Photo %02d"%(id+1),date],at.x+52,at.y+16,16,g.SLATE,0,180)
   g.hit(box,C+"card:"+str(id))
  else:
   g.txt("?",at.x,at.y,28,g.SLATE,1)
   g.txt("Unknown   /   0%d"%(id+1),at.x+54,at.y,17,g.SLATE)
 if f.stage.viewport:
  g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(g.origin+Vector2(20,102),Stage.SHELF),false)
 var label="Resume dive" if f.zone>=0 else ("Go snorkeling" if f.here(g) else "Go to White Beach")
 g.txt("Tap a photo to hear about your discovery." if n else "Snorkel at White Beach. Follow the clues. Each new photo takes 5 min.",23,417,17,g.SLATE,0,592)
 g.button(643,390,289,56,label,C+"go",g.GOLD,"compass")

static func frame_marks(g,at,size,tone):
 for x in [-1,1]:
  for y in [-1,1]:
   var p=g.origin+at+size*Vector2(x,y)
   var corner=PackedVector2Array([p-Vector2(x*15,0),p,p-Vector2(0,y*15)])
   g.ui.draw_polyline(corner,Color("12354594"),6,true)
   g.ui.draw_polyline(corner,tone,3,true)

static func viewfinder(g,f):
 var box=g.rect(20,74,558,372)
 g.card(box.grow(5),SEA,8,2)
 if f.mode=="relic":
  compass(g)
  return
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),box,false)
 if f.mode!="swim":
  if f.flash>0.:g.ui.draw_rect(box,Color(1.,1.,1.,f.flash*3.))
  return
 f.water=box
 for id in f.stage.actors:
  var at=Vector2(20,74)+f.stage.pixel(id)
  g.hit(g.rect(at.x-65,at.y-55,130,110),C+"look:"+str(id))
  if id==f.selected:
   frame_marks(g,at,Vector2(68,57),g.GOLD if id==f.target else Color("ffa98a"))
 if f.zone==2 and not f.practice:
  var p=Vector2(20,74)+f.stage.pixel(-1)
  g.hit(g.rect(p.x-48,p.y-39,96,78),C+"chest")
  if f.target<0 and Book.count(g.s)==9 and not Book.claimed(g.s):
   frame_marks(g,p,Vector2(48,39)+Vector2.ONE*sin(f.stage.elapsed*4.)*3.,g.GOLD)

static func compass(g):
 var mid=g.origin+Vector2(299,256)
 var gold=Color("e8ac50")
 var dark=Color("10323f")
 g.ui.draw_circle(mid+Vector2.UP*127,22,gold,false,8,true)
 for ring in [[126,dark],[122,gold],[115,g.CREAM],[110,gold],[106,SEA],[82,dark]]:
  g.ui.draw_circle(mid,ring[0],ring[1],true,-1,true)
 for i in 48:
  var ray=Vector2.from_angle(TAU*i/48.)
  g.ui.draw_line(mid+ray*84,mid+ray*(99 if i%3==0 else 91),gold,2,true)
 for i in 8:
  var v=Vector2.UP.rotated(i*PI/4.)
  var tip=mid+v*(58 if i%2==0 else 44)
  for side in [-1,1]:
   g.ui.draw_colored_polygon(PackedVector2Array([mid,tip,mid+v.orthogonal()*side*11]),g.CREAM if side>0 else gold)
  if i%2==0:
   var at=mid-g.origin+v*70
   g.txt(["N","E","S","W"][i/2],at.x,at.y,16,g.CREAM,1)
 var needle=Vector2.UP.rotated(.39+.08*sin(g.time*1.9))
 for side in [-1,1]:
  g.ui.draw_colored_polygon(PackedVector2Array([mid+needle*side*88,mid+needle.orthogonal()*10,mid-needle.orthogonal()*10]),g.CORAL if side==1 else g.WHITE)
 g.ui.draw_circle(mid,11,gold,true,-1,true)
 g.ui.draw_circle(mid,6,dark,true,-1,true)
 g.txt("MAPLE BAY",299,417,17,g.GOLD,1)

static func speech(g,f):
 var pair=f.listen_line(g)
 var listening=f.practice and f.mode=="swim"
 g.card(g.rect(596,140,336,174),g.PAPER,16,2)
 var en=pair[0]
 var y=198 if f.translated else 212
 if listening and not f.translated:
  g.txt("Listen and find it",764,212,21,SEA,1,305)
 elif g.FONT.get_string_size(en,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>303:
  var mid=en.length()/2
  var a=en.rfind(" ",mid)
  var b=en.find(" ",mid)
  var split=a if b<0 or mid-a<b-mid else b
  g.txt(en.left(split),764,y-15,21,SEA,1,305)
  g.txt(en.substr(split+1),764,y+15,21,SEA,1,305)
 else:g.txt(en,764,y,21,SEA,1,305)
 if f.translated:g.txt(pair[1],764,244,16,JADE,1,309)
 g.button(620,260,132,44,"Listen",C+"listen",g.MINT,"sound",17)
 var toggle="Hide hints" if f.translated else "Show hints"
 if listening:toggle="Hide clue" if f.translated else "Show clue"
 g.button(764,260,145,44,toggle,C+"translate",g.PALE,"",17)

static func scene(g,f):
 var album_card=f.mode in ["memory","relic"]
 var treasure=f.mode in ["treasure","relic"]
 var swim=f.mode=="swim"
 var area=f.zone if swim else (2 if treasure else f.selected/3)
 var title="Beach Snorkeling" if swim else ("Sunken Treasure" if treasure else "Marine Guide")
 base(g,title)
 if swim:
  for i in 3:
   g.button(180+i*132,12,123,46,Book.ZONES[i][1],C+"zone:"+str(i),g.TEAL if i==area else PASTEL[i],"",18)
 else:
  g.txt(" /    "+Book.ZONES[area][1],206,35,19,DEEP[area])
 if not album_card:
  g.txt(g.sim.time_label(),614,35,17,g.SLATE,0,70)
  g.button(688,12,178,46,"Guide  %d / 9"%Book.count(g.s),C+"album",g.PAPER,"book",18)
 viewfinder(g,f)
 g.card(g.rect(596,70,336,60),DEEP[area],16,2)
 speech(g,f)
 if swim:
  g.txt(Book.ZONES[area][0],614,100,22,g.WHITE,0,214)
  for i in 3:
   var dot=g.origin+Vector2(852+i*26,100)
   var found=Book.found(g.s,area*3+i)
   g.ui.draw_circle(dot,7,g.GOLD if found else g.WHITE,found,-1 if found else 2,true)
  survey(g,f)
  return
 var label=["Brass compass","Brass Compass"] if treasure else Book.ROWS[f.selected]
 g.txt(label[0],614,100,22,g.WHITE,0,208)
 g.txt("No. %02d"%(f.selected+1) if not treasure else "Relic",915,100,18,g.GOLD,2,88)
 var day=g.s.extensions.dive.compass if treasure else Book.date(g.s,f.selected)
 var line="Note from the chest   ·   Day %d"%day if treasure else "Day %d   ·   Saved to guide"%day
 g.txt(line,764,348,18,JADE,1,330)
 if album_card:g.button(596,385,336,60,"Back to guide",C+"back",g.MINT,"book")
 elif treasure:g.button(596,385,336,60,"Guide & compass",C+"album",g.GOLD,"book")
 elif f.practice:g.button(596,385,336,60,"Next question",C+"quiz",g.GOLD,"sound")
 else:g.button(596,385,336,60,next_label(g,f),C+"next",g.GOLD)

static func next_label(g,f):
 var next=f.next_zone(g.s)
 if next!=f.zone:return "Swim to "+Book.ZONES[next][1]
 if Book.count(g.s)==9 and not Book.claimed(g.s):return "Find the chest"
 return "Keep exploring"

static func survey(g,f):
 var ready=f.target>=0 and f.selected==f.target
 var hint="Read or hear the clue, then tap a creature."
 if f.practice:hint="Listen and play   ·   Tap a dive site to exit."
 var tint=g.SLATE
 if ready:
  hint="In focus!   ·   Photo takes %d min"%Book.MINUTES
  tint=JADE
  if Book.too_late(g.s):
   hint="Nearly midnight. Take more photos tomorrow."
   tint=RUST
 elif f.target<0:hint="All three creatures captured here."
 elif f.selected>=0:
  hint=Book.ROWS[f.selected][0]+"   ·   Check the clue"
  tint=RUST
 if f.message!="":
  hint=f.message
  tint=RUST
 g.txt(hint,764,349,17,tint,1,333)
 if ready and not Book.too_late(g.s):g.button(596,385,336,60,"Take photo",C+"snap",g.GOLD)
 elif f.target<0 and f.next_zone(g.s)!=f.zone:
  g.button(596,385,336,60,next_label(g,f),C+"next",g.GOLD)
 elif f.target<0 and Book.claimed(g.s):
  g.button(596,385,336,60,"Listening game",C+"quiz",g.MINT,"sound")
 elif f.target<0:g.button(596,385,336,60,"Open the chest",C+"chest",g.GOLD)
 else:
  g.card(g.rect(596,385,336,60),PASTEL[f.zone],16,0)
  g.txt("←    Swipe to switch dive sites    →",764,415,17,SEA,1)
