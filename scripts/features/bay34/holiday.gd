extends RefCounted

# The directory delegates eligibility checks to the venue. It never moves
# the player, grants admission, buys equipment or creates a save record.
const BADGES=preload("res://assets/coast/bay34/holidays.svg")
const ITEMS=[
 ["ski","Ski & chairlift","Fly to Frostpine to reach the lift"],
 ["balloon","Hot air balloon","Ride the wind over Flower Island"],
 ["rescue","Bay rescue","Find a boat and tow it to port"],
 ["fossil","Dinosaur dig","Excavate and assemble a skeleton"],
 ["foodtruck","Night food truck","Take orders at the night fair"],
 ["florist","Floral workshop","Trim stems and wrap a bouquet"],
 ["greenhouse","Balcony garden","Grow plants at the apartment"],
 ["grooming","Pet salon","Wash, brush and style a cat or dog"],
 ["mystery","Town mysteries","Follow clues around town"],
 ["wordhunt","Word hunt","Listen and find objects in three rooms"]]

func title(g):
 return g.language.display("Bay holidays")

func command(g,f,op):
 if not f.integrated or not g.sim.is_solo() or g.page!=f.PAGE:return false
 if f.mode=="bay32" and op=="bay34":
  f.show(g,"bay34")
  return true
 if f.mode!="bay34":return false
 if not op.begins_with("holiday:"):return true
 var key=op.trim_prefix("holiday:")
 for row in ITEMS:
  if row[0]!=key:continue
  if f.stroll.active() or f.commons.on_site or g.venues.lights.opened:
   g.notice("Finish your outing first.")
   return true
  f.show(g,"walk")
  match key:
   "ski","balloon","rescue":f.outings.open(g,key)
   "fossil","foodtruck","florist","greenhouse":g.workshop.open(g,f,key)
   "grooming","mystery","wordhunt":g.quest.open(g,f,key)
  break
 return true

func draw(g,f):
 g.panel(896,468,title(g),"sun",f.CMD+"back")
 for i in ITEMS.size():
  var row=ITEMS[i]
  var x=20+(i%2)*433
  var y=69+(i/2)*77
  var area=g.rect(x,y,423,68)
  g.card(area,g.quiet.SOFT if i<8 else g.MINT,16,2)
  var badge=Rect2((i%5)*128,(i/5)*128,128,128)
  g.ui.draw_texture_rect_region(BADGES,g.rect(x+16,y+15,38,38),badge)
  g.txt(row[1],x+68,y+21,20,g.INK,0,339)
  g.txt(row[2],x+68,y+47,15,g.SLATE,0,339)
  g.hit(area,f.CMD+"holiday:"+row[0])
