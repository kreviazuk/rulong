extends RefCounted

# Each answer is an invitation to share an activity on the beach. The separate
# decision about the relationship happens after the scene, outside this data.
const DATES={
 1:{ # Mia
  "yes":["I'd love a date at White Sand Beach. I can draw tiny pictures in the sand!","我愿意去白沙滩约会！可以在沙上画小画呢。"],
  "ask":["I've drawn a tiny circle in the sand. What should we put inside?","我在沙上画了个小圆圈。里面放点什么好呢？"],
  "paths":[
   {"say":["Let's draw a sailboat small enough to fit.","画艘刚好能装进去的小帆船吧。"],
    "reply":["Your little boat even has a flag! I nearly missed it.","你画的小船还有面旗子呢！我差点没看到。"],
    "title":"指尖小帆船"},
   {"say":["How about a flower with shells for petals?","用贝壳当花瓣，摆朵花怎么样？"],
    "reply":["You found five shells the same size. I've never made such a tiny flower!","你找到了五个一样大的贝壳。我还没做过这么小的花呢！"],
    "title":"掌心贝壳花"}
  ]},
 2:{ # Arthur
  "yes":["A date at White Sand Beach? Yes! Even a gardener needs a break from weeding.","去白沙滩约会？好啊！园丁偶尔也想歇歇，不去拔草。"],
  "ask":["What would you put in a little garden made of sand?","要是在沙滩上堆一座小花园，你想在里面放什么？"],
  "paths":[
   {"say":["Let's make a winding path out of shells.","用贝壳铺一条弯弯的小路吧。"],
    "reply":["I like how our path winds all the way down to the water.","我喜欢咱们铺的这条小路，弯弯绕绕，一直通到海边。"],
    "title":"贝壳小径"},
   {"say":["Let's dig a little pond to catch the sunset.","挖个小池塘，把落日装进去吧。"],
    "reply":["The tide filled our pond. Now we've got a whole sunset in a tiny garden!","海水灌满了小池塘。咱们的小花园装下了整个落日！"],
    "title":"花园里的落日"}
  ]},
 3:{ # Kai
  "yes":["A date at White Sand Beach? Yes! I have a funny-looking pear to show you.","我愿意去白沙滩约会！我有只模样特别逗的梨想给你看。"],
  "ask":["Doesn't this pear look like a seal? How should we pose it for a photo?","这只梨像不像海豹？给它摆个什么姿势拍照好呢？"],
  "paths":[
   {"say":["Let's give it a pair of little shell flippers.","用贝壳给它做一对小鳍吧。"],
    "reply":["You got the flippers just right. It looks ready to dive in!","你摆的鳍刚刚好。看它，都准备跳进海里了！"],
    "title":"小海豹下水"},
   {"say":["Hold it up so it looks like it's balancing the sun.","举高一点，让它看起来像在顶太阳。"],
    "reply":["We got the sun right on its nose! That's going on my stall sign.","太阳刚好落在它鼻尖上！我要把这张照片放到摊位招牌上。"],
    "title":"鼻尖的太阳"}
  ]},
 4:{ # Olivia
  "yes":["I'd love to go on a date at White Sand Beach. I'll bring a blank postcard.","我很愿意去白沙滩约会。我会带张空白明信片。"],
  "ask":["What part of our time here should we put on this postcard?","咱们在这里的哪一刻最值得留在明信片上？"],
  "paths":[
   {"say":["Let's sketch the view from where we're sitting.","把咱们坐在这里看到的风景画下来吧。"],
    "reply":["You drew our shoes in the corner! That's how I'll remember this view.","你把咱们的鞋也画在角落了！我会这样记住这片海。"],
    "title":"鞋尖外的海"},
   {"say":["Let's each write down one sound we'll remember.","咱们各写下一种会记住的声音吧。"],
    "reply":["I wrote about the waves. You picked the gull that made us laugh!","我写的是海浪，你挑的是逗得咱们大笑的那只海鸥！"],
    "title":"有声音的明信片"}
  ]},
 5:{ # Louis
  "yes":["Yes, let's have our first date at White Sand Beach. I'll bake us some rolls!","好，第一次约会就去白沙滩吧。我给咱们烤几个小面包！"],
  "ask":["These rolls look like little boats on the plate. What else does our fleet need?","盘里的小面包像一艘艘小船。咱们的船队还缺什么？"],
  "paths":[
   {"say":["Let's fold paper napkins into sails.","用餐巾纸折几面帆吧。"],
    "reply":["A breeze caught your sail. For a second, I thought we'd lose a boat!","风把你折的帆吹起来了。我还以为有艘船要开走了呢！"],
    "title":"面包船扬帆"},
   {"say":["How about a little harbor around the plate?","在盘子周围建个小港口怎么样？"],
    "reply":["That sandy harbor even has a lighthouse. You thought of everything!","沙子堆的港口居然还有座灯塔。你想得真周到！"],
    "title":"小小面包港"}
  ]},
 6:{ # Chloe
  "yes":["I'd love a date at White Sand Beach. We could make a puzzle out of shells!","好呀，我愿意去白沙滩约会。咱们可以用贝壳玩解谜游戏！"],
  "ask":["We have six different shells. What kind of puzzle could we make?","咱们有六个不同的贝壳。能玩什么解谜游戏呢？"],
  "paths":[
   {"say":["Close your eyes and guess which shell I hide.","闭上眼，猜猜我藏起了哪一个贝壳。"],
    "reply":["I remembered the stripes but forgot the spots. You had me fooled!","我记住了条纹，忘了斑点。还真被你难住了！"],
    "title":"少了哪一枚"},
   {"say":["I'll start a pattern and you can finish it.","我先按规律摆几个，你来接着摆。"],
    "reply":["Big, small, small. It took me a minute to spot your pattern!","大、小、小。我想了一会儿才看出你的规律！"],
    "title":"贝壳的规律"}
  ]},
 7:{ # Emma
  "yes":["Yes! For our date at White Sand Beach, can my sock puppet make a guest appearance?","我愿意去白沙滩约会！能让我的袜子手偶客串一下吗？"],
  "ask":["My puppet's never seen the sea. How should we introduce them?","我的手偶还没见过大海呢。咱们怎么让它俩认识？"],
  "paths":[
   {"say":["You play the puppet. I'll be the voice of the sea.","你来演手偶，我来给大海配音。"],
    "reply":["I nearly dropped the puppet when the sea asked for a pair of socks!","大海开口讨袜子时，我差点笑得把手偶掉在地上！"],
    "title":"大海想穿袜子"},
   {"say":["Let's make a tiny stage and put on a silent show.","搭个小舞台，演一出无声的戏吧。"],
    "reply":["I loved the way you made a wave with your sleeve. My puppet waved back!","你用衣袖演的浪花真有趣，手偶也朝它挥手了！"],
    "title":"浪花小剧场"}
  ]},
 8:{ # Hugo
  "yes":["I'd love a date at White Sand Beach. I'll leave my toolbox at the garage for once!","我愿意去白沙滩约会！这回总算能把工具箱留在车行了。"],
  "ask":["Think we could build a tiny bike here without any tools?","不用任何工具，咱们能在这儿做辆迷你自行车吗？"],
  "paths":[
   {"say":["Let's use two round shells for the wheels.","拿两个圆贝壳当车轮吧。"],
    "reply":["One wheel's bigger than the other. We made an old-fashioned bike!","一个轮子比另一个大。咱们做出了老式自行车！"],
    "title":"一大一小的车轮"},
   {"say":["I'll draw a bike in the sand. You add a sail.","我在沙上画辆车，你给它添面帆。"],
    "reply":["A bike that runs on wind! I'd never have thought of that in the garage.","一辆靠风跑的车！在车行里我可想不到这个。"],
    "title":"长帆的单车"}
  ]},
 9:{ # Leo
  "yes":["A date at White Sand Beach? I'd love that. I'll show you my smallest coin.","去白沙滩约会？我很愿意。给你看我最小的那枚硬币。"],
  "ask":["If this beach had its own coin, what would you put on it?","如果这片海滩有自己的硬币，你会在上面画什么？"],
  "paths":[
   {"say":["Let's draw a gull with a fish in its beak.","画只嘴里叼着鱼的海鸥吧。"],
    "reply":["You even gave the fish a little grin. That's my favorite detail!","你还给小鱼画了个笑脸呢。我最喜欢这个细节！"],
    "title":"海鸥和笑脸鱼"},
   {"say":["Let's press a shell into the sand to make a coin.","把贝壳按进沙里，印一枚硬币吧。"],
    "reply":["Look at the ridges on our sand coin! They caught the light just like silver.","看沙币上这些纹路！照到阳光，跟银子一样亮。"],
    "title":"银光沙币"}
  ]},
 10:{ # Rosa
  "yes":["Yes, I'd love a date at White Sand Beach. I wonder what clues we'll find there!","好呀，我愿意去白沙滩约会。不知道能找到什么线索呢！"],
  "ask":["Those footprints stop halfway down the beach. How do we solve this mystery?","那串脚印走到沙滩一半就断了。这案子怎么破？"],
  "paths":[
   {"say":["Let's follow the footprints back to the start.","咱们沿着脚印往回走，去起点看看。"],
    "reply":["You spotted the second set of prints. Someone walked back in their own tracks!","你发现了第二层脚印！有人沿着自己的脚印走回去了。"],
    "title":"重叠的脚印"},
   {"say":["Let's each make up a wild explanation.","咱俩各想一个最离奇的解释吧。"],
    "reply":["I had a flying carpet. Your giant gull was even better!","我想到的是飞毯，你那只巨型海鸥更精彩！"],
    "title":"海滩奇案"}
  ]},
 11:{ # Daisy
  "yes":["Yes! Let's go on a date at White Sand Beach. I'll bring a few sunflowers.","好啊，咱们去白沙滩约会吧。我带上几朵向日葵。"],
  "ask":["What would make a good photo with these three sunflowers?","这三朵向日葵怎么拍才好看呢？"],
  "paths":[
   {"say":["Let's line them up like steps down to the sea.","把它们排成通向海边的台阶吧。"],
    "reply":["The smallest flower just brushed the water. You caught it at the perfect moment!","最小那朵刚好碰到水面。你拍得太是时候了！"],
    "title":"金色台阶"},
   {"say":["Let's frame that little boat with the petals.","用花瓣给那艘小船做个画框吧。"],
    "reply":["That white sail looks so bright between the petals. I'm keeping this picture!","花瓣之间那面白帆真亮。这张照片我要好好留着！"],
    "title":"花间白帆"}
  ]},
 12:{ # Oscar
  "yes":["I'd love to go on a date at White Sand Beach. Leave the picnic to me!","我很愿意去白沙滩约会。野餐就交给我吧！"],
  "ask":["One sandwich has cheese and one has roasted peppers. How should we share them?","一个三明治夹了奶酪，另一个夹了烤甜椒。怎么分呢？"],
  "paths":[
   {"say":["Let's trade halves so we can try both.","咱们各换一半，两种都能尝尝。"],
    "reply":["You saved me the crispy end. How did you know that's my favorite part?","你把脆脆的那头留给了我。怎么知道我最爱吃这部分？"],
    "title":"一人一半"},
   {"say":["Let's put both fillings in one big sandwich.","把两种馅放到一起，做个大三明治吧。"],
    "reply":["Cheese and peppers taste even better together. We just invented a special!","奶酪和甜椒一起吃更香。咱们刚发明了一道招牌菜！"],
    "title":"沙滩招牌三明治"}
  ]},
 13:{ # June
  "yes":["Yes, a date at White Sand Beach sounds perfect. I'll pack a pencil for my maps.","我愿意，去白沙滩约会正好。我带支铅笔画地图。"],
  "ask":["I've got a spare envelope. What kind of map should we draw on the back?","我多带了个信封。咱们在背面画张什么地图呢？"],
  "paths":[
   {"say":["Let's map our walk along the water's edge.","画出咱们沿着水边散步的路线吧。"],
    "reply":["Our route has so many little loops. We stopped for every shiny stone!","路线绕了这么多小圈。每遇到一颗闪亮的石头咱们都停！"],
    "title":"沿海散步图"},
   {"say":["Hide a shell and draw me a treasure map.","藏个贝壳，给我画张藏宝图吧。"],
    "reply":["You found it in three steps! I guess my treasure map was a little too good.","你走三步就找到了！看来我的藏宝图画得太清楚啦。"],
    "title":"三步寻宝"}
  ]},
 14:{ # Eli
  "yes":["I'd love a first date at White Sand Beach. It's like stepping into a painting.","好啊，咱们第一次约会去白沙滩吧。那里就像画里的世界。"],
  "ask":["Imagine this beach is a painting. Would you like a little tour?","想象一下，这片海滩是一幅画。想听一小段讲解吗？"],
  "paths":[
   {"say":["Show me something I'd miss at first glance.","给我看看一眼看不出来的细节吧。"],
    "reply":["I showed you the shadow of a sail, and you found a second one!","我指给你看一面帆的影子，你又找到了另一面！"],
    "title":"水里的帆影"},
   {"say":["Let's switch roles. I'll be your guide.","咱们换换角色，我来当你的讲解员。"],
    "reply":["You called the waves the artist's last brushstrokes. I'll remember that.","你说海浪是画家收尾的那几笔。这句话我会记住的。"],
    "title":"海浪是最后一笔"}
  ]},
 15:{ # Ben
  "yes":["A first date at White Sand Beach? Yes! No train schedules, just us and the waves.","第一次约会去白沙滩？好！不看列车时刻表，就咱俩听海。"],
  "ask":["I made two pretend tickets for my scrapbook. What's missing from them?","我给剪贴簿做了两张想象中的车票。你看还缺什么？"],
  "paths":[
   {"say":["Let's name the last stop after the sunset.","用落日给终点站起个名字吧。"],
    "reply":["Sunset Bay is on both tickets now. I like the little sun you drew beside it.","两张票都写上落日湾了。我喜欢你在旁边画的小太阳。"],
    "title":"终点落日湾"},
   {"say":["Let's stamp the tickets with tiny shells.","咱们用小贝壳给车票盖个章吧。"],
    "reply":["Those little ridges came out so clearly. My tickets have never looked this good!","一道道纹路印得真清楚。我的车票还从没这么好看过！"],
    "title":"贝壳检票口"}
  ]},
 17:{ # Frank
  "yes":["Yes, I'd love a date at White Sand Beach. I know a great spot for shells.","我愿意去白沙滩约会。我知道哪里最容易找到贝壳。"],
  "ask":["I found two empty shells. Want to find out which one sounds more like the sea?","我找到了两枚空贝壳。想听听哪一个更像海浪吗？"],
  "paths":[
   {"say":["Let's swap shells and see if we agree.","咱们交换着听听，看想法一不一样。"],
    "reply":["We both picked the tiny one. Who knew so much sea could fit in there?","咱俩都挑了小的那枚。谁能想到它装得下那么大的海？"],
    "title":"小贝壳大海洋"},
   {"say":["I'll close my eyes. You pick one for me to hear.","我闭上眼睛，你挑一个给我听。"],
    "reply":["You knew it was the spiral shell right away. You've got a good ear!","你一下就听出是那枚螺旋贝壳了。耳朵真灵！"],
    "title":"闭眼听海"}
  ]},
 18:{ # Ivy
  "yes":["Yes! A date at White Sand Beach sounds fun. I promise we can go at your pace.","好呀，去白沙滩约会吧！说好了，跟着你的步子走。"],
  "ask":["Look how long our shadows are! What should we do with this stretch of sand?","看，咱们的影子拉得好长！这段沙滩用来玩什么好？"],
  "paths":[
   {"say":["Let's race our shadows to that line of shells.","跟影子赛跑，看谁先到那排贝壳吧。"],
    "reply":["My shadow won by a mile. I was laughing too hard to run straight!","我的影子遥遥领先。我笑得连直线都跑不了了！"],
    "title":"追着影子跑"},
   {"say":["Let's walk in step and leave matching footprints.","咱们齐步走，留下两排整齐的脚印吧。"],
    "reply":["We matched every step until that wave came along. Then we both jumped!","每一步都走得一样齐。浪花一来，咱们又一起跳了起来！"],
    "title":"两排小脚印"}
  ]},
 19:{ # Noah
  "yes":["I'd love a date at White Sand Beach. The waves can be our rhythm section!","我愿意去白沙滩约会。海浪正好能给咱们打节拍！"],
  "ask":["The waves have a pretty good beat. What should we add to it?","海浪的节奏真不错。咱们再加点什么声音？"],
  "paths":[
   {"say":["I'll clap along. You make up a tune.","我跟着拍手，你即兴哼段曲子吧。"],
    "reply":["You caught every change in the waves. I could have kept humming for hours!","浪花一变你就跟上了。我都能接着哼上几个小时！"],
    "title":"浪花的节拍"},
   {"say":["Let's take turns copying the gulls.","咱们轮流学海鸥叫吧。"],
    "reply":["A real gull answered you! I think our little band just gained a member.","真有海鸥回应你了！看来咱们的小乐队又多了一位成员。"],
    "title":"海鸥来合奏"}
  ]},
 20:{ # Lily
  "yes":["Yes, I'd love a date at White Sand Beach. Let's paint the sea together.","我愿意去白沙滩约会。咱们一起画那片海吧。"],
  "ask":["Here's the sea we promised to paint. Where should we start?","这就是咱们约好要画的那片海。从哪里画起呢？"],
  "paths":[
   {"say":["I'll mix the colors while you paint the water.","我来调颜色，你来画海水。"],
    "reply":["That touch of peach you mixed into the blue caught the light just right.","你在蓝色里调的那一点蜜桃色，刚好画出了海上的光。"],
    "title":"调出一片海"},
   {"say":["Let's start with that little sail against the light.","从逆光的那面小帆画起吧。"],
    "reply":["You left the sail white. Now it looks as if the whole sea is glowing!","你把帆留成白色。现在整片海都像在发光！"],
    "title":"落日下的白帆"}
  ]}
}

static func get_date(who)->Dictionary:
 if not (who is int or who is float) or not is_finite(who):return {}
 if who<1 or who>20 or who!=int(who):return {}
 return DATES.get(int(who),{})
