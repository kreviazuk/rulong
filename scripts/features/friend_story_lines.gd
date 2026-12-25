extends RefCounted

# Friend IDs and path order are part of the story record. In both paths the
# friend has a way forward. Path 0 offers support, path 1 suggests a new idea.
const STORIES={
 1:{ # Mia
  "title":"小小的花签","place":10,
  "ask":["I drew a whole garden on this tiny gift tag. Is it too crowded?","我把整座花园画上了这张小花签。是不是太挤了？"],
  "paths":[
   {"say":["I like the little daisies. Can I watch you draw?","我喜欢那些小雏菊。能看你画吗？"],
    "reply":["Pull up a chair. I draw each petal with a single stroke.","搬把椅子来吧。每片花瓣我都是一笔画成的。"],
    "after":["A shopper found the daisy I hid on the back and asked for six more tags!","有人发现了我藏在背面的雏菊，又要了六张花签！"],
    "token":["Daisy gift tag","雏菊花签"]},
   {"say":["How about a single leaf stamp in the corner?","在角落盖一枚叶子印章怎么样？"],
    "reply":["That would leave room for a message. I'll try a mint leaf.","这样就有地方留言了。我试试薄荷叶的图案。"],
    "after":["A shopper borrowed my leaf stamp to make a trail all the way across the tag!","有位客人借了叶子印章，在花签上印出了一条小路！"],
    "token":["Leaf stamp","叶子印章"]}
  ]},
 2:{ # Arthur
  "title":"窗台挤满了","place":10,
  "ask":["My mint has taken over the windowsill. I hate to throw any of it away.","薄荷占满了窗台，哪一株我都舍不得扔。"],
  "paths":[
   {"say":["I'd be happy to give one a home.","我很乐意带一株回去养。"],
    "reply":["Pick a pot! That little one already has two new leaves.","挑一盆吧！小的那盆已经长出两片新叶了。"],
    "after":["My neighbors saw the pot I set aside for you. Three more plants found homes!","邻居看到我给你留的小盆，又有三株薄荷找到新家啦！"],
    "token":["Mint pot","薄荷小盆"]},
   {"say":["Why not bag the spare leaves for the market?","把多的叶子装袋带去市场怎么样？"],
    "reply":["I have some paper bags. I'll draw a green leaf on each one.","我有些纸袋，每个上面都画一片绿叶吧。"],
    "after":["I traded two bags of mint for basil seeds. Now I need another windowsill!","我用两袋薄荷换了罗勒种子。这下又缺一个窗台了！"],
    "token":["Leaf-print bag","绿叶纸袋"]}
  ]},
 3:{ # Kai
  "title":"梨子像谁","place":2,
  "ask":["I made a duck out of a pear for my stall. Everyone thinks it's a potato!","我给摊位做了只梨子小鸭，大家却都说像土豆！"],
  "paths":[
   {"say":["I can see the duck! I'll help you show it off.","我看得出是小鸭！我陪你摆出来吧。"],
    "reply":["You'll have to do the quacking. I'll be laughing too hard.","得靠你来学鸭叫了，我肯定会笑个不停。"],
    "after":["We got a whole row of pear ducks. People kept bringing me pears with long necks!","大家不停送来长脖子的梨，摊上都排出一队小鸭了！"],
    "token":["Pear duck","梨子小鸭"]},
   {"say":["Try giving an apple long ears to make a rabbit.","给苹果加两只长耳朵，做成兔子吧。"],
    "reply":["I could leave the red peel on the ears so they stand out.","我可以把耳朵上的红果皮留着，这样更显眼。"],
    "after":["My apple rabbit got a name! The other stall owners voted for Pip.","我的苹果兔有名字了！隔壁摊主们投票选了皮普。"],
    "token":["Apple rabbit","苹果兔"]}
  ]},
 4:{ # Olivia
  "title":"空白的背面","place":3,
  "ask":["My favorite postcard has a blank back. I'm starting to forget that trip.","我最爱的明信片背面是空白的。那趟旅行都快记不清了。"],
  "paths":[
   {"say":["Tell me what you remember. I'm all ears.","还记得什么就讲给我听吧。"],
    "reply":["There's a lighthouse on the front. Oh, I remember the foghorn!","正面有座灯塔。啊，我想起雾笛声了！"],
    "after":["I wrote down the sound of that foghorn. A guest knew the harbor from that alone!","我写下了雾笛声。有位住客光凭声音就认出了那个港口！"],
    "token":["Lighthouse postcard","灯塔明信片"]},
   {"say":["Could you mail it to someone who was there?","要不把它寄给当时也在那里的人？"],
    "reply":["I still write to the innkeeper. I'll use my best blue envelope.","我还和那家旅舍的老板通信呢。我要用最漂亮的蓝信封。"],
    "after":["The card came back with a sketch of the view from my old room!","明信片寄回来了！背面画着当时从我房间望出去的风景。"],
    "token":["Blue envelope","蓝信封"]}
  ]},
 5:{ # Louis
  "title":"消失的龟脚","place":4,
  "ask":["My turtle buns puff up so much that their feet disappear. Should I give up?","乌龟面包一烤就鼓起来，脚都看不见了。我该放弃吗？"],
  "paths":[
   {"say":["Keep going. I'll try the next batch with you.","接着做吧，下一炉我陪你一起试。"],
    "reply":["Deal. Let's see if we can catch the moment the feet vanish.","说好了。咱们看看龟脚到底是什么时候不见的。"],
    "after":["I made the legs longer. All four feet stuck out, and the buns sold out!","我把腿做长了点，四只脚都露出来了，面包也卖光了！"],
    "token":["Turtle bun","乌龟面包"]},
   {"say":["What if you curled the dough into a snail shell?","把面团卷成蜗牛壳怎么样？"],
    "reply":["A snail! That's one little creature that won't need any feet.","蜗牛！这小家伙正好不用做脚。"],
    "after":["My snail buns were a hit. People unrolled the shells to eat them!","蜗牛面包大受欢迎，大家把壳一圈圈拆开吃！"],
    "token":["Snail bun","蜗牛面包"]}
  ]},
 6:{ # Chloe
  "title":"缺了一角","place":9,
  "ask":["The library's old puzzle is missing a corner. It was my favorite part of the sky.","图书馆的旧拼图缺了一角，偏偏是我最喜欢的那片夜空。"],
  "paths":[
   {"say":["I'll stay and look for the missing piece with you.","我留下来陪你找那块拼图。"],
    "reply":["Thank you. I was about to give up on that little moon.","谢谢你，我都快放弃找那轮小月亮了。"],
    "after":["I found the moon tucked inside a book. Someone had used it as a bookmark!","我在一本书里找到了月亮。原来有人把它当书签了！"],
    "token":["Moon puzzle piece","月亮拼片"]},
   {"say":["How about filling the gap with a star sticker?","用一张星星贴纸补上空缺怎么样？"],
    "reply":["A star would fit nicely. I could put one on a piece of card.","星星很合适。我可以把它贴在一小块卡纸上。"],
    "after":["Readers added more stars around the edge. The puzzle has its own Milky Way!","读者们沿边又贴了不少星星。拼图有自己的银河了！"],
    "token":["Star sticker","星星贴纸"]}
  ]},
 7:{ # Emma
  "title":"忘词的手偶","place":6,
  "ask":["I know every line, but I freeze as soon as my sock puppet goes onstage.","台词我全记得，可袜子手偶一上台，我就说不出话。"],
  "paths":[
   {"say":["I'll be your audience while you practice.","你排练的时候，我来当观众。"],
    "reply":["Just one friendly face? I think I can manage that.","台下只有一张熟悉的笑脸？我觉得能行。"],
    "after":["My striped puppet told the whole story. The class even asked for an encore!","条纹手偶把故事讲完了，全班还喊着要再来一次！"],
    "token":["Striped sock puppet","条纹手偶"]},
   {"say":["Could your puppet tell the story without words?","让手偶不用台词讲故事行吗？"],
    "reply":["I could make its red bow wiggle whenever it's excited!","它一激动，我就让它的红蝴蝶结抖起来！"],
    "after":["The bow got a laugh every time it moved. Now the class wants to try mime.","蝴蝶结一动大家就笑。现在全班都想试试演哑剧。"],
    "token":["Red bow","红蝴蝶结"]}
  ]},
 8:{ # Hugo
  "title":"安静的车铃","place":7,
  "ask":["My old bike bell won't ring. I know it's worn out, but I miss that sound.","旧车铃不响了。我知道它用旧了，可还是想听那声响。"],
  "paths":[
   {"say":["Let's take it apart together and have a look.","咱们一起拆开看看吧。"],
    "reply":["You hold the little screws. I always lose one under the bench.","你帮我拿着小螺丝吧，我总有一颗会掉到桌子底下。"],
    "after":["One drop of oil did it! A friend heard my bell and knew it was me around the bend.","一滴油就好了！我还没转过弯，朋友听见铃声就知道是我。"],
    "token":["Brass bike bell","铜车铃"]},
   {"say":["Why not turn the bell into a wind chime?","为什么不把车铃改成风铃呢？"],
    "reply":["I could hang a few silver spoons under the bell.","我可以在铃下面挂几把银色的小勺子。"],
    "after":["The wind chime rings by the garage door. People stop to hear the spoons sing.","风铃在车行门口响起来了。路人都停下听勺子唱歌。"],
    "token":["Silver wind chime","银风铃"]}
  ]},
 9:{ # Leo
  "title":"硬币上的尾巴","place":8,
  "ask":["The animal on this coin is almost worn away. All I can see is a tail.","这枚硬币上的动物快磨没了，只看得见一条尾巴。"],
  "paths":[
   {"say":["Let's go through your collection together.","咱们一起翻翻你的收藏吧。"],
    "reply":["Good idea. I might have another coin from the same year.","好啊，我也许还有一枚同年的硬币。"],
    "after":["I found a match! It's a flying fish. Those tiny wings were fins all along.","找到一样的了！是条飞鱼，那对小翅膀原来是鱼鳍。"],
    "token":["Fish coin","小鱼硬币"]},
   {"say":["Try making a pencil rubbing of the tail.","试着用铅笔把尾巴拓下来吧。"],
    "reply":["I'll put thin paper over it. Maybe there's a pattern I missed.","我在上面铺层薄纸。说不定有我没看清的花纹。"],
    "after":["The rubbing showed a fish tail with three stripes. I drew it on my coin album!","拓印上有条带三道纹的鱼尾。我把它画在集币册上了！"],
    "token":["Fish tail rubbing","鱼尾拓印"]}
  ]},
 10:{ # Rosa
  "title":"太早破的案","place":9,
  "ask":["My book club guessed the thief on page one. Is the key in my story too big a clue?","读书会翻开第一页就猜出了小偷。钥匙这条线索太明显了吗？"],
  "paths":[
   {"say":["I like the key. Read me the rest of the story.","我喜欢那把钥匙。把后面也读给我听吧。"],
    "reply":["Wait till you hear what it opens. That's my favorite bit.","等你听到它能打开什么就知道了，那段是我的最爱。"],
    "after":["I kept the brass key. Nobody guessed it opened a music box full of buttons!","我保留了那把铜钥匙。没人猜到它能打开装满纽扣的音乐盒！"],
    "token":["Brass key","黄铜钥匙"]},
   {"say":["What if you left a footprint instead of a key?","把钥匙换成一个脚印怎么样？"],
    "reply":["A muddy print on a bookmark! Who'd put a shoe on a book?","书签上有个泥脚印！谁会把鞋放到书上呢？"],
    "after":["Everyone compared shoes until the last page. The thief wore a borrowed pair!","大家比着鞋底一直读到最后。小偷穿的鞋是借来的！"],
    "token":["Footprint bookmark","脚印书签"]}
  ]},
 11:{ # Daisy
  "title":"短短的花茎","place":10,
  "ask":["I cut my sunflowers too short for the tall vases. They're still so bright!","向日葵剪得太短了，放不了高花瓶。可花还这么鲜亮！"],
  "paths":[
   {"say":["I'll help you find jars that fit them.","我帮你找大小合适的罐子吧。"],
    "reply":["I saved a few jam jars. Let's see how the flowers look in those.","我留了几个果酱瓶，咱们试试看摆进去什么样。"],
    "after":["Each jar held one sunflower. Now every shop on the block has a bit of sunshine!","一个瓶子插一朵，这条街上的每家店都分到了一点阳光！"],
    "token":["Sunflower in a jar","瓶装向日葵"]},
   {"say":["Would those short stems work in a wreath?","这些短花茎能用来编花环吗？"],
    "reply":["They're just long enough to tuck into a ring of leaves.","这长度刚好能把花插进一圈叶子里。"],
    "after":["I hung the wreath in the doorway. People keep posing inside it for photos!","我把花环挂在门口了。大家都把脸伸到中间来拍照！"],
    "token":["Yellow wreath","黄色花环"]}
  ]},
 12:{ # Oscar
  "title":"安静的长桌","place":11,
  "ask":["People share a table at my diner, but nobody talks. I wish they'd get to know each other.","餐厅里大家拼桌却不说话。我真希望他们能互相认识。"],
  "paths":[
   {"say":["I'll sit with them and get the conversation going.","我去和他们一起坐，先开个话头。"],
    "reply":["I'll bring the soup over. You can tell them about my giant spoon.","我来端汤。你可以讲讲我那把大勺子的事。"],
    "after":["Your story about my wooden spoon got two strangers swapping soup recipes!","你讲完木汤勺的故事，两个陌生人就开始交流做汤的秘诀了！"],
    "token":["Wooden soup spoon","木汤勺"]},
   {"say":["Try putting a fun question on each table.","试试在每张桌子上放个有趣的问题。"],
    "reply":["I'll start with this one. What would you name a soup?","先用这个问题吧。你会给一道汤起什么名字？"],
    "after":["One table voted for Foggy Bay Soup. They drew a little boat on the question card!","有桌客人投票选了海湾迷雾汤，还在问题卡上画了条小船！"],
    "token":["Question card","问号桌卡"]}
  ]},
 13:{ # June
  "title":"装不下的地图","place":12,
  "ask":["I drew a map on an envelope for a new neighbor. There's no room for the address!","我给新邻居在信封上画了地图，结果没地方写地址了！"],
  "paths":[
   {"say":["Let's walk the route and pick out the landmarks.","咱们一起走一遍，挑几个地标吧。"],
    "reply":["Bring a pencil. I'll let you mark the turns that stand out.","带支铅笔吧，显眼的转弯处由你来标。"],
    "after":["Our neighbor found the post office just by following the two signs we drew!","新邻居只看咱们画的两个路标就找到了邮局！"],
    "token":["Signpost envelope","路标信封"]},
   {"say":["How about folding the map and putting it inside?","把地图折好放进信封里怎么样？"],
    "reply":["Then I could draw the whole town, even the little side streets!","那我就能画下整座小镇，连小巷也能画进去！"],
    "after":["My map came back with a shortcut drawn in. The new neighbor taught me a new route!","地图寄回来时多了条近路。新邻居还教了我一条新路线！"],
    "token":["Folded map","折叠地图"]}
  ]},
 14:{ # Eli
  "title":"没人举手","place":13,
  "ask":["I ask visitors what they see in the harbor painting, but nobody raises a hand.","我问大家从港口那幅画里看到了什么，可没人举手。"],
  "paths":[
   {"say":["I'll join your tour and be the first to speak.","我来听你讲解，第一个开口。"],
    "reply":["Tell me about the gull in the corner. I bet others missed it.","讲讲角落里那只海鸥吧。我猜别人还没注意到它。"],
    "after":["After you pointed out the gull, a visitor spotted its shadow on a sail!","你指出海鸥后，一位观众又在船帆上发现了它的影子！"],
    "token":["Seagull art card","海鸥画片"]},
   {"say":["Try giving everyone a paper tube to look through.","给大家一人发个纸筒，让他们透过纸筒看。"],
    "reply":["Like little telescopes! Each person could explore one small patch.","就像小望远镜！每个人都能仔细看一小块地方。"],
    "after":["A visitor found a tiny flag through the tube. We spent ages guessing whose it was.","有人用纸筒发现了一面小旗。我们猜了好久那是谁的旗子。"],
    "token":["Paper telescope","纸望远镜"]}
  ]},
 15:{ # Ben
  "title":"褪色的车票","place":14,
  "ask":["The first train ticket in my scrapbook is fading. Soon I won't be able to read it.","剪贴簿里第一张火车票褪色了，快看不清上面的字了。"],
  "paths":[
   {"say":["I'll sketch the ticket while you tell me about the trip.","你讲讲那趟旅行，我来手绘这张票。"],
    "reply":["I had a window seat. I can still count the tunnels in my head.","我坐在窗边。到现在我还能数出经过了几个隧道。"],
    "after":["I slipped your handwritten ticket beside mine. I can almost hear that train again.","我把你手写的车票夹在原票旁，仿佛又听见那列火车了。"],
    "token":["Handwritten ticket","手写车票"]},
   {"say":["Why not stamp the date beside each ticket?","在每张车票旁边盖上日期章怎么样？"],
    "reply":["There's an old date stamp in my desk. I hope the wheels still turn.","我桌子里有个旧日期章，希望上面的滚轮还能转。"],
    "after":["I stamped every page and found two trips exactly a year apart, right down to the day!","每页盖好日期章，发现两次旅行刚好相隔一年，一天不差！"],
    "token":["Date stamp","日期印章"]}
  ]},
 17:{ # Frank
  "title":"碎掉的贝壳","place":13,
  "ask":["My favorite shell broke into pieces. I used to hold it to my ear to hear the sea.","我最喜欢的贝壳碎了。以前我常把它贴在耳边听海。"],
  "paths":[
   {"say":["I'll sit with you while you gather the pieces.","我陪你坐一会儿，一起把碎片收起来。"],
    "reply":["I have a little glass bottle. Will you hold it for me?","我有个小玻璃瓶，你能帮我拿着吗？"],
    "after":["When I tilt our little bottle, the pieces sound like waves on the beach.","我轻轻一斜小瓶子，里面的碎片就像浪花拍在沙滩上。"],
    "token":["Shell bottle","贝壳小瓶"]},
   {"say":["You could use the pieces to decorate a frame.","你可以用这些碎片装饰相框。"],
    "reply":["I've got a photo of the beach where I found that shell.","我有张海滩的照片，就是我捡到这枚贝壳的地方。"],
    "after":["The shell pieces catch the light around my photo. It looks like the tide is coming in!","照片周围的贝壳碎片一闪一闪，像海水涨潮了！"],
    "token":["Shell frame","贝壳相框"]}
  ]},
 18:{ # Ivy
  "title":"最后一名","place":11,
  "ask":["A new runner got left behind on our last run. I'm worried she won't come back.","上次跑步有个新来的姑娘落单了。我担心她不愿再来。"],
  "paths":[
   {"say":["I'll run with her so she has some company.","我和她一起跑，给她做个伴。"],
    "reply":["I'll be at the finish line with a flag for you both!","我就在终点举着小旗子等你们俩！"],
    "after":["You two crossed the line laughing. She asked to wave the flag on our next run!","你们俩笑着跑过终点。她还说下次想来挥旗呢！"],
    "token":["Finish flag","终点小旗"]},
   {"say":["How about matching wristbands for running pairs?","给结伴跑步的两个人戴同款手环怎么样？"],
    "reply":["Each pair can pick two colors. That'll make partners easy to spot.","每组可以选两种颜色，这样一眼就能找到同伴。"],
    "after":["She picked blue and gold. When the route split, her partner waited at the fork.","她选了蓝色和金色。跑到岔路时，搭档就在那里等她。"],
    "token":["Two-tone wristband","双色手环"]}
  ]},
 19:{ # Noah
  "title":"跟不上拍子","place":6,
  "ask":["It's my first time leading a band. I keep losing the beat when everyone joins in.","我第一次带大家合奏。每次大家一加入，我就乱了拍子。"],
  "paths":[
   {"say":["I'll tap out a steady beat for you.","我来帮你打个稳稳的拍子。"],
    "reply":["Here, try these wooden spoons. I can hear them over the whole band.","来，试试这几把木勺。大家一起演奏我也能听见。"],
    "after":["Your spoons kept us together right to the end. The band wants to keep that sound!","你的木勺让我们一路合拍到最后。大家都想留下这个声音！"],
    "token":["Rhythm spoon","节拍木勺"]},
   {"say":["Try starting with a shaker and adding one part at a time.","先摇沙锤，再一个声部一个声部地加。"],
    "reply":["That gives me time to hear each new sound before the next one starts.","这样我就能先听清每个新声音，再让下一个加入。"],
    "after":["The shaker got us started, and each player came in on cue. We even stopped together!","沙锤一响，大家依次准时加入。连收尾都整整齐齐！"],
    "token":["Shaker","沙锤"]}
  ]},
 20:{ # Lily
  "title":"画室外的风景","place":13,
  "ask":["I've never shown my paintings in public. What if nobody stops to look?","我从没公开展示过自己的画。要是没人停下来看呢？"],
  "paths":[
   {"say":["You can start small. I'd love to see one with a friend.","可以先小范围试试。我想带个朋友来看一幅。"],
    "reply":["Just the two of you? I could show you my little landscape.","就你们俩吗？我可以拿那幅小风景画给你们看。"],
    "after":["You both noticed the path I almost painted over. I'm glad I let you see it.","你们都注意到了那条差点被我涂掉的小路。幸好给你们看了。"],
    "token":["Small landscape","小幅风景画"]},
   {"say":["Why not ask the museum for a small exhibit?","要不问问美术馆能不能办个小展览？"],
    "reply":["There's a free wall by the door. I'll ask if I can hang three pictures.","门边有面空墙。我去问问能不能挂三幅画。"],
    "after":["My first show is up! A visitor stayed to sketch the view on my poster.","我的第一个画展办起来了！有人停下来临摹海报上的风景。"],
    "token":["Exhibit poster","展览海报"]}
  ]}
}

static func get_story(who)->Dictionary:
 if not (who is int or who is float) or not is_finite(who):return {}
 if who<1 or who>20 or who!=int(who):return {}
 return STORIES.get(int(who),{})
