extends RefCounted
# IDs 0..32 are the permanent furniture IDs. The first choice also works
# with homes designed before the 3D view was added.
const P=preload("res://scripts/features/lights/build_plan.gd")
const POSES=["walk","sleep","sit","work","wash","sit","eat","eat","sit",
 "sit","play","play","play","work","sit","work","sit","work","work","sit","play","sleep","play","work","sit",
 "play","work","work","sit","sleep","play","work","sit"]
# Object IDs, caption, minutes, energy cost, effects, skill, animation, minimum age.
const EXTRA={
 "rest":[[1,29,21],"Read in bed",20,-15,{"fun":19},"","sit",3],
 "tale":[[1,29,16,25],"Bedtime story",20,-6,{"social":22,"fun":18},"","talk",6],
 "cartoon":[[2,9],"Watch cartoons",18,-6,{"fun":22},"","sit",0],
 "dance":[[2,9,11],"Dance along",18,5,{"fun":24,"hygiene":-5},"sport","play",3],
 "bake":[[3,31],"Bake a sea salt cake",35,4,{"fun":13,"hunger":30},"cooking","work",12],
 "party":[[3,7,31],"Family dinner",40,4,{"social":25,"hunger":57},"cooking","work",12],
 "wash":[[4,26],"Wash and dress",12,0,{"hygiene":50},"","wash",3],
 "supply":[[6,14],"Buy food ×3  $12",10,0,{},"","work",12],
 "juice":[[6,7,32],"Have juice",8,-3,{"hunger":12,"fun":5},"","eat",3],
 "edit":[[8,13,14,28],"Paint a family portrait",30,3,{"fun":21},"painting","work",3],
 "song":[[12,14],"Compose music",35,4,{"fun":18},"music","play",6],
 "novel":[[14,16,28],"Write a novel",40,4,{"fun":16},"coding","sit",6],
 "cards":[[7,11,25,32],"Board games",22,2,{"fun":29,"social":16},"","play",3],
 "train":[[10,20,23],"Work out",25,8,{"fun":19,"hygiene":-12},"sport","play",6],
 "fish":[[15,19,24],"Draw fish",15,1,{"fun":16},"painting","work",3],
 "tidy":[[5,26,27,32],"Clean house",20,4,{"fun":10,"hygiene":8},"","work",6],
 "repair":[[3,6,9,10,11,14,24,26,31],"Fix it",25,3,{"fun":8},"coding","work",12],
 "sow":[[17,18],"Sow seeds",15,2,{"fun":9},"","work",3],
 "water":[[17,18],"Tend garden",12,2,{"fun":12},"","work",3],
 "pick":[[17,18],"Harvest for food",12,1,{"fun":12},"","work",3],
 "sell":[[17,18],"Sell harvest",15,1,{"fun":12},"","work",6],
 "feed":[[22,30],"Fill food bowl",10,1,{"fun":12,"social":6},"","work",3],
 "trick":[[22,30],"Teach a trick",18,2,{"fun":19,"social":14},"sport","play",6],
 "groom":[[22,30],"Wash and brush",15,2,{"fun":15,"social":8},"","wash",6],
 "chat":[[],"Talk about today",12,0,{"social":28},"","talk",0],
 "joke":[[],"Tell a joke",10,1,{"fun":16,"social":16},"","talk",3],
 "hug":[[],"Warm hug",8,0,{"social":23,"fun":10},"","talk",0],
 "makeup":[[],"Apologize",10,0,{"social":12},"","talk",3],
 "tease":[[],"Hide slippers",8,1,{"fun":17},"","play",3],
 "feedbaby":[[],"Feed baby",16,2,{"social":22},"","talk",12]
}
const FRIEND=["chat","joke","hug","makeup","tease","feedbaby"]
const FARM=["sow","water","pick","sell"]
const PET=["feed","trick","groom"]
const CREATIVE=["song","novel","edit"]
const MOODS=["Calm","Happy","Sad","Angry","Awkward","Tense","Confident","Romantic","Focused","Content","Sleepy","Lonely"]
const GOALS=["Family meals","Little artist","Athlete","Caring heart","Green thumb","Inventor"]
const HINTS=["Cook 5 meals","Create 5 works","Exercise 5 times","Talk to family or guests 5 times","Harvest 5 crops","Repair or code 5 times"]
const CATEGORIES=[["3","31","bake","party"],["12","13","song","novel","edit","fish"],["10","20","dance","train","trick"],["hug","chat","joke","feedbaby","tale","makeup","party"],["pick","sell","18"],["14","repair","23"]]
const NATURE=["Foodie","Art lover","Active","Family first","Gardener","Curious","Neat","Sleepyhead","Playful","Shy"]
const BONUS=["Cook faster","Create faster","Exercise faster","Bond faster","Garden faster","Fix and code faster","Bathe faster","Sleep restores more","More fun playing","Recharge alone"]

static func available(id):
 var keys=[str(id)]
 for k in EXTRA:
  if id in EXTRA[k][0]:keys.append(k)
 return keys

static func known(op):
 return op is String and (EXTRA.has(op) or (op.is_valid_int() and str(int(op))==op and int(op) in range(33)))

static func info(op):
 if EXTRA.has(op):return EXTRA[op]
 var i=int(op)
 var r=P.USE[i]
 var age=12 if i in [3,23,26,31] else (6 if i in [10,14,20] else 0)
 return [[i],"Walk here" if not i else r[0],1 if not i else r[1],r[2],{} if not i else r[3],r[4],POSES[i],age]

static func cost(op,persona):
 var n=info(op)[2]
 if (persona<6 and op in CATEGORIES[persona]) or (persona==6 and op in ["4","5","26","wash","tidy"]):return maxi(1,n-5)
 return n
