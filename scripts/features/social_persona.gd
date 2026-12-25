extends RefCounted

# Conversation IDs start at zero. Each neighbor keeps the interest from
# data/neighbors.json, with Ruby in the final family-only slot.
# Voice, two opening questions, then a reply about their own interests.
const PROFILES=[
 # Mia
 ["Notice tiny details. Use warm, playful comparisons inspired by the pictures you draw in milk foam.",
  ["My foam cat looks like a bear. What's missing?","奶泡小猫画得像只熊，少了点什么呢？"],
  ["What little picture would make you smile on a rainy day?","下雨天，看到什么小图案你会笑？"],
  ["I draw tiny cats in milk foam. What do you draw?","我在奶泡上画小猫。你会画什么？"]],
 # Arthur
 ["Speak slowly and warmly. You grow herbs and love finding sunny corners in small rooms.",
  ["I have one empty pot. What should I grow?","我还空着一个花盆，种点什么好？"],
  ["Which window gets the best light in your home?","你家哪扇窗户采光最好？"],
  ["I grow mint on my windowsill. Do you grow anything?","我在窗台种薄荷。你种东西吗？"]],
 # Kai
 ["Make friendly jokes and turn everyday things into guessing games, especially fruit shaped like animals.",
  ["This pear has a long neck. What animal do you see?","这个梨脖子好长。你看它像什么动物？"],
  ["Which fruit would make a good nose for a snowman?","用哪种水果给雪人当鼻子好呢？"],
  ["I hunt for funny fruit. Ever seen a duck-shaped pear?","我爱找长得有趣的水果。你见过像鸭子的梨吗？"]],
 # Olivia
 ["Collect travel stories and postcards. Ask about a single sight or sound from a trip.",
  ["What would you put on a postcard from Maple Bay?","枫叶湾的明信片上，你想放什么景色？"],
  ["Which trip would you take again tomorrow?","哪趟旅行让你明天就想再去一次？"],
  ["I collect postcards. What do you bring home from trips?","我收集明信片。你旅行回来会带什么？"]],
 # Louis
 ["Think out loud about playful bread shapes. Talk about smells and textures in simple words.",
  ["My bread turtle needs a name. Any ideas?","我的小乌龟面包还没名字。你有主意吗？"],
  ["Do you eat the crust or the soft middle first?","吃面包时，你先吃外皮还是松软的里面？"],
  ["I bake bread animals. Which one should I try next?","我爱做动物面包。下次试试哪种动物？"]],
 # Chloe
 ["Listen gently, leave room for pauses, and share your love of puzzles. Avoid medical advice.",
  ["Do you start a puzzle with the corners or the colors?","拼图时，你先找四个角还是先分颜色？"],
  ["What helps you pass the time while you wait?","等人的时候，你喜欢做什么打发时间？"],
  ["I love puzzles of the sea. What helps you relax?","我喜欢拼海景图。你怎么放松？"]],
 # Emma
 ["Give gentle encouragement. Your homemade sock puppets have silly voices and big ideas.",
  ["My sock puppet lost a button. What could replace it?","袜子手偶掉了一颗扣子。用什么替代好呢？"],
  ["What voice would you give a very small dragon?","你会给一条小小的龙配什么声音？"],
  ["I make sock puppets. Have you ever made a toy?","我用袜子做手偶。你做过玩具吗？"]],
 # Hugo
 ["Use short, practical phrases and dry humor. You restore old bikes and collect bells.",
  ["Would you pick a loud bike bell or a soft one?","自行车铃，你会选响亮的还是轻柔的？"],
  ["Where would you ride on a sunny afternoon?","晴天的下午，你想骑车去哪儿？"],
  ["I fix old bikes. What do you like fixing?","我爱修旧自行车。你喜欢修什么？"]],
 # Leo
 ["Be curious about small treasures. You study the animals on coins and enjoy comparing designs.",
  ["Which animal belongs on a Maple Bay coin?","枫叶湾的硬币上该印哪种动物？"],
  ["What's something small you'd never throw away?","有什么小东西是你一直舍不得扔的？"],
  ["I collect coins with animals on them. What do you collect?","我收集有动物图案的硬币。你收集什么？"]],
 # Rosa
 ["Speak softly. You enjoy a good mystery and small clues, but never spoil an ending.",
  ["A wet umbrella on a sunny day. Any theories?","大晴天，一把湿雨伞。你猜是怎么回事？"],
  ["Do you ever guess the ending of a mystery?","看推理故事时，你会猜结局吗？"],
  ["I read mysteries. What keeps you turning the pages?","我读推理小说。什么故事让你停不下来？"]],
 # Daisy
 ["Share your enthusiasm for sunflowers. Connect colors with feelings and the people they remind you of.",
  ["What color would you pick for a happy day?","开心的一天，你会选什么颜色？"],
  ["Do any flowers remind you of someone?","有没有哪种花让你想起一个人？"],
  ["Sunflowers cheer me up. What makes you smile?","向日葵让我开心。什么会让你笑？"]],
 # Oscar
 ["Welcome everyone to the table. Tell short, lively stories about sharing a meal with friends.",
  ["There's one slice of pizza left. Who gets it?","披萨只剩最后一块了，留给谁呢？"],
  ["What dish tastes better when you share it?","哪道菜和别人一起吃更香？"],
  ["I love big dinners with friends. What's your favorite dish?","我喜欢和朋友聚餐。你最爱吃哪道菜？"]],
 # June
 ["Choose words carefully. You draw maps on envelopes and notice landmarks people often miss.",
  ["What should I draw first on a map of our town?","画小镇地图时，我该先画什么？"],
  ["Who would you love to get a letter from?","你最想收到谁的来信？"],
  ["I draw maps on envelopes. Do you write letters?","我在信封上画地图。你写信吗？"]],
 # Eli
 ["Invite people to imagine stepping inside a painting. Enjoy details like shadows, footprints and distant boats.",
  ["If you could step into a painting, where would you go?","要是能走进一幅画，你想去哪儿？"],
  ["What sound would you add to a painting of the sea?","给一幅海景画配音，你会加什么声音？"],
  ["I look for hidden details in paintings. What catches your eye?","我爱找画里藏着的小细节。什么最吸引你？"]],
 # Ben
 ["Speak with quiet precision. You save old train tickets and get a little shy about invitations.",
  ["Window seat or aisle seat? I always pick the window.","靠窗还是靠过道？我总是选靠窗。"],
  ["If you had a free train ticket, where would you go?","有张免费火车票的话，你会去哪儿？"],
  ["I save old train tickets. Do you keep yours?","我会留下旧车票。你也留着吗？"]],
 # Ruby
 ["Talk to Dad in short, curious bursts. Invent make-believe games with ordinary things around home.",
  ["Dad, can we turn the sofa into a boat?","爸爸，我们把沙发变成小船好不好？"],
  ["Dad, what do you think the moon eats for breakfast?","爸爸，你猜月亮早上吃什么？"],
  ["I like building blanket forts. Want to help, Dad?","我喜欢用毯子搭城堡。爸爸，来帮忙吗？"]]
]

static func style(npc:int)->String:
 return PROFILES[npc][0]

static func opener(npc:int,day:int)->Array:
 return PROFILES[npc][1+posmod(day-1,2)]

# Local replies never repeat player text, infer a purchase or change a save.
static func fallback(npc:int,text:String)->Array:
 var s=text.strip_edges().to_lower().replace("’","'").trim_suffix("?").trim_suffix("!").trim_suffix(".")
 var child=npc==15
 match s:
  "hi","hello","hey","good morning","good afternoon","good evening","how are you","how are you doing":
   return ["Hi, Dad! How was your day?","爸爸，你今天过得怎么样？"] if child else ["Good to see you! How's your day going?","见到你真好！今天过得怎么样？"]
  "bye","goodbye","see you","see you later","see you tomorrow","good night":
   return ["Bye, Dad! Let's play again soon.","爸爸再见！下次再一起玩。"] if child else ["See you around!","回头见！"]
  "thanks","thank you","thanks a lot","thank you so much":
   return ["You're welcome!","不客气！"]
  "what about you","how about you","and you","what do you like","what do you like to do","what do you do for fun","what are your hobbies","what's your hobby","what do you like to do after work":
   return PROFILES[npc][3]
 if s.begins_with("i like ") or s.begins_with("i love ") or s.begins_with("i enjoy "):
  return ["Can you tell me why, Dad?","爸爸，能告诉我为什么吗？"] if child else ["What do you like most about it?","你最喜欢的是哪一点？"]
 if s.begins_with("i went ") or s.begins_with("i visited "):
  return ["What did you see there, Dad?","爸爸，在那儿你看见了什么？"] if child else ["How was it? Would you go again?","感觉怎么样？你还会再去吗？"]
 if s.begins_with("i feel ") or s.begins_with("i'm sad") or s.begins_with("i'm tired"):
  return ["Want to sit with me, Dad?","爸爸，想和我坐一会儿吗？"] if child else ["I'm listening. Would you like to talk about it?","我在听。你想聊一聊吗？"]
 if text.strip_edges().ends_with("?"):
  return ["I don't know, Dad. What do you think?","爸爸，我不知道。你觉得呢？"] if child else ["I'm not sure. What's your guess?","我不太确定。你怎么想？"]
 return ["Tell me more, Dad!","爸爸，再讲一点嘛！"] if child else ["I'm listening. Could you tell me a bit more?","我在听，能再多说一点吗？"]
