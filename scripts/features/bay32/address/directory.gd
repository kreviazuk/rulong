extends RefCounted

const Rules=preload("rules/rules.gd")
const Residents=Rules.Residents
# Each row is a home type in Residents.HOMES order. Plots use CoastDistrict's
# (lot, cross street, bank), never the index of a shop or a trading partner.
# The final letter belongs to the household, so a vacant flat stays vacant.
const BLOCKS=[
 [Vector3(23,-18,1),Vector3(23,-48,1),Vector3(44,-48,1),Vector3(56,-48,1),Vector3(92,-18,1)],
 [Vector3(23,12,-1),Vector3(44,12,1),Vector3(56,12,-1),Vector3(80,12,1),Vector3(116,12,-1)],
 [Vector3(23,-78,-1),Vector3(56,-78,-1),Vector3(80,-78,-1),Vector3(92,-78,-1),Vector3(116,-78,-1)],
 [Vector3(23,-48,-1),Vector3(80,-48,-1),Vector3(92,-48,-1),Vector3(116,-48,1),Vector3(128,-48,1)]]
const STREETS={12:"South Harbor Street",-18:"Shopping Street",-48:"Homes",-78:"North Oak Street"}
var lots={}
var rows={}
var doors=[]
var _stamp

func survey(stage):
 lots.clear()
 _stamp=null
 var plots=stage.district.plots
 for i in plots.size():
  var plot=plots[i]
  if plot.id>=0 or not plot.model.begins_with("cottage"):continue
  var a=plot.address
  var normal=Vector3(0.,0.,-a.z)
  var scale_by=1.04+.15*(i%3)
  var pos=Vector3(plot.position.x,.15,plot.position.y)+normal*2.26*scale_by
  var target=Vector2(pos.x+normal.z*.55,pos.z+normal.z*1.78)
  if stage._blocked(target) or stage.district.entrance(target)>=0:continue
  lots[a]={"index":i,"pos":pos,"normal":normal,"target":target,"street":STREETS[int(a.y)]}

func lookup(g,id):
 var row=Rules.profile(g,id)
 if row.is_empty():return {}
 row.parcel=row.packing or (row.moved and g.s.day-row.move_day<2)
 if row.with_player:
  row.merge({"key":"","unit":"","street":"Your place"})
  return row
 var ordinal=Residents.IDS.find(row.household)
 if ordinal<0:return {}
 var block=BLOCKS[row.home]
 var slot=ordinal%block.size()
 var lot=block[slot]
 if not lots.has(lot):return {}
 row.merge(lots[lot])
 row.key=str(10*(row.home+1)+slot+1)
 row.unit=row.key+"ABCD"[ordinal/block.size()]
 return row

# Track the resident state, including a change mid-day without a Moving Day
# log. Rebuild the actual meshes only if a plate or an occupant changed.
func refresh(g):
 var s=g.s
 var world=Residents.world(s)
 var stamp=hash([s.day,world.get("people"),world.get("order"),world.get("links"),
  Rules.Moving.read(s),Rules.Visit.N.family(s),Residents.Date.active(s),
  Residents.Daily.read(s).get("parents")])
 if stamp==_stamp:return false
 _stamp=stamp
 var next={}
 var changed=rows.is_empty()
 for id in Residents.IDS:
  var row=lookup(g,id)
  if row.is_empty():continue
  next[id]=row
  if rows.get(id,{}).get("unit")!=row.unit or rows[id].parcel!=row.parcel:changed=true
 if next.size()!=rows.size():changed=true
 rows=next
 if not changed:return false
 var buildings={}
 for row in rows.values():
  if row.with_player:continue
  if not buildings.has(row.key):
   var door=lots[BLOCKS[row.home][int(row.key)%10-1]].duplicate()
   door.merge({"key":row.key,"people":[],"home":row.home})
   buildings[row.key]=door
  buildings[row.key].people.append(row)
 doors=buildings.values()
 return true
