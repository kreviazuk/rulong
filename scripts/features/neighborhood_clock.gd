extends RefCounted

# Deterministic rounds keep the same pairs after a reload or a time jump.
# Nineteen people make nine pairs with one person taking a day to themselves.
const Town=preload("res://scripts/features/lights/living_town.gd")
const Residents=preload("res://scripts/features/lights/residents.gd")
const Book=preload("res://scripts/features/neighborhood_book.gd")
const ADULTS=Book.Date.ADULTS
const AFTERNOON=[
 ["market","Shopping"],["library","Reading"],["museum","At an exhibit"],["bakery","Picking bread"],
 ["inn","Playing chess"],["diner","Snacking"],["florist","Arranging flowers"],["garage","Test ride"],
 ["station","Photo"],["school","Run"]]
const NIGHT=[["inn","Mahjong"],["diner","Late snack"],["market","Buying breakfast"],["station","Night views"],["home","Visiting"],["library","Book club"],["garage","Meeting friends"]]

static func partner(day,id):
 var i=ADULTS.find(id)
 var j=posmod(2*((int(day)-1)%4)-i,ADULTS.size())
 return -1 if i<0 or i==j else ADULTS[j]

static func friendship(s,id):
 if Residents.active(s):return Residents.status(s,id)
 var mate=partner(s.day,id)
 if mate<0:return "Exploring solo"
 var count=(int(s.day)-1)/4+int(s.time>=900)
 return "Just met" if count==0 else ("New friend" if count<3 else "Old friend")

static func period(t):
 if t<780:return 0
 if t<900:return 1
 if t<1020:return 2
 if t<1200:return 3
 if t<1260:return 4
 return 5+mini(5,int((t-1260)/10))

static func home_time(id):return 1260+(id%6)*10

static func at(g,id):
 if id not in ADULTS:return []
 var t=g.s.time
 if Book.villa_visitor(g.s)==id:return ["home","At your seaside home"]
 if Book.visitor(g.s)==id:return ["home","Visiting you"]
 if Book.guest(g.s)==id:return ["home","Waiting at home"]
 if Residents.active(g.s) and Residents.date_guest(g.s)==id:return ["station","Heading to a beach date"]
 if t>=home_time(id) or t<420:return ["home","Heading home"]
 if t>=1200:return NIGHT[(id+int(g.s.day))%NIGHT.size()]
 var live=Town.place(g,id)
 if not live.is_empty():return live
 var custom=Residents.outing(g,id)
 if not custom.is_empty():return custom
 if t>=900 and t<1020:
  var pos=posmod(ADULTS.find(id)-(int(g.s.day)-1)%4,ADULTS.size())
  var pair=mini(pos,ADULTS.size()-pos)
  var activity=AFTERNOON[(pair+int(g.s.day)-1)%AFTERNOON.size()]
  var other=partner(g.s.day,id)
  if other<0 or Book.guest(g.s)==other:return activity
  return [activity[0],activity[1]+" with "+g.Life.PEOPLE[other]]
 if t>=780 and t<900:
  if (int(g.s.day)-1)%7<5 and id<=15:return [g.Life.KEY[id-1],"Working"]
  return AFTERNOON[(id+int(g.s.day))%AFTERNOON.size()]
 return []
