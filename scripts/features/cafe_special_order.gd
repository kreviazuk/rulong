extends RefCounted

const Special=preload("res://scripts/features/cafe_special_book.gd")
const Lines=preload("res://scripts/features/cafe_special_lines.gd")
const Lab=Special.Lab
const Menu=preload("res://scripts/features/cafe_items.gd")
var index:int
var pumps=0
var ice=-1

func _init(i):index=i

func choose(f,op):
 match op:
  "pump:1","pump:2","pump:3":pumps=int(op.right(1))
  "ice:0","ice:1","ice:2":ice=int(op.right(1))
  "item:3","item:4","item:5":f.tray[1]=f.goods[int(op.right(1))]
  _:return
 if pumps>0 and ice>=0:f.tray[0]=Lab.BASES[index]
 f.warning=""

func check_tray(f):
 if pumps==0 or ice<0 or f.tray[1]<0:
  f.warning="Choose pumps, ice and a snack."
  return false
 if pumps!=Lab.PUMPS[index] or ice!=Lab.CUBES[index]:
  f.issue="both" if f.issue in ["reply","both"] else "tray"
  f.warning="Check the syrup pumps." if pumps!=Lab.PUMPS[index] else "Right syrup. Check ice."
  return false
 return true

# The journal can outlive today's listing, but a later ordinary reception
# supersedes this order. Keep the original menu's item IDs unchanged.
static func journal_index(s,skill):
 var last=Special.last(s)
 if skill!=0 or last.is_empty() or Special.Coach.read(s).get("shifts")!=last.shift:return -1
 return int(last.index)

static func settle(sim,pay,tickets,trained):
 Special.Coach.finish(sim,pay,tickets,trained)
 var first=tickets[0]
 if not Special.finish(sim,pay,first.special,first.guest,first.issue):return
 pay.special={"index":first.special,"fresh":false}
 if first.issue=="":
  var pair=Lines.feedback(first.special,"")
  pay.special.fresh=Special.Learning.lock_in(sim,"cafe-special-"+str(first.special),pair[0],pair[1])
 sim.event("I served today's special at Maple Café.")

static func draw_drink(g,ticket,x,y,k):
 if ticket.has("special"):Lab.sample(g,x,y,k/164.,ticket.special)
 else:Menu.draw(g,ticket.goal[0],x-k/2.,y-k/2.,k,k)

func preview(g,f,x,y):
 Lab.cup(g,x,y,.50,index,index,pumps,ice)
 var text=Lab.TITLES[index] if f.cn else Lab.NAMES[index]
 if f.step=="tray":
  var n=str(pumps) if pumps>0 else "?"
  var hint=Lab.ICE[ice][1 if f.cn else 0] if ice>=0 else "?"
  text=(n+" pumps" if f.cn else n+(" pump" if pumps==1 else " pumps"))+" · "+hint
 g.txt(text,x,y+52,15,f.BROWN,1,133)

func draw(g,f):
 var qty=Lab.PUMPS[index]
 var cubes=Lab.CUBES[index]
 var label=Lab.TITLES[index] if f.cn else Lab.NAMES[index]
 var recipe=("%d pumps    ·    %s"%[qty,Lab.ICE[cubes][1]]) if f.cn else ("%d %s    ·    %s"%[qty,"pump" if qty==1 else "pumps",Lab.ICE[cubes][0]])
 g.card(g.rect(354,68,550,51),Lab.PAPER[index],11,1)
 g.txt(label,371,94,18,g.INK,0,229)
 g.txt(recipe,886,94,17,f.BROWN,2,262)
 for i in 3:
  var x=354+i*185
  var syrup="Pumps %d"%(i+1) if f.cn else ["1 pump","2 pumps","3 pumps"][i]
  g.button(x,129,179,50,syrup,f.CMD+"pump:"+str(i+1),g.MINT if pumps==i+1 else g.PAPER,"",17)
  g.button(x,189,179,50,Lab.ICE[i][1 if f.cn else 0],f.CMD+"ice:"+str(i),g.MINT if ice==i else g.PAPER,"",17)
  var item=f.goods[i+3]
  var box=g.rect(x,250,179,124)
  var picked=f.tray[1]==item
  g.card(box,g.MINT if picked else g.PAPER,12,1,g.TEAL if picked else null,2)
  Menu.draw(g,item,x+46,254,86,86)
  g.txt(Menu.ITEMS[item].zh if f.cn else Menu.ITEMS[item].en,x+89,356,16,g.INK,1,165)
  g.hit(box,f.CMD+"item:"+str(i+3))
 g.txt(f.warning if f.warning!="" else "Follow the recipe and add a snack.",357,415,16,g.CORAL if f.warning!="" else g.SLATE,0,310)
 g.button(682,386,221,59,"Serve "+f.row.guest,f.CMD+"serve",g.TEAL,"",18)

func tasting(g,f):
 var pair=Lines.feedback(index,f.issue)
 g.card(g.rect(354,67,551,379),Lab.PAPER[index],18,1)
 g.txt(f.row.guest+"'s review",380,104,21,g.INK)
 g.button(752,80,126,47,"Listen",f.CMD+"taste",g.PAPER,"sound",16)
 g.card(g.rect(377,143,505,121),g.NAVY,15,1)
 g.txt(pair[0],630,184 if f.cn else 204,21,g.WHITE,1,474)
 if f.cn:g.txt(pair[1],630,227,17,g.MINT,1,473)
 g.txt("First try   ·   Tip +$3" if f.issue=="" else "Fixed and served.",630,296,19,g.TEAL,1,490)
 g.txt("Finish all three orders to save the special's sales and reviews.",630,328,15,f.BROWN,1,494)
 g.button(378,358,504,63,"Next guest",f.CMD+"next",g.TEAL)
