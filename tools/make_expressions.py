#!/usr/bin/env python3
"""Build the bilingual practice packs from parallel phrase and dialogue patterns.

The output is a deterministic set of variations, not 5,000 independently
authored dialogues. Each place has 40 English/Chinese building blocks in ten
grammatical roles. Each block is exercised in five different speech patterns.
Keep published entries in place: saves use the place name and row index.
Edit SOURCE and PATTERNS together, then rerun this script and the checker.
"""
import json
from pathlib import Path

# Each line is an English/Chinese lead-in followed by the matching reply
# template in both languages. A reply's # slot is capitalized if required.
PATTERNS = [
# 1. Visitor or customer wants to do something personally.
"""What would you like to do?|你想做什么？|I'd like to #, please.|我想#，可以吗？
Is there anything else you need?|还需要别的吗？|Could I also #?|我还能#吗？
Are you waiting for something?|你在等什么吗？|I'm hoping to #.|我想看看能不能#。
Did you have a question?|你有问题想问吗？|Is it all right if I #?|我可以#吗？
What brings you here today?|你今天来有什么事吗？|I came to #.|我是来#的。
You're next. Go ahead.|轮到你了，请说。|Is it possible to #?|请问，能#吗？
Have you made up your mind?|想好了吗？|I think I'd like to #.|我想好了，就#吧。
We've got a little time.|我们还有一点时间。|That gives me time to #.|那我就有时间#了。""",
# 2. Ask a helper or member of staff to do something.
"""How can I help you?|我能为你做点什么？|Could you # for me?|能帮我#吗？
Did you need a hand?|需要搭把手吗？|Yes, please #.|需要，麻烦你#。
I have a minute. What's up?|我现在有空，怎么了？|Would you be able to #?|你能不能#？
Is there one more thing I can do?|还需要我做一件什么事？|It would help if you could #.|你要是能#就帮大忙了。
Can I get back to work now?|我可以回去忙了吗？|Before you go, could you #?|走之前能请你#吗？
What should I do first?|我先做什么好？|Please # first.|麻烦先#。
Was that all?|就这些了吗？|Actually, could you # as well?|对了，能再请你#吗？
I'm new here. What do you need?|我是新来的，有什么需要吗？|All I need you to do is #.|你只要#就行。""",
# 3. Joint activity.
"""Any ideas for the two of us?|我们俩可以做点什么？|Let's # together.|咱们一起#吧。
What should we do next?|接下来我们做什么？|How about we #?|我们#怎么样？
Is there time for one more thing?|还有时间再做一件事吗？|We still have time to #.|我们还来得及#。
Do you want to head back?|想回去了吗？|Let's # before we go.|走之前我们先#吧。
I can't think of anything.|我想不到做什么。|Why don't we #?|我们不如#吧？
Do we have to hurry?|我们得赶时间吗？|No, we have plenty of time to #.|不用，我们有足够的时间#。
Are we sticking to the plan?|我们还照原计划来吗？|I'd rather #.|我更想换个安排，咱们#吧。
What were we going to do?|刚刚说好要做什么来着？|We were going to #.|我们说好了要#。""",
# 4. A task during a shift.
"""Can you take a break now?|你现在能休息一下吗？|I need to # first.|我得先#。
What's left on your list?|你的清单上还剩什么？|I still have to #.|我还得#。
How can we split the work?|咱们怎么分工？|I'll # if you do the rest.|我来#，剩下的交给你。
Who can take on another task?|谁能再接个活儿？|I can #.|我可以#。
Did you forget something?|是不是忘了什么？|I nearly forgot to #.|我差点忘了#。
Are you done for the day?|你今天忙完了吗？|Not yet. I'm about to #.|还没呢，正准备#。
What do you normally do on a shift?|你当班时一般做什么？|I usually #.|我一般会#。
Anything I should remind you about?|有什么事要我提醒你吗？|Please remind me to #.|记得提醒我#。""",
# 5. A concrete, visible problem, reported in a complete clause.
"""Is something wrong?|出什么问题了吗？|I'm afraid #.|恐怕有点麻烦，#。
Why did you stop?|怎么停下来了？|I just noticed #.|我刚发现#。
Why are you waving at me?|怎么在冲我招手？|Come and see. #.|你来看，#。
What happened over there?|那边发生了什么？|It looks like #.|看起来#。
Should I ask someone for help?|要去找人帮忙吗？|Yes, #.|好，#。
What's holding us up?|什么事耽搁了？|Here's the problem. #.|问题就在这儿，#。
Can I do anything for you?|有什么可以帮你的吗？|Could you take a look? #.|能来看看吗？#。
Did you see anything unusual?|你发现什么异常了吗？|I think #.|我觉得#。""",
# 6. A movable item with a definite determiner.
"""What are you looking for?|你在找什么？|I can't find # anywhere.|我到处都找不到#。
You seem distracted.|你看起来心不在焉的。|Have you seen #?|你见过#吗？
What should I bring along?|我该带上什么？|Don't forget to bring #.|别忘了带上#。
Do I need to carry anything?|有什么要我拿的吗？|Could you hold # for a minute?|能帮我拿一下#吗？
Are we missing anything?|有没有少什么东西？|I think we left # behind.|我觉得我们把#落下了。
Why are you going back?|你回去干什么？|I'm going back for #.|我回去拿#。
What did you need from me?|你想让我做什么来着？|Could you pass me #?|能把#递给我吗？
All set?|准备好了吗？|Almost. I just need to grab #.|快了，我拿上#就行。""",
# 7. An accessible meeting point, including its preposition.
"""Where should we meet?|我们在哪儿碰头？|Meet me #.|来#找我吧。
I might be a few minutes late.|我可能会晚几分钟。|No problem. I'll wait #.|没事，我在#等你。
Where did you last see them?|你最后在哪儿看到他们的？|They were standing #.|他们当时就站在#。
Where can we take a group picture?|我们在哪儿拍合照好？|Let's take one #.|咱们就在#拍一张吧。
Where did you put your bag?|你把包放哪儿了？|I put it #.|我放在#了。
I can't see you. Where are you?|我没看到你，你在哪儿？|I'm right here #.|我就在#。
Where should the line start?|从哪里开始排队？|We can start the line #.|我们可以从#开始排。
Is there a spot where we can talk?|有地方可以聊聊吗？|We could talk #.|我们可以在#聊。""",
# 8. Embedded question in statement order.
"""Can I answer a question for you?|有什么问题要问我吗？|Could you tell me #?|想请问一下，#？
Was anything unclear?|有什么不清楚的吗？|I'm still not sure #.|我还不太清楚#。
What's on your mind?|你在想什么？|I've been wondering #.|我一直想知道#。
Are you ready to decide?|可以做决定了吗？|First, I'd like to know #.|我想先弄清楚#。
Why don't you ask at the desk?|你怎么不去服务台问问？|Good idea. I'll ask #.|好主意，我去问问#。
What did I forget to explain?|我漏讲了什么？|You didn't mention #.|你还没提到#。
You look puzzled.|你好像有点困惑。|Do you happen to know #?|请问你知不知道#？
What are you checking?|你在查什么？|I'm trying to find out #.|我想查一下#。""",
# 9. A parent reminds a child.
"""Dad, what should I do?|爸爸，我该怎么做？|Please #.|请你#。
Can you say that again, Dad?|爸爸，能再说一遍吗？|Sure. Remember to #.|好呀，记得#。
Is there anything I need to do?|有什么是我得做的吗？|Just make sure you #.|你一定要记得#。
What did we agree on, Dad?|爸爸，我们约好了什么？|You promised to #.|咱们约好了，#。
Am I forgetting something?|我忘了什么事吗？|Yes, you need to #.|对，还有一件事，#。
Can I do it on my own?|我可以自己来吗？|Sure, as long as you #.|当然可以，有一点要记住，#。
Can I help, Dad?|爸爸，我能帮忙吗？|Yes, I'd like you to #.|好呀，我想请你#。
Any tips for next time?|下次要注意什么？|Next time, try to #.|下次要注意，#。""",
# 10. Something to notice or discuss, including a determiner.
"""What caught your eye?|什么吸引了你的注意？|I noticed #.|我注意到了#。
What did you want to show me?|你想给我看什么？|Come take a look at #.|快来看看#。
Why did you bring a sketchbook?|你怎么带了速写本？|I want to draw #.|我想把#画下来。
Can you see anything interesting?|看到什么有趣的东西了吗？|Look at #!|快看#！
What do you remember best?|你印象最深的是什么？|I remember # best.|我对#印象最深。
Do you want to know more?|想多了解一点吗？|Tell me more about #.|再跟我讲讲#吧。
Is there something I missed?|有什么我没看到的吗？|Did you see #?|你看到#了吗？
Can we stay a bit longer?|我们可以多待一会儿吗？|Sure. Let's get a better look at #.|可以呀，咱们仔细看看#吧。""",
]

# Per-place source rows follow the 10 role headings above. Every row gives
# four aligned alternatives, each consisting of an English and a Chinese part.
SOURCE = {}
SOURCE["cafe"] = """
try the cold brew尝尝冷萃咖啡|use my own travel mug用我自带的随行杯|order a decaf latte点一杯低因拿铁|pay for both drinks一起付两杯饮料的钱
leave out the syrup不加糖浆|make the tea a little weaker把茶泡淡一点|put the cream on the side把奶油单独放|warm up this muffin热一下这个松饼
split a slice of carrot cake分一块胡萝卜蛋糕吃|sit out on the patio去露台坐坐|compare the two roasts比较两种烘焙程度|pick a snack for the road挑份路上吃的点心
refill the sugar jars把糖罐添满|rinse the milk pitchers冲洗奶缸|wipe down the espresso machine擦干净意式咖啡机|restock the takeaway cups补充外带杯
the lid doesn't fit this cup这个杯盖盖不上|this coffee tastes burnt这杯咖啡有股焦煳味|the grinder is making a strange noise磨豆机的声音不太对|the milk carton is leaking牛奶盒漏了
the blue coffee scoop那把蓝色量豆勺|the spare cup sleeve那个备用杯套|the tea strainer那个滤茶器|the bag of coffee beans那袋咖啡豆
by the pastry case糕点柜旁边|near the coffee roaster烘豆机附近|beside the patio door露台门边|under the striped awning条纹遮阳篷下
which drinks come with refills哪些饮料能续杯|how much caffeine is in this tea这杯茶含多少咖啡因|whether there's oat milk这里有没有燕麦奶|when the breakfast deal ends早餐优惠几点结束
wait until your cocoa cools down等可可凉一点|hold the mug with both hands双手捧着杯子|put your spoon on the saucer把勺子放在杯碟上|take a small sip first先小口尝一尝
the heart in the milk foam奶泡上的爱心|the chalk drawing above the counter柜台上方的粉笔画|the copper kettle by the window窗边那把铜壶|the stack of colorful cups那摞彩色杯子
"""

SOURCE["home"] = """
move the sofa closer to the window把沙发往窗边挪挪|hang a picture in the hallway在走廊里挂幅画|borrow the step stool借用小脚凳|set up a reading corner布置一个阅读角
turn down the TV把电视声音调小|save a seat for Grandma给奶奶留个位子|hold the ladder steady扶稳梯子|bring in the dry laundry把晒干的衣服收进来
build a fort out of blankets用毯子搭城堡|sort the family photos整理全家福|bake something for our neighbors烤点东西送给邻居|choose a new color for the walls给墙面挑个新颜色
fold the clean towels叠好洗干净的毛巾|take out the recycling把可回收物拿出去|water the plants on the balcony给阳台上的植物浇水|change the pillowcases换枕套
the kitchen sink is clogged厨房水槽堵了|there's a draft under the door门缝下面漏风|the bathroom light keeps flickering浴室的灯不停地闪|the fridge door won't close冰箱门关不上
the front door key大门钥匙|the TV remote电视遥控器|the red dish towel那块红色擦碗布|the lid for the laundry basket洗衣篮盖子
by the garden gate花园门口|at the foot of the stairs楼梯下头|next to the coat rack衣帽架旁边|on the front porch前门廊上
where we keep the spare sheets备用床单放在哪里|how the new thermostat works新温控器要怎么用|when the rent is due房租什么时候该交|which key opens the mailbox哪把钥匙能开信箱
put your pajamas in the drawer把睡衣放进抽屉|take your shoes off at the door进门先脱鞋|hang up your wet towel把湿毛巾挂起来|put the blocks back in the box把积木放回盒子里
the patchwork quilt on the bed床上的拼布被子|the birdhouse on the balcony阳台上的鸟屋|the marks on the doorframe门框上的刻痕|the rainbow on the kitchen wall厨房墙上的彩虹
"""

SOURCE["market"] = """
buy these apples by weight按重量买这些苹果|use a digital coupon使用电子优惠券|return an unopened jar of jam退掉一罐没开封的果酱|try a sample of the cheese试吃一点奶酪
slice the bread a little thicker把面包切厚一点|weigh these pears separately把这几只梨分开称|double-check the price of the grapes再核对一下葡萄的价格|pack the eggs on top把鸡蛋放在最上面
pick out a ripe melon挑个熟瓜|compare the prices per pound比比每磅的价格|look for a snack for the trip找点路上吃的零食|check the shopping list核对一下购物清单
stack the fruit crates把水果箱摞好|put fresh labels on the shelves给货架换上新标签|bring in the shopping carts把购物车推回来|rotate the milk stock把早到的牛奶移到前排
the bag of rice has a hole in it米袋破了个洞|one of these eggs is cracked这里有个鸡蛋裂了|the scale is stuck at zero秤一直显示零|the total on the receipt is wrong小票上的总金额不对
the reusable shopping bag那个环保购物袋|the handwritten grocery list那张手写购物清单|the packet of dried mushrooms那包干蘑菇|the box of cereal那盒麦片
near the produce section果蔬区附近|by the self-checkout machines自助收银机旁边|outside the market entrance超市入口外面|at the end of the frozen food aisle冷冻食品通道尽头
which aisle has the spices调味料在哪条过道|whether these berries are local这些浆果是不是本地产的|how long the sale lasts特价活动持续多久|where I can recycle these bottles哪里能回收这些瓶子
walk beside the cart跟着购物车走|leave the glass jars on the shelf把玻璃罐留在货架上|count the apples in our bag数数袋子里的苹果|ask before you take a sample试吃之前先问一声
the pyramid of oranges那堆金字塔形的橙子|the bright purple carrots那些鲜紫色的胡萝卜|the honey display蜂蜜展台|the sign shaped like a watermelon西瓜形状的招牌
"""

SOURCE["inn"] = """
check in a little early提前一点入住|book a room facing the bay订间朝向海湾的房间|extend my stay by one night续住一晚|store my luggage until dinner把行李寄存到晚饭时
send up an extra pillow送一个枕头上楼|change the sheets in our room给我们房间换床单|arrange a wake-up call安排叫醒服务|show me how to use the room key教我怎么用房卡
watch the sunset from the balcony在阳台上看日落|unpack our suitcases整理一下行李箱|look around the courtyard逛逛院子|plan our walk for tomorrow计划明天的散步路线
prepare the guest rooms收拾客房|check the breakfast reservations核对早餐预订|replace the soap in the bathrooms给浴室换新香皂|sort the room keys by number把房卡按号码排好
the shower has no hot water淋浴没有热水|the room key isn't working房卡用不了|the window latch is broken窗户插销坏了|someone left a suitcase in the hall有人把行李箱落在走廊了
the spare key card备用房卡|the striped overnight bag那个条纹旅行包|the guest guide那本入住指南|the luggage tag with a red ribbon那个系红丝带的行李牌
by the lobby fireplace大堂壁炉旁边|outside the breakfast room早餐厅外面|near the luggage desk行李寄存处附近|under the arch in the courtyard院子里的拱门下
when we need to check out我们最晚几点退房|whether breakfast is included包不包含早餐|which rooms have a bathtub哪些房间有浴缸|how much a late checkout costs延迟退房要多少钱
keep your room key in your pocket把房卡放在口袋里|use your quiet voice in the hallway在走廊里小声说话|check under the bed for toys看看床下有没有落下玩具|put your suitcase against the wall把行李箱靠墙放
the model ship in the lobby大堂里的轮船模型|the view from the top floor顶楼的景色|the lanterns in the courtyard院子里的灯笼|the carved wooden staircase那座木雕楼梯
"""

SOURCE["bakery"] = """
reserve a loaf of sourdough预订一条酸面包|buy a dozen dinner rolls买一打餐包|order a cake for Saturday订个周六要的蛋糕|taste the lemon filling尝尝柠檬馅
write a birthday message on the cake在蛋糕上写句生日祝福|wrap the pastries separately把糕点分开包装|set aside a fresh baguette留一根新鲜法棍|cut the loaf in half把这条面包对半切开
share a cinnamon roll分一个肉桂卷吃|choose a pie for the picnic给野餐挑个派|watch the bakers shape the dough看看面包师怎么给面团塑形|pick a treat for the birthday girl给小寿星挑份甜点
dust the counter with flour在操作台上撒点面粉|line the baking trays给烤盘铺上烘焙纸|brush the rolls with egg wash给小餐包刷上蛋液|check the dough in the fridge检查冷藏的面团
the icing is starting to melt糖霜开始化了|the cake box is too small蛋糕盒太小了|the dough hasn't risen面团没发起来|there's a name missing from the order订单上少了个名字
the pastry brush糕点刷|the bag of bread flour那袋面包粉|the heart-shaped cookie cutter心形饼干模具|the box of birthday candles那盒生日蜡烛
beside the bakery window面包店的橱窗旁|near the bread display面包展架附近|by the cake counter蛋糕柜台边|outside the bakery门店外面
when the next batch will be ready下一炉什么时候出炉|which loaves are whole wheat哪些是全麦面包|whether the filling contains nuts馅料里有没有坚果|how far ahead I should order a cake订蛋糕要提前多久
point to the pastry you want指一指你想要的点心|keep your fingers off the glass别用手指碰玻璃|carry the cake box with both hands用双手端着蛋糕盒|wait for the bread to cool等面包凉下来
the braided loaf那条辫子面包|the sugar flowers on the cake蛋糕上的糖花|the tiny gingerbread house那座迷你姜饼屋|the basket of golden croissants那篮金灿灿的牛角包
"""
SOURCE["clinic"] = """
schedule a follow-up visit预约复诊|collect a copy of my results取一份检查结果|update my contact details更新联系方式|move my appointment to Friday把预约改到周五
speak a bit more slowly说得慢一点|write down the next appointment写下下次就诊时间|show us the way to reception给我们指一下去前台的路|check whether the doctor is available看看医生有没有空
fill in this form填好这张表|make a list of questions列一张问题清单|pick a book for the waiting room挑本在候诊室看的书|check the date on the appointment card核对预约卡上的日期
organize the blank forms整理空白表格|restock the tissue boxes补充纸巾|check tomorrow's appointment list核对明天的预约名单|tidy the children's corner收拾儿童角
my name is spelled wrong on the form表格上我的名字拼错了|the check-in screen has frozen签到屏幕卡住了|the waiting room is full候诊室坐满了|the number on my ticket is missing我的排队单上没有号码
the appointment card预约卡|the envelope with my results装着我检查结果的信封|the blue clipboard那块蓝色写字板|the child's health record孩子的健康手册
by the clinic entrance诊所入口旁|near the waiting room window候诊室窗边|outside the clinic garden诊所花园外面|next to the water cooler饮水机旁边
where to sign in去哪里签到|how long the wait might be可能要等多久|when I can pick up the report什么时候可以取报告|whether a parent can come in家长能不能一起进去
stay close while we wait等的时候跟紧我|put the picture book back把图画书放回去|tell me when you hear our number听到叫我们的号就告诉我|speak up if you feel nervous紧张就说出来
the fish tank in reception前台的鱼缸|the mural of the ocean那幅海洋壁画|the bear on the height chart身高尺上的小熊|the colorful tiles in the lobby大厅里的彩色瓷砖
"""

SOURCE["school"] = """
sign up for the school play报名参加校园剧|sit in on a class旁听一节课|meet the music teacher见一见音乐老师|drop off a forgotten lunch送一下忘带的午餐
send home a copy of the timetable让孩子带一份课表回家|explain the homework again再解释一下作业要求|save a place in the art club在美术社留个名额|let the teacher know we're here告诉老师我们到了
practice the new song练一练新歌|finish the science poster完成科学海报|rehearse our lines for the play排练戏里的台词|choose a topic for our project给课题挑个主题
sharpen the classroom pencils削好教室里的铅笔|set out the paintbrushes摆好画笔|mark the attendance sheet登记出勤情况|put the chairs in a circle把椅子围成一圈
the classroom clock has stopped教室的钟停了|the projector won't turn on投影仪打不开|one page of the worksheet is missing练习册少了一页|the playground gate is locked操场的门锁了
the permission slip家长同意书|the pencil case with stars on it那个印着星星的笔袋|the spelling notebook拼写练习本|the lunch box with a green lid那个绿盖饭盒
under the school clock学校大钟下|outside the music room音乐教室外面|near the playground fence操场围栏附近|by the main school gate校门口
when the school bus leaves校车几点出发|which classroom is ours哪间是我们的教室|how to join the chess club怎么参加国际象棋社|what we need for the field trip校外活动需要带什么
raise your hand before you speak发言前先举手|take turns with the markers轮流用彩笔|write your name at the top在最上面写上你的名字|wait for your classmates to finish等同学们先说完
the model of the solar system那个太阳系模型|the class photo on the wall墙上的班级合影|the seedlings in the classroom教室里的小苗|the paper cranes on the windowsill窗台上的纸鹤
"""

SOURCE["garage"] = """
book a tune-up for my bike预约自行车保养|test-ride a smaller bicycle试骑一辆小一点的自行车|pick up my repaired car取回修好的车|look at the used bikes看看二手自行车
give me a written estimate给我一份书面报价|check the pressure in the tires检查一下胎压|show me the damaged part让我看看损坏的零件|adjust the saddle height调一下车座高度
compare the two helmets比较一下这两顶头盔|look through the service records翻一下保养记录|choose a bell for the bike给自行车挑个铃铛|measure the space in the trunk量一下后备箱的空间
sort the socket wrenches整理套筒扳手|label the spare parts给备用零件贴标签|clean the workbench清理工作台|record the mileage登记里程数
the bike chain has come off自行车链条掉了|the rear tire is flat后轮没气了|the trunk won't open后备箱打不开|the front light keeps cutting out前灯时亮时灭
the small tire pump小打气筒|the spare car key备用车钥匙|the bicycle lock自行车锁|the repair receipt维修收据
by the bike racks自行车架旁边|near the service desk维修接待台附近|outside the showroom展示厅外面|at the customer entrance顾客入口处
how long the repair will take维修要花多久|which parts are under warranty哪些零件还在保修期内|whether labor is included报价包不包含工时费|where to park my bike自行车可以停在哪里
stay behind the yellow line待在黄线后面|leave the tools on the bench把工具留在工作台上|ask before you touch a bike碰自行车前先问一声|fasten your helmet strap扣好头盔带
the old racing bike那辆老式公路赛车|the cutaway engine model那个发动机剖面模型|the row of shiny hubcaps那排亮闪闪的轮毂盖|the wheels on the yellow van黄色面包车的车轮
"""

SOURCE["bank"] = """
open a savings account开个储蓄账户|deposit this check把这张支票存进账户|order a replacement card申请补办银行卡|exchange some coins for bills把硬币换成纸币
print a recent statement打印一份近期对账单|explain the monthly fee解释一下月费|give me smaller bills给我换成小面额纸币|check the date on the receipt核对收据上的日期
count the coins in the jar数数罐子里的硬币|set a savings goal定个存钱目标|work out a budget for the trip算算旅行预算|compare the account options比较一下不同账户
refill the brochure racks补充架子上的宣传册|check the coin counter检查点币机|organize the deposit slips整理存款单|replace the pen at the counter换掉柜台上的笔
the machine is out of paper机器没纸了|my card is stuck in the machine我的卡被机器卡住了|the amount on the slip is wrong单据上的金额不对|the ticket dispenser isn't working取号机坏了
the bank envelope银行信封|the signed deposit slip签好字的存款单|the little coin purse那个小零钱包|the savings booklet储蓄存折
beside the bank entrance银行入口旁|near the brochure stand宣传册架附近|by the lobby seats大厅座位旁|outside the meeting room会客室外面
when the branch closes这家分行几点关门|which counter handles deposits哪个柜台办理存款|whether I need an appointment我需不需要预约|how to request a paper statement怎么申请纸质对账单
keep your coins in the pouch把硬币放在小袋里|wait behind the floor marker在地面标线后面等|check the number on our slip看看单子上的号码|put your piggy bank back in your bag把存钱罐放回包里
the old coins in the display case展柜里的老硬币|the clock above the tellers柜员上方的钟|the stone lions outside the bank银行外的石狮子|the model of the first branch第一家分行的模型
"""

SOURCE["library"] = """
renew these books online在线续借这几本书|apply for a library card申请借书证|reserve the study room预约自习室|borrow an audiobook借一本有声书
look up this author查一下这位作者|put this novel on hold帮忙预留这本小说|show me the large-print section指一下大字版图书区|scan my library card扫一下我的借书证
read the next chapter aloud朗读下一章|choose a story for bedtime选个睡前故事|find a book about the moon找本关于月亮的书|look for a quiet table找张安静的桌子
shelve the returned books把归还的书放回书架|set up the story circle布置故事会场地|sort the magazines by date把杂志按日期排好|empty the book drop清空还书箱
two pages are stuck together有两页粘在一起了|the book cover is torn这本书的封面破了|the catalog screen is blank检索屏幕一片空白|the due date is wrong还书日期不对
the bookmark with a fox on it那张印着狐狸的书签|the atlas of the world那本世界地图册|the stack of comics那摞漫画书|the canvas book bag那个帆布书袋
by the library steps图书馆台阶旁|outside the reading room阅览室外面|near the book return desk还书台附近|beneath the big oak tree大橡树下
how many books I can borrow我能借几本书|when story time starts故事会什么时候开始|where the poetry books are诗集放在哪里|whether this title is available这本书现在能不能借
turn the pages gently轻轻翻页|use a bookmark instead of folding the page用书签代替折书角|whisper in the reading room在阅览室里轻声说话|keep your drink in your bag把饮料收在包里
the pop-up castle书里弹出来的立体城堡|the paintings in the stairwell楼梯间里的画|the wooden reading nook那个木制阅读角|the map inside the cover封面内侧的地图
"""
SOURCE["florist"] = """
order a bouquet for my sister给姐姐订束花|pick out a few sunflowers挑几枝向日葵|bring my own vase自带花瓶|arrange a flower delivery安排送花上门
trim the stems a little把花茎剪短一点|tie a blue ribbon around the bouquet给花束系条蓝丝带|add a handwritten note附上一张手写卡片|wrap the flowers in brown paper用牛皮纸把花包起来
choose flowers for the dinner table给餐桌选点花|make a little wreath做个小花环|pair pink flowers with white ones用白花搭配粉色的花|pick a plant for the windowsill给窗台挑盆植物
change the water in the buckets给花桶换水|remove the wilted leaves摘掉枯萎的叶子|prepare the delivery cards准备送花卡片|sort the ribbons by color按颜色整理丝带
one of the stems is bent有一根花茎弯折了|the vase has a crack花瓶有条裂缝|the address on the card is incomplete卡片上的地址没写全|these buds are starting to droop这些花苞开始蔫了
the roll of green ribbon那卷绿色丝带|the small watering can那把小浇水壶|the packet of daisy seeds那包雏菊种子|the card for Grandma给奶奶的卡片
beside the flower cart花车旁边|near the potted herbs盆栽香草附近|outside the flower shop花店外面|by the rose display玫瑰花展架旁
which flowers are in season哪些花现在正当季|how often to change the water多久换一次水|whether you deliver on Sundays你们周日送不送花|how tall this plant will grow这株植物能长多高
hold the bouquet upright把花束竖着拿稳|leave the petals on the flowers别把花瓣摘下来|ask before you smell a flower闻花之前先问一下|carry the little pot with both hands双手端着小花盆
the spiral of red roses螺旋形排列的红玫瑰|the butterfly on the lavender薰衣草上的蝴蝶|the glass terrarium那个玻璃微景观瓶|the row of tiny cacti那排迷你仙人掌
"""

SOURCE["diner"] = """
order the soup of the day点一份今日例汤|get a table by the window要个靠窗的位子|swap the fries for a salad把薯条换成沙拉|pay with a gift card用礼品卡结账
bring another fork再拿把叉子过来|serve the dressing on the side把沙拉酱分开放|split the bill evenly把账单平分|pack up the leftovers打包剩下的菜
share a plate of dumplings分一盘饺子吃|try the house special尝尝招牌菜|order something to take home点些外带的菜|look at the dessert menu看看甜品单
polish the silverware擦亮餐具|refill the salt shakers把盐瓶添满|clear the table by the door收拾门边那张桌子|set up the lunch buffet摆好自助午餐
the soup is cold汤凉了|this isn't the sandwich I ordered这不是我点的三明治|one of the chairs is wobbly有把椅子不稳|the bill includes an extra drink账单上多算了一杯饮料
the paper menu那张纸质菜单|the takeout box外卖餐盒|the little bottle of hot sauce那小瓶辣酱|the packet of napkins那包餐巾纸
outside the diner餐馆外面|near the red booths红色卡座附近|by the host stand迎宾台旁边|under the neon sign霓虹招牌下
what comes with the fish鱼配什么菜|whether the sauce is spicy酱汁辣不辣|how long a table for four will take四人桌要等多久|when the kitchen closes厨房几点停止出餐
spread your napkin on your lap把餐巾铺在腿上|chew before you swallow咽下去之前先嚼一嚼|keep your elbows off the table别把手肘放在餐桌上|say thank you to the server向服务员道谢
the jukebox in the corner角落里的点唱机|the pancakes shaped like stars星星形状的薄饼|the photo of the first owner第一任店主的照片|the parade of toy cars on the shelf架子上排成一队的玩具车
"""

SOURCE["post"] = """
send this parcel by air把这个包裹寄空运|buy a sheet of stamps买一整版邮票|pick up a registered letter领取一封挂号信|rent a post office box租个邮政信箱
weigh this padded envelope称一下这个气泡信封|mark the package as fragile给包裹贴上易碎标签|check the postal code核对一下邮政编码|give me a tracking number给我一个快递单号
write a postcard to Grandpa给爷爷写张明信片|choose a stamp for the letter给信选张邮票|pack the gift in a small box用小盒子装好礼物|check the return address核对寄件人地址
sort the mail by route按线路分拣邮件|print the shipping labels打印快递面单|collect the outgoing letters收齐要寄出的信件|seal the last sack of mail封好最后一袋邮件
the corner of the box is crushed箱子的一角被压扁了|the label is peeling off标签快掉了|the stamp is missing邮票不见了|the street name is hard to read街道名称看不清
the roll of packing tape那卷封箱胶带|the envelope with the gold seal那个带金色封口贴的信封|the customs form报关单|the bundle of postcards那叠明信片
near the red mailbox红色邮筒附近|by the parcel lockers快递柜旁|outside the post office邮局外面|beside the stamp machine邮票售卖机旁边
when the mail is collected什么时候收信|which service includes tracking哪种寄送方式可以查物流|how much postage I need我需要贴多少钱的邮票|where to sign the delivery slip应该在签收单哪里签字
write the address clearly把地址写清楚|put the stamp in the top right corner把邮票贴在右上角|keep the letter flat把信放平|wait until the glue dries等胶水干了
the bird on the new stamp新邮票上的鸟|the vintage mail truck那辆老式邮车|the globe behind the counter柜台后面的地球仪|the collection of holiday postcards那组节日明信片
"""

SOURCE["museum"] = """
join the guided tour参加导览团|rent an audio guide租个语音导览器|visit the temporary exhibition参观临时展览|buy a family pass买张家庭通票
point out the nearest elevator指一下最近的电梯|explain the symbols on this map讲讲这张地图上的符号|show me the accessible route指一下无障碍路线|repeat the name of the artist再说一遍艺术家的名字
follow the dinosaur trail沿着恐龙路线参观|compare the two portraits对比这两幅肖像画|visit the sculpture garden逛逛雕塑花园|find the oldest object on display找找最古老的展品
dust the display cases给展柜除尘|test the headsets测试耳机|lay out the exhibition guides摆好展览手册|check the tour bookings核对导览预约
the audio guide has stopped语音导览器没声音了|the label is upside down展签贴反了|the gallery is closed for repairs展厅正在闭馆维修|the screen is showing the wrong language屏幕上的语言不对
the museum map博物馆地图|the ticket stub票根|the exhibition catalog展览图录|the pair of rental headphones那副租来的耳机
beneath the museum banner博物馆横幅下|at the gallery entrance展厅入口处|near the marble staircase大理石楼梯附近|outside the museum shop博物馆礼品店外面
who painted this portrait这幅肖像画是谁画的|when the next tour leaves下一批导览几点出发|which floor has the fossils化石在哪一层|whether we can take photos here这里能不能拍照
stay on this side of the rope待在绳子这边|keep your hands away from the exhibits别用手碰展品|listen until the guide finishes把讲解员的话听完|walk slowly through the gallery慢慢走过展厅
the giant dinosaur skeleton那具巨大的恐龙骨架|the portrait in the gold frame金色画框里的肖像画|the ancient clay pot那个古老的陶罐|the stained glass ceiling彩绘玻璃天花板
"""

SOURCE["station"] = """
buy a round-trip ticket买张往返票|change to an earlier train改乘早一点的火车|reserve a seat by the aisle预订一个靠过道的座位|top up my travel card给我的交通卡充值
show me where to change trains指一下在哪里换乘|check the departure time核对发车时间|print a copy of my ticket打印一张我的车票|help us find seats together帮我们找挨着的座位
study the transit map研究一下公交线路图|pick a route with fewer stops选条停站少的路线|check the platform number核对站台号|buy snacks for the ride买点路上吃的东西
update the departure board更新发车信息牌|inspect the ticket machines检查售票机|check the lost property log核对失物登记簿|announce the next departure广播下一班车的发车信息
our train has been delayed我们的火车晚点了|the ticket machine won't take coins售票机不收硬币|the platform has changed站台换了|the escalator has stopped自动扶梯停了
the train timetable列车时刻表|the return ticket回程车票|the folding umbrella那把折叠伞|the small backpack with a patch那个带布贴的小背包
under the station clock车站大钟下|next to the ticket windows售票窗口旁边|inside the waiting hall候车大厅里|by the north exit北出口旁
where to catch the airport bus在哪里坐机场大巴|how often the trains run火车多久一班|which line goes downtown哪条线去市中心|whether I need to transfer我需不需要换乘
keep your ticket handy把车票放在好拿的地方|stand back from the platform edge离站台边缘远一点|let people get off first让别人先下车|hold my hand in the crowd人多时牵好我的手
the steam engine outside the station车站外的蒸汽机车|the tracks curving around the hill绕山弯曲的铁轨|the big map on the wall墙上那张大地图|the bright blue express train那列亮蓝色特快列车
"""
SOURCE["beach"] = """
rent a beach umbrella租把沙滩伞|book a beginner's surf lesson预约冲浪入门课|borrow a beach towel借条沙滩浴巾|try a paddleboard试试桨板
set up a chair in the shade在阴凉处摆把椅子|check the rental time核对租用时长|show us the swimming area给我们指一下游泳区|explain the flag colors讲讲旗子颜色的含义
build a castle in the sand堆个沙堡|look for shells along the shore沿着海岸找贝壳|watch the waves roll in看海浪一波波涌来|draw a giant star in the sand在沙地上画颗大星星
put up the shade tents搭好遮阳帐篷|collect the empty bottles捡起空瓶子|rinse the rental boards冲洗出租的冲浪板|count the life jackets清点救生衣
the tide is coming in潮水涨上来了|the umbrella pole is bent遮阳伞杆弯了|the shower by the beach is broken海滩边的淋浴器坏了|the wind has torn our kite风把我们的风筝吹破了
the bottle of sunscreen那瓶防晒霜|the yellow sand bucket那个黄色沙桶|the pair of swim goggles那副泳镜|the striped beach towel那条条纹沙滩浴巾
near the lifeguard tower救生塔附近|by the beach showers海滩淋浴区旁|beside the ice cream stand冰淇淋摊旁边|under the palm trees棕榈树下
when the tide goes out什么时候退潮|where to rent a beach chair在哪儿租沙滩椅|how far the boardwalk goes木栈道通到多远|which beach has the calmest water哪片海滩的水最平静
stay next to me by the water在水边紧跟我|shake the sand off your feet抖掉脚上的沙子|put your sun hat back on把遮阳帽戴好|take your toys off the beach把玩具带离沙滩
the tiny crab in the tide pool潮池里的小螃蟹|the sailboat on the horizon海天交接处的帆船|the sandcastle with a moat那座带护城河的沙堡|the pattern the waves left behind海浪留下的纹路
"""

SOURCE["forest"] = """
reserve a campsite预订营位|pick up a trail guide领本徒步指南|borrow a pair of binoculars借个双筒望远镜|join a ranger walk参加护林员带队的徒步活动
mark the trailhead on our map在我们的地图上标出步道起点|help me pitch this tent帮我搭起这顶帐篷|recommend a short hike推荐一条短途徒步路线|check our campsite number核对我们的营位号
look for animal tracks找动物的足迹|listen for woodpeckers听听有没有啄木鸟的声音|follow the trail to the waterfall沿着步道去瀑布|write in our nature journal写写我们的自然观察日记
check the trail markers检查步道标记|sweep out the cabin打扫小木屋|pick up litter along the path捡起小路边的垃圾|restock the firewood shed给柴棚补充木柴
a branch is blocking the path一根树枝挡住了路|the tent zipper is stuck帐篷拉链卡住了|our flashlight has gone out我们的手电筒不亮了|the trail sign has fallen over步道指示牌倒了
the folded trail map那张折好的步道图|the green sleeping bag那个绿色睡袋|the lantern for our tent我们帐篷用的营灯|the compass with a strap那个带挂绳的指南针
beside the ranger station护林站旁边|near the wooden footbridge木制人行桥附近|at the campsite entrance营地入口处|by the picnic shelter野餐棚旁
which trail leads to the lake哪条步道通到湖边|how far we are from camp我们离营地还有多远|whether the footbridge is open人行桥能不能通行|where to fill our water bottles在哪儿能给水壶灌水
stay on the marked trail沿着有标记的步道走|leave the mushrooms alone别碰蘑菇|zip up your sleeping bag拉好睡袋拉链|tell me when you need a rest累了想休息就告诉我
the owl in the pine tree松树上的猫头鹰|the moss on the fallen log倒木上的青苔|the deer across the stream溪流对岸的鹿|the stars above our tent帐篷上方的星星
"""

SOURCE["airport"] = """
check in for my flight办理值机手续|request a window seat申请靠窗的座位|drop off my checked bag办理行李托运|change my flight to tomorrow把航班改到明天
print my boarding pass打印我的登机牌|weigh my carry-on称一下我的随身行李|confirm my seat number确认我的座位号|show me the way to baggage claim指一下去行李提取处的路
watch the planes take off看飞机起飞|find our boarding gate找到我们的登机口|check our connecting flight查一下我们的转机航班|charge our phones before boarding登机前给手机充电
prepare the boarding area整理登机区|check the passenger list核对乘客名单|announce the gate change广播登机口变更通知|line up the luggage carts把行李推车排好
my suitcase hasn't arrived我的行李箱还没到|the gate number is missing登机口号码没显示|our flight has been canceled我们的航班取消了|my boarding pass won't scan我的登机牌扫不出来
the passport holder护照夹|the neck pillow颈枕|the clear bag of toiletries装洗漱用品的透明袋|the printed itinerary那份打印的行程单
by the arrivals board到达航班信息屏旁|outside the baggage claim area行李提取区外面|near the airport shuttle stop机场接驳车站附近|under the sign for departures出发指示牌下
when boarding begins什么时候开始登机|which carousel our bags will be on我们的行李在哪个转盘取|how to get to the other terminal怎么去另一个航站楼|whether our seats are together我们的座位是不是挨着的
keep your boarding pass with you随身带好登机牌|wait until our group is called等叫到我们这一组|keep your bag out of the aisle别把包放在过道上|put your tablet in your backpack把平板电脑放进背包里
the plane with a painted tail那架有彩绘尾翼的飞机|the lights along the runway跑道两侧的灯光|the airport control tower机场塔台|the little truck pulling the plane那辆牵引飞机的小车
"""

SOURCE["zoo"] = """
buy a yearly zoo pass买张动物园年卡|book a keeper talk预约饲养员讲解|rent a stroller for the day租一天婴儿车|sign up for a wildlife workshop报名参加野生动物课堂
circle the giraffe enclosure on this map在这张地图上圈出长颈鹿馆|point out the nearest rest area指一下最近的休息区|show us the feeding schedule给我们看看喂食时间表|tell us about the new cub介绍一下新来的幼崽
count the penguins in the pool数数水池里的企鹅|watch the otters play看水獭玩耍|visit the reptile house逛逛爬行动物馆|find out where the lemurs live找找狐猴住在哪里
prepare the feeding charts准备喂食记录表|clean the viewing windows擦干净观景窗|sort the animal fact cards整理动物知识卡片|update the keeper's log更新饲养日志
the viewing window is foggy观景窗起雾了|the path to the elephants is closed去大象馆的路封了|our stroller has a loose wheel我们的婴儿车有个轮子松了|the panda talk has been moved熊猫讲解换地方了
the animal sticker sheet那张动物贴纸|the zoo guidebook那本动物园指南|the toy giraffe那只玩具长颈鹿|the camera with the long lens那台长镜头相机
by the zoo fountain动物园喷泉旁|outside the penguin house企鹅馆外面|near the panda gift shop熊猫礼品店附近|at the entrance to the aviary鸟舍入口处
when the seals are fed海豹什么时候吃东西|which animals are active at night哪些动物在夜间活动|how old the baby elephant is小象多大了|where to catch the zoo shuttle在哪里坐动物园接驳车
keep your hands inside the railing把手留在栏杆这边|watch without tapping on the glass安静地看不要敲玻璃|leave the feeding to the keepers把喂食的事交给饲养员|make room for smaller children给个子小的孩子让点位置
the stripes on the zebra斑马身上的条纹|the flamingo standing on one leg那只单脚站立的火烈鸟|the sleeping red panda睡着的小熊猫|the baby monkey holding on to its mother紧紧抱着妈妈的小猴子
"""

SOURCE["park"] = """
buy an all-day ride pass买张游乐设施全天通票|exchange these tokens for a prize用这些代币换奖品|reserve a spot at the magic show预约魔术表演的座位|rent a locker for the afternoon租用一下午储物柜
check my ride ticket检查我的游乐券|show us where the line ends指一下队尾在哪里|explain how the wristbands work讲讲这些手环怎么用|help us find the photo booth帮我们找一下拍照亭
ride the Ferris wheel坐摩天轮|watch the afternoon parade看下午的巡游|try the bumper cars玩碰碰车|choose a horse on the carousel在旋转木马上挑一匹马
sort the prize tickets整理兑奖券|check the ride schedule核对游乐设施开放时间|restock the game booths给游戏摊位补货|sweep the parade route清扫巡游路线
the ride is closed for maintenance这个项目正在停运检修|my wristband has come loose我的手环松了|the prize machine is jammed兑奖机卡住了|the parade has been postponed巡游推迟了
the roll of ride tickets那卷游乐券|the stuffed rabbit那只毛绒兔子|the souvenir cup纪念杯|the bag of game tokens那袋游戏代币
under the roller coaster sign过山车标牌下|outside the fun house趣味屋外面|near the balloon stand气球摊附近|by the carousel exit旋转木马出口旁
how tall you have to be to ride要多高才能玩这个项目|when the fireworks start烟花表演几点开始|which rides are open in the rain下雨时哪些项目开放|where to pick up the ride photos在哪里取游乐照片
stay with our group跟紧我们这一组|wait for the ride to stop等游乐设施停稳|hold on to your wristband保管好手环|put your hat in my bag把帽子放到我的包里
the lights on the Ferris wheel摩天轮上的灯光|the dragon at the head of the parade巡游队伍最前面的龙|the roller coaster loop过山车的环形轨道|the painted horses on the carousel旋转木马上的彩绘小马
"""
SOURCE["hospital"] = """
visit a family member探望家人|get a visitor pass办一张探视证|request a private room申请单人病房|arrange an interpreter预约口译服务
show me the way to the ward给我指一下去病房的路|contact the nurse at the desk联系护士站的护士|spell the doctor's name拼一下医生的名字|explain the visiting rules讲讲探视规定
write a get-well card写张祝早日康复的卡片|find a quiet spot to wait找个安静的地方等|walk around the hospital garden去医院花园走一走|check the visiting hours核对探视时间
check the visitor log查看探视登记簿|restock the linen cart给布草车补充床单|update the ward directory更新病区指引牌|prepare the family waiting area整理家属等候区
the elevator is out of service电梯停用了|the room number has changed病房号换了|the visitor badge is damaged探视证破了|the hallway sign is hard to read走廊的指示牌看不清
the bag of clean clothes那袋干净衣服|the visitor badge那张探视证|the folder of admission papers装入院材料的文件夹|the card we made for Grandpa我们给爷爷做的卡片
by the hospital information desk医院咨询台旁|outside the family lounge家属休息室外面|near the garden entrance花园入口附近|across from the hospital gift shop医院礼品店对面
where visitors should check in探视人员在哪里登记|which elevator goes to the ward哪部电梯能到病区|when visiting hours end探视时间几点结束|how to reach the interpreter怎么联系口译员
keep your voice down in the ward在病区里小声说话|leave the buttons alone别碰那些按钮|wait outside until we're invited in在外面等人请我们进去|give people room to pass给过路的人让出位置
the flowers in the hospital garden医院花园里的花|the paper stars above the play area游戏区上方的纸星星|the waterfall in the courtyard庭院里的小瀑布|the mosaic beside the elevators电梯旁的马赛克拼画
"""

SOURCE["university"] = """
attend a sample lecture试听一节课|register for an evening class报名上夜课|tour the student residence参观学生宿舍|meet an academic adviser见一见学业导师
explain the course requirements介绍一下课程要求|check my enrollment status查一下我的注册状态|send me the reading list把阅读清单发给我|point me toward the lecture hall给我指一下去阶梯教室的路
explore the campus逛逛校园|practice our presentation排练一下我们的演讲|look through the course catalog翻看课程目录|compare our lecture notes对比一下我们的课堂笔记
post the seminar schedule张贴研讨会日程|prepare the lab handouts准备实验课讲义|set up the lecture projector架好教室里的投影仪|answer questions at the welcome desk在迎新台解答问题
my classes overlap我的课撞时间了|the lecture room has changed上课的教室换了|the microphone keeps cutting out麦克风的声音断断续续|the course is already full这门课已经满员了
the campus guide校园指南|the student ID card学生证|the folder of lecture notes装着课堂笔记的文件夹|the USB drive with our slides存着我们幻灯片的优盘
by the campus clock tower校园钟楼旁|outside the science building科学楼外面|near the student center学生活动中心附近|at the edge of the main lawn校园大草坪边
when registration opens什么时候开始选课|which courses have lab sessions哪些课程有实验课|where to submit the application在哪里提交申请|how many credits this course is worth这门课有多少学分
wait until the speaker finishes等演讲者说完|ask before taking a photo拍照前先征得同意|stay with the campus guide跟着校园导游走|save your questions for the end把问题留到最后再问
the telescope in the observatory天文台里的望远镜|the ivy on the brick walls砖墙上的常春藤|the robot built by the students学生们做的机器人|the fountain outside the library图书馆外的喷泉
"""

SOURCE["farm"] = """
pick a basket of strawberries摘一篮草莓|join the morning farm tour参加上午的农场参观活动|buy eggs straight from the farm直接从农场买鸡蛋|try milking a cow体验挤牛奶
show us how to pick ripe fruit教我们怎么摘成熟的果子|weigh our basket of peaches称一下我们这篮桃子|point us toward the orchard给我们指一下去果园的路|tell us about the harvest介绍一下收成
walk through the apple orchard去苹果园走走|choose a pumpkin for the porch给门廊挑个南瓜|watch the sheepdogs at work看牧羊犬工作|collect fallen leaves for a craft捡点落叶做手工
gather eggs from the henhouse去鸡舍收鸡蛋|check the orchard fence检查果园围栏|load the hay onto the wagon把干草装上车|water the vegetable beds给菜畦浇水
the gate won't latch大门扣不上了|the hose has sprung a leak水管漏了|the wheelbarrow has a flat tire手推车的轮胎没气了|some apples are bruised有些苹果磕伤了
the basket for berries装浆果的篮子|the pair of gardening gloves那副园艺手套|the carton of fresh eggs那盒新鲜鸡蛋|the straw hat with a wide brim那顶宽檐草帽
by the barn doors谷仓门旁|near the farm stand农产品摊位附近|at the entrance to the corn maze玉米迷宫入口处|under the old apple tree老苹果树下
which fruit is ready to pick哪些水果可以摘了|when the tractor ride starts拖拉机观光车几点出发|where to wash the vegetables在哪里洗蔬菜|how much a basket of berries costs一篮浆果多少钱
walk between the rows of plants沿着两行作物中间走|leave the animals' food alone别碰动物的饲料|ask the farmer before picking fruit摘水果前先问农场主|wash the dirt off your boots洗掉靴子上的泥
the scarecrow in the cornfield玉米地里的稻草人|the newborn lamb那只刚出生的小羊羔|the sunflowers beside the barn谷仓旁的向日葵|the green tractor on the hill山坡上的绿色拖拉机
"""

SOURCE["mall"] = """
try on this jacket试穿这件夹克|exchange these shoes for a bigger size给这双鞋换大一码|use my reward points使用我的积分|pick up an online order取一下网上订的货
check the stockroom for another size去库房找找其他尺码|remove the security tag取下防盗扣|print a gift receipt打印礼品小票|wrap this as a gift把这件东西包装成礼物
look for a present for Mom给妈妈挑份礼物|try the new food court去新开的美食广场尝尝|compare prices at the other store去另一家店比比价|visit the rooftop garden逛逛屋顶花园
dress the window mannequins给橱窗模特换衣服|fold the shirts on display叠好展台上的衬衫|update the sale signs更新促销标牌|put the shoes back in pairs把鞋子成双摆回去
the zipper on this jacket is broken这件夹克的拉链坏了|the discount hasn't been applied折扣没算进去|these shoes are different sizes这双鞋的两只尺码不同|the fitting rooms are all occupied试衣间都有人了
the store directory商场导购手册|the gift card礼品卡|the bag from the shoe store鞋店的购物袋|the receipt for the jacket那张夹克的购物小票
by the mall fountain商场喷泉边|outside the toy store玩具店外面|near the cinema entrance电影院入口附近|under the glass roof玻璃屋顶下
where the fitting rooms are试衣间在哪里|when the shops close各家店几点关门|whether this color comes in my size这个颜色有没有我的尺码|how long I have to return this这件商品能在多久内退货
keep the receipt in the bag把小票收在袋子里|put the toy back on the shelf把玩具放回货架上|tell me before you leave the store离开商店前先告诉我|choose something within our budget选个不超出预算的东西
the moving display in the window橱窗里会动的摆设|the huge clock in the atrium中庭那座大钟|the mural above the food court美食广场上方的壁画|the tower of gift boxes那座礼盒塔
"""

SOURCE["abroad"] = """
get a map in English领一张英文地图|book a boat tour of the harbor预订港口游船之旅|buy a ticket to the aquarium买张水族馆门票|join the coral reef tour参加珊瑚礁导览
translate this sign翻译一下这块标牌|mark the ferry terminal on the map在地图上标出渡轮码头|recommend a local seafood dish推荐一道本地海鲜菜|show us the way to the shark tunnel指一下去鲨鱼隧道的路
explore the old harbor逛逛老港口|visit the jellyfish gallery参观水母馆|watch the divers feed the fish看潜水员喂鱼|try a few words in the local language试着说几句当地话
check the aquarium tickets查验水族馆门票|translate the visitor guide翻译游客指南|update the ferry timetable更新渡轮时刻表|prepare the underwater cameras准备水下相机
the last ferry has left末班渡轮已经开走了|my phone has no signal我的手机没信号|the audio guide is in another language语音导览器用的是另一种语言|the aquarium tunnel is closed水族馆隧道关闭了
the bilingual travel guide那本双语旅行指南|the ferry ticket船票|the little phrase book那本袖珍会话手册|the souvenir from the aquarium水族馆的纪念品
beside the harbor clock港口的钟旁边|outside the aquarium水族馆外面|by the ferry ticket office渡轮售票处旁边|near the statue of the sailor水手雕像附近
which ferry goes back to the city哪班渡轮回市区|when the aquarium opens水族馆几点开门|whether the tour is in English导览是不是用英语讲解|where to buy a local travel pass在哪里能买到当地的交通通票
say hello in the local language用当地话打招呼|keep the camera strap around your wrist把相机带套在手腕上|look for the blue fish找找那条蓝色的鱼|wait for the others at the exit在出口等其他人
the rays gliding above us从头顶滑过的鳐鱼|the tiny seahorse那只小海马|the lighthouse across the harbor港口对面的灯塔|the glowing jellyfish那些发光的水母
"""

# Place-specific lead-ins. Present each during one of the five visits to a
# concrete phrase. The allowed indices keep the new prompt and the reply's
# speech act aligned (e.g. a meeting request cannot introduce a lost bag).
LOCAL_CUES = {
    "cafe": """
Welcome to Maple Café. What can I get started for you?|欢迎光临枫叶咖啡馆，您想来点什么？
Can I do anything before I finish your order?|出餐前还有什么需要我做的吗？
How shall we spend our coffee break?|茶歇时间，我们做点什么好？
The morning rush is coming. What's on your list?|早高峰快到了，你还有什么要做？
Something wrong at the coffee counter?|咖啡柜台这边出什么问题了？
Are we missing any coffee or tea supplies?|咖啡或茶饮用品是不是少了什么？
I'm on my way to the café. Where can I find you?|我在去咖啡馆的路上，到哪儿找你？
Any questions about what we serve here?|对我们的餐饮有什么想了解的？
Dad, what should I remember when I have my drink?|爸爸，喝东西时我要注意什么？
Did anything in the café catch your eye?|咖啡馆里有什么让你眼前一亮的吗？
""",
    "home": """
You've got the afternoon off. Any plans for the apartment?|下午休息，打算在公寓里做什么？
Anything I can help with around the house?|家里有什么要我帮忙的吗？
What can we do at home on a rainy day?|下雨天待在家里，我们可以做什么？
Which chores are you taking care of today?|今天你负责哪些家务？
What's gone wrong in the apartment?|公寓里出了什么问题？
Are you looking for something in the house?|你在家里找什么东西吗？
I'm almost home. Where should I meet you?|我快到家了，在哪儿碰头？
What would you like to know about the apartment?|关于公寓你想了解什么？
Dad, how can I help keep our home tidy?|爸爸，我能做什么让家里整洁些？
What stood out on your first visit to our home?|第一次来我们家，什么让你印象最深？
""",
    "market": """
Welcome to Fresh Market. How can I help?|欢迎光临生鲜超市，有什么需要吗？
Is there anything I can do for you before checkout?|结账前需要我帮什么忙吗？
What's next on our shopping trip?|接下来咱们逛超市做什么？
What are you working on at the market today?|今天你在超市忙什么？
Did you spot a problem with the groceries?|买菜时发现什么问题了吗？
Have we got all we need for shopping?|购物单上的东西都齐了吗？
I'm at the supermarket now. Where should I go?|我到超市了，去哪里找你？
What do you need to know before you shop?|购物前想先了解什么？
Dad, what's our supermarket rule again?|爸爸，逛超市时咱们的规矩是什么来着？
Was there anything special on display at the market?|超市里摆了什么特别的东西吗？
""",
    "inn": """
Welcome to Harbor Inn. What can we arrange for you?|欢迎来到港湾旅舍，需要什么安排？
Can I help make your stay more comfortable?|有什么需要能让您住得更舒心？
What could we do now that we're at the inn?|到旅舍了，咱们能做点什么？
What's your first job on the morning shift at the inn?|旅舍早班第一件事是什么？
Is there a problem with your stay?|入住遇到什么问题了吗？
Have we packed everything from the room?|房间里的东西都收好了吗？
I'm checking in at the inn. Where shall I meet you?|我正在旅舍办入住，咱们在哪里碰头？
What would you like to know about your stay?|关于入住您想了解什么？
Dad, what do I have to remember at the inn?|爸爸，住旅舍有什么要记住的？
What do you remember about Harbor Inn?|你记得港湾旅舍里的什么？
""",
    "bakery": """
What can we do for you at Honey Bakery today?|今天来蜂蜜面包房需要什么？
Do you have any special requests for the baker?|有什么要特别交代面包师的吗？
What could we do while we're at the bakery?|咱们在面包店能做点什么？
What's next for you in the bakery kitchen?|接下来你在烘焙间要做什么？
Is something wrong with the baking or the orders?|烘焙或订单出了什么问题吗？
Are all the baking supplies here?|烘焙用品都在这儿了吗？
I'm coming to pick up the cake. Where should I meet you?|我来取蛋糕了，去哪里找你？
Do you have a question for our baker?|你有什么想问面包师的吗？
Dad, what do I need to do at the bakery?|爸爸，我在面包店要做什么？
Which part of our bakery display did you like?|我们面包店的陈列里你喜欢什么？
""",
    "clinic": """
You're at the clinic desk. How can I help?|这里是诊所前台，有什么可以帮您？
Do you need help with your visit?|就诊时您需要什么帮助吗？
We've got time before the doctor sees us. Any ideas?|看医生前还有时间，咱们做点什么？
What are you doing to get the clinic ready?|为了诊所开门，你在准备什么？
Was there a problem checking in at the clinic?|诊所签到时出了问题吗？
Is something missing from your clinic bag?|你带来诊所的包里少了东西吗？
I'm at the clinic now. Where will I find you?|我现在到诊所了，到哪里找你？
What do you need to know about your visit?|关于这次就诊您有什么想了解的？
Dad, what should I do while we wait for the doctor?|爸爸，等医生的时候我该怎么做？
What did you notice in the waiting area?|你在等候区注意到了什么？
""",
    "school": """
Welcome to Oak School. How can I help you today?|欢迎来到橡树学校，今天有什么需要？
Is there something the school can help with?|有什么学校能帮上忙的吗？
What could we work on after school?|放学后我们可以一起做点什么？
What are you getting ready for class?|你在为上课准备什么？
Did something go wrong at school?|学校里出了什么问题吗？
Do you have everything for the school day?|今天上学的东西都带齐了吗？
I'm at the school to pick you up. Where are you?|我到学校来接你了，你在哪儿？
Any questions about school life here?|关于这里的校园生活有什么问题？
Dad, what should I remember in class?|爸爸，上课时要记住什么？
What did you notice in your classroom?|你在教室里注意到了什么？
""",
    "garage": """
You've reached the service desk. What can I do for you?|这里是车行服务台，您需要什么？
Can our mechanic do anything for you?|需要我们维修师傅做点什么吗？
What can we check together at the garage?|在车行，咱们可以一起看看什么？
What's on your list at the garage today?|今天你在车行有哪些活儿？
What seems to be wrong with the vehicle?|车子好像出了什么毛病？
Have we got all the things we need for the garage?|去车行要用的东西都齐了吗？
I'm bringing the car in. Where can I find you?|我把车开来了，在哪儿找你？
What would you like to ask our service team?|您有什么想问我们维修团队的？
Dad, what should I remember around the bikes?|爸爸，在自行车旁边要注意什么？
What did you see in the garage that stood out?|车行里有什么东西让你印象深刻？
""",
    "bank": """
Good morning. How can we help with your banking today?|早上好，今天想办什么银行业务？
Do you need me to help at the counter?|需要我在柜台帮您做什么吗？
Can we do something together to learn about money?|我们能一起做点什么学学用钱吗？
What's on your list before the bank opens?|银行开门前你有哪些准备工作？
Are you having trouble with the machines or paperwork?|机器或单据出了问题吗？
Do you have everything for your bank visit?|去银行要用的东西都带好了吗？
I'm almost at the bank. Where will you be?|我快到银行了，你会在哪儿？
Anything you need to know about this branch?|您想了解本分行的什么情况？
Dad, what should I do while we're at the bank?|爸爸，咱们在银行时我应该做什么？
Which detail at the bank did you find interesting?|银行里哪个细节让你觉得有意思？
""",
    "library": """
Welcome to the public library. What do you need today?|欢迎来公共图书馆，今天有什么需要？
Can a librarian help you with anything?|需要图书管理员帮你什么忙？
What could we do on our library visit?|这趟来图书馆咱们可以做点什么？
What can you do on your library shift?|图书馆当班时你可以做些什么？
Did you find a problem with a book or the catalog?|书或检索系统出了问题吗？
Have we got everything for the library?|去图书馆的东西都拿齐了吗？
I'll meet you at the library. Which spot is best?|我去图书馆找你，在哪儿碰头好？
What would you like to ask about the library?|关于图书馆你想问什么？
Dad, what should I remember around the books?|爸爸，读书时有什么要记住的？
Was there anything worth seeing at the library?|图书馆里有什么值得一看的吗？
""",
    "florist": """
What can we arrange for you at the flower shop?|今天来花店想要什么？
Do you have a special request for the florist?|有什么需要特别交代花艺师的吗？
What can we make or choose at the flower shop?|咱们在花店能做点什么或者选点什么？
What still needs doing at the flower shop?|花店还有哪些事要做？
What happened to the flowers or the order?|花或订单出了什么问题？
Are we missing any supplies for the flowers?|跟花有关的东西少了什么吗？
I'm picking up a bouquet. Where should we meet?|我来取花束了，咱们在哪儿碰头？
Questions about the flowers or delivery?|关于花卉或配送有什么问题吗？
Dad, what should I do around these flowers?|爸爸，在这些花旁边我该怎么做？
Which part of the flower display caught your attention?|鲜花陈列中什么吸引了你的注意？
""",
    "diner": """
Welcome to Sunset Diner. How can I help?|欢迎来到日落餐厅，需要什么服务？
Can I get you anything else for your meal?|用餐还有什么需要我帮忙的吗？
What should we try at this diner?|我们在这家餐厅试试什么好？
What are you doing to get the diner ready?|餐厅开门前你在准备什么？
Was there a problem with your meal or your table?|菜品或座位有什么问题吗？
Have we got everything we need for lunch?|午餐要用的东西齐了吗？
I'll be at the diner shortly. Where can I meet you?|我马上就到餐厅，咱们在哪儿见？
Is there anything you want to know before we eat?|吃饭前你有什么想了解的？
Dad, what's the polite thing to do at the table?|爸爸，用餐时怎样做才礼貌？
What did you like looking at in the diner?|餐厅里你喜欢看什么？
""",
    "post": """
What postal service do you need today?|您今天想办什么邮政业务？
Can I help you get that parcel ready?|需要我帮您准备包裹吗？
What shall we do before we mail this?|把东西寄出去之前咱们要做什么？
What are you doing on today's mail shift?|今天在邮局当班要做什么？
What's the problem with the mail?|邮件出了什么问题？
Are any mailing supplies missing?|寄东西还缺什么吗？
I'm coming to the post office. Where should we meet?|我正赶去邮局，在哪儿见面？
Anything you want to ask about sending mail?|寄邮件的事您有什么要问吗？
Dad, what should I do with this letter?|爸爸，这封信我应该怎么弄？
What caught your attention at the post office?|邮局有什么吸引了你的注意？
""",
    "museum": """
Welcome to our museum. How can we help you explore?|欢迎来到博物馆，想怎么参观？
Is there anything our guide can do for you?|需要我们导览员帮您做什么吗？
What would be fun to see at the museum?|博物馆里看什么有意思？
What needs doing before visitors arrive?|参观者来之前要做哪些事？
What went wrong on your museum visit?|参观博物馆时出了什么问题？
Do you have all your things for the exhibition?|看展要带的东西都拿齐了吗？
I'm heading to the museum. Where should I wait?|我正去博物馆，该在哪儿等？
Any questions before your museum tour?|开始参观博物馆之前有什么问题？
Dad, how should I behave in the gallery?|爸爸，在展厅里我该注意什么？
Which part of the museum was most memorable?|博物馆的什么让你最难忘？
""",
    "station": """
How can we help you with your journey today?|今天出行需要哪方面的帮助？
Can I help you get ready for your train?|乘车前有什么需要我帮忙的？
What can we do while we wait for our train?|等火车的时候咱们能做点什么？
What's your next job at the station?|你在车站的下一项工作是什么？
Are you having trouble at the station?|你在车站遇到麻烦了吗？
Do you have everything for the train ride?|坐火车的东西都拿齐了吗？
I'm nearly at the station. Where should we meet?|我快到站了，咱们在哪儿碰头？
Do you need any travel information?|您需要了解什么出行信息？
Dad, what should I keep in mind at the station?|爸爸，在车站该注意什么？
What did you notice on our visit to the station?|咱们去车站时你注意到了什么？
""",
    "beach": """
Welcome to the beach rental hut. What can we arrange?|欢迎来到海滩租赁屋，需要什么服务？
Do you need a hand here on the beach?|在海滩这边有什么需要帮忙的吗？
What should we do down by the water?|咱们在水边玩什么好？
What do you need to do on beach duty?|海滩值班时你要做什么？
Is there a problem down at the beach?|海滩那边出了什么问题吗？
Did we pack everything for the beach?|去海边要带的东西都装好了吗？
I'll meet you on the beach. Where will you wait?|海滩上见，你会在哪儿等？
Do you need to know anything about this beach?|你想了解这片海滩的什么情况？
Dad, what should I remember at the seaside?|爸爸，在海边我该记住什么？
What caught your eye by the sea?|海边有什么吸引了你的注意？
""",
    "forest": """
Welcome to the ranger station. How can I help?|欢迎来到护林站，需要什么帮助？
Need help getting ready for camp?|准备露营需要帮忙吗？
What should we do in the woods today?|今天咱们在树林里做什么？
What's on your list around the campground?|你在营地周围要做些什么？
What happened out in the woods?|树林里出了什么事？
Is any camping gear missing?|露营装备少了什么吗？
I'm at the campground. Where should I find you?|我到营地了，去哪儿找你？
Is there anything you want to ask the ranger?|有什么想问护林员的吗？
Dad, what should I do on our camping trip?|爸爸，露营时我该怎么做？
What do you remember seeing in the forest?|你记得在森林里看到了什么？
""",
    "airport": """
Welcome to the check-in desk. How can I help?|这里是值机柜台，您需要什么服务？
Need any help before your flight?|登机前需要什么帮助吗？
What can we do before we board?|登机前咱们能做些什么？
What are you handling at the terminal today?|今天你在航站楼负责什么？
What's gone wrong with your trip?|旅途中出了什么问题？
Have we packed all our flight essentials?|坐飞机要用的东西都带齐了吗？
I'm arriving at the airport. Where can I meet you?|我快到机场了，在哪儿见你？
Any questions about getting through the airport?|关于机场里的行程有什么问题？
Dad, what do I need to remember when we fly?|爸爸，坐飞机的时候我要记住什么？
What did you like looking at from the terminal?|从航站楼望出去，你喜欢看什么？
""",
    "zoo": """
What can we help you with at the zoo office?|您来动物园服务处有什么需要？
Can I help you plan your zoo visit?|需要我帮你安排参观动物园的行程吗？
What should we see at the zoo next?|接下来咱们在动物园看什么？
Which jobs are you doing at the zoo today?|今天你在动物园做哪些工作？
Is there a problem on your zoo visit?|逛动物园遇到什么问题了吗？
Have we got all our things for the zoo?|去动物园用的东西带齐了吗？
I'm coming to the zoo. Where will you be?|我要来动物园了，你会在哪儿？
What are you curious about at the zoo?|关于动物园你对什么好奇？
Dad, how should I act around the animals?|爸爸，在动物旁边我该怎么做？
Which animals did you enjoy watching?|你喜欢观察哪些动物？
""",
    "park": """
Welcome to the amusement park. How can I help?|欢迎来到游乐园，您需要什么？
Can I help you with anything at the park?|在游乐园有什么要我帮忙的吗？
Which attraction shall we try next?|下一站咱们玩哪个项目？
What's your job before the park opens?|游乐园开门前你负责什么？
Something wrong with your visit to the park?|逛游乐园时遇到问题了吗？
Do you have everything for the rides and games?|玩游乐项目和游戏的东西都拿齐了吗？
Where in the amusement park should we meet?|咱们在游乐园的什么地方见面？
What would you like to know about our attractions?|关于我们的游乐项目，您想了解什么？
Dad, what should I keep in mind on the rides?|爸爸，玩游乐项目时我要注意什么？
What was the most colorful thing in the park?|游乐园里什么最鲜艳？
""",
    "hospital": """
Welcome to hospital reception. How may I help you?|这里是医院接待处，您需要什么帮助？
What can I help you with at the hospital?|在医院里有什么需要我帮忙的吗？
How can we pass the time before visiting hours?|探视时间还没到，咱们做点什么好？
What are you preparing for visitors to the ward?|为了病区探视，你在做什么准备？
Did something go wrong on the way to the ward?|去病区的路上出了什么问题吗？
Do we have everything for our hospital visit?|去医院探望要带的东西都齐了吗？
I'm on my way to the hospital. Where will we meet?|我在去医院的路上，咱们在哪儿碰头？
What would you like to know about visiting a patient?|关于探望病人，您有什么想了解的？
Dad, what should I remember in the hospital?|爸爸，在医院里我该记住什么？
What did you enjoy looking at in the hospital?|医院里有什么是你喜欢看的？
""",
    "university": """
Welcome to the university. What are you here to do?|欢迎来到大学，您这次想办什么事？
Can anyone in the department help you?|系里有人能帮上你的忙吗？
What should we do on campus today?|咱们今天在校园里做点什么？
What's on your list at the university?|你今天在大学里要做哪些事？
What's the problem with your class?|上课的事出了什么问题？
Have we got all our things for campus?|去校园用的东西都带了吗？
I'm coming to the university. Where can we meet?|我正去大学，在哪里见面？
What are you still wondering about the courses?|关于课程你还有什么想了解的？
Dad, what should I do on the campus tour?|爸爸，参观校园时我要注意什么？
What was the most interesting sight on campus?|校园里哪处景物最让你感兴趣？
""",
    "farm": """
Welcome to our farm. What would you like to try?|欢迎来农场，想体验什么？
Do you need help from someone on the farm?|需要农场的工作人员帮忙吗？
What could we do out here on the farm?|在农场这儿咱们能做点什么？
Which farm chores are yours today?|今天你负责哪些农活？
Is something wrong out on the farm?|农场里出了什么问题吗？
Did we bring back everything from the farm?|农场的东西我们都带回来了吗？
I'm at the farm now. Where can I meet you?|我到农场了，咱们在哪儿碰头？
Anything you'd like to ask before picking fruit?|摘水果前有什么想问的吗？
Dad, what should I remember on the farm?|爸爸，在农场我应该注意什么？
What will you remember about the farm?|农场里什么最让你难忘？
""",
    "mall": """
Welcome to our store. What are you here for?|欢迎光临，请问今天有什么需要？
Can our sales team give you a hand?|需要我们的店员帮忙吗？
What should we do while we're at the mall?|咱们在商场里做点什么好？
What's left to do on the sales floor?|卖场上还有什么事要做？
Have you run into a problem while shopping?|逛店时遇到什么问题了吗？
Do you have all our things from the mall?|我们在商场的东西都在你那儿吗？
I'm meeting you at the mall. Where will you be?|我要来商场找你，你在哪儿等？
What would you like to ask before you buy?|购买之前想问些什么？
Dad, what should I do while we're shopping?|爸爸，逛商店的时候我该怎么做？
What stood out most at the shopping mall?|商场里什么最引人注目？
""",
    "abroad": """
Welcome to the harbor information desk. How can I help?|欢迎来到海港咨询台，您需要什么？
Can our local guide do anything for you?|有什么需要当地导游帮忙的吗？
What shall we try on our trip abroad?|出国旅行咱们试试什么好？
What's on your list as a guide at the harbor?|当海港导游要做哪些工作？
Has anything gone wrong on your trip abroad?|在国外旅行遇到什么问题了吗？
Do we have everything from our day by the harbor?|在海港玩了一天，东西都带齐了吗？
I'm near the waterfront. Where can we meet?|我在海边，咱们在哪儿碰头？
Any questions about getting around the harbor area?|游览海港一带有什么想问的吗？
Dad, what should I remember on this trip abroad?|爸爸，这次出国玩我要记住什么？
What did you notice at the aquarium or the harbor?|你在海洋馆或海港注意到了什么？
""",
}
COMPATIBLE = (
    {0, 2, 3, 4, 5, 6}, {0, 2, 3, 5, 7}, {0, 1, 2, 4}, {1, 2, 3, 6},
    {0, 1, 2, 3, 5, 6, 7}, {0, 1, 4}, {0, 1, 5},
    {0, 1, 2, 3, 6}, {0, 2, 3}, {0, 4},
)


def parse_place(name, body):
    import re
    rows = body.strip().splitlines()
    if len(rows) != len(PATTERNS):
        raise ValueError(f"{name} needs {len(PATTERNS)} source rows")
    pairs = []
    for i, row in enumerate(rows):
        chunks = row.split("|")
        if len(chunks) != 4:
            raise ValueError(f"{name} row {i} needs four English/Chinese pairs")
        parsed = []
        for pair in chunks:
            match = re.fullmatch(r"([^一-鿿]+)([一-鿿]+)", pair)
            if not match:
                raise ValueError(f"{name} row {i} cannot parse {pair!r}")
            parsed.append(match.groups())
        pairs.append(parsed)
    return pairs


def generate():
    templates = [[row.split("|") for row in role.splitlines()] for role in PATTERNS]
    data = {}
    for location, (name, source) in enumerate(SOURCE.items()):
        rows = parse_place(name, source)
        local = [line.split("|") for line in LOCAL_CUES[name].strip().splitlines()]
        entries = []
        # Each set of ten exercises rotates through all ten grammatical roles.
        # Cycle all forty concrete phrases before revisiting one in a new form.
        for turn in range(5):
            for group in range(4):
                for role in range(10):
                    item = (group + role + location) % 4
                    en, zh = rows[role][item]
                    picks = [(location + role + 2*item + 3*t) % len(templates[role])
                             for t in range(5)]
                    index = picks[turn]
                    cue, context, form, translation = templates[role][index]
                    preferred = next(n for n in picks if n in COMPATIBLE[role])
                    if index == preferred:
                        cue, context = local[role]
                    if form.startswith("#") or ". #" in form or "? #" in form:
                        en = en[0].upper() + en[1:]
                    entries.append([form.replace("#", en), translation.replace("#", zh), cue, context])
        data[name] = entries
    return data


def encode(data):
    # One exercise per line makes revisions easy to review.
    groups = []
    for name, entries in data.items():
        lines = [json.dumps(entry, ensure_ascii=False) for entry in entries]
        groups.append('  "' + name + '": [\n    ' + ',\n    '.join(lines) + '\n  ]')
    return '{\n' + ',\n'.join(groups) + '\n}\n'


if __name__ == "__main__":
    payload = generate()
    out = Path(__file__).resolve().parents[1] / "data" / "expressions.json"
    out.write_text(encode(payload), encoding="utf-8")
    print(f"Generated {sum(map(len, payload.values()))} expressions across {len(payload)} places")

