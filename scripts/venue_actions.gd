extends RefCounted

const PHONE=[["map","Town Map","map"],["book","Phrasebook","book"],["house","My Journal","diary"],["cash","Backpack","bag"],["chat","Friends","friends"],["compass","Settings & Help","settings"]]
# Static menu entries are in venues.json. Only the context-dependent entries need code.
static func choices(game,index,place,fixed):
 var s=game.s
 var sim=game.sim
 var list=fixed.duplicate(true)
 match place:
  "cafe":
   if not s.employed:list.append(["Job interview","apply"])
   else:list.append(["Work  ·  3 hours  $"+str(sim.careers.base("barista"))+" base","work"])
  "home":
   if not sim.housed():
    var deposit=0 if game.Life.LEASE_EVENT in s.done else 80
    if not s.deal:list.append(["Negotiate rent","bargain"])
    list.append(["Weekly rent $"+str(s.rate)+"  + deposit $"+str(deposit),"rent"])
   else:list.append_array([["Quick meal  +40","cook"],["Sleep at home","sleep"],["Family chat","family"],["Take turns","duo"]])
  "inn":
   var price="Free night" if s.day<=3 else ("One night  $24" if s.cash>=24 else "Emergency stay")
   list.push_front([price,"sleep"])
  "garage":
   list.append(["Bike owned  ·  Faster travel","status"] if s.bike else ["Buy bike  $180","buy:3"])
  "post":
   if s.route<0:list.append(["Take delivery job  ·  Earn $20","accept"])
   else:list.append(["Deliver to "+game.Life.ZH[s.route],"go:"+str(s.route)])
  "museum":
   list.append(["Harbor exhibit  +18 energy" if s.last_rest!=s.day else "Revisit exhibit","exhibit"])
 if not sim.has_child():list=list.filter(func(row):return row[1] not in ["family","duo"])
 if s.route==index:list.push_front(["Deliver parcel  +$20","deliver"])
 var count=sim.talks[index].size()
 list.append(["Chat  ·  "+str((int(s.count.get(str(index),0))%count)+1)+" / "+str(count),"talk"])
 if s.flowers>0:list.append(["Flowers for "+game.Life.PEOPLE[index+1]+"   Bond +8","gift"])
 return list
