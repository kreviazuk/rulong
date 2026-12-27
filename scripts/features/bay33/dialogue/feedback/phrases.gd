extends RefCounted

# Optional learner examples only. Choosing a phrase fills the existing editor;
# it does not send anything, add a memory or stand in for a resident's answer.
const STARTERS=[
 ["foam cat","Try adding whiskers!","试试给它加上胡须吧！"],
 ["rainy day","A tiny sun would cheer me up.","一轮小太阳会让我开心起来。"],
 ["empty pot","How about growing some basil?","种点罗勒怎么样？"],
 ["which window","The one by the kitchen table.","餐桌旁的那扇。"],
 ["pear has","It looks like a giraffe!","看起来像只长颈鹿！"],
 ["snowman","How about a strawberry?","用一颗草莓怎么样？"],
 ["postcard","I'd draw the lighthouse.","我会画那座灯塔。"],
 ["which trip","I'd head straight for the coast.","我会直接去海边。"],
 ["bread turtle","How about Crumbs?","给它起名叫面包屑怎么样？"],
 ["crust","I save the crust for last.","我把面包皮留到最后吃。"],
 ["corners","I start with the corners.","我先从四个角拼起。"],
 ["while you wait","I like to sketch people.","我喜欢画人物速写。"],
 ["button","Would a little shell work?","用一个小贝壳行吗？"],
 ["very small dragon","A big, deep voice!","给它配个低沉响亮的声音！"],
 ["bike bell","A soft one, please.","我想要声音轻一点的。"],
 ["would you ride","I'd ride along the shore.","我会沿着海岸骑车。"],
 ["coin","How about a dolphin?","海豚怎么样？"],
 ["throw away","I'd keep a handwritten note.","我会留着手写的便条。"],
 ["umbrella","Maybe someone washed it.","也许有人刚洗过它。"],
 ["mystery","I always suspect the gardener.","我总是怀疑园丁。"],
 ["happy day","Yellow feels like sunshine.","黄色让我想到阳光。"],
 ["remind you of someone","Roses make me think of my mom.","玫瑰让我想起妈妈。"],
 ["pizza","Let's split it!","我们分着吃吧！"],
 ["what dish","Hot pot is better with friends.","火锅和朋友一起吃更香。"],
 ["map of our town","I'd start with the pier.","我会先画码头。"],
 ["letter from","An old friend from school.","一位学生时代的老朋友。"],
 ["step into","I'd walk right into the forest.","我会走进那片森林。"],
 ["what sound","I'd add the sound of gulls.","我会加上海鸥的叫声。"],
 ["aisle seat","I love a window seat too.","我也喜欢靠窗的座位。"],
 ["train ticket","I'd take the train up north.","我会坐火车去北方。"],
 ["sofa","Sure! You can be the captain.","好呀！你来当船长。"],
 ["moon eats","Pancakes shaped like stars!","像星星一样的煎饼！"],
 ["look for on the beach","I look for bits of sea glass.","我会找海玻璃碎片。"],
 ["set the pace","Sure. Let's start slow.","好啊。我们慢慢起跑。"],
 ["light changes so fast","How do you paint the sunset?","你是怎么画日落的？"],
 ["up to your ear","Yes! I can hear the sea.","会呀！我能听见大海。"],
 ["sunrise or","Dusk. I'm not a morning person.","黄昏吧。我不习惯早起。"],
 ["along to the rain","Only when nobody's watching!","只有在没人看的时候！"],
 ["two colors","I'd mix green and blue.","我会把绿色和蓝色混在一起。"]]
const FOLLOW_UP=[
 ["give it a name","How about calling it Maple?","叫它枫叶怎么样？"],
 ["draw next","I'd add a little cloud.","我还会加一朵小云。"],
 ["for the spots","How about chocolate chips?","用巧克力豆怎么样？"],
 ["bird eats it","I'd give it five minutes.","我估计五分钟。"],
 ["sunrise or sunset","Sunset. I love those colors.","日落吧。我喜欢那些颜色。"],
 ["start with the eyes","I draw the face first.","我先画脸。"],
 ["who wrote it","A friend from school.","一位同学。"],
 ["muddy handle","Maybe they dropped it.","也许他们把伞掉在地上了。"],
 ["pick for her","She loves pink.","她喜欢粉色。"],
 ["in the pot first","Let's start with mushrooms.","先放蘑菇吧。"],
 ["first letter","I'd ask how they've been.","我会问他们最近过得怎么样。"],
 ["can you see it","Yes, right by the trees.","能看到，就在树旁边。"],
 ["where are we sailing","To a secret island!","去一座神秘的小岛！"],
 ["extra syrup","Of course! One star coming up.","当然！一颗星星马上就好。"],
 ["steady beat","Only if you count me in.","你帮我数拍子才行。"],
 ["deep water","Yes, a little navy blue.","对，加一点藏蓝色。"],
 ["butter or salt","Butter, please. Just a little.","请加一点黄油。"],
 ["keep it a secret","Of course. I won't tell anyone.","当然。我不会告诉别人。"],
 ["breathe out","Yes, nice and slowly.","是的，慢慢呼气。"],
 ["one eye closed","I keep both eyes open.","我用双眼看。"],
 ["shall we put them by the window?","Yes, they'll get more sun there.","好呀，那里阳光更足。"],
 ["red for the sail","I like that splash of color!","我喜欢那一抹亮色！"],
 ["tomato soup","I make a good potato salad.","我很会做土豆沙拉。"],
 ["mix in","Yes, just a few daisies.","好呀，加几朵小雏菊就好。"],
 ["who would you give","I'd give them to you.","我会送给你。"],
 ["add a ribbon","Yes, a thin gold ribbon.","会的，用一条细金色丝带。"],
 ["bow would","Pale green would be nice.","浅绿色应该很好看。"],
 ["colors would you pick","Pink and white, I think.","我想选粉色和白色。"],
 ["lovely by the water","I agree. Shall we try yellow?","我也觉得。试试黄色好吗？"],
 ["foreground","Yes, a little fishing boat.","会的，画一条小渔船。"],
 ["make it at home","Sometimes. Do you cook?","偶尔做。你会做饭吗？"],
 ["where would you sail","I'd sail to the lighthouse.","我会驶向灯塔。"],
 ["call it","Let's call it Maple.","叫它枫叶吧。"],
 ["your day","It's going well. How about you?","今天过得不错。你呢？"],
 ["got you into","A friend got me interested.","是朋友让我对它产生了兴趣。"],
 ["get into it","A friend showed me how.","一位朋友教了我。"],
 ["first choice","Because it makes me smile.","因为它让我开心。"],
 ["what do you love","I love how it makes me feel.","我喜欢它带给我的感觉。"],
 ["how was it","It was fun. I'd do it again!","很好玩。我还想再试一次！"],
 ["best part","The best part was the company.","最棒的是有人相伴。"],
 ["what do you draw","I like drawing little birds.","我喜欢画小鸟。"],
 ["what do you grow","I grow tomatoes in pots.","我在花盆里种番茄。"],
 ["what helps you relax","A quiet walk helps me relax.","安静地散步能让我放松。"],
 ["what gets your feet","A good drum beat.","有节奏的鼓点。"],
 ["what do you collect","I collect postcards.","我收集明信片。"],
 ["what catches your eye","The light on the water.","水面上的光。"],
 ["you're welcome","I'd love to hear more.","我想再听听。"],
 ["see you","See you tomorrow!","明天见！"]]
# Shared outings change with the setting. Phone news stays attributed to the
# speaker, without suggesting that the listener attended the event.
const OUTINGS={
 "flowers":[["I'd pick yellow sunflowers.","我会选黄色的向日葵。"],["White lilies would stand out.","白色的百合会很显眼。"]],
 "meal":[["I'd order a slice of cake.","我想点一块蛋糕。"],["I'd pack a cheese sandwich.","我会带一份奶酪三明治。"]],
 "museum":[["I'd hang a painting of the sea.","我会挂一幅海景画。"],["I'd start with the blue sky.","我会先画蓝天。"]],
 "camping":[["I'd grill some corn.","我会烤玉米。"],["I'd pitch my tent farther back.","我会把帐篷搭得更靠后些。"]],
 "stars":[["I love looking for shooting stars.","我喜欢找流星。"],["Yes! Can we spot the Kite?","好呀！能找到风筝吗？"]],
 "darts":[["I take a slow breath first.","我先慢慢吸一口气。"],["I'd wait for the wind to drop.","我会等风小一点。"]],
 "pool":[["I aim for the center.","我瞄准中心。"],["I think the waves would help.","我觉得海浪声会有帮助。"]]}
const NEWS={
 "bowling":["I was nervous on the last throw.","最后一投时我很紧张。"],
 "racing":["The first jump was scary!","第一跳好吓人！"],
 "fishing":["It nearly got away!","它差点跑掉！"],
 "travel":["I'd love to visit the coast again.","我想再去一次海边。"],
 "college":["I'm still finding my way around.","我还在熟悉环境。"],
 "business":["I'd love to sell handmade gifts.","我想卖手工礼物。"],
 "cottage":["I'd paint it a deep green.","我会把它刷成深绿色。"],
 "park":["I'd love a picnic area.","我希望有一片野餐区。"],
 "pottery":["Yes, it kept wobbling.","是的，它一直在晃。"],
 "train":["I felt like a real driver.","我感觉自己像个真正的司机。"],
 "power":["The lamp by my bed.","我床边的灯。"],
 "school":["They noticed every little bug.","连小虫子他们都注意到了。"]}
const FREE=[
 ["What do you like to do for fun?","你平时喜欢做什么？"],
 ["Would you like some coffee?","想喝杯咖啡吗？"],
 ["Can you see the boats from here?","从这里能看到船吗？"],
 ["What about you?","那你呢？"]]

static func example(s):
 var line=s.line.to_lower()
 for row in FOLLOW_UP:
  if row[0] in line and row[1]!=s.last:return [row[1],row[2]]
 var topic=s.event.get("topic","")
 if topic!="" and s.event.line in s.line:
  if topic in OUTINGS:return OUTINGS[topic][int(s.place=="Harbor")]
  if topic in NEWS:return NEWS[topic]
 for row in STARTERS:
  if row[0] in line and row[1]!=s.last:return [row[1],row[2]]
 var i=3 if s.phase=="reply" else (2 if s.place=="Harbor" else 1)
 if s.last==FREE[i][0]:i=0 if i!=3 else (2 if s.place=="Harbor" else 1)
 return FREE[i]

static func tip(correction):
 var tip_en=correction.get("tip","")
 if "really like" in tip_en:return "表达特别喜欢时，可以用 really like。"
 if "job title" in tip_en:return "单数职业名称前要用 a 或 an。"
 return "说过去发生的事，动词要用过去式。"
