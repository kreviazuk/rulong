extends RefCounted

# Indices also identify the two pieces of artwork in a shared memory.
const OPTIONS=[
 [
  [["Burger","Burger"],["Pizza","Pizza"],["Hot dog","Hot dog"]],
  [["Cola","Cola"],["Strawberry shake","Strawberry shake"],["Lemonade","Lemonade"]]
 ],
 [
  [["Tulips","Tulips"],["Daisies","Daisies"],["Sunflowers","Sunflowers"]],
  [["Blue ribbon","Blue ribbon"],["Red ribbon","Red ribbon"],["Gold ribbon","Gold ribbon"]]
 ],
 [
  [["Sailboat","Sailboat"],["Lighthouse","Lighthouse"],["Snowy peaks","Snowy peaks"]],
  [["Black frame","Black frame"],["Wooden frame","Wooden frame"],["Gold frame","Gold frame"]]
 ]
]

const CASES=[
 [
  {"ask":["How about a burger and some lemonade?","Burger · lemonade"],
   "goal":[0,2],"reply":["Cheers to our new favorite spot!","Cheers · new · spot"]},
  {"ask":["I'm in the mood for a hot dog and a strawberry shake.","Mood · hot · shake"],
   "goal":[2,1],"reply":["I saved you the cherry on top!","Saved · cherry · top"]},
  {"ask":["Let's split a pizza and have some cola.","Split · pizza · cola"],
   "goal":[1,0],"reply":["You take the last slice this time.","Last · slice · time"]}
 ],
 [
  {"ask":["Can we tie a blue ribbon around the daisies?","Tie · blue · daisies"],
   "goal":[1,0],"reply":["They look like little clouds in a blue sky!","Look · little · sky"]},
  {"ask":["Let's wrap the sunflowers in a gold ribbon.","Wrap · sunflowers · ribbon"],
   "goal":[2,2],"reply":["We made our own little bit of sunshine!","Made · own · sunshine"]},
  {"ask":["I think a red bow would suit those pink tulips.","Think · red · tulips"],
   "goal":[0,1],"reply":["I love how you tied that bow!","Love · tied · bow"]}
 ],
 [
  {"ask":["Let's put the red lighthouse in a gold frame.","Put · red · frame"],
   "goal":[1,2],"reply":["It reminds me of sunset here in the bay.","Reminds · sunset · bay"]},
  {"ask":["The one with white sails needs a wooden frame.","White · sails · frame"],
   "goal":[0,1],"reply":["I'd love to sail there with you someday.","Love · sail · someday"]},
  {"ask":["Can we try a black frame for the snowy peaks?","Try · black · peaks"],
   "goal":[2,0],"reply":["I can almost feel the mountain air!","Almost · feel · air"]}
 ]
]

static func get_case(kind:int,index:int)->Dictionary:
 if kind not in range(CASES.size()) or index not in range(CASES[kind].size()):return {}
 return CASES[kind][index]

# Lily brings three studies of the bay. Match her original flowers and bow.
const PAINTINGS=[["White and blue","White and blue"],["Yellow and gold","Yellow and gold"],["Pink and red","Pink and red"]]
const EXHIBIT=[
 {"ask":["A black frame for the bay with white daisies?","Black · frame · daisies"],"goal":[0,0]},
 {"ask":["Let's frame the sunflower painting in gold.","Frame · sunflower · gold"],"goal":[1,2]},
 {"ask":["How about a wooden frame for the pink tulips?","Wooden · frame · tulips"],"goal":[2,1]}]

static func activity(who,kind,index,visit):
 if who!=20 or kind!=2 or visit.get("previous")!=1:return get_case(kind,index)
 var palette=int(visit.index)
 var item=EXHIBIT[palette].duplicate()
 item.palette=palette
 return item
