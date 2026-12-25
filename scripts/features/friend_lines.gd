extends RefCounted

# Life.PEOPLE IDs. Each entry holds an activity, a preference and a shared
# memory. Specific dishes, flowers and paintings can change on each visit.
const FRIENDS={
 1:[1, # Mia
  ["I love getting ideas for latte art while we arrange flowers.","我喜欢和你一起插花，找点拉花的灵感。"],
  ["I keep trying to draw our little bouquet in milk foam.","还记得咱们扎的那束花吗？我一直想在奶泡上画出来。"]],
 2:[1, # Arthur
  ["I like making bouquets together and imagining where they'd go on my windowsill.","我喜欢和你一起扎花束，想想摆在窗台哪里好看。"],
  ["I can just picture our flowers in the sunshine beside my mint.","我仿佛看见咱们插的花挨着我的薄荷，一起晒太阳。"]],
 3:[2, # Kai
  ["I love looking for funny animal shapes in paintings with you.","我喜欢和你一起看画，找找哪里藏着有趣的小动物。"],
  ["I had a blast hunting for duck-shaped pears in those paintings with you!","那次看展，咱俩在画里找小鸭梨，真好玩！"]],
 4:[2, # Olivia
  ["I love guessing which paintings would make good postcards when we visit the museum.","我喜欢和你一起逛美术馆，挑适合做明信片的画。"],
  ["I'd send you a postcard of that painting we framed together.","真想把咱们一起装裱的画做成明信片寄给你。"]],
 5:[0, # Louis
  ["I love grabbing a bite together and dreaming up new bread shapes.","我喜欢和你边吃饭边琢磨面包的新造型。"],
  ["Our meal gave me an idea for tiny turtle buns!","那次一起吃饭给了我灵感，可以做迷你乌龟面包！"]],
 6:[1, # Chloe
  ["I love arranging flowers with you because it feels like solving a puzzle.","我喜欢和你一起插花，感觉像在拼拼图。"],
  ["I felt so peaceful putting that bouquet together with you.","跟你一起扎那束花的时候，我心里特别宁静。"]],
 7:[1, # Emma
  ["I love making bouquets together and giving each flower a silly puppet voice.","我喜欢和你一起扎花束，给每朵花配上好玩的手偶声音。"],
  ["I bet my sock puppets would fight over the ribbon we picked for our flowers!","咱们给花束挑的那条丝带，我的袜子手偶肯定都抢着要！"]],
 8:[0, # Hugo
  ["I like grabbing a bite with you after a long day fixing bikes.","修了一天车，我最喜欢和你去吃点东西。"],
  ["I enjoyed our meal so much I forgot all about that stubborn bike chain.","那顿饭吃得真开心，连那根难修的车链条都忘了。"]],
 9:[2, # Leo
  ["I like finding tiny details in paintings with you, just like I do on coins.","我喜欢跟你一起找画里的小细节，就像看硬币上的图案一样。"],
  ["I'd put the picture we framed together on a coin.","真想把咱们一起装裱的画印在硬币上。"]],
 10:[2, # Rosa
  ["I love hunting for clues in paintings with you.","我喜欢和你一起看展，在画里找线索。"],
  ["I'm still wondering what clues we missed in that painting at the museum.","我还在想，咱们在美术馆看的那幅画里会不会还藏着线索。"]],
 11:[1, # Daisy
  ["I love arranging flowers with you and finding colors as cheerful as sunflowers.","我喜欢和你一起插花，找像向日葵一样让人开心的颜色。"],
  ["Every time I see that ribbon color, I smile and think of our bouquet.","每次看到那种颜色的丝带，我就想起咱们的花束，忍不住笑起来。"]],
 12:[0, # Oscar
  ["I love sharing a meal with you because the stories get better with every bite.","我喜欢和你一起吃饭，越吃越有故事聊。"],
  ["After that meal together, I'd save you a seat at the diner any day!","那顿饭吃得真开心，以后你来餐厅，我都给你留个位子！"]],
 13:[2, # June
  ["I like visiting the museum together to find landmarks for my little envelope maps.","我喜欢和你一起看展，给信封上的小地图找地标。"],
  ["The painting we framed together would look lovely on the back of an envelope.","咱们一起装裱的那幅画，画在信封背面一定很好看。"]],
 14:[2, # Eli
  ["I love seeing an exhibit together and imagining we could step inside a painting.","我喜欢和你一起看展，想象咱们能走进画里。"],
  ["I still want to step through that frame we chose and explore the painting with you.","我还想和你穿过咱们选的画框，去画里逛一逛。"]],
 15:[0, # Ben
  ["I like quiet meals with you when I can forget the train schedule.","我喜欢和你安静吃顿饭，暂时忘了列车时刻表。"],
  ["I nearly tucked the receipt from our meal in with my train tickets.","那顿饭吃得真开心，我差点把小票和车票一起收进剪贴簿。"]],
 17:[1, # Frank
  ["I like making bouquets with you and matching the petals to my seashells.","我喜欢和你一起扎花束，看看花瓣和我的贝壳怎么搭。"],
  ["I know just the shell to go with the flowers we arranged together.","我知道哪枚贝壳最配咱们一起插的花了。"]],
 18:[0, # Ivy
  ["I love refueling at the diner with a friend after a run.","跑完步，我喜欢和朋友一起去餐厅补充体力。"],
  ["I liked our meal so much I'm tempted to finish every run at the diner.","那次一起吃得真开心，我都想把每次跑步的终点设在餐厅了。"]],
 19:[0, # Noah
  ["I love hearing music in the clatter when we eat at the diner.","我喜欢和你一起在餐厅吃饭，听杯子叮当碰出节奏。"],
  ["I've been tapping out the rhythm I heard over our meal at the diner.","我还在打着那次咱们一起吃饭时听到的节拍。"]],
 20:[1, # Lily
  ["I love picking colors for my next painting as we arrange flowers.","我喜欢和你一起插花，给下一幅画找新的配色。"],
  ["I'm still trying to mix the exact shade of those petals in our bouquet.","我还在试着调出咱们那束花的花瓣颜色。"]]
}
const MEMORIES=[
 ["I loved catching up with you over a meal at Sunset Diner.","那次和你在日落餐厅边吃边聊，真开心。"],
 ["I loved choosing a ribbon for the flowers we arranged together.","那次一起插花，我最喜欢和你挑丝带的时光。"],
 ["I still remember the painting we framed together at the museum.","我还记得咱们在美术馆一起装裱的那幅画。"]
]

static func favorite(who)->int:
 return FRIENDS[int(who)][0] if FRIENDS.has(int(who)) else -1

static func reason(who)->Array:
 return FRIENDS[int(who)][1] if FRIENDS.has(int(who)) else []

static func memory(who,kind)->Array:
 if not FRIENDS.has(int(who)) or int(kind)<0 or int(kind)>=MEMORIES.size():return []
 return FRIENDS[int(who)][2] if favorite(who)==kind else MEMORIES[int(kind)]
