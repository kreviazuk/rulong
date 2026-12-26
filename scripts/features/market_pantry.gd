extends RefCounted

const Catalog=preload("res://scripts/features/market_catalog.gd")
const Kitchen=preload("res://scripts/features/market_recipes.gd")
const PAGE="screen/market_pantry"
const C=PAGE+"/"
const SIZE=8
const FILTERS=["All","Ready","Cooking","Home"]
var origin=""
var mode="bag"
var tab=0
var sheet=0
var selected=""
var dish=-1
var message=""
var stage=preload("res://scripts/features/market_kitchen_stage.gd").new()

func _kitchen(g):
 return g.venues.coast!=null and g.room==1 and mode=="dish" and g.page==PAGE

func tick(g,_dt):
 if stage.host and not _kitchen(g):stage.release()

func register(v):
 v.market_pantry=self
 v.add_screen("market_pantry",draw,close,command)
 v.add_action("home","recipes","Recipes  ·  Market ingredients",recipes)

func open(g):
 _show(g,"bag")

func recipes(g):
 _show(g,"recipes")

func _show(g,next):
 stage.release()
 if g.page!=PAGE:origin=g.page
 mode=next
 tab=0
 sheet=0
 selected=""
 dish=-1
 message=""
 g.display(PAGE)

func close(g):
 stage.release()
 message=""
 if mode=="dish":
  mode="item" if selected!="" else "recipes"
 elif mode=="item":
  mode="bag"
  selected=""
 else:
  g.display(origin)
  return
 g.display(PAGE)

func _goods(g):
 var ids=Catalog.inventory(g.s)
 if tab==0:return ids
 var rows=[]
 for id in ids:
  var item=Catalog.item(id)
  var group=3 if item.aisle>=10 else (1 if item.energy>0 else 2)
  if group==tab:rows.append(id)
 return rows

func _recipes(g):
 # Within each group the printed order stays the same.
 var groups=[[],[],[],[]]
 for i in Kitchen.RECIPES.size():groups[Kitchen.missing(g,i).size()].append(i)
 return groups[0]+groups[1]+groups[2]+groups[3]

func _can_guide(g):
 return g.room==2 and (g.market_free() or (g.page==PAGE and g.venues.market.active()))

func _in_cart(g,id):
 return _can_guide(g) and g.venues.market.cart.has(id)

func _reserved(g,id):
 return id in g.s.food and Catalog.owned(g.s,id)==1 and not g.sim.tasks.can_return(id)

func _picture(g,id,x,y,side):
 g.ui.draw_texture_rect(Catalog.picture(id),g.rect(x,y,side,side),false)

func command(g,op):
 if g.page!=PAGE:return
 var key=op.get_slice(":",0)
 var id=op.get_slice(":",1)
 var n=int(id) if id.is_valid_int() else -1
 match key:
  "bag":open(g)
  "recipes":recipes(g)
  "filter":
   if mode!="bag" or n not in range(FILTERS.size()):return
   tab=n
   sheet=0
   message=""
  "prev","next":
   if mode not in ["bag","recipes"]:return
   var total=_goods(g).size() if mode=="bag" else Kitchen.RECIPES.size()
   sheet=clampi(sheet+(1 if key=="next" else -1),0,maxi(0,(total-1)/SIZE))
   message=""
  "item":
   if mode!="bag" or id not in _goods(g):return
   selected=id
   mode="item"
   message=""
   g.display(PAGE)
  "use":
   if mode!="item" or Catalog.owned(g.s,selected)<1:return
   var row=Catalog.item(selected)
   if row.energy<=0 and (row.aisle<10 or g.room!=1):return
   message=Catalog.consume(g,selected)
   if Catalog.owned(g.s,selected)==0:
    mode="bag"
    selected=""
    g.display(PAGE)
  "dish":
   if mode not in ["recipes","item"] or n not in range(Kitchen.RECIPES.size()):return
   if mode=="item" and selected not in Kitchen.RECIPES[n].items:return
   stage.release()
   dish=n
   mode="dish"
   message=""
   g.display(PAGE)
  "listen":
   if mode=="item":g.speak(Catalog.item(selected).en)
   elif mode=="dish":
    var recipe=Kitchen.RECIPES[dish]
    if id=="":g.speak(recipe.en+". "+recipe.line)
    elif id in recipe.items:g.speak(Catalog.item(id).en)
  "guide":
   if mode=="dish" and _can_guide(g) and id in Kitchen.missing(g,dish):
    if _in_cart(g,id):g.venues.market.show_cart(g)
    else:g.venues.market.guide(g,Catalog.item(id).aisle,id)
  "rotate":
   if _kitchen(g) and stage.view and n in [-1,1]:stage.turn(n)
  "preview":
   if not _kitchen(g) or not stage.view:return
   stage.count=0 if stage.count==3 else 3
   stage.last=-1.
   stage.dropped=-1.
   message=""
  "place":
   if not _kitchen(g) or not stage.view or stage.count>=3:return
   if n==stage.ORDER[dish][stage.count]:stage.add(g.time)
  "cook":
   if mode!="dish":return
   var units=Catalog.owned(g.s,Kitchen.RECIPES[dish].items[0])
   message=Kitchen.cook(g,dish)
   if stage.view and Catalog.owned(g.s,Kitchen.RECIPES[dish].items[0])<units:
    stage.count=3
    stage.last=-1.
    stage.dropped=g.time
    stage.turn(1)
   # The last portion may have been used. Back must never open a phantom item.
   if selected!="" and Catalog.owned(g.s,selected)==0:
    selected=""
    sheet=0

func draw(g):
 var food=mode in ["recipes","dish"]
 g.panel(926,466,"Recipes" if food else "Grocery bag","book" if food else "play_market")
 if mode in ["bag","recipes"]:
  g.button(260,11,135,47,"Bag",C+"bag",g.PAPER if food else g.MINT,"",17)
  g.button(407,11,158,47,"Recipes",C+"recipes",g.MINT if food else g.PAPER,"",17)
 else:
  var label="Items" if mode=="dish" and selected!="" else ("Recipes" if food else "Bag")
  g.button(260,11,158,47,label,"back",g.PAPER,"",17)
 g.txt("Energy  %d / 100"%g.s.energy,843,34,17,g.TEAL,2,195)
 match mode:
  "bag":_bag(g)
  "item":_item(g)
  "recipes":_book(g)
  "dish":_dish(g)

func _pager(g,total,tip):
 var pages=maxi(1,ceili(total/float(SIZE)))
 g.txt(message if message!="" else tip,27,420,16,g.TEAL if message!="" else g.SLATE,0,554)
 if pages<=1:return
 g.button(603,396,108,50,"Prev",C+"prev" if sheet>0 else "",g.PAPER if sheet>0 else g.PALE,"",16)
 g.txt("%d / %d"%[sheet+1,pages],754,420,17,g.INK,1,75)
 g.button(798,396,108,50,"Next",C+"next" if sheet+1<pages else "",g.PAPER if sheet+1<pages else g.PALE,"",16)

func _bag(g):
 var ids=_goods(g)
 sheet=mini(sheet,maxi(0,(ids.size()-1)/SIZE))
 for j in FILTERS.size():
  g.button(20+112*j,71,102,46,FILTERS[j],C+"filter:"+str(j),g.TEAL if tab==j else g.PAPER,"",17)
 g.txt("Owned  %d types"%ids.size(),899,94,17,g.TEAL,2,226)
 if ids.is_empty():
  g.card(g.rect(20,131,886,251),g.PAPER,16,1)
  g.pic("play_market",463,211,76)
  g.txt("Empty bag" if tab==0 else "No matching items",463,277,21,g.INK,1)
  g.txt("Shop at the market to see your purchases here.",463,315,17,g.SLATE,1)
 for j in mini(SIZE,ids.size()-sheet*SIZE):
  var id=ids[sheet*SIZE+j]
  var row=Catalog.item(id)
  var x=20+(j%4)*224
  var y=130+(j/4)*134
  var box=g.rect(x,y,214,122)
  g.card(box,g.PAPER,16,2)
  _picture(g,id,x+6,y+6,92)
  g.txt(row.en,x+103,y+31,17,g.INK,0,103)
  g.txt(row.unit,x+103,y+58,16,g.SLATE,0,103)
  g.card(g.rect(x+101,y+78,99,30),g.MINT,12,0)
  g.txt("× %d"%Catalog.owned(g.s,id),x+150,y+93,16,g.TEAL,1,90)
  var hint="Reserved" if _reserved(g,id) else ("Home use" if row.aisle>=10 else ("Cook" if row.energy==0 else "Energy +%d"%row.energy))
  g.txt(hint,x+51,y+103,14,g.SLATE,1,90)
  g.hit(box,C+"item:"+id)
 _pager(g,ids.size(),"Tap an item for audio, uses and recipes.")

func _item(g):
 var row=Catalog.item(selected)
 var home=row.aisle>=10
 g.card(g.rect(20,72,330,374),g.PAPER,16,2)
 _picture(g,selected,59,79,252)
 g.txt(row.en,185,352,24,g.INK,1,303)
 g.txt("In bag  × %d"%Catalog.owned(g.s,selected),185,396,21,g.TEAL,1,297)
 g.card(g.rect(364,72,542,80),g.NAVY,16,1)
 g.txt(Catalog.departments()[row.aisle].zh+"   ·   Aisle %02d"%(row.aisle+1),383,112,19,g.WHITE)
 g.button(757,87,132,50,"Listen",C+"listen",g.GOLD,"sound",16)
 var choices=Kitchen.choices(g,selected)
 if choices.is_empty():
  g.txt("Household" if home else "Ready to eat",378,202,23,g.INK)
  g.txt("Use at home for 4 energy." if home else "Enjoy from your bag for %d energy each."%row.energy,378,252,18,g.SLATE,0,502)
 else:
  g.txt("Recipes",378,177,18,g.INK)
  for j in choices.size():
   var i=choices[j]
   var dish_row=Kitchen.RECIPES[i]
   var count=Kitchen.missing(g,i).size()
   var y=196+j*54
   var box=g.rect(365,y,540,48)
   g.card(box,g.PAPER,13,1)
   g.txt(dish_row.en,379,y+24,16,g.INK,0,242)
   g.txt("Energy +%d"%dish_row.energy,630,y+24,16,g.SLATE,0,137)
   g.txt("Need %d"%count if count else "Ready",883,y+24,16,g.TEAL,2,94)
   g.hit(box,C+"dish:"+str(i))
 var label="Use one" if home else "Eat one"
 var full=g.Life.Daily.full(g.sim,"hygiene" if home else "hunger")
 var enabled=not _reserved(g,selected) and not full and (not home or g.room==1)
 if home and g.room!=1:label="Use at home"
 elif _reserved(g,selected):label="Kitchen reserved"
 elif full:label="Full energy"
 elif g.s.energy>=100:label+=("  ·  Hygiene" if home else "  ·  Fullness")
 else:label+="  ·  Energy +%d"%(4 if home else row.energy)
 if message!="":g.txt(message,375,367,16,g.TEAL,0,516)
 if home or row.energy>0:
  g.button(365,388,540,57,label,C+"use" if enabled else "",g.TEAL if enabled else g.PALE)
 else:g.button(365,388,540,57,"All recipes",C+"recipes",g.MINT)

func _book(g):
 var ids=_recipes(g)
 for j in mini(SIZE,ids.size()-sheet*SIZE):
  var i=ids[sheet*SIZE+j]
  var row=Kitchen.RECIPES[i]
  var need=Kitchen.missing(g,i)
  var n=need.size()
  var label="Ready"
  if n>0:
   var left=need.filter(func(id):return not _in_cart(g,id)).size()
   label="Need %d"%left if left else "Unpaid"
  var x=20+(j%2)*449
  var y=71+(j/2)*80
  var box=g.rect(x,y,437,70)
  g.card(box,g.PAPER,16,2)
  for k in 3:_picture(g,row.items[k],x+6+k*32,y+10,49)
  g.txt(row.en,x+130,y+22,18,g.INK,0,203)
  g.txt("Energy +%d"%row.energy,x+130,y+47,15,g.SLATE,0,206)
  g.card(g.rect(x+341,y+18,84,34),g.PALE if n else g.MINT,13,0)
  g.txt(label,x+383,y+35,15,g.SLATE if n else g.TEAL,1,76)
  g.hit(box,C+"dish:"+str(i))
 _pager(g,ids.size(),"Tap a recipe for ingredients. Ask for directions at the market." if _can_guide(g) else "Gather ingredients. Cook at home in 15 minutes.")

func _plate(g,row,need):
 stage.draw(g,dish)
 var assembling=stage.count<3
 g.button(439,11,194,47,"Show full dish" if assembling else "Try plating",C+"preview",g.GOLD,"",17)
 g.hit(g.rect(21,174,392,194),C+"rotate:1")
 g.button(30,304,53,51,"<",C+"rotate:-1",g.PAPER,"",23)
 g.button(351,304,53,51,">",C+"rotate:1",g.PAPER,"",23)
 for j in 3:
  var y=173+j*67
  var id=row.items[j]
  var product=Catalog.item(id)
  var k=stage.ORDER[dish].find(j)
  var ready=not id in need
  var state="Ready × %d"%Catalog.owned(g.s,id) if ready else ("Reserved" if _reserved(g,id) else "Need 1")
  var next=assembling and stage.count==k
  g.card(g.rect(424,y,482,61),g.MINT if next else g.PAPER,12,1)
  _picture(g,id,431,y+2,57)
  g.txt(product.en,495,y+18,17,g.INK,0,147)
  g.txt("Aisle %02d  ·  $%d"%[product.aisle+1,Catalog.price(g.s,id)],495,y+43,15,g.SLATE,0,146)
  g.txt(state,692,y+30,16,g.TEAL if ready else g.CORAL,1,91)
  if next:g.button(743,y+6,90,48,"Add",C+"place:"+str(j),g.GOLD,"",16)
  elif assembling:g.txt("Added" if k<stage.count else "Step %d"%(k+1),788,y+30,15,g.SLATE,1,89)
  else:g.txt("× 1",788,y+30,17,g.SLATE,1,82)
  g.button(844,y+6,54,48,"",C+"listen:"+id,g.MINT,"sound")

func _dish(g):
 var row=Kitchen.RECIPES[dish]
 var need=Kitchen.missing(g,dish)
 g.card(g.rect(20,71,886,89),g.NAVY,16,1)
 g.txt(row.en,37,98,21,g.WHITE,0,213)
 g.txt("15 min  ·  Energy +%d"%row.energy,37,132,17,g.MINT,0,210)
 g.txt(row.line,264,98,17,g.WHITE,0,551)
 g.txt("One of each ingredient",264,132,16,g.MINT,0,551)
 g.button(832,89,57,53,"",C+"listen",g.GOLD,"sound")
 if _kitchen(g):_plate(g,row,need)
 else:_shopping(g,row,need)
 var enabled=need.is_empty() and g.room==1 and not g.Life.Daily.full(g.sim)
 var label="Cook  ·  15 min"
 if not need.is_empty():
  var left=need.filter(func(id):return not _in_cart(g,id)).size()
  label="Need %d ingredients"%left if left else "Check out first"
 elif g.room!=1:label="Cook at home"
 elif g.Life.Daily.full(g.sim):label="Full energy"
 var tip="Use one of each. Gain %d energy."%row.energy
 if _kitchen(g):
  tip="Preview only  ·  Add the ingredients in order. Cook anytime." if stage.count<3 else "Tap to turn the plate. Only Cook uses ingredients."
 g.txt(message if message!="" else tip,27,415,17,g.TEAL,0,532)
 g.button(576,386,330,59,label,C+"cook" if enabled else "",g.TEAL if enabled else g.PALE)

func _shopping(g,row,need):
 for j in row.items.size():
  var id=row.items[j]
  var product=Catalog.item(id)
  var x=20+j*299
  var missing=id in need
  var guide=missing and _can_guide(g)
  g.card(g.rect(x,173,288,194),g.PAPER,16,2)
  _picture(g,id,x+6,186,113)
  g.txt(product.en,x+121,204,18,g.INK,0,154)
  g.txt("Aisle %02d"%(product.aisle+1),x+121,239,17,g.SLATE,0,154)
  var state="Ready × %d"%Catalog.owned(g.s,id)
  if missing:state="Reserved" if _reserved(g,id) else "Need 1"
  if missing and _in_cart(g,id):state="In cart"
  g.txt(state,x+121,274,17,g.CORAL if missing else g.TEAL,0,153)
  g.button(x+12,307,58,48,"",C+"listen:"+id,g.MINT,"sound")
  var aisle="Aisle %02d"%(product.aisle+1)
  if guide:g.button(x+81,307,195,48,"Cart" if _in_cart(g,id) else "Take me"+aisle,C+"guide:"+id,g.GOLD,"compass",16)
  else:g.txt(aisle+"  ·  $%d"%Catalog.price(g.s,id),x+176,331,17,g.SLATE,1,182)
