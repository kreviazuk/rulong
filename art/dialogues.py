"""Build the original, bilingual Maple Bay practice conversations.

Source rows use NPC line | NPC translation | player's intent | player reply.
Groups of five share a topic. Choice construction uses other topics at the
same venue, so the alternatives are fluent yet express different intentions.
"""
import json
import re
from pathlib import Path

VENUES = (
    "cafe", "home", "market", "inn", "bakery", "clinic", "school", "garage",
    "bank", "library", "florist", "diner", "post", "museum", "station", "family",
)
SCRIPTS = {}


def scene(name, text):
    if name != VENUES[len(SCRIPTS)]:
        raise ValueError(f"Unexpected scene {name!r}")
    groups = text.strip().split("\n\n")
    for group in groups:
        if len(group.splitlines()) != 5:
            raise ValueError(f"{name} needs five lines per topic: {group}")
    SCRIPTS[name] = [line.split("|") for group in groups for line in group.splitlines()]


scene("cafe", """
Who's opening the café with you?|今天谁跟你一起开店？|米娅和我一起上早班。|Mia and I are on the morning shift.
What do you do first when you get here?|你到店先做什么？|我先洗手，再系上围裙。|I wash my hands and put on my apron.
Do we have enough clean cups for the rush?|干净杯子够应付高峰期吗？|我再拿一盘来，以防不够。|I'll bring out another tray just in case.
Which sign goes outside today?|今天外面摆哪块招牌？|摆那块画着枫叶的吧。|Let's put out the one with the maple leaf.
Is the patio ready for guests?|露台能接待客人了吗？|差不多了，椅子还得擦干。|Almost. The chairs still need drying off.

How do you greet someone at the counter?|客人到柜台时，你怎么打招呼？|早上好，想喝点什么？|Good morning! What can I get you?
What size did the guest ask for?|客人要多大杯的？|她要一杯小杯冰拿铁。|She asked for a small iced latte.
Did he say here or to go?|他说堂食还是带走？|带走，不过他自带了杯子。|To go, but he brought his own cup.
What name should I write on this cup?|这个杯子上写什么名字？|写萨姆就行，拼作 S、A、M。|Just Sam. That's S-A-M.
Could you read that order back to me?|你能把点单内容复述一遍吗？|一杯红茶，两杯燕麦拿铁。|One black tea and two oat lattes.

Where do we keep the decaf beans?|低因咖啡豆放在哪儿？|放在有蓝色标签的罐子里。|They're in the jar with the blue label.
How much syrup goes in this drink?|这杯饮料加多少糖浆？|客人说一泵就够了。|The guest asked for just one pump.
Is that milk for the hot chocolate?|那份牛奶是做热巧克力的吗？|不是，那是用来做卡布奇诺的。|No, it's for the cappuccino.
What's that lovely smell?|什么味道这么香？|是我刚磨好的咖啡豆。|It's the coffee I just ground.
How's your latte art coming along?|你的咖啡拉花练得怎么样了？|我终于能拉出爱心了！|I can finally make a heart!

Could you take over the register for a minute?|你能替我收一会儿银吗？|没问题，你慢慢来。|Sure, take your time.
Where's the line supposed to start?|顾客该从哪儿开始排队？|从展示柜旁边的地贴那儿开始。|By the floor sticker next to the display case.
Someone left a scarf on that chair.|有人把围巾落在那把椅子上了。|我把它放到失物招领箱里吧。|I'll put it in the lost and found.
What should I do with this extra spoon?|这把多出来的勺子放哪儿？|放在搅拌棒旁边就好。|Just leave it beside the stirrers.
Do you know who ordered the mint tea?|你知道谁点了薄荷茶吗？|是靠窗坐的那位先生。|The man sitting by the window did.

The napkin holder is nearly empty.|纸巾架快空了。|我去后面拿包新的。|I'll grab a fresh pack from the back.
Could you check the tables upstairs?|能去楼上看看桌子吗？|好，我顺便把空盘子收下来。|Sure. I'll bring down the empty plates, too.
The floor by the sink is wet.|水槽旁边的地板湿了。|我去拿拖把和小心地滑的牌子。|I'll get the mop and the wet floor sign.
Which bin do the empty cans go in?|空罐子丢哪个桶？|丢玻璃瓶旁边的回收桶。|Use the recycling bin next to the glass bottles.
What's left on the cleaning list?|清洁清单上还有什么没做？|只剩擦菜单板了。|Just wiping down the menu board.

What was the busiest part of your shift?|你这班什么时候最忙？|午饭前的那半个小时。|The half hour just before lunch.
What do you like most about working here?|你最喜欢这份工作的哪一点？|我喜欢记住熟客爱喝什么。|I like learning our regulars' favorite drinks.
Can you show me how to close the blinds?|能教我怎么拉上百叶窗吗？|轻轻转一下左边那根杆子。|Gently twist the rod on the left.
Did you leave a note for the evening crew?|给晚班同事留条了吗？|留了，我提醒他们补充茶包。|Yes, I reminded them to restock the tea bags.
How did your first try at steaming milk go?|第一次打奶泡感觉怎么样？|有点手忙脚乱，不过挺有趣！|It was a bit messy, but I had fun!
""")


scene("home", """
Which apartment are you looking for?|你在找哪间公寓？|三楼走廊尽头那间。|The one at the end of the hall on the third floor.
Would you like to see the balcony first?|你想先看看阳台吗？|好呀，我想看看那里的采光。|Yes, I'd like to see how much sun it gets.
What matters most to you in a home?|选住处时你最看重什么？|我希望能有个安静的看书角。|I'd love a quiet corner where I can read.
Do you prefer a shower or a bathtub?|你更喜欢淋浴还是浴缸？|淋浴就很适合我。|A shower works best for me.
Is there room for your desk by the window?|窗边放得下你的书桌吗？|我得先量一下那面墙。|I'll need to measure that wall first.

Which part of the lease is unclear?|租约里哪部分不太清楚？|我想问问能不能养宠物。|I have a question about the pet policy.
Have you rented a place on your own before?|你以前自己租过房子吗？|以前我一直和别人合租。|I've always shared a place with someone.
Do you have questions about the utilities?|水电这些方面有什么想问的吗？|暖气是单独计费的吗？|Is heating billed separately?
How would you like to reach the landlord?|你想怎么联系房东？|对我来说，发短信最方便。|Texting is easiest for me.
Have you gone through the move-in checklist?|入住检查清单看过了吗？|我注意到上面没列钥匙。|I noticed the keys aren't on it.

What's wrong with the kitchen faucet?|厨房水龙头怎么了？|拧紧了也一直滴水。|It keeps dripping even when it's turned off.
When did you first hear that buzzing sound?|你第一次听到嗡嗡声是什么时候？|昨天晚上，冰箱启动的时候。|Last night, when the fridge kicked on.
Does the front door stick every time?|入户门每次都会卡住吗？|只在下雨的时候卡。|Only when it rains.
Can you describe the mark on the ceiling?|能描述一下天花板上的痕迹吗？|灯旁边有一小块棕色的印子。|There's a small brown spot next to the light.
When would be a good time to check the heater?|什么时候方便检查暖气？|明早我应该在家。|I should be home tomorrow morning.

Is it your turn to do the laundry?|轮到你洗衣服了吗？|对，我先洗毛巾。|Yes, I'll start with the towels.
Where should I hang these shirts?|这些衬衫晾在哪儿？|可以晾在阳台的衣架上。|You can use the drying rack on the balcony.
Are you done with the vacuum cleaner?|吸尘器用完了吗？|还没，就剩一块地毯了。|Not yet. I have one rug left.
Would you rather cook or wash the dishes?|你想做饭还是洗碗？|我来洗碗，你做的菜更好吃。|I'll do the dishes. You're the better cook.
What day do we put the trash out?|我们哪天把垃圾拿出去？|周二晚上，周三早上有人来收。|Tuesday night, for the Wednesday morning pickup.

Did you meet the neighbors across the hall?|你见过对门的邻居了吗？|见过，我们在电梯里聊了会儿。|Yes, we chatted in the elevator.
How do you feel about our quiet hours?|你觉得咱们的安静时段怎么样？|对我挺合适的，我睡得早。|They suit me. I go to bed early.
Is this your package by the mailboxes?|信箱旁边这个包裹是你的吗？|不是，标签上写着二楼。|No, the label says second floor.
Do you mind if I practice the piano now?|我现在练琴你介意吗？|能等宝宝睡醒再练吗？|Could you wait until the baby wakes up?
Where can visitors leave their bikes?|访客可以把自行车停在哪儿？|院子里有个自行车架。|There's a bike rack in the courtyard.

What makes this room feel like home?|是什么让这个房间有家的感觉？|墙上的那些全家福。|Those family photos on the wall.
What shall we grow on the windowsill?|窗台上种点什么好呢？|种点罗勒吧，做意面能用上。|How about some basil for our pasta?
Who gets to choose the movie tonight?|今晚轮到谁选电影了？|轮到我妹妹了。|It's my little sister's turn.
Why did you move the sofa over here?|你为什么把沙发搬来这里？|这样大家都能看到窗外的树。|Now everyone can see the trees outside.
What's your favorite sound in the morning?|你早上最喜欢听什么声音？|我喜欢听屋顶上的雨声。|I love the sound of rain on the roof.
""")


scene("market", """
Do you need a basket or a cart?|你需要篮子还是购物车？|篮子就够了，我只买几样东西。|A basket is fine. I only need a few things.
Can I help you find something?|需要我帮你找什么吗？|请问烘焙用品在哪条过道？|Which aisle has the baking supplies?
Are you shopping for a special occasion?|是要为特别的日子采购吗？|我们打算在公园野餐。|We're planning a picnic in the park.
Would you like a store map?|需要超市平面图吗？|好啊，我是第一次来。|Yes, please. It's my first time here.
Did you bring your shopping list?|带购物清单了吗？|带了，就在手机上。|I did. It's right here on my phone.

How ripe would you like your bananas?|你想要多熟的香蕉？|稍微带点绿的，留到周末吃。|Slightly green, so they'll keep until the weekend.
Do you want loose apples or a bag?|苹果要散装的还是袋装的？|我想自己挑三个。|I'd like to pick out three myself.
What are you making with those tomatoes?|你打算用这些番茄做什么？|做个简单的意面酱。|A simple sauce for pasta.
Have you weighed the grapes yet?|葡萄称过了吗？|还没有，秤在哪儿？|Not yet. Where's the scale?
Which of these pears looks best to you?|这些梨里你最喜欢哪一个？|靠近你手边的那个黄梨。|The yellow one by your hand.

What kind of rice are you after?|想找哪种米？|煮粥用的短粒米。|Short-grain rice for porridge.
Would you like the larger jar?|要大瓶装的吗？|小瓶的更适合我家柜子。|The small one fits my cupboard better.
Is this the cereal you usually get?|这是你平常买的麦片吗？|我平常买不加糖的那款。|I usually get the one with no added sugar.
Which soup are you looking at?|你在看哪款汤？|罐头上画着蘑菇的那款。|The one with mushrooms on the can.
Are you looking for a particular brand?|你想找某个牌子吗？|牌子不限，纯燕麦片就好。|Any brand of plain oats will do.

How many eggs do you need?|你需要多少个鸡蛋？|半打就够了。|Half a dozen should be plenty.
Are you checking the date on the yogurt?|你在看酸奶的日期吗？|对，字太小了，不好看清。|Yes, the print is tiny and hard to read.
What kind of cheese goes in your sandwiches?|你做三明治用什么奶酪？|我喜欢味道温和的切达奶酪。|I like a mild cheddar.
Is there anything else you need from the freezer?|冷冻柜里还有什么你要的吗？|还要一袋冷冻豌豆。|Just a bag of frozen peas.
Do you want sliced meat or a whole piece?|肉要切片还是整块的？|麻烦切薄片，做卷饼用。|Thin slices for wraps, please.

Would you like to use the self-checkout?|你想用自助结账机吗？|我想去人工收银台。|I'd prefer a checkout with a cashier.
Do you have your own bags?|你自己带袋子了吗？|有，我背包里有两个布袋。|Yes, I have two cloth bags in my backpack.
Is everything on the belt yours?|传送带上的东西都是你的吗？|只到那个蓝色隔板为止。|Only up to the blue divider.
Could you turn that box around for me?|能把那个盒子转过来吗？|当然，条形码在底下。|Of course. The barcode is on the bottom.
Do you want a paper receipt?|要纸质小票吗？|要的，我喜欢留着记账。|Yes, I keep them to track my spending.

Should I pack the soap with the groceries?|肥皂和食品装一起吗？|麻烦分开装。|Please pack the soap separately.
Can those boxes go on top?|这些盒子能放上面吗？|可以，不过别压到草莓。|Yes, but please keep them off the strawberries.
Is there a problem with that carton?|那盒东西有什么问题吗？|盒子的一角好像漏了。|One corner seems to be leaking.
Did you forget anything today?|今天有什么忘买的吗？|差点忘了给猫买猫粮！|I nearly forgot the cat food!
How do you get your shopping home?|你平常怎么把东西拿回家？|我用带轮子的小拉车。|I use a little cart with wheels.
""")


scene("inn", """
How was your trip to Maple Bay?|来枫叶湾一路还顺利吗？|一路很顺，沿途风景也美。|It was smooth, and the views were lovely.
Are you traveling alone?|你是一个人旅行吗？|我和表妹一起来的。|I'm here with my cousin.
May I have the name on the reservation?|请问预订人叫什么名字？|是林，拼作 L、I、N。|It's under Lin. That's L-I-N.
Is this your first visit to our town?|你第一次来我们镇吗？|小时候我跟家人来过一次。|I came once as a child with my family.
What brings you to the bay?|你来海湾这边是为了什么？|我想沿着海边的小路徒步。|I'm hoping to hike the coastal trail.

Do you sleep better facing the street or the garden?|你睡觉喜欢房间朝街还是朝花园？|我睡眠浅，最好朝花园。|I'm a light sleeper, so the garden side is better.
Would you prefer one bed or two?|你想要一张床还是两张床？|两张单人床比较方便。|Two single beds would be easier.
Are stairs a problem for you?|上下楼梯对你来说方便吗？|带着行李箱的话，我更想坐电梯。|With my suitcase, I'd rather take the elevator.
How do you like the room temperature?|你觉得房间温度怎么样？|有点暖，窗户能开吗？|It's a little warm. Does the window open?
Do you need a desk in your room?|房间里需要书桌吗？|需要，我晚上要用电脑。|Yes, I use my laptop in the evenings.

Which door did you try with the key card?|你拿房卡试过哪扇门？|楼梯旁边的侧门。|The side door by the stairs.
Is your room number clear on the card sleeve?|卡套上的房号看得清吗？|最后一位是六还是八？|Is the last digit a six or an eight?
How many bags are you carrying?|你带了几件行李？|一个行李箱和一个小背包。|One suitcase and a small backpack.
Would you like directions to the lounge?|想知道休息室怎么走吗？|想，休息室跟前台在同一层吗？|Yes, is it on the same floor as reception?
Did you see the Wi-Fi details in the room?|看到房间里的无线网络信息了吗？|看到了，在镜子边的卡片上。|I did. They're on a card by the mirror.

Are you an early riser?|你平常起得早吗？|旅行的时候我喜欢睡个懒觉。|I like to sleep in when I travel.
What do you usually have for breakfast?|早餐你一般吃什么？|一碗麦片和一些水果。|A bowl of cereal and some fruit.
Do you need a high chair at breakfast?|吃早餐需要儿童餐椅吗？|需要，给我家小女儿用。|Yes, for my little girl, please.
Where would you like to sit this morning?|今天早上你想坐哪儿？|天气这么好，我想坐在门廊上。|It's so nice out. I'd love to sit on the porch.
How did you find the tea station?|你觉得茶水区怎么样？|我喜欢那里的散装茶叶。|I liked the selection of loose-leaf teas.

Do you need anything for the room?|房间里还缺什么吗？|可以再给我一条浴巾吗？|Could I have another bath towel?
When would you like your room cleaned?|希望什么时候打扫房间？|午饭后我正好外出。|I'll be out just after lunch.
Is there a problem with the shower?|淋浴有什么问题吗？|花洒的水流很弱。|There's very little water pressure.
Where did you last see your glasses?|你最后一次看到眼镜是在哪儿？|我好像放在床头柜上了。|I think I left them on the nightstand.
Did the noise bother you last night?|昨晚的声音打扰到你了吗？|只听到楼上有几声脚步声。|I only heard a few footsteps upstairs.

How are you getting to the station?|你打算怎么去车站？|行李不多，我打算走过去。|I'm traveling light, so I'll walk.
What time do you plan to head out?|你打算几点出发？|我想在十点左右出门。|I'm aiming to leave around ten.
Have you checked the closet for anything left behind?|检查过衣柜里有没有落东西吗？|谢谢提醒，我的外套还在里面！|Thanks for the reminder. My coat's still in there!
Do you have a minute to share some feedback?|方便说说你的住宿感受吗？|我特别喜欢大厅的阅读角。|I especially liked the reading nook in the lobby.
What will you remember most about your stay?|这次住下来，什么让你最难忘？|每天早上听到花园里的鸟叫。|Hearing birds in the garden every morning.
""")


scene("bakery", """
What smells good to you today?|今天你觉得什么闻起来香？|门口那盘肉桂卷好香。|Those cinnamon rolls by the door smell amazing.
Do you usually go for sweet or savory bread?|你平常喜欢甜面包还是咸面包？|我更喜欢咸的，尤其是芝士面包。|Savory, especially cheese bread.
Are you looking for something for breakfast?|想买点早餐吃的吗？|是的，想找个能带着走的面包卷。|Yes, a roll I can take with me.
Have you tried sourdough before?|你以前吃过酸面包吗？|吃过，我喜欢它微酸的味道。|Yes, I love that slightly sour taste.
What kind of crust do you like?|你喜欢什么样的面包皮？|外皮要薄，咬起来要脆。|I like it thin and crispy.

Would you like the loaf sliced?|面包需要切片吗？|需要，请切厚一点。|Yes, thick slices, please.
What size loaf works for you?|多大的面包合适？|小的就好，家里只有两个人。|A small loaf is fine. There are just two of us.
How many rolls should go in this bag?|这个袋子装几个小面包？|装四个，剩下的另装一袋。|Four in this bag and the rest in another.
Which baguette caught your eye?|你看中了哪根法棍？|架子后面颜色深一点的那根。|The darker one at the back of the shelf.
Do you want a round loaf or a long one?|要圆形面包还是长条面包？|圆的，我想用它装汤。|A round one. I'd like to serve soup in it.

What filling do you prefer in a pastry?|你喜欢酥点里包什么馅？|苹果馅加一点肉桂。|Apple with a hint of cinnamon.
Would you like icing on the bun?|小面包上要淋糖霜吗？|不用，原味的就很好。|No icing, thanks. I like it plain.
Do you want to mix and match the cookies?|饼干想搭配几种口味吗？|想，每种口味来两块。|Yes, two of each flavor, please.
Which muffin is for your friend?|哪个松饼是给你朋友的？|上面撒了燕麦的蓝莓松饼。|The blueberry one with oats on top.
Do you like your croissants warmed up?|你喜欢把可颂热一下吗？|我喜欢常温的。|I prefer them at room temperature.

What's the occasion for the cake?|这个蛋糕是为了庆祝什么？|是给我爸过生日的。|It's for my dad's birthday.
What would you like written on top?|蛋糕上想写什么？|请写“爸爸，我们爱你”。|Please write "We love you, Dad" on top.
How many people will be sharing it?|有几个人一起吃？|大概八个，其中有两个孩子。|About eight, including two children.
Any ideas for the decorations?|装饰方面有什么想法吗？|几颗新鲜草莓就很好看。|A few fresh strawberries would look lovely.
Would candles be useful?|需要蜡烛吗？|家里有一盒，谢谢。|I've got a box at home, thanks.

Would you like to see the ingredient list?|想看一下配料表吗？|想，我想确认里面有没有芝麻。|Yes, I'd like to check for sesame.
Do you eat dairy products?|你吃乳制品吗？|我想找不含牛奶或黄油的点心。|I'm looking for a treat without milk or butter.
Which grains do you prefer?|你喜欢哪种谷物？|我最喜欢黑麦。|Rye is my favorite.
Why do you bake with bananas?|你为什么喜欢用香蕉烘焙？|香蕉能让蛋糕保持湿润。|They help keep the cake moist.
What gives your bread that golden color?|你的面包怎么烤得这么金黄？|我在表面刷了蛋液。|I brush the top with egg wash.

Is this box a gift?|这盒点心要送人吗？|是的，想送给新邻居。|Yes, it's for my new neighbors.
How are you taking the pie home?|你打算怎么把派带回家？|我得把它平放在车里。|I need to keep it flat in the car.
Would a paper bag work for the crackers?|脆饼用纸袋装可以吗？|可以，我带了饭盒装它们。|Yes, I have a lunch box to put them in.
How soon do you plan to eat the bread?|你打算什么时候吃这个面包？|今晚吃一半，另一半冻起来。|I'll have half tonight and freeze the rest.
What do you do with leftover bread?|剩面包你一般怎么处理？|我把它切成小方块烤脆，配沙拉吃。|I make crunchy croutons for salads.
""")


scene("clinic", """
Are you here for an appointment?|你是来赴约看诊的吗？|我想先了解一下预约流程。|I'd like to know how appointments work.
Who is the visit for today?|今天是谁来看诊？|我陪爷爷一起来的。|I'm here with my grandfather.
May I check the spelling of your last name?|能核对一下你的姓怎么拼吗？|当然，陈，拼作 C、H、E、N。|Of course. It's Chen, C-H-E-N.
Have you been to this clinic before?|你以前来过这家诊所吗？|来过，不过已经是几年前了。|Yes, but that was a few years ago.
What time is on your reminder?|提醒信息上写的是几点？|写着上午十一点一刻。|It says a quarter past eleven in the morning.

Which day of the week works best for you?|一周里哪天你最方便？|我通常星期三有空。|I'm usually free on Wednesdays.
Do you prefer mornings or afternoons?|你喜欢上午来还是下午来？|下午比较好，我上午要上班。|Afternoons are better. I work mornings.
Would you like a reminder by email or text?|你想用邮件还是短信接收提醒？|短信吧，我不常看邮件。|A text, please. I rarely check my email.
Do you need to change an existing appointment?|你需要更改原来的预约吗？|我想问问能否推迟一周。|Could I move it back a week?
Can you come in on short notice?|如果临时通知你，你能来吗？|提前一小时告诉我就可以。|Yes, with about an hour's notice.

Do you need help filling out the form?|填表需要帮忙吗？|请问这一栏填什么？|What should I put in this section?
Has your address changed since your last visit?|上次来之后你的住址变了吗？|变了，我上个月搬了家。|Yes, I moved last month.
Who should we contact in an emergency?|遇到紧急情况我们该联系谁？|请联系我的姐姐。|Please contact my older sister.
Did you bring a photo ID?|你带了有照片的身份证件吗？|带了，我的驾照可以吗？|Yes, will my driver's license do?
Would you like a paper copy of this form?|需要一份纸质表格副本吗？|需要，我想带回家留存。|Yes, I'd like one for my records at home.

Are you comfortable in this seat?|坐这里舒服吗？|我想换个有扶手的座位。|I'd prefer a seat with armrests.
Do you need directions to the waiting area?|需要我指一下候诊区在哪儿吗？|需要，是沿着这条走廊走吗？|Yes, is it down this hallway?
Can you hear the names being called?|你能听见叫号的声音吗？|有点难，我坐近一点吧。|Not very well. I'll sit a little closer.
Did you bring anything to pass the time?|你带了什么打发时间吗？|带了本填字游戏册。|I brought a book of crossword puzzles.
Are you waiting for someone?|你在等人吗？|我在等妈妈看完医生。|I'm waiting for my mom to finish her visit.

What would you like to talk about today?|今天你想聊聊什么？|最近我晚上睡得不太好。|I haven't been sleeping well lately.
When did you first notice the cough?|你什么时候开始咳嗽的？|大约三天前开始的。|It started about three days ago.
How would you describe the pain?|你会怎么形容这种疼痛？|左肩有点隐隐作痛。|It's a dull ache in my left shoulder.
Is there anything you'd like me to repeat?|有什么需要我再说一遍吗？|请把最后一个问题再说一遍。|Could you repeat the last question?
Would you prefer to speak in private?|你想单独聊吗？|想，麻烦把门关上。|Yes, could we close the door, please?

How would you like to receive the report?|你想怎么收到报告？|我想在诊所的网站上查看。|I'd like to view it on the clinic website.
Do you need a note for school?|需要给学校开张证明吗？|要的，老师想知道我今天来过。|Yes, my teacher needs a note about today's visit.
Has anyone shown you the way out?|有人给你指过出口吗？|还没有，我从前台那边走吗？|Not yet. Do I go past reception?
Would it help to have an interpreter next time?|下次安排口译员会有帮助吗？|会，我用中文表达更自在。|Yes, I feel more comfortable speaking Chinese.
Do you have any questions before you go?|走之前还有什么要问的吗？|如果还想咨询，应该联系谁？|Who should I contact if I have more questions?
""")


scene("school", """
Are you here for the parent-teacher meeting?|你是来参加家长会的吗？|对，请问二年级在哪间教室？|Yes, which room is for second grade?
Which class is your child in?|你家孩子在哪个班？|她在李老师班上。|She's in Ms. Lee's class.
Have you signed in at the front office?|你到学校办公室登记过了吗？|登记了，这是我的访客证。|Yes, here's my visitor badge.
Did you have any trouble finding the classroom?|找这间教室费劲吗？|还好，我顺着墙上的箭头找到了。|Not really. I followed the arrows on the wall.
What would you like to discuss first?|你想先聊哪方面？|我想先了解他跟同学相处得怎么样。|I'd like to hear how he gets along with classmates.

How does she feel about school these days?|她最近觉得上学怎么样？|她每天都盼着上美术课。|She looks forward to art class every day.
What subjects does he talk about at home?|他在家会聊哪些学科？|他总在讲科学课上的实验。|He's always talking about science experiments.
Have you seen any changes in her reading?|你发现她的阅读有什么变化吗？|她现在主动读故事给弟弟听了。|She now offers to read stories to her brother.
Does he enjoy working in groups?|他喜欢小组合作吗？|喜欢，不过有时他不太敢发言。|Yes, though he's sometimes shy about speaking up.
What does she do when a task gets hard?|遇到难题时她会怎么做？|她会先自己试几种方法。|She tries a few different ways on her own first.

Where does your child usually do homework?|孩子平常在哪儿写作业？|在餐桌旁，我们会把电视关掉。|At the kitchen table, with the TV off.
How long does the reading log take?|填阅读记录要花多久？|一般不到十分钟。|Usually less than ten minutes.
Is the math worksheet clear enough?|数学练习单看得懂吗？|最后一道题我们不太明白。|We're a little unsure about the last problem.
How do you practice spelling together?|你们一起怎么练拼写？|我们用磁性字母拼单词。|We spell words with magnetic letters.
Does your child need a quiet break after school?|孩子放学后需要安静休息吗？|需要，她喜欢先画一会儿画。|Yes, she likes to draw for a while first.

Who's picking him up this afternoon?|今天下午谁来接他？|今天由他外婆来接。|His grandmother is picking him up today.
Does she bring lunch from home?|她从家里带午饭吗？|她星期五吃学校的午餐。|She has school lunch on Fridays.
Where did he leave his water bottle?|他把水壶落在哪儿了？|他记得带去过体育馆。|He remembers taking it to the gym.
How does she get to school on rainy days?|下雨天她怎么上学？|我们一起坐公交车。|We take the bus together.
Does he know where to wait after class?|他知道下课后在哪儿等吗？|知道，就在大钟下面。|Yes, right under the big clock.

Would you like to help with the class trip?|你愿意协助这次班级出游吗？|我想先了解家长需要做什么。|What would parents need to do?
What could you share on career day?|职业体验日你能分享什么？|我可以讲讲咖啡店里的工作。|I could talk about working in a café.
Does your child play an instrument?|你的孩子会乐器吗？|他刚开始学小提琴。|He's just started learning the violin.
What club is she thinking of joining?|她在考虑加入哪个社团？|她对园艺社很感兴趣。|She's really interested in the gardening club.
How did the school play go for your family?|你们一家觉得校园剧怎么样？|大家都很喜欢孩子们做的布景。|We all loved the sets the children made.

Do you check the class newsletter?|你会看班级简报吗？|会，我们周末一起读。|Yes, we read it together on weekends.
What's a good way to send you updates?|用什么方式告诉你最新情况方便？|发邮件吧，我晚上会看。|Email works well. I check it in the evening.
What goal would you set for next term?|下学期你想定个什么目标？|我希望他能更有信心地提问。|I'd love him to feel more confident asking questions.
Is there anything you want me to know about her?|关于她，还有什么想让我知道的吗？|别人耐心听她说时，她就愿意开口了。|She opens up when people give her time to talk.
Was today's meeting helpful?|今天的会谈有帮助吗？|有，我更清楚怎么在家支持孩子了。|Yes, I know better how to help at home now.
""")


scene("garage", """
What brings your car in today?|今天车子有什么情况？|我想请人看看刹车。|I'd like someone to check the brakes.
Which car outside is yours?|外面哪辆车是你的？|门口那辆蓝色小车。|The little blue car by the entrance.
What year is your car?|你的车是哪一年的？|是二〇一九款的。|It's a 2019 model.
Do you know the current mileage?|知道现在的行驶里程吗？|刚过五万英里。|Just over fifty thousand miles.
Are you the main driver?|这辆车平时主要是你开吗？|是的，我每天开车上下班。|Yes, I drive it to work every day.

What does the noise sound like?|那个声音听起来像什么？|像钥匙碰在一起的哗啦声。|It rattles like a bunch of keys.
Does it happen when you turn left or right?|左转还是右转时会这样？|只在急右转的时候。|Only on sharp right turns.
Where do you feel the vibration?|你在哪里感觉到震动？|方向盘有点抖。|The steering wheel shakes a little.
When did the warning light come on?|警示灯是什么时候亮的？|今天早上刚启动的时候。|When I started the car this morning.
How often does the engine have trouble starting?|车子多久会启动困难一次？|这周已经有两次了。|It's happened twice this week.

Which tire seems to be losing air?|哪个轮胎好像在漏气？|左后轮看起来有点瘪。|The rear left tire looks a bit low.
Do you have a spare in the trunk?|后备箱里有备胎吗？|有，在后备箱底板下面。|Yes, it's under the trunk floor.
What happened to this wheel cover?|这个轮毂盖怎么了？|我停车时蹭到了路沿。|I scraped the curb while parking.
Have you noticed any uneven wear?|你发现磨损不均匀吗？|前轮外侧看起来磨得更厉害。|The outer edges of the front tires look more worn.
What kind of roads do you usually drive on?|你平常开车走什么路？|大多是镇上的柏油路。|Mostly paved roads around town.

Is the air conditioning working?|空调还好用吗？|有风，但吹出来的风不凉。|Air comes out, but it isn't cold.
Which window won't go down?|哪扇车窗摇不下来？|副驾驶座旁边那扇。|The one by the front passenger seat.
Do both headlights come on?|两个前灯都能亮吗？|左边的灯有时会闪。|The left one flickers sometimes.
What's wrong with the wipers?|雨刮器有什么问题？|刮过之后玻璃上还有水痕。|They leave streaks on the windshield.
Is that a crack in the mirror?|镜子上那道是裂纹吗？|不是，只是一条干了的泥印。|No, it's just a line of dried mud.

Do you have your service records handy?|你带着保养记录吗？|我把它们放在手套箱里了。|I keep them in the glove compartment.
When was the last oil change?|上次换机油是什么时候？|大概六个月前。|About six months ago.
Would you like to see the inspection report?|想看看检查报告吗？|想，能帮我解释这些符号吗？|Yes, could you explain these symbols?
What would you like included in the estimate?|你想在报价单里看到哪些内容？|请把零件和人工分开列。|Please list parts and labor separately.
Should we call before doing any extra work?|有额外维修项目要先打电话吗？|是的，请先跟我确认。|Yes, please check with me first.

Will you wait here or come back later?|你会在这儿等还是晚点再来？|我想在附近走一走。|I'd like to take a walk nearby.
Do you know where the customer lounge is?|你知道顾客休息室在哪儿吗？|不知道，是玻璃门后面吗？|No, is it behind the glass door?
Can I reach you on your cell today?|今天能打手机联系你吗？|可以，下午我都能接电话。|Yes, I can take calls all afternoon.
Have you taken your personal items out?|你把私人物品都拿出来了吗？|差点忘了后座的电脑包。|I almost forgot my laptop bag on the back seat.
Is there another issue you'd like us to note?|还有什么问题需要我们记下来吗？|请也看看后备箱的锁。|Please make a note about the trunk lock, too.
""")


scene("bank", """
What can I help you with at the bank today?|今天来银行想咨询什么？|我想了解一下不同的账户类型。|I'd like to learn about the different account types.
Do you already have an account here?|你已经在这里有账户了吗？|没有，我刚搬来这个镇。|No, I've just moved to town.
Would you like to talk at a desk?|你想到接待桌那边谈吗？|好的，坐着谈比较方便。|Yes, it'd be easier to sit down.
Have you taken a number yet?|你取号了吗？|取了，不过没看到叫号屏。|Yes, but I can't see the number display.
Do you know which branch you need?|你知道要去哪家分行吗？|我想找离车站最近的那家。|I'm looking for the branch nearest the station.

How do you normally use your account?|平常你怎么使用账户？|主要用来支付日常开销。|Mostly for everyday expenses.
Are you interested in a savings account?|你对储蓄账户感兴趣吗？|是的，我想为旅行存点钱。|Yes, I'd like to save for a trip.
What would you like to compare?|你想对比哪些方面？|我想了解两种账户的月费。|I'd like to compare the monthly fees.
Will anyone else be using this account?|还有别人会用这个账户吗？|我想了解和家人共用账户的情况。|I'd like to ask about sharing it with a family member.
Which part of the brochure caught your eye?|手册里哪部分吸引了你？|有关学生账户的那一页。|The page about student accounts.

Do you need a deposit slip?|你需要存款单吗？|需要，麻烦给我一张空白的。|Yes, could I have a blank one?
Are these coins sorted by value?|这些硬币按面值分好了吗？|是的，每种面值分袋装了。|Yes, each kind is in a separate bag.
What size bills would you prefer?|你希望拿到多大面额的纸币？|如果可以，我想要小面额的。|Small bills, if possible.
Did you use the machine inside or outside?|你用的是室内还是室外的机器？|门外靠左的那台。|The one to the left of the front door outside.
What did the ATM screen say?|自动取款机屏幕上写了什么？|上面显示机器暂停服务。|It said the machine was out of service.

Which card are you asking about?|你想问的是哪张卡？|是我平常买菜用的借记卡。|My debit card, the one I use for groceries.
Is the card lost or damaged?|卡是丢了还是损坏了？|没丢，边角裂开了。|I still have it. One corner is cracked.
When did you last use your card?|你上次刷卡是什么时候？|昨天在书店用过。|Yesterday at the bookstore.
Did you notice the date on the front?|你注意到卡正面的日期了吗？|看到了，那是有效期吗？|Yes, is that the expiration date?
Does the card fit in your wallet?|这张卡放得进你的钱包吗？|放得进，正好有个空卡位。|Yes, I have a spare slot for it.

How do you usually check your balance?|你平时怎么查余额？|我用手机银行应用。|I use the banking app on my phone.
What do you find hard to read on this page?|这一页哪里看起来费劲？|这些数字离得太近了。|The numbers are too close together.
Do you recognize this transaction?|你记得这笔交易吗？|这个商户名我不熟悉。|I don't recognize the store name.
Which month's statement do you need?|你要哪个月的对账单？|请给我看四月份的。|I'd like to see the one for April.
Do you keep your records on paper?|你会保留纸质记录吗？|通常我把电子版存到电脑里。|I usually save digital copies on my computer.

Is your question about a local transfer?|你想问的是本地转账吗？|我想了解跨国汇款。|I'm interested in sending money abroad.
Which currency do you have in mind?|你想了解哪种货币？|我想问问欧元的汇率。|I'm curious about the exchange rate for euros.
Have you filled in the date on the form?|表格里填好日期了吗？|还没，月份要写在前面吗？|Not yet. Does the month go first?
Can you point to the word you don't understand?|能指一下你不懂的单词吗？|是这里的“收款人”。|It's the word "recipient" right here.
Is there anything else you'd like explained?|还有什么想让我解释的吗？|我想知道“待处理”是什么意思。|What does "pending" mean?
""")


scene("library", """
What sort of book are you in the mood for?|今天想读什么样的书？|我想读个轻松的探险故事。|I'd love a light adventure story.
Do you remember the name of the author?|你记得作者叫什么吗？|我只记得她姓格林。|I only remember her last name, Green.
Does the cover look familiar?|这个封面看着眼熟吗？|我记得封面上有一艘红船。|I remember a red boat on the cover.
Would you like a book with lots of pictures?|想找本插图多的书吗？|想，我要给孩子读。|Yes, I'm going to read it to my child.
Have you read the first book in the series?|你读过这个系列的第一本吗？|读完了，正想找第二本。|I finished it. Now I'm looking for book two.

Which section are you trying to find?|你在找哪个区域？|我在找当地历史区。|I'm looking for the local history section.
Have you searched the catalog yet?|你查过图书目录了吗？|查过，我用书名搜的。|I have. I searched by title.
Do you see the letters on the spine?|你看见书脊上的字母了吗？|看见了，应该按字母顺序找吗？|Yes, should I look in alphabetical order?
What subject is your project about?|你的研究课题是什么？|我在研究海鸟是怎么筑巢的。|I'm studying how seabirds build nests.
Which dictionary would you find most useful?|什么词典对你最有用？|一本有日常例句的英汉词典。|An English-Chinese one with everyday examples.

Do you have a library card with you?|你带借书证了吗？|我只带了电子借书证。|I only have my digital library card.
How many books are you checking out?|你要借几本书？|就借这两本小说。|Just these two novels.
Are you returning this atlas today?|你今天要还这本地图册吗？|我想问问能不能续借。|I'd like to know if I can renew it.
Have you checked the due date?|你看过还书日期了吗？|看过了，下周四到期。|Yes, it's due next Thursday.
Would you like to put your name on the waiting list?|想加入候借名单吗？|我想先知道前面有几个人。|How many people are ahead of me?

Do you need a quiet place to study?|你需要安静的自习位置吗？|需要，最好有自然光。|Yes, preferably somewhere with natural light.
Are you working alone or with a group?|你自己学习还是跟小组一起？|我们小组有三个人。|There are three of us in the group.
Is the reading lamp bright enough?|阅读灯够亮吗？|这盏灯正合适，谢谢。|This lamp is just right, thanks.
Could you speak a little more softly?|能小点声说话吗？|抱歉，我出去接电话。|Sorry, I'll take my call outside.
Is this seat taken?|这个座位有人吗？|没人，我把包挪开。|No, let me move my bag.

Have you listened to an audiobook before?|你以前听过有声书吗？|听过，走路时我很喜欢听。|Yes, I enjoy listening while I walk.
Do you need headphones for the computer?|用电脑需要耳机吗？|不用，我带了自己的耳机。|No, I brought my own headphones.
What are you trying to print?|你想打印什么？|就这篇文章的第一页。|Just the first page of this article.
Would you like a larger font on the screen?|屏幕上的字要再大点吗？|要，大一点我看起来更轻松。|Yes, larger text is easier on my eyes.
Which file did you want to save?|你想保存哪个文件？|标题里有今天日期的那个。|The one with today's date in the title.

Are you joining us for story time?|你要来参加故事会吗？|我想带女儿一起来听。|I'd like to bring my daughter along.
What does your book club usually read?|你们读书会通常读什么？|我们每个月选一本传记。|We pick a biography each month.
What did you think of the ending?|你觉得这个结局怎么样？|很意外，但很符合这个故事。|It surprised me, but it fit the story.
Would you recommend this novel to a friend?|你会把这本小说推荐给朋友吗？|会，尤其是喜欢推理的朋友。|Yes, especially to someone who likes mysteries.
What got you interested in poetry?|是什么让你喜欢上诗歌的？|小时候外婆常读诗给我听。|My grandma read poems to me as a child.
""")


scene("florist", """
Who are the flowers for?|这些花是送给谁的？|送给一位帮过我的老师。|They're for a teacher who helped me.
Is there a particular occasion?|有什么特别的场合吗？|我想庆祝朋友搬新家。|I'd like to celebrate my friend's new home.
What feeling do you want the flowers to convey?|你想用花表达什么心意？|我想表达深深的谢意。|I want to say a heartfelt thank-you.
What does your sister like about flowers?|你妹妹喜欢花的什么特点？|她喜欢长得像小太阳的花。|She loves flowers that look like little suns.
Are these going in an office or a home?|这些花是放办公室还是家里？|放在我们家的餐桌上。|They're for our dining table at home.

Do you have a favorite flower?|你有最喜欢的花吗？|我一直很喜欢雏菊。|I've always loved daisies.
Which shade of pink do you prefer?|你喜欢哪种粉色？|浅粉色，像春天的花瓣。|A soft pink, like spring blossoms.
Would you like to mix in some white roses?|想搭配几朵白玫瑰吗？|想，白色能衬托出紫色。|Yes, the white will bring out the purple.
Do you like flowers with a strong scent?|你喜欢香味浓的花吗？|我更喜欢淡淡的清香。|I prefer a light, fresh scent.
Are these tulips open enough for you?|这些郁金香开得够了吗？|我想选几朵还没开的。|I'd like a few that are still closed.

How big should the bouquet be?|你想要多大一束花？|小一点，能单手拿住就好。|Small enough to hold in one hand.
Do you prefer a neat arrangement or a loose one?|你喜欢整齐的花束还是松散的？|松散自然一点，像刚摘来的。|Loose and natural, like freshly picked flowers.
Would you like some greenery around the edges?|周围要加点绿叶吗？|加几片蕨叶就很好。|A few fern leaves would be nice.
How long should I leave the stems?|花茎要留多长？|请留长些，我回家自己修剪。|Please leave them long. I'll trim them at home.
What shape is the vase you're using?|你用的花瓶是什么形状？|个子高，瓶口很窄。|It's tall with a narrow neck.

What color ribbon would you like?|你想要什么颜色的丝带？|深绿色的，跟叶子搭配。|Dark green to match the leaves.
Shall I wrap these in paper?|用纸把花包起来好吗？|好，请用那种牛皮纸。|Yes, that brown paper, please.
Would you like to add a little card?|要加一张小卡片吗？|要，我想亲手写几句话。|Yes, I'd like to write a few words myself.
Where would you like the bow?|蝴蝶结放在哪儿好呢？|绑在花束正面，稍微低一点。|On the front, a little lower down.
Do you want the two bunches wrapped together?|这两束花要包在一起吗？|请分开包，是送给两个人的。|Separately, please. They're for different people.

Are you looking for an indoor plant?|你在选室内植物吗？|是的，想放一盆在书桌上。|Yes, I'd like one for my desk.
How much light does that room get?|那间屋子光照怎么样？|只有早上能晒到太阳。|It only gets sun in the morning.
Do you have space for a hanging basket?|有地方挂吊篮吗？|窗边有个空钩子。|There's a spare hook by the window.
Which pot do you like better?|你更喜欢哪个花盆？|那个有蓝色条纹的陶盆。|The clay one with blue stripes.
Have you grown herbs before?|你以前种过香草吗？|我在厨房窗台上种过薄荷。|I grew mint on my kitchen windowsill.

How far will you be carrying these flowers?|你拿着这些花要走多远？|走两个街区就到了。|It's just a two-block walk.
Will they be out of water for long?|这些花要离开水很久吗？|大概一个小时左右。|Probably about an hour.
What would you like to know about flower care?|你想了解怎么养护鲜花？|我想知道多久换一次水。|How often should I change the water?
Did you take a picture of the bouquet?|你给花束拍照了吗？|还没，我想在花园里拍。|Not yet. I'd like to take one in the garden.
What do you do with dried petals?|花瓣干了以后你怎么处理？|我喜欢把它们夹在书里压平。|I like to press them between the pages of a book.
""")


scene("diner", """
How many are in your party?|请问几位用餐？|两位大人，一个孩子。|Two adults and one child.
Would you like a booth or a table?|你想坐卡座还是普通餐桌？|如果方便，我想坐卡座。|A booth would be great if possible.
Are you waiting for the rest of your group?|你在等其他人到齐吗？|对，还有一位朋友在路上。|Yes, one more friend is on the way.
Is this table all right for you?|这张桌子合适吗？|能坐得离厨房远一点吗？|Could we sit a little farther from the kitchen?
Would you like a children's menu?|需要儿童菜单吗？|需要，给我儿子一份。|Yes, one for my son, please.

What can I get you to drink?|你想喝点什么？|请来一杯不加冰的水。|A glass of water without ice, please.
Would you like still or sparkling water?|要普通水还是气泡水？|普通水就好，谢谢。|Still water is fine, thank you.
How do you take your coffee?|你的咖啡怎么喝？|加一点牛奶，不加糖。|With a splash of milk and no sugar.
Would you like a refill on your tea?|你的茶需要续杯吗？|不用，我这杯还没喝完。|No thanks, I'm still working on this cup.
Is the lemonade too sweet for you?|这杯柠檬水对你来说太甜吗？|有一点，可以给我些冰块吗？|A little. Could I have some ice?

Have you decided what to order?|想好点什么了吗？|能再给我们几分钟吗？|Could we have a few more minutes?
Would you like to hear today's specials?|要听听今天的特色菜吗？|好呀，今天有哪种汤？|Yes, what's the soup of the day?
What are you in the mood for tonight?|今晚想吃点什么？|我想吃点清淡的，最好是鱼。|Something light, preferably fish.
Can I answer any questions about the menu?|菜单上有什么想问的吗？|这个三明治配什么小菜？|What comes with this sandwich?
Do you want to start with an appetizer?|要先来份开胃菜吗？|我们想分着吃一份沙拉。|We'd like to share a salad.

How would you like your eggs?|你想吃怎么做的鸡蛋？|请做成炒蛋，配吐司。|Scrambled, with toast, please.
Would you like fries or a baked potato?|要薯条还是烤土豆？|我要烤土豆，不加黄油。|I'll have the baked potato without butter.
What kind of dressing would you like?|你想要什么沙拉酱？|油醋汁，请另外装。|Vinaigrette on the side, please.
Do you want onions on your burger?|汉堡里要加洋葱吗？|不要洋葱，其他都保留。|No onions, but everything else is fine.
How spicy should the noodles be?|面条想要多辣？|微辣就好了。|Just a little spicy, please.

How's everything tasting so far?|目前吃着味道怎么样？|汤很好喝，尤其是里面的香草。|The soup is lovely. I especially like the herbs.
Do you have everything you need?|还需要什么餐具吗？|能给我们拿两把叉子吗？|Could we get two forks?
Is there a problem with your order?|你点的餐有什么不对吗？|我点的是米饭，这份配的是面条。|I ordered rice, but this came with noodles.
Can I clear these plates?|我可以收走这些盘子吗？|请把那个蓝盘子留一下。|Please leave the blue plate for now.
Would you like a box for the leftovers?|需要打包盒装剩菜吗？|需要，这些意面我想带走。|Yes, I'd like to take this pasta home.

Did you save room for dessert?|还有肚子吃甜点吗？|我想看看甜点菜单。|I'd love to see the dessert menu.
Which flavor of ice cream would you like?|想要哪种口味的冰淇淋？|请来一球香草味的。|One scoop of vanilla, please.
Should I bring an extra spoon for the pudding?|布丁需要多拿一把勺子吗？|要，我们俩一起吃。|Yes, we're sharing it.
Will that be one check or separate checks?|一起结账还是分开结账？|我们想分开结账。|We'd like separate checks, please.
How was the service this evening?|今晚的服务怎么样？|大家对孩子都很有耐心。|Everyone was very patient with the kids.
""")


scene("post", """
What are you sending today?|今天你要寄什么？|一本书和一张手写卡片。|A book and a handwritten card.
Is this going somewhere nearby?|这个要寄到附近吗？|要寄到另一个省。|It's going to another province.
Do you need an envelope or a box?|你需要信封还是纸箱？|信封就行，最好厚实一点。|An envelope, preferably a sturdy one.
How many letters are you mailing?|你今天要寄几封信？|三封，都是寄给老朋友的。|Three letters, all to old friends.
Have you used this post office before?|以前来过这家邮局吗？|没有，以前我都去学校旁边那家。|No, I used to go to the one by the school.

Where's the return address?|寄件人地址写在哪儿了？|我写在左上角了。|I wrote it in the top left corner.
Is that a seven or a one in the postal code?|邮编里这个数字是七还是一？|是七，我重新写清楚一点。|It's a seven. I'll write it more clearly.
Could you check the street name again?|能再核对一下街道名吗？|应该是枫树路，不是枫树巷。|It should be Maple Road, not Maple Lane.
Does the address include an apartment number?|这个地址里有公寓房号吗？|有，在第二行的末尾。|Yes, it's at the end of the second line.
Is the name on the label spelled correctly?|标签上的名字拼对了吗？|少了一个字母，我来改一下。|There's a letter missing. Let me fix that.

Is there anything fragile inside?|里面有易碎品吗？|有两个陶瓷杯。|There are two ceramic mugs inside.
How did you protect the glass frame?|你是怎么保护玻璃相框的？|我用气泡膜把它包好了。|I wrapped it in bubble wrap.
Do you need more packing tape?|还需要些封箱胶带吗？|需要，我想把底部再封一遍。|Yes, I'd like to seal the bottom again.
Is this box the right size?|这个纸箱大小合适吗？|有点太大了，东西会晃。|It's a bit too big. Things slide around inside.
Would you mind setting it on the scale?|麻烦把它放到秤上，好吗？|当然，先让我把提手折一下。|Sure, let me fold the handle down first.

How soon does it need to arrive?|最迟什么时候要送到？|希望能在下周五之前到。|I hope it gets there before next Friday.
Is speed or cost more important to you?|速度和费用，你更看重哪一个？|不着急，我更在意费用。|There's no rush. Cost matters more to me.
Would you like to track your parcel?|你想追踪包裹吗？|想，怎么查看它寄到哪儿了？|Yes, how can I check where it is?
Should someone sign for it on delivery?|送达时需要有人签收吗？|我想请收件人亲自签收。|I'd prefer the recipient to sign for it.
Do you want to compare shipping options?|想比较一下不同寄送方式吗？|想，普通邮寄和快递有什么区别？|Yes, how does standard mail differ from express?

What kind of stamps are you looking for?|你在找什么样的邮票？|我想找印有本地鸟类的邮票。|I'm looking for stamps with local birds on them.
Do you collect postcards as well?|你也收藏明信片吗？|收藏，我每到一座城市都留一张。|Yes, I keep one from every city I visit.
Which picture would you like on the front?|正面你想选哪张图？|画着海湾日落的那幅。|The one showing the sunset over the bay.
Is there enough space for your message?|留给你写留言的地方够吗？|够了，我只想写一句问候。|Yes, I just want to write a short greeting.
Have you decided who gets this card?|你想好这张卡送给谁了吗？|我想寄给住在乡下的外婆。|I'd like to send it to my grandma in the country.

Are you picking up a delivery?|你是来取件的吗？|是的，我收到了一张取件通知。|Yes, I got a pickup notice.
When did you find the notice?|你是什么时候发现通知单的？|昨晚回家的时候。|When I got home last night.
Do you have the reference number?|你有查询编号吗？|有，邮件里能找到。|Yes, I can pull it up in my email.
Is the parcel addressed to you?|这个包裹的收件人是你吗？|收件人是我丈夫。|It's addressed to my husband.
Can you describe the missing package?|你能描述一下没找到的包裹吗？|是个长长的纸筒，两头是红色的。|It's a long cardboard tube with red ends.
""")


scene("museum", """
What would you like to see today?|今天你最想看什么？|我对古代的航海工具感兴趣。|I'm interested in old navigation tools.
Did you come for a particular exhibition?|你是专程来看某个展览的吗？|对，我看到了摄影展的海报。|Yes, I saw a poster for the photography show.
Are you visiting with a school group?|你是随学校一起来参观的吗？|不是，我和家人一起来的。|No, I'm visiting with my family.
Do you have a lot of time to explore?|你有充足的时间慢慢参观吗？|我只有一个小时，想先看重点。|I only have an hour, so I'd like to see the highlights.
Would you like a floor plan?|需要一张楼层平面图吗？|好呀，我想先规划一下路线。|Yes, I'd like to plan my route.

Which gallery are you heading to?|你要去哪个展厅？|我想去展出本地绘画的那个厅。|The one with paintings by local artists.
Are you looking for the main staircase?|你在找主楼梯吗？|我更想找一条无台阶的路线。|I'm actually looking for a step-free route.
Would you prefer a guided tour?|你希望跟着讲解员参观吗？|我想按自己的节奏参观。|I'd rather explore at my own pace.
Do you need help with the audio guide?|使用语音导览需要帮忙吗？|想请你教我怎么暂停。|Could you show me how to pause it?
Do you know where the tour starts?|你知道导览从哪儿开始吗？|是在大厅的大地图旁吗？|Is it by the big map in the main hall?

What caught your eye in this painting?|这幅画的什么地方吸引了你？|桥下那点暖黄色的光。|That warm yellow light under the bridge.
How does this landscape make you feel?|这幅风景画给你什么感觉？|很平静，像是清晨在散步。|It feels peaceful, like an early morning walk.
Can you guess what the artist used?|你能猜出画家用了什么材料吗？|看着像木炭和白粉笔。|It looks like charcoal and white chalk.
Which detail did you notice on a second look?|再看一遍，你发现了什么细节？|树底下还藏着一只小猫。|There's a tiny cat hiding under the tree.
What title would you give this picture?|你会给这幅画取什么名字？|我会叫它《雨后》。|I'd call it "After the Rain."

Can you tell what this object was used for?|你能看出这件物品以前的用途吗？|我猜是用来称粮食的。|My guess is that it was used to weigh grain.
What stands out about this old map?|这张老地图有什么特别之处？|海岸线和今天很不一样。|The coastline looks very different from today's.
Would you like to read the label together?|要一起看看说明牌吗？|好，我想知道它是什么时候做的。|Yes, I'd love to know when it was made.
What can you see through the magnifying glass?|透过放大镜你能看到什么？|硬币边缘有很小的字母。|Tiny letters around the edge of the coin.
Which of these tools have you seen before?|这里有哪些工具你以前见过？|我爷爷有把很像这样的锤子。|My grandpa has a hammer just like that.

Would the kids like to try a puzzle?|孩子们想试试拼图吗？|想，能一起拼吗？|Yes, can they work on it together?
Did you find the hidden leaf in the exhibit?|你发现展品里藏着的叶子了吗？|找到了，在模型船的船帆上。|Yes, it's on the sail of the model boat.
What's your favorite part of the hands-on area?|互动区里你最喜欢哪一部分？|我最喜欢用积木搭桥。|I liked building a bridge with blocks the most.
Would you like a pencil for your sketch?|画速写需要铅笔吗？|要，谢谢，我只带了本子。|Yes, thanks. I only brought my sketchbook.
Can you keep a little distance from the glass?|能和玻璃稍微保持一点距离吗？|没问题，我往后退一步。|Of course. I'll take a step back.

Did you learn anything new today?|今天学到了什么新知识？|我知道以前人们怎么读星图了。|I learned how people used to read star charts.
Which exhibit would you visit again?|你还想再看哪个展览？|我想多花点时间看陶器。|I'd spend more time with the pottery.
Do you have a question for the curator?|有什么想问策展人的吗？|你们是怎么挑选展品的？|How do you choose what to display?
Are you looking for a souvenir?|你在挑纪念品吗？|想找个印有博物馆图案的书签。|I'd like a bookmark with a picture of the museum.
What would make your next visit better?|下次参观时你希望有什么改进？|如果能多些长椅，老人会更方便。|A few more benches would help older visitors.
""")


scene("station", """
Where are you headed today?|你今天要去哪儿？|我想坐公交车去博物馆。|I'd like to take a bus to the museum.
Are you looking for a direct bus?|你想找直达的公交车吗？|是的，我想尽量少换乘。|Yes, I'd like to avoid transfers if I can.
Do you know your route number?|你知道要坐几路车吗？|好像是五路，我想再确认一下。|I think it's route five, but I'd like to check.
Is this your first time taking the bus here?|你第一次在这儿坐公交车吗？|对，这里的线路我还不熟。|Yes, I'm still learning the routes.
Which side of town are you going to?|你要去镇子的哪一边？|去东边，靠近学校的地方。|The east side, near the school.

Are you reading the weekday schedule?|你看的是工作日时刻表吗？|我在找星期天的发车时间。|I'm trying to find the Sunday departures.
When do you need to be there?|你需要几点到那儿？|最好能在九点前到。|I'd like to get there before nine.
Would you rather leave early or wait here?|你想早点出发还是在这儿等？|我宁愿早点出发，免得着急。|I'd rather leave early so I don't have to rush.
Did you see the update on the display?|你看到屏幕上更新的消息了吗？|没看清，能再念一遍吗？|I missed it. Could you read it to me?
What does the little star on the timetable mean?|时刻表上的小星星是什么意思？|我猜下方的说明里有解释。|I think there's a note about it at the bottom.

Do you use a bus pass or single tickets?|你用公交卡还是单程票？|平时用公交卡。|I normally use a bus pass.
Are you planning a round trip?|你打算往返都坐公交吗？|是的，傍晚再回来。|Yes, I'm coming back in the evening.
Do you know how to use the ticket machine?|你会用自动售票机吗？|还不会，哪里可以切换语言？|Not yet. Where can I change the language?
Is the screen showing your destination?|屏幕上显示的是你的目的地吗？|不是，我刚才选错站了。|No, I picked the wrong stop.
What do you need to know about fares?|关于票价你想了解什么？|我想问问学生票怎么用。|I'd like to ask how student fares work.

Are you waiting in line for this bus?|你在排队等这班车吗？|是的，队尾在我后面。|Yes, the end of the line is right behind me.
Do you need help with your stroller?|你的婴儿车需要帮忙吗？|谢谢，能帮我扶一下车把吗？|Thanks, could you hold the handle for a moment?
Is that backpack yours?|那个背包是你的吗？|我的是黑色的，这个是蓝色的。|Mine is black. This one is blue.
Would you like to sit by the window?|你想坐靠窗的位置吗？|我在下一站就下车，坐过道边吧。|I'll take the aisle. I'm getting off at the next stop.
Can you move down the aisle a little?|能沿着过道往里挪一点吗？|好的，我给大家腾点地方。|Sure, I'll make some room.

What landmark should I look out for?|我应该留意什么地标？|留意那座高高的红色钟楼。|Look out for a tall red clock tower.
Do you need to change buses downtown?|你需要在镇中心换车吗？|我得在那里换乘三路车。|I need to switch to bus number three there.
Did you catch the name of that stop?|你听清刚才那站的名字了吗？|没有，车上刚才有点吵。|No, it was a bit noisy on the bus.
Are you getting off here too?|你也在这站下车吗？|我还要再坐两站。|I've got two more stops to go.
Can you see the stop button from there?|你从那儿看得到下车按钮吗？|看到了，就在扶手旁边。|Yes, it's right beside the handrail.

How long have you been waiting?|你等了多久了？|我才刚到几分钟。|I've only been here a few minutes.
Did you miss your connection?|你错过了要换乘的车吗？|是啊，我到的时候它刚开走。|Yes, it pulled away just as I got there.
What did you leave on the bus?|你把什么落在公交车上了？|一把带木头手柄的黄雨伞。|A yellow umbrella with a wooden handle.
Where did you sit on that trip?|那趟车上你坐在哪儿？|我坐在最后一排靠窗的位置。|I sat by the window in the back row.
What's your favorite part of the bus ride?|坐公交时你最喜欢哪段路？|过桥时能看到海湾的那一段。|Crossing the bridge and seeing the bay.
""")


scene("family", """
Good morning, sleepyhead! How did you sleep?|早呀，小瞌睡虫！睡得好吗？|挺好的，我还梦见自己会飞。|Pretty well! I dreamed I could fly.
Do you want to open the curtains?|想把窗帘拉开吗？|想，我想看看外面下雪了没有。|Yes, I want to see if it snowed.
Which shirt would you like to wear today?|今天想穿哪件上衣？|那件胸前有小熊的。|The one with a bear on the front.
Can you find your other sock?|能找到另一只袜子吗？|找到了，在枕头底下！|Found it! It was under my pillow.
Would you like a hand with that zipper?|要我帮你拉拉链吗？|我想先自己试一次。|I'd like to try it myself first.

What shall we put on your toast?|你的吐司上想抹点什么？|想抹一层薄薄的草莓酱。|A little strawberry jam, please.
How many banana slices would you like?|你想要几片香蕉？|三片，摆成一张笑脸。|Three, so I can make a smiley face.
Could you pass me the napkins?|能把餐巾纸递给我吗？|给你，我也拿了一张。|Here you go. I took one for me, too.
Is your porridge cool enough to eat?|你的粥凉到可以吃了吗？|还有点烫，我再等一会儿。|It's still a bit hot. I'll wait a little longer.
What should we pack for your snack?|给你带点什么当小点心？|我想带个苹果和一些饼干。|I'd like an apple and some crackers.

What's missing from your schoolbag?|你书包里还少了什么？|我的图书馆借书证还在桌上。|My library card is still on the desk.
Where did you leave your shoes?|你把鞋子放哪儿了？|在门边，紧挨着你的鞋。|By the door, right next to yours.
Do you think we'll need our raincoats?|你觉得我们要带雨衣吗？|要吧，天上的云黑黑的。|I think so. Those clouds look dark.
What do we do before we cross the street?|过马路前我们要怎么做？|先停下，看看两边，再等绿灯。|We stop, look both ways, and wait for the green light.
Can you remember our goodbye song?|还记得我们的告别歌吗？|我记得调子，歌词忘了。|I remember the tune, but I forgot the words.

What made you smile at school today?|今天在学校什么事让你笑了？|老师模仿企鹅走路了！|Our teacher walked like a penguin!
Who did you sit with at lunch?|午饭时你和谁坐在一起？|我坐在新同学旁边。|I sat next to the new kid.
Did you learn a new word today?|今天学新单词了吗？|学了，我现在会拼“蝴蝶”了。|Yes! I can spell "butterfly" now.
What was the hardest part of your day?|今天什么事让你觉得最难？|等着轮到自己发言好难。|Waiting for my turn to speak was hard.
How did you help a friend today?|今天你是怎么帮助朋友的？|我把彩色铅笔借给她用了。|I let her borrow my colored pencils.

What are you building with those blocks?|你在用积木搭什么呀？|一座能让小船通过的桥。|A bridge with room for a boat to go under it.
Can I join your game?|我能加入你的游戏吗？|当然，你来当火车司机吧。|Sure! You can be the train driver.
What shall we name this teddy bear?|给这只泰迪熊起什么名字好呢？|叫它枫糖吧，因为它好甜。|Let's call it Maple because it's so sweet.
Which color should we mix with yellow?|我们用什么颜色和黄色混在一起？|用蓝色吧，我们能调出绿色。|Let's try blue. We can make green.
Can you show me how your puzzle works?|能给我演示一下这个拼图怎么玩吗？|先找出四个角。|First, we find the four corners.

What do you hear when we stand still?|我们静静站着时，你能听见什么？|我听见风吹动树叶的声音。|I hear the wind in the leaves.
How many ducks can you count on the pond?|你数数池塘里有几只鸭子？|我数到五只，还有一只躲起来了。|I count five, and there's one more hiding.
Which path shall we take through the park?|穿过公园时我们走哪条路？|走开满花的那条吧。|Let's take the one with all the flowers.
Do you want to climb or go on the swings?|你想去攀爬还是荡秋千？|我想荡秋千，轻轻推我一下好吗？|The swings! Can you give me a gentle push?
What shape does that cloud remind you of?|那朵云的形状让你想到了什么？|像一只耳朵很长的小兔子。|It looks like a bunny with long ears.

You got quiet. What's on your mind?|你突然安静了，在想什么呀？|我有点担心明天的表演。|I'm a little worried about tomorrow's show.
Would you like a hug or some space?|想抱抱，还是想自己待一会儿？|先抱抱我，然后让我安静一会儿。|A hug first, then a little quiet time.
How did you feel when your tower fell?|积木塔倒了，你是什么心情？|我挺失望的，搭了好久呢。|I felt disappointed. It took so long to build.
What helped you feel better?|什么让你感觉好些了？|你坐在我旁边听我说话。|You sat beside me and listened.
Is there something you'd like to try again?|有什么事你想再试一次吗？|我想再练练系鞋带。|I'd like to practice tying my shoes again.

Could you help me set the table?|能帮我摆餐具吗？|我来摆勺子和杯子。|I'll put out the spoons and cups.
Where do the clean towels belong?|干净毛巾应该放在哪儿？|放在浴室的架子上。|They go on the bathroom shelf.
Can you sort the socks into pairs?|能把袜子两两配对吗？|可以，我先找条纹的。|Yes, I'll start with the striped ones.
How shall we tidy up your toys?|我们怎么收拾你的玩具呢？|小汽车装箱子，书放架子上。|Cars in the box and books on the shelf.
What would you like to help cook tonight?|今晚你想帮忙做哪道菜？|我可以帮忙洗做沙拉的生菜。|I can wash the lettuce for the salad.

What's the first step when we wash our hands?|洗手第一步是什么？|先把手打湿，再抹肥皂。|We wet our hands, then use soap.
Which bath toy gets to go in first?|哪个洗澡玩具先下水呀？|小黄鸭，它是船长！|The yellow duck. It's the captain!
Is the bathwater warm enough?|洗澡水够暖和吗？|正好，像暖暖的抱抱。|It's just right, like a warm hug.
What comes after brushing your teeth?|刷完牙接下来做什么？|我要洗脸，换上睡衣。|I wash my face and put on my pajamas.
How should we brush your hair tonight?|今晚怎么给你梳头发？|请从发梢开始，慢慢梳。|Start at the ends and go slowly, please.

Which bedtime story did you pick?|你选了哪个睡前故事？|小狐狸找月亮的那个。|The one about a little fox looking for the moon.
Do you want to read the first page?|你想读第一页吗？|好呀，碰到难词你帮我。|Yes, help me with the tricky words.
What do you think happens next?|你觉得接下来会发生什么？|我猜它会在水里看见月亮。|I bet the fox will see the moon in the water.
What are you thankful for tonight?|今晚有什么想感谢的事吗？|谢谢你今天陪我放风筝。|Thank you for flying a kite with me today.
Would you like the door open or closed?|房门想开着还是关上？|留条小缝吧，晚安！|Leave it open a crack, please. Good night!
""")


def choices(rows):
    """Balance distractor usage and match answer lengths within each topic."""
    from itertools import permutations

    answers = [row[3] for row in rows]
    result = [row.copy() for row in rows]
    topics = len(rows) // 5

    def cost(source, target):
        left, right = answers[source], answers[target]
        words = lambda s: set(re.findall(r"[a-z]{4,}", s.lower()))
        overlap = words(left) & words(right)
        return abs(len(left) - len(right)) + 18 * len(overlap)

    for topic in range(topics):
        own = range(topic * 5, topic * 5 + 5)
        for offset in (2, topics - 2):
            start = ((topic + offset) % topics) * 5
            candidates = range(start, start + 5)
            order = min(permutations(candidates),
                        key=lambda seq: sum(cost(i, j) for i, j in zip(own, seq)))
            for i, j in zip(own, order):
                result[i].append(answers[j])
    return result


def build():
    if tuple(SCRIPTS) != VENUES:
        raise ValueError("Missing venue")
    data = []
    mistakes = []
    seen = [set() for _ in range(4)]
    for name, rows in SCRIPTS.items():
        if len(rows) != (50 if name == "family" else 30):
            raise ValueError(f"Wrong row count in {name}")
        for n, row in enumerate(rows, 1):
            if len(row) != 4:
                raise ValueError(f"Wrong row format in {name} {n}: {row}")
            for k, s in enumerate(row):
                if s != s.strip() or not s:
                    mistakes.append(f"{name} {n} untrimmed or missing {k}")
                if len(s) > (64, 28, 28, 64)[k]:
                    mistakes.append(f"{name} {n} length {len(s)}: {s}")
                if s in seen[k]:
                    mistakes.append(f"{name} {n} duplicate: {s}")
                seen[k].add(s)
        block = choices(rows)
        if any(len(row) != 6 or len(set(row[3:])) != 3 for row in block):
            raise ValueError(f"Ambiguous options in {name}")
        data.append(block)
    if mistakes:
        raise ValueError("\n" + "\n".join(mistakes))
    return data


if __name__ == "__main__":
    scenes = build()
    out = Path(__file__).resolve().parents[1] / "data" / "dialogues.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps(scenes, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {sum(map(len, scenes))} conversations in {len(scenes)} venues.")
