extends RefCounted

const Menu=preload("res://scripts/features/cafe_items.gd")
const Lines=preload("res://scripts/features/cafe_path_lines.gd")
const TITLES=["Iced maple latte","Orange cold brew","Iced peach tea","Iced mint mocha"]
const NAMES=["Iced maple latte","Orange cold brew","Iced peach tea","Iced mint mocha"]
const BASES=[0,6,5,2]
const FLAVORS=[["Maple","Maple"],["Orange","Orange"],["Peach","Peach"],["Mint","Mint"]]
const ICE=[["Light ice","Light ice"],["Regular ice","Regular ice"],["Extra ice","Extra ice"]]
const BREW=[Color("be7441"),Color("64341f"),Color("d97c21"),Color("83442e")]
const SYRUP=[Color("cb5b20"),Color("ff9526"),Color("f47a7a"),Color("36ac83")]
const PAPER=[Color("ffebc8"),Color("fff2bf"),Color("ffe0da"),Color("d6f5e6")]
const PUMPS=[1,2,3,1]
const CUBES=[1,0,2,0]
var index:int
var base=-1
var flavor=-1
var pumps=2
var ice=1

func _init(i):index=i

func prompt(step):
 if step==0:
  var item=Menu.ITEMS[BASES[index]]
  return ["Let's try %s with %s syrup."%[item.en,FLAVORS[index][0].to_lower()],
          "Try %s with %s syrup."%[item.zh,FLAVORS[index][1]]]
 var line=Lines.CASES.lab[index]
 return [line.ask,line.cn]

func command(f,op):
 var n=int(op.right(1))
 if f.step==0:
  if op in ["base:0","base:1","base:2","base:3"]:base=n
  elif op in ["flavor:0","flavor:1","flavor:2","flavor:3"]:flavor=n
  elif op=="mix":
   if base<0 or flavor<0:
    f.warning="Pick a base and a syrup first."
    return 0
   if base!=index or flavor!=index:
    f.warning="Listen again to Mia's drink request." if base!=index else "Right base. Check the syrup."
    return -1
   return 1
  else:return 0
 elif f.step==2:
  if op in ["pump:1","pump:2","pump:3"]:pumps=n
  elif op in ["ice:0","ice:1","ice:2"]:ice=n
  elif op=="finish":
   if pumps!=PUMPS[index] or ice!=CUBES[index]:
    f.warning="Check the pump count." if pumps!=PUMPS[index] else "Right syrup. Adjust the ice."
    return -1
   return 1
  else:return 0
 f.warning=""
 return 0

# Draw the same sample on the bench, recipe card and receipt. All positions
# are relative to the centre of a 160-unit illustration.
static func _shape(g,o,k,points,color):
 var p=PackedVector2Array()
 for i in range(0,points.size(),2):p.append(o+Vector2(points[i],points[i+1])*k)
 g.ui.draw_colored_polygon(p,color)

static func cup(g,x,y,k,b,s,n,c):
 var o=g.origin+Vector2(x,y)
 var ink=Color("683f33")
 var drink=BREW[b] if b>=0 else Color("eedec8")
 var syrup=SYRUP[s] if s>=0 else drink
 var tint=drink.lerp(syrup,.07*n) if s>=0 else drink
 var white=Color("fffaf0")
 _shape(g,o,k,[-57,63,-37,56,37,56,57,63,41,70,-40,70],Color("89552d34"))
 g.ui.draw_line(o+Vector2(8,-11)*k,o+Vector2(29,-77)*k,ink,11*k,true)
 g.ui.draw_line(o+Vector2(8,-11)*k,o+Vector2(29,-77)*k,Color("56bca6"),7*k,true)
 _shape(g,o,k,[-49,-48,49,-48,37,64,32,68,-32,68,-37,64],ink)
 _shape(g,o,k,[-45,-45,45,-45,34,62,30,65,-30,65,-34,62],white)
 if b>=0:
  _shape(g,o,k,[-42,-36,42,-36,31,60,-31,60],tint)
  if b in [0,3]:
   _shape(g,o,k,[-38,-7,-15,-1,8,-9,38,-5,31,60,-31,60],tint.lerp(white,.52))
 if s>=0:
  var h=57-6*n
  _shape(g,o,k,[-32,h,32,h,31,60,-31,60],syrup)
 if b>=0:
  for i in 2+c*2:
   var p=o+[Vector2(-20,-23),Vector2(18,-19),Vector2(2,-28),Vector2(29,-30),Vector2(-31,-11),Vector2(1,-12)][i]*k
   _shape(g,p,k,[-9,-5,5,-9,9,5,-5,9],Color("ebffffaa"))
   g.ui.draw_line(p+Vector2(-7,-4)*k,p+Vector2(3,-7)*k,white,2*k,true)
 g.ui.draw_line(o+Vector2(-36,-24)*k,o+Vector2(-28,45)*k,Color("ffffff85"),3*k,true)
 g.ui.draw_circle(o+Vector2(0,21)*k,21*k,white,true,-1,true)
 _shape(g,o,k,[0,3,5,13,10,10,9,19,16,17,12,26,15,28,2,30,1,37,-1,37,-2,30,-15,28,-12,26,-16,17,-9,19,-10,10,-5,13],syrup)
 _shape(g,o,k,[-54,-40,-54,-49,-47,-57,47,-57,54,-49,54,-40],ink)
 _shape(g,o,k,[-51,-43,-51,-48,-45,-54,45,-54,51,-48,51,-43],white)
 g.ui.draw_line(o+Vector2(-49,-48)*k,o+Vector2(49,-48)*k,Color("ebc99f"),2*k,true)

static func sample(g,x,y,k,i):
 cup(g,x,y,k,i,i,PUMPS[i],CUBES[i])

func draw(g,f):
 var prep=f.step==0
 var request=prompt(f.step)
 g.card(g.rect(20,68,886,63),g.NAVY,15,1)
 g.card(g.rect(33,80,112,39),g.GOLD,11,0)
 g.txt("Test a drink" if prep else "Fine-tune",89,99,17,g.INK,1)
 g.txt(request[0],163,87 if f.cn else 99,21,g.WHITE,0,717)
 if f.cn:g.txt(request[1],163,114,16,g.MINT,0,717)
 g.card(g.rect(20,144,266,226),PAPER[flavor] if flavor>=0 else g.CREAM,18,2)
 cup(g,153,245,1.11,base,flavor,pumps,ice)
 var name="Ready to try"
 if prep:
  if base>=0:name=Menu.ITEMS[BASES[base]].zh
  if flavor>=0:name=FLAVORS[flavor][1]+" syrup"+("  +  "+name if base>=0 else "")
 else:name="%d pumps    ·    %s"%[pumps,ICE[ice][1]]
 g.txt(name,153,343,17,g.INK,1,248)
 if prep:_ingredients(g,f)
 else:_adjust(g,f)
 var instruction="Choose a base and syrup for Mia's taste test." if prep else "Adjust pumps and ice to match Mia's feedback."
 g.txt(f.warning if f.warning!="" else instruction,28,413,17,g.CORAL if f.warning!="" else g.SLATE,0,534)
 g.button(590,385,316,60,"Taste test" if prep else "Save recipe",f.CMD+"task:"+("mix" if prep else "finish"),g.TEAL,"cup",18)

func _ingredients(g,f):
 for i in 4:
  var x=300+i*153
  var box=g.rect(x,144,146,123)
  g.card(box,g.MINT if i==base else g.PAPER,14,1,g.TEAL if i==base else null,2)
  Menu.draw(g,BASES[i],x+31,149,84,84)
  var item=Menu.ITEMS[BASES[i]]
  g.txt(item.zh if f.cn else item.en,x+73,247,17,g.INK,1,132)
  g.hit(box,f.CMD+"task:base:"+str(i))
  # Deliberately offset the flavour row to make the pairing a listening task.
  var j=(i+2)%4
  box=g.rect(x,279,146,91)
  g.card(box,g.MINT if j==flavor else g.PAPER,14,1,g.TEAL if j==flavor else null,2)
  var o=g.origin+Vector2(x+73,306)
  _shape(g,o,1,[-9,-14,9,-14,9,-7,15,-2,15,17,-15,17,-15,-2,-9,-7],SYRUP[j])
  g.ui.draw_rect(Rect2(o+Vector2(-10,-17),Vector2(20,6)),g.INK)
  g.ui.draw_rect(Rect2(o+Vector2(-12,2),Vector2(24,8)),g.CREAM)
  g.txt(FLAVORS[j][1]+" syrup" if f.cn else FLAVORS[j][0]+" syrup",x+73,349,16,g.INK,1,133)
  g.hit(box,f.CMD+"task:flavor:"+str(j))

func _adjust(g,f):
 for row in 2:
  var y=144+row*116
  g.txt("Syrup" if row==0 else "Ice",307,y+14,17,g.INK)
  for i in 3:
   var x=301+i*204
   var chosen=(i+1==pumps) if row==0 else (i==ice)
   var box=g.rect(x,y+35,196,73)
   g.card(box,g.MINT if chosen else g.PAPER,13,1,g.TEAL if chosen else null,2)
   var label=ICE[i][1 if f.cn else 0]
   if row==0:label="Pumps %d"%(i+1) if f.cn else ["1 pump","2 pumps","3 pumps"][i]
   for j in i+1:
    var p=g.origin+Vector2(x+98+(j-i*.5)*19,y+55)
    if row==0:g.ui.draw_circle(p,6.,SYRUP[flavor],true,-1.,true)
    else:g.ui.draw_rect(Rect2(p-Vector2(6,6),Vector2(12,12)),Color("62bbcf"))
   g.txt(label,x+98,y+86,18,g.INK,1)
   g.hit(box,f.CMD+"task:"+("pump:"+str(i+1) if row==0 else "ice:"+str(i)))
