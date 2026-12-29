extends RefCounted

# One directory for the ten routes. Each destination still checks its own
# entry conditions. A shortcut does not buy a ticket, car or house.
const ITEMS=[
 ["pilot","Flight school","Walk to the airport and fly a circuit","compass"],
 ["terminal","Airport terminal","Check in for a trip at Bay Airport","planner"],
 ["drive","Town driving","Drive in town, park and refuel","cab"],
 ["interior","Interior design","Arrange a room or preview a house","house"],
 ["kitchen","Hands-on cooking","Home Life · Pick a stove or oven","cupcake"],
 ["trails","Woodland trails","Ride a horse or a mountain bike","play_meadow"],
 ["water","Beach sports","Walk to White Beach for five sports","sun"],
 ["visitors","Visitors & invites","Check for a caller or a request","envelope"],
 ["dialogue","Neighborhood English","Catch up with a friend in English","chat"],
 ["journal","Travel journal","Take a picture or browse your album","stories"]]

func command(g,f,op):
 if not f.integrated or not g.sim.is_solo() or g.page!=f.PAGE:return false
 if f.mode=="bay32" and op=="bay33":
  f.show(g,"bay33")
  return true
 if f.mode!="bay33":return false
 if not op.begins_with("more:"):return true
 var key=op.substr(5)
 for row in ITEMS:
  if row[0]==key:
   if f.stroll.active() or f.commons.on_site or g.venues.lights.opened:
    g.notice("Finish your outing first.")
   else:_visit(g,f,key)
   break
 return true

func _visit(g,f,key):
 if key in ["pilot","terminal"]:
  f.transport.open(g,f,key)
  return
 f.show(g,"walk")
 if key=="water":
  if g.venues.pastimes.location(g,"fish"):rent(g,f)
  else:f.guide.start(g,f,f.guide.BEACH,false,"bay33_water")
  return
 if key in ["visitors","dialogue","journal"]:
  g.venues.social33.open(g,f,key)
  return
 var lights=g.venues.lights
 g.venues.daily.open(g)
 lights.open(g)
 var routes={
  "drive":["explore","city","drive"],
  "interior":["build","interior"],
  "kitchen":["hearth"],
  "trails":["explore","city","ranch","trails"]}
 for op in routes[key]:lights.command(g,op)

func rent(g,f):
 var p=g.venues.pastimes
 if not f.active or g.page!=f.PAGE or f.mode!="walk" or f.guide.destination>=0:return
 if f.stroll.active() or f.commons.on_site or not p.location(g,"fish"):return
 p.at_spot(g)
 if g.page==p.PAGE:p.sports.open(g)

func draw(g,f):
 g.panel(896,468,"More adventures","compass",f.CMD+"back")
 for i in ITEMS.size():
  var row=ITEMS[i]
  var x=20+(i%2)*433
  var y=69+(i/2)*77
  var area=g.rect(x,y,423,68)
  g.card(area,g.quiet.SOFT,16,2)
  g.pic(row[3],x+35,y+34,34)
  g.txt(row[1],x+68,y+21,20,g.INK,0,300)
  g.txt(row[2],x+68,y+47,15,g.SLATE,0,339)
  if g.venues.passport!=null and g.venues.passport.enforced(g) and g.venues.passport.Book.requires_license(row[0]):
   var gk=row[0]
   var open=g.venues.passport.unlocked(g,gk)
   var req=int(g.venues.passport.Book.GATES[gk][1])
   g.raw_txt("✓" if open else "★".repeat(req),x+408,y+20,14,g.TEAL if open else g.CORAL,2,46)
  g.hit(area,f.CMD+"more:"+row[0])
