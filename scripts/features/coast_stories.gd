extends RefCounted

const PEOPLE = [
 {"id": "zoe", "name": "Zoe", "role": "花艺师", "area": "咖啡馆"},
 {"id": "theo", "name": "Theo", "role": "自行车信使", "area": "海岸大道"},
 {"id": "finn", "name": "Finn", "role": "画家", "area": "帆船码头"}
]

# Keep one story and one learning key per encounter. Only change lines
# that refer to two visitors when Alex is exploring on his own.
const SOLO = {
 "ribbon-knot": {
  "zh": "你能帮我按住花束上的丝带吗？",
  "answer": "Sure, I'll hold it while you tie the bow.",
  "meaning": "好呀，你系蝴蝶结，我来按住丝带。",
  "others": ["Sure, I'll count the boats.", "I can check the address."],
 },
 "morning-ladybug": {"zh": "你能找到花束上的小瓢虫吗？"},
 "parcel-number": {
  "zh": "你能看清包裹上的门牌号吗？",
  "others": ["I can tie the ribbon.", "I see three sailboats."],
  "thanks_zh": "谢谢你帮我找对了门！",
 },
 "puddle-detour": {"others": ["I can count the petals.", "The shop opens at nine."]},
 "breezy-sketchbook": {
  "zh": "你能帮我按住画本的这个角吗？",
  "answer": "Sure! I'll keep the page flat for you.",
  "meaning": "没问题！我来帮你把画页按平。",
  "others": ["I can read the label.", "Let's count the streetlights."],
 },
 "morning-sails": {
  "zh": "你能数数码头旁的帆船吗？",
  "answer": "One, two, three! I see three sailboats.",
  "meaning": "一艘、两艘、三艘！我看到三艘帆船。",
 },
 "sunset-water": {"others": ["I'll hold the page still.", "The label says number twelve."]},
}

const EVENTS = [
 {
  "id": "ribbon-knot",
  "who": 0,
  "when": "any",
  "title": "花束上的蝴蝶结",
  "ask": "Can you hold this ribbon around the flowers?",
  "zh": "你们能帮我按住花束上的丝带吗？",
  "answer": "Sure, we'll hold it while you tie the bow.",
  "meaning": "好呀，你系蝴蝶结，我们来按住丝带。",
  "others": ["Sure, we'll count the boats.", "We can check the address."],
  "thanks": "Look at the bow we made together!",
  "thanks_zh": "瞧，我们一起系了个蝴蝶结！"
 },
 {
  "id": "morning-ladybug",
  "who": 0,
  "when": "morning",
  "title": "早安小瓢虫",
  "ask": "Can you spot the ladybug on my bouquet?",
  "zh": "你们能找到花束上的小瓢虫吗？",
  "answer": "Yes! It's napping on that yellow daisy.",
  "meaning": "找到了！它正趴在那朵黄雏菊上打盹。",
  "others": ["Yes, the shop is open.", "There's a boat by the pier."],
  "thanks": "Shall we let our little guest sleep in?",
  "thanks_zh": "咱们让小客人睡个懒觉，好吗？"
 },
 {
  "id": "evening-lantern",
  "who": 0,
  "when": "evening",
  "title": "灯下的花束",
  "ask": "How do my flowers look under this lamp?",
  "zh": "这束花在灯下看起来怎么样？",
  "answer": "The warm light makes every petal glow!",
  "meaning": "暖暖的灯光让每片花瓣都在发光！",
  "others": ["The sail is white.", "The box feels light."],
  "thanks": "They're like tiny lanterns, aren't they?",
  "thanks_zh": "它们像不像一盏盏小灯笼呀？"
 },
 {
  "id": "awning-drips",
  "who": 0,
  "when": "rain",
  "title": "花束躲雨",
  "ask": "Is any rain dripping onto my bouquet?",
  "zh": "有雨水滴到我的花束上吗？",
  "answer": "No, it's dry under the awning.",
  "meaning": "没有，雨棚下面很干爽。",
  "others": ["The boats are by the pier.", "The parcel goes next door."],
  "thanks": "Good, the paper won't get soggy!",
  "thanks_zh": "太好了，包花的纸就不会湿透啦！"
 },
 {
  "id": "parcel-number",
  "who": 1,
  "when": "any",
  "title": "包裹找门牌",
  "ask": "Can you read the number on this package?",
  "zh": "你们能看清包裹上的门牌号吗？",
  "answer": "It says twelve, just like that door!",
  "meaning": "上面写着十二，跟那扇门上的一样！",
  "others": ["We can tie the ribbon.", "We see three sailboats."],
  "thanks": "Thanks for helping me find the right door!",
  "thanks_zh": "谢谢你们帮我找对了门！"
 },
 {
  "id": "morning-open-sign",
  "who": 1,
  "when": "morning",
  "title": "小店开门啦",
  "ask": "I've got a delivery. Is the shop open yet?",
  "zh": "我来送包裹。这家店开门了吗？",
  "answer": "Yes, the sign says it's open!",
  "meaning": "开了，牌子上写着“营业中”！",
  "others": ["The parcel is dry.", "Your hat looks great."],
  "thanks": "Great, I can drop off this package now!",
  "thanks_zh": "太好了，我现在就能把包裹送过去了！"
 },
 {
  "id": "evening-parcel-arrow",
  "who": 1,
  "when": "evening",
  "title": "包裹朝哪儿",
  "ask": "Is this package upside down?",
  "zh": "这个包裹拿倒了吗？",
  "answer": "No, the arrow's pointing straight up!",
  "meaning": "没有，箭头正朝上呢！",
  "others": ["The flowers smell sweet.", "There's a cloud over the bay."],
  "thanks": "Good, there's a cake inside!",
  "thanks_zh": "太好了，里面可是个蛋糕呀！"
 },
 {
  "id": "puddle-detour",
  "who": 1,
  "when": "rain",
  "title": "绕过小水洼",
  "ask": "How can I get around that puddle?",
  "zh": "我该怎么绕过那个水洼呢？",
  "answer": "There's a dry spot by the wall.",
  "meaning": "墙边有块干爽的地方。",
  "others": ["We can count the petals.", "The shop opens at nine."],
  "thanks": "Great, my package and my socks will stay dry!",
  "thanks_zh": "太好了，包裹和袜子都不会湿啦！"
 },
 {
  "id": "breezy-sketchbook",
  "who": 2,
  "when": "any",
  "title": "海风翻画本",
  "ask": "Could you hold down this corner of my sketchbook?",
  "zh": "你们能帮我按住画本的这个角吗？",
  "answer": "Sure! We'll keep the page flat for you.",
  "meaning": "没问题！我们来帮你把画页按平。",
  "others": ["We can read the label.", "Let's count the streetlights."],
  "thanks": "Now the wind can't turn the page!",
  "thanks_zh": "这下风就没法把画页吹翻啦！"
 },
 {
  "id": "morning-sails",
  "who": 2,
  "when": "morning",
  "title": "清晨数帆船",
  "ask": "Can you count the sailboats by the pier?",
  "zh": "你们能数数码头旁的帆船吗？",
  "answer": "One, two, three! We see three sailboats.",
  "meaning": "一艘、两艘、三艘！我们看到三艘帆船。",
  "others": ["There's a bow on the bouquet.", "The sketchbook is blue."],
  "thanks": "I'll draw all three in my sketchbook!",
  "thanks_zh": "我要把这三艘都画进画本里！"
 },
 {
  "id": "sunset-water",
  "who": 2,
  "when": "evening",
  "title": "画里的晚霞",
  "ask": "What colors should I use to paint the sunset?",
  "zh": "我该用什么颜色画晚霞呢？",
  "answer": "Try peach and gold like the glowing water!",
  "meaning": "试试桃粉色和金色吧，就像闪闪发亮的水面！",
  "others": ["We'll hold the page still.", "The label says number twelve."],
  "thanks": "Look, even the sails are glowing now!",
  "thanks_zh": "瞧，现在连船帆都亮起来啦！"
 },
 {
  "id": "raindrop-cloud",
  "who": 2,
  "when": "rain",
  "title": "雨点画朵云",
  "ask": "What does this raindrop in my sketchbook look like?",
  "zh": "画本上的这滴雨看起来像什么？",
  "answer": "It looks like a fluffy rain cloud!",
  "meaning": "看起来像一朵蓬松的雨云！",
  "others": ["The boats are tied up.", "The flowers are under the awning."],
  "thanks": "The rain just finished my picture for me!",
  "thanks_zh": "这场雨帮我画完了最后一笔！"
 }
]

static func dialogue(index:int,with_ruby:bool)->Dictionary:
 var row=EVENTS[index]
 if with_ruby or not SOLO.has(row.id):return row
 return row.merged(SOLO[row.id],true)
