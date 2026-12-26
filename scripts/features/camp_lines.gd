extends RefCounted

# Life.PEOPLE IDs. Keep the two choices in the same order as their replies
# so that the same conversation can be read again from a saved trip.
const STORIES={
 1:{ # Mia
  "start":["I tried drawing a campfire in milk foam.","我试着在奶泡上画了一堆篝火。"],
  "ask":["It looks like a fox. Can we save it?","结果像只狐狸。还有救吗？"],
  "choices":[["Give it a fluffy tail.","给它添条毛茸茸的尾巴吧。"],
             ["Add two logs underneath.","在下面加两根木柴。"]],
  "replies":[["A little cinnamon would make it a red fox!","再撒点肉桂粉，就成红狐狸了！"],
             ["Oh! The ears could be little flames.","对呀！两只耳朵正好当小火苗。"]]},
 2:{ # Arthur
  "start":["I still have Dad's dented camping mug.","爸爸那只磕瘪的露营杯，我还留着呢。"],
  "ask":["Can you guess why it smells like mint?","猜猜它为什么有股薄荷味？"],
  "choices":[["Was mint tea his favorite?","他最爱喝薄荷茶吗？"],
             ["Did you plant mint in it?","你在杯子里种了薄荷？"]],
  "replies":[["It was. I grow my mint in his old mug now.","是啊。现在我就用他的旧杯子种薄荷。"],
             ["Yes! The handle makes it easy to move.","对！有个杯把，挪起来特别方便。"]]},
 3:{ # Kai
  "start":["A kid called my bananas a bunch of moons.","有个孩子说我的香蕉是一串月亮。"],
  "ask":["What could I sell as stars?","那我拿什么当星星卖呢？"],
  "choices":[["Star fruit, of course!","当然是杨桃了！"],
             ["Little yellow grapes.","一颗颗黄葡萄呀。"]],
  "replies":[["One slice per star. I'll need a bigger sky!","切一片就是一颗星。天都快装不下啦！"],
             ["Perfect. You can buy a whole constellation!","好极了，一买就是一整个星座！"]]},
 4:{ # Olivia
  "start":["A guest sent a postcard from this very spot.","有位住客就在这里给我寄了张明信片。"],
  "ask":["It says, 'Save me a seat.' What do I write back?","上面写着“给我留个座”。我怎么回呢？"],
  "choices":[["There's room by the fire.","篝火旁还有位置。"],
             ["The gulls got here first!","海鸥抢先占座啦！"]],
  "replies":[["I'll draw a little chair next to our tent.","我就在帐篷旁边画把小椅子。"],
             ["I'll draw one with a napkin around its neck.","我要画只脖子上系着餐巾的海鸥。"]]},
 5:{ # Louis
  "start":["I baked bear-shaped buns for my first campout.","头一回露营，我烤了小熊面包。"],
  "ask":["By dinner, every ear was gone. Who ate them?","到了晚饭时耳朵全没了。猜谁吃的？"],
  "choices":[["You got hungry on the hike.","你走到半路就饿了吧。"],
             ["Mice with a sweet tooth?","爱吃甜食的小老鼠？"]],
  "replies":[["Guilty! I can't resist those crispy edges.","被你逮着了！我就爱吃那圈脆边。"],
             ["One big mouse in a baker's hat. Me!","一只戴着面包师帽子的大老鼠。就是我！"]]},
 6:{ # Chloe
  "start":["My sea puzzle is down to one last wave.","我的海景拼图就差最后一朵浪花了。"],
  "ask":["Who should I save that piece for?","这块拼图留给谁来拼呢？"],
  "choices":[["Let's put it in together.","咱们一起放进去吧。"],
             ["Someone who had a rough day.","留给今天过得不太顺的人吧。"]],
  "replies":[["One finger each. I love that little click.","一人伸一根手指。我最爱听那一声轻响。"],
             ["Maybe I'll leave it in the waiting room.","那我把它留在候诊室好了。"]]},
 7:{ # Emma
  "start":["My sock dragon is scared of campfires.","我的袜子小龙怕篝火。"],
  "ask":["What could I whisper to him?","我能悄悄跟他说点什么呢？"],
  "choices":[["It's just a dragon's sneeze.","那只是龙打了个喷嚏。"],
             ["You can hide in my pocket.","你可以躲进我的口袋里。"]],
  "replies":[["He says that dragon needs a big tissue.","他说那条龙需要一张大纸巾。"],
             ["He's peeking out. That's a big step for him.","他探出头了。对他来说，这可是大进步。"]]},
 8:{ # Hugo
  "start":["My bike squeaked all the way to camp.","我的车一路吱呀响到营地。"],
  "ask":["A bird sang back. Should I fix the squeak?","有只鸟一路跟着唱。你说还修不修？"],
  "choices":[["Yes. Learn the tune first.","修吧。先把调子学会。"],
             ["Keep the duet going.","让它俩接着二重唱吧。"]],
  "replies":[["I'll whistle it on the way home.","回去路上我就吹口哨给它听。"],
             ["Fine. The bird can pedal next time.","行。下回换那只鸟来蹬车。"]]},
 9:{ # Leo
  "start":["My lucky coin has an owl on one side.","我的幸运硬币一面是猫头鹰。"],
  "ask":["There's a bat on the other. Who gets the tent?","另一面是蝙蝠。帐篷让谁住呢？"],
  "choices":[["The owl. It brought a book.","猫头鹰吧。它还带了本书。"],
             ["The bat. It can hang inside.","蝙蝠吧。它能倒挂在里面。"]],
  "replies":[["I'll lend it my little reading light.","那我把小书灯借给它。"],
             ["Good. More floor space for us.","挺好。地上就能给咱俩腾点地方了。"]]},
 10:{ # Rosa
  "start":["I once found tiny paw prints in my tent.","有一回，我在帐篷里发现了小爪印。"],
  "ask":["Both my socks were missing. Any suspects?","两只袜子都不见了。你怀疑谁？"],
  "choices":[["A fox with cold feet.","一只冻脚的狐狸。"],
             ["A squirrel gathering nuts.","一只忙着捡坚果的松鼠。"]],
  "replies":[["Then it still needs two more socks.","这么说，它还差两只袜子。"],
             ["Two little bags with room for acorns!","两个小口袋，正好用来装橡果！"]]},
 11:{ # Daisy
  "start":["Those sparks remind me of Mom's sunflowers.","这些火星让我想起妈妈种的向日葵。"],
  "ask":["What color makes you think of home?","看到什么颜色，你会想起家？"],
  "choices":[["The gold of a kitchen light.","厨房灯光的那种金黄。"],
             ["The blue of an old quilt.","旧被子上那种蓝。"]],
  "replies":[["I can almost see someone waving us in.","我仿佛看见有人在招手，叫咱们进去。"],
             ["I know a little blue flower just that soft.","我知道一种蓝色小花，也那么柔软。"]]},
 12:{ # Oscar
  "start":["Nine of us once shared a tiny camp table.","有一次露营，我们九个人挤一张小桌。"],
  "ask":["How many plates do you think we had?","猜猜我们有几个盘子？"],
  "choices":[["Nine, I hope!","但愿有九个！"],
             ["One very big one?","一个特别大的盘子？"]],
  "replies":[["Just one. Luckily, we had nine forks!","就一个。好在我们有九把叉子！"],
             ["Exactly! We ate our way to the middle.","猜中了！大家从盘子边上一路吃到中间。"]]},
 13:{ # June
  "start":["As a kid, I drew maps for lost stars.","我小时候会给迷路的星星画地图。"],
  "ask":["Where should I mark our campsite?","咱们的营地该标在哪里？"],
  "choices":[["At the end of the Milky Way.","银河的尽头。"],
             ["Right under a shooting star.","就在流星下面。"]],
  "replies":[["I'll add a bridge so they can cross over.","我再画座桥，好让它们过来。"],
             ["I'd better use a pencil. They move fast!","看来得用铅笔了。它们跑得可快了！"]]},
 14:{ # Eli
  "start":["A boy asked me how to step into a painting.","有个男孩问我怎么才能走进画里。"],
  "ask":["How would you get into a picture of our camp?","要是画里是咱们的营地，你怎么进去？"],
  "choices":[["I'd follow my nose to dinner.","我会闻着晚饭的香味进去。"],
             ["I'd slip in with the shadows.","我会跟着影子溜进去。"]],
  "replies":[["Right through the frame and up to the grill!","一路穿过画框，直奔烤架！"],
             ["I'd look for your shadow by the fire.","那我就在篝火旁找你的影子。"]]},
 15:{ # Ben
  "start":["I used to make train tickets for my toys.","我以前常给玩具做火车票。"],
  "ask":["Want a seat on the Campfire Express?","想坐一趟篝火特快吗？"],
  "choices":[["Two window seats, please.","麻烦来两张靠窗的票。"],
             ["Can my bear come too?","能带上我的小熊吗？"]],
  "replies":[["Two? Oh, one's for me. I'll get my bag.","两张？噢，有一张是给我的。我去拿包。"],
             ["Of course. Bears travel free after dinner.","当然。晚饭后，小熊免票。"]]},
 17:{ # Frank
  "start":["I reached for a shell and it walked away.","我刚想捡一枚贝壳，它就走了。"],
  "ask":["What do you say to a shy hermit crab?","碰见害羞的寄居蟹，你会说什么？"],
  "choices":[["Sorry, I should've knocked.","抱歉，我该先敲门的。"],
             ["I love what you've done here.","你把这里布置得真好。"]],
  "replies":[["It waved one claw as if to say, 'Come in!'","它挥了挥钳子，像在说“请进”！"],
             ["That striped roof really suits it.","那顶条纹屋顶确实很衬它。"]]},
 18:{ # Ivy
  "start":["I came in last on my first trail run.","第一次跑越野，我得了最后一名。"],
  "ask":["Know what got me across the finish line?","知道是什么让我坚持跑到了终点吗？"],
  "choices":[["Did someone wait for you?","有人在等你吗？"],
             ["Could you smell dinner?","你闻到晚饭的香味了？"]],
  "replies":[["The whole team. They ran the last bit twice.","全队都在等我。最后那段他们跑了两遍。"],
             ["Better. I heard the whole team cheering!","比那还棒。我听见全队都在给我加油！"]]},
 19:{ # Noah
  "start":["I recorded the waves here last year.","去年我在这儿录下了海浪声。"],
  "ask":["Can you guess which sound I almost cut out?","猜猜哪种声音差点让我剪掉了？"],
  "choices":[["Was it the wind?","是风声吗？"],
             ["Let me guess. You sneezed.","我猜猜。你打喷嚏了。"]],
  "replies":[["My sneeze! It came right on the beat.","是我的喷嚏声！刚好踩在拍子上。"],
             ["Twice! The second one got a gull to join in.","打了两次！第二次连海鸥都跟着叫了。"]]},
 20:{ # Lily
  "start":["I used up all my orange on the sunset.","画落日把我的橙色颜料全用光了。"],
  "ask":["How can I paint our campfire now?","现在怎么画咱们的篝火呢？"],
  "choices":[["Paint the glow on our faces.","画咱们脸上映着的火光吧。"],
             ["Want some ketchup?","要来点番茄酱吗？"]],
  "replies":[["I can do that with a little pink and gold.","这个用一点粉色和金色就能画。"],
             ["Only if you promise not to eat my painting!","那你得答应我，别把我的画吃掉！"]]}
}

static func story(who:int)->Dictionary:
 return STORIES.get(who,{})
