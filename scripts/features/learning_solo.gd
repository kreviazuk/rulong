extends RefCounted

# Each key is the original dialogue slot. Keep the order of all six fields,
# including wrong answers taken from other slots in the same venue.
const TALKS={
 1:{
  23:["Do you mind if I practice the piano now?","你介意我现在练琴吗？","可以等我打完电话吗？","Could you wait until I finish my call?"],
 },
 3:{
  1:["Are you traveling alone?","你一个人旅行吗？","是的，这次只有我一个人。","Yes, it's just me this time."],
  2:["May I have the name on the reservation?","请问您用什么名字预订的？","用的是 Alex，拼作 A-L-E-X。","It's under Alex. That's A-L-E-X."],
  6:["Would you prefer one bed or two?","想要一张床还是两张床？","一张单人床就行。","One single bed is fine, thanks."],
  17:["Will you be joining us for breakfast?","你会在这里吃早餐吗？","会的。早餐几点开始？","Yes. What time does breakfast start?"],
 },
 4:{
  6:["What size loaf works for you?","你想要多大的面包？","小的就够我吃了。","A small loaf is enough for me."],
  17:["How many people will be sharing it?","几个人一起吃？","大概八个人，都是老朋友。","About eight of us, all old friends."],
 },
 # Evening classes and helping out at school are open to adults.
 6:{
  0:["Are you here for the evening class?","你是来上晚课的吗？","对，请问在哪里报名？","Yes, where do I sign up?"],
  1:["Which class would you like to join?","你想报哪个班？","我对英语口语课感兴趣。","I'm interested in the conversation class."],
  4:["What would you like to work on first?","你想先练什么？","我想先练习接听电话。","I'd like to practice answering the phone."],
  5:["How do you feel about the class so far?","到目前为止觉得这门课怎么样？","我每周都很期待这节课。","I look forward to it every week."],
  6:["What topics interest you?","你对哪些话题感兴趣？","我想多学点当地历史。","I'd love to learn more about local history."],
  7:["Has your reading improved?","你的阅读有进步吗？","现在我能独立读完一个短篇故事了。","I can read a short story on my own now."],
  8:["Do you enjoy working in groups?","你喜欢小组合作吗？","喜欢，不过有时我不太敢开口。","Yes, but I'm sometimes shy about speaking up."],
  9:["What do you do when a task gets hard?","遇到难题时你怎么办？","我会先自己试几种方法。","I try a few different ways on my own first."],
  10:["Where do you usually study?","你平时在哪里学习？","在厨房的餐桌旁，电视关着。","At the kitchen table, with the TV off."],
  13:["How do you practice spelling?","你怎么练习拼写？","我会把生词写在小卡片上。","I write new words on little cards."],
  14:["Do you need a break after work?","下班后要先休息一下吗？","是的，我会在上课前散一会儿步。","Yes, I take a short walk before class."],
  15:["How are you getting home tonight?","你今晚怎么回去？","我会坐末班公交车。","I'll take the last bus home."],
  16:["Do you eat before class?","你上课前吃东西吗？","我通常会带个三明治来。","I usually bring a sandwich with me."],
  17:["Where did you leave your water bottle?","你的水瓶落在哪里了？","我记得带它去过体育馆。","I remember taking it to the gym."],
  18:["How do you get here on rainy days?","下雨天你怎么来这里？","我会坐公交车过来，不走路。","I take the bus instead of walking."],
  19:["Do you know where to meet after class?","你知道下课后在哪儿碰头吗？","知道，就在大钟下面。","Yes, right under the big clock."],
  20:["Would you like to help with the class trip?","想帮忙组织班级出游吗？","志愿者需要做些什么？","What would volunteers need to do?"],
  22:["Do you play an instrument?","你会演奏乐器吗？","我刚开始学小提琴。","I've just started learning the violin."],
  23:["Which club are you thinking of joining?","你打算加入什么社团？","我对园艺社很感兴趣。","I'm really interested in the gardening club."],
  24:["Did you enjoy the school play?","你喜欢学校的戏剧表演吗？","我很喜欢学生们做的布景。","I loved the sets the students made."],
  25:["Do you check the class newsletter?","你会看班级简报吗？","会，我每周六早上都看。","Yes, I read it every Saturday morning."],
  27:["What goal would you set for next term?","下学期想定个什么目标？","我想更自信地提问。","I'd like to feel more confident asking questions."],
  28:["Is there anything else I should know?","还有什么我需要知道的吗？","我周四下班比较晚。","I work late on Thursdays."],
  29:["Was today's session helpful?","今天的课对你有帮助吗？","有，我现在知道回家该怎么练习了。","Yes, now I know how to practice at home."],
 },
 9:{
  3:["Would you like a book with lots of pictures?","想找一本插图多的书吗？","想，插图能帮我看懂故事。","Yes, pictures help me follow the story."],
  25:["Are you joining us for story time?","你要参加故事会吗？","我想来当志愿者读故事。","I'd like to volunteer to read aloud."],
 },
 11:{
  0:["How many are in your party?","请问几位用餐？","就我一位，谢谢。","Just one, thank you."],
  2:["Are you waiting for the rest of your group?","你在等同伴吗？","没有，今晚我一个人吃。","No, I'm dining alone tonight."],
  3:["Is this table all right for you?","这张桌子可以吗？","我能坐得离厨房远一点吗？","Could I sit a little farther from the kitchen?"],
  4:["Would you like a menu?","要看看菜单吗？","好的，请给我看看晚餐菜单。","Yes, the dinner menu, please."],
  10:["Have you decided what to order?","想好点什么了吗？","能再给我几分钟吗？","Could I have a few more minutes?"],
  14:["Do you want to start with an appetizer?","要先点份开胃菜吗？","我想先来份小沙拉。","I'd like a small salad to start."],
  21:["Do you have everything you need?","还缺什么吗？","能给我一把干净的叉子吗？","Could I get a clean fork?"],
  27:["Should I bring an extra spoon for the pudding?","布丁要再配一把勺子吗？","不用，谢谢，一把够了。","No thanks, one spoon is enough."],
  28:["Would you like the check now?","现在需要账单吗？","好的，请问可以刷卡吗？","Yes, can I pay by card?"],
  29:["How was the service this evening?","今晚的服务怎么样？","服务员很耐心地解答了我的问题。","The server was very patient with my questions."],
 },
 12:{
  28:["Is the parcel addressed to you?","包裹的收件人是你吗？","是寄给我邻居的。","It's addressed to my neighbor."],
 },
 13:{
  2:["Are you visiting with a school group?","你是随学校一起来参观的吗？","不是，今天我自己来参观。","No, I'm exploring on my own today."],
  20:["Would you like to try a puzzle?","你想试试拼图吗？","想，请问有时间限制吗？","Yes, is there a time limit?"],
 },
 14:{
  16:["Do you need help with your suitcase?","需要帮忙拿行李箱吗？","谢谢，可以帮我扶一下拉杆吗？","Thanks, could you hold the handle for a moment?"],
 },
}

# The numbered lessons include reminders for a companion. Drop the direct
# address to Dad without changing the published number or shared catalog.
static func practice(line):
 if "Dad" in line[2]:
  var copy=line.duplicate()
  var cue=line[2].trim_prefix("Dad, ").replace(", Dad?","?")
  copy[2]=cue.left(1).to_upper()+cue.substr(1)
  copy[3]=line[3].trim_prefix("爸爸，")
  return copy
 if "the child's health record" in line[0]:
  var copy=line.duplicate()
  copy[0]=line[0].replace("the child's health record","my health record")
  copy[1]=line[1].replace("孩子的健康手册","我的健康手册")
  return copy
 return line
