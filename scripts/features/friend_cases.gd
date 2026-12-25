extends RefCounted

# Indices also identify the two pieces of artwork in a shared memory.
const OPTIONS=[
 [
  [["Burger","汉堡"],["Pizza","披萨"],["Hot dog","热狗"]],
  [["Cola","可乐"],["Strawberry shake","草莓奶昔"],["Lemonade","柠檬水"]]
 ],
 [
  [["Tulips","郁金香"],["Daisies","雏菊"],["Sunflowers","向日葵"]],
  [["Blue ribbon","蓝丝带"],["Red ribbon","红丝带"],["Gold ribbon","金丝带"]]
 ],
 [
  [["Sailboat","帆船"],["Lighthouse","灯塔"],["Snowy peaks","雪山"]],
  [["Black frame","黑色画框"],["Wooden frame","木质画框"],["Gold frame","金色画框"]]
 ]
]

const CASES=[
 [
  {"ask":["How about a burger and some lemonade?","吃个汉堡，再喝点柠檬水怎么样？"],
   "goal":[0,2],"reply":["Cheers to our new favorite spot!","为咱们新发现的好地方干杯！"]},
  {"ask":["I'm in the mood for a hot dog and a strawberry shake.","我想吃个热狗，再来杯草莓奶昔。"],
   "goal":[2,1],"reply":["I saved you the cherry on top!","上面那颗樱桃给你留着呢！"]},
  {"ask":["Let's split a pizza and have some cola.","我们分着吃个披萨，再喝点可乐吧。"],
   "goal":[1,0],"reply":["You take the last slice this time.","这次最后一块给你吃。"]}
 ],
 [
  {"ask":["Can we tie a blue ribbon around the daisies?","给这束雏菊系上蓝丝带好吗？"],
   "goal":[1,0],"reply":["They look like little clouds in a blue sky!","像蓝天里的一朵朵小白云！"]},
  {"ask":["Let's wrap the sunflowers in a gold ribbon.","一起给向日葵系上金丝带吧。"],
   "goal":[2,2],"reply":["We made our own little bit of sunshine!","我们亲手做了一小束阳光！"]},
  {"ask":["I think a red bow would suit those pink tulips.","我觉得粉色郁金香配个红色蝴蝶结很好看。"],
   "goal":[0,1],"reply":["I love how you tied that bow!","我真喜欢你系的这个蝴蝶结！"]}
 ],
 [
  {"ask":["Let's put the red lighthouse in a gold frame.","给那幅红色灯塔的画配个金色画框吧。"],
   "goal":[1,2],"reply":["It reminds me of sunset here in the bay.","它让我想起了海湾的落日。"]},
  {"ask":["The one with white sails needs a wooden frame.","那幅画着白帆的画适合木质画框。"],
   "goal":[0,1],"reply":["I'd love to sail there with you someday.","真想有一天和你一起扬帆去那里。"]},
  {"ask":["Can we try a black frame for the snowy peaks?","给那幅雪山的画试试黑色画框好吗？"],
   "goal":[2,0],"reply":["I can almost feel the mountain air!","我都快感受到山里的清风了！"]}
 ]
]

static func get_case(kind:int,index:int)->Dictionary:
 if kind not in range(CASES.size()) or index not in range(CASES[kind].size()):return {}
 return CASES[kind][index]

# Lily brings three studies of the bay. Match her original flowers and bow.
const PAINTINGS=[["White and blue","白色与蓝色"],["Yellow and gold","黄色与金色"],["Pink and red","粉色与红色"]]
const EXHIBIT=[
 {"ask":["A black frame for the bay with white daisies?","那幅白雏菊海湾图配黑框好吗？"],"goal":[0,0]},
 {"ask":["Let's frame the sunflower painting in gold.","给向日葵那幅画配上金色画框吧。"],"goal":[1,2]},
 {"ask":["How about a wooden frame for the pink tulips?","粉色郁金香那幅画配木框怎么样？"],"goal":[2,1]}]

static func activity(who,kind,index,visit):
 if who!=20 or kind!=2 or visit.get("previous")!=1:return get_case(kind,index)
 var palette=int(visit.index)
 var item=EXHIBIT[palette].duplicate()
 item.palette=palette
 return item
