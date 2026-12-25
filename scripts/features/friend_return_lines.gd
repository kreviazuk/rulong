extends RefCounted

const Lines=preload("res://scripts/features/friend_lines.gd")
const Cases=preload("res://scripts/features/friend_cases.gd")

# When the last activity was a favorite, each friend has their own follow-up.
# The placeholder recalls the last outing, never the new choice on the table.
const PERSONAL={
 1:[2, # Mia
  ["I drew our %s in miniature. Want to see tiny paintings at the museum?","我把咱们的%s画得小小的。一起去美术馆看小画吗？"],
  ["I liked leaning in together to spot all those tiny details.","一起凑近看，发现了好多小细节，真开心。"]],
 2:[0, # Arthur
  ["Our %s look great next to my mint. Want to catch up at the diner?","咱们的%s真配我那盆薄荷。去餐厅聊聊近况吗？"],
  ["It felt like sharing a meal at home. I'll save you some mint!","就像在家一起吃饭一样自在。给你留点薄荷！"]],
 3:[0, # Kai
  ["A duck in the painting of the %s? Can we settle this at the diner?","那幅%s里藏着只小鸭？去餐厅聊聊，看谁说得对？"],
  ["Thanks for playing along. Even my pears look like ducks to me!","谢谢你陪我猜。我连摊上的梨都看成小鸭了！"]],
 4:[1, # Olivia
  ["I put the %s on a postcard. Shall we arrange flowers for the inn?","我把%s画上了明信片。一起给旅舍插束花好吗？"],
  ["I'll tell our guests the story of how we picked these colors.","我要给住客讲讲，咱们是怎么挑出这些颜色的。"]],
 5:[1, # Louis
  ["That %s inspired my turtle buns. Shall we try flower arranging for new ideas?","上次吃%s时想到了乌龟面包。去插花找新点子吗？"],
  ["I can already picture those petals in dough. Thanks for the idea!","我都能想象面团做成花瓣的样子了。谢谢你的点子！"]],
 6:[2, # Chloe
  ["Our %s fit like puzzle pieces. Want to look for patterns at the museum?","咱们摆%s就像拼拼图。去美术馆找找图案吗？"],
  ["I forgot all about the busy waiting room. Thanks for the quiet break.","和你安静地逛了一圈，连忙碌的候诊室都忘了。"]],
 7:[2, # Emma
  ["My sock puppets miss our %s! Help me find a backdrop at the museum?","我的袜子手偶想念咱们的%s啦！去美术馆挑个背景吗？"],
  ["I can hear my class cheering already. Thanks for helping with the show!","仿佛听见孩子们的欢呼了。谢谢你帮我准备手偶戏！"]],
 8:[1, # Hugo
  ["That %s gave me an idea. Want to arrange flowers for my bike basket?","吃%s时我有了个主意。给我的自行车前篮插束花吗？"],
  ["My old bike's going to turn heads. We make a pretty good team!","这下我的旧车可要出风头了。咱俩真有默契！"]],
 9:[1, # Leo
  ["I drew the %s on a coin. Want to arrange flowers for the other side?","我把%s画在硬币上了。插束花给另一面当图案吗？"],
  ["I'd keep a coin with our flowers on it forever.","要是硬币上有咱们的花，我一定会好好珍藏。"]],
 10:[0, # Rosa
  ["I found a clue in the painting of the %s. Can we talk it over at the diner?","那幅%s里有条线索。一起去餐厅讨论一下吗？"],
  ["Every mystery needs a good team. I'm glad you're on mine.","解谜要有好搭档，真高兴有你。"]],
 11:[2, # Daisy
  ["I miss the colors of our %s. Want to look for them at the museum?","还记得咱们的%s吗？想去美术馆找找同样的颜色吗？"],
  ["You found colors I would have walked right past. Thanks for showing me!","要不是你指给我看，我就错过那些颜色啦！"]],
 12:[1, # Oscar
  ["Remember that %s? Want to make a bouquet for the diner's big table?","还记得上次的%s吗？一起给餐厅的大桌子插束花吧？"],
  ["Our flowers will give everyone at the table something to talk about!","有了咱们的花，一桌子人就有话聊啦！"]],
 13:[0, # June
  ["I drew the %s on an envelope. Want to see my little map over a meal?","我把%s画在信封上了。一起吃个饭，看看我的小地图吗？"],
  ["I put our table on the map, right where we sat!","我把咱们那桌标在地图上了，就是咱们坐的地方！"]],
 14:[0, # Eli
  ["What's beyond the %s? Want to make up a story about it at the diner?","%s那边有什么？去餐厅一起编个故事吗？"],
  ["I'm keeping our ending for my next museum tour. It made me smile.","咱们编的结局让我笑了，下次讲解我要讲给大家听。"]],
 15:[2, # Ben
  ["I drew our %s beside my train tickets. Up for a trip to the museum?","我在车票旁画了上次的%s。一起去美术馆逛逛吗？"],
  ["That's another page for my scrapbook. Thanks for coming along!","剪贴簿里又多了一页。谢谢你陪我一起去！"]],
 17:[0, # Frank
  ["I found a shell to match our %s. Can I show you over a meal?","找到和咱们的%s很配的贝壳了。一起吃饭时给你看好吗？"],
  ["Even in a busy diner, we could hear the sea in that shell.","餐厅那么热闹，咱们还是听见了贝壳里的海浪声。"]],
 18:[1, # Ivy
  ["I ran past the diner where we had that %s. Want to make a bouquet together?","跑步时路过咱们吃%s的餐厅了。一起去插花吗？"],
  ["It's fun slowing down with a friend for a change. Thanks for joining me!","偶尔和朋友一起慢下来也真好。谢谢你来！"]],
 19:[2, # Noah
  ["I tapped out a beat over that %s. Want to find rhythms in art at the museum?","吃%s时我敲出了一段节奏。去美术馆找找画里的节奏吗？"],
  ["I never knew a quiet room could sound like music. Thanks for listening!","原来安静的展厅也有音乐。谢谢你陪我听！"]],
 20:[2, # Lily
  ["Our %s inspired my painting. Come see it at the museum?","我用%s的配色画了幅画。去美术馆看吗？"],
  ["I'm glad you recognized our bouquet's %s in my painting!","你认出了画里那束花的%s，真开心！"]]
}

# The colors belong to the petals and bow of the previous bouquet.
const LILY=[
 [["white daisies and blue bow","白雏菊和蓝丝带"],["white and blue","白色和蓝色"]],
 [["yellow sunflowers and gold bow","黄向日葵和金丝带"],["yellow and gold","黄色和金色"]],
 [["pink tulips and red bow","粉色郁金香和红丝带"],["pink and red","粉色和红色"]]
]

# Otherwise the friend suggests their favorite. Rows are the previous activity,
# keys are the destination, and each pair holds an invitation and a thank-you.
const GENERAL=[
 {
  1:[["I enjoyed our chat over that %s. Want to make a bouquet together?","上次吃%s聊得真开心。一起去插花吗？"],
     ["Thanks for helping me pick the colors. We did well together!","谢谢你帮我挑颜色。咱们配合得真好！"]],
  2:[["That %s was good, but the stories were even better. Museum trip?","上次的%s好吃，故事更精彩。一起去看展吗？"],
     ["I liked finding stories in the paintings with you.","和你一起找画里的故事，真开心。"]]
 },
 {
  0:[["Remember our %s? I'd like to catch up over a meal. Join me?","还记得咱们的%s吗？一起吃个饭，聊聊近况好吗？"],
     ["A good meal and a good friend. Thanks for coming!","吃得开心，又有好朋友作伴。谢谢你来！"]],
  2:[["Our %s had such lovely colors. Want to see some art at the museum?","咱们的%s颜色真好看。一起去美术馆看画吗？"],
     ["I enjoyed seeing which colors caught your eye.","真开心，知道了哪些颜色最吸引你。"]]
 },
 {
  0:[["I keep thinking about the %s we framed. Want to chat at the diner?","我总想起咱们装裱的那幅%s。一起去餐厅聊聊吗？"],
     ["I could talk about art with you for hours. Thanks for the company!","跟你聊起画来总有说不完的话。谢谢你陪我！"]],
  1:[["Remember the painting of the %s? Shall we try arranging flowers?","还记得那幅%s吗？要不要一起试试插花？"],
     ["Picking flowers with you was like painting with real petals.","和你一起挑花，就像用真的花瓣作画。"]]
 }
]

static func _id(value)->bool:
 return (value is int or value is float) and is_finite(value) and value>=0 and value<=20 and value==int(value)

static func next_kind(who,previous)->int:
 if not _id(who) or not PERSONAL.has(int(who)) or not _id(previous) or previous>2:return -1
 var favorite=Lines.favorite(who)
 return PERSONAL[int(who)][0] if favorite==previous else favorite

static func _line(who,previous,index,part)->Array:
 var dest=next_kind(who,previous)
 if dest<0 or not _id(index) or index>2:return []
 var id=int(who)
 var kind=int(previous)
 var personal=kind==Lines.favorite(id)
 var lines=PERSONAL[id][part+1] if personal else GENERAL[kind][dest][part]
 var detail
 if id==20 and personal:detail=LILY[int(index)][part]
 elif part==0:
  var scene=Cases.get_case(kind,int(index))
  detail=Cases.OPTIONS[kind][0][scene.goal[0]]
 else:return lines
 return [lines[0]%detail[0].to_lower(),lines[1]%detail[1]]

static func invite(who,previous,index)->Array:
 return _line(who,previous,index,0)

static func reply(who,previous,index)->Array:
 return _line(who,previous,index,1)
