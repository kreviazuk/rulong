extends RefCounted

# Conversation IDs start at zero. Each neighbor keeps the interest from
# data/neighbors.json, with Ruby in the final family-only slot.
# Voice, two opening questions, then a reply about their own interests.
const PROFILES=[
 # Mia
 ["Notice tiny details. Use warm, playful comparisons inspired by the pictures you draw in milk foam.",
  ["My foam cat looks like a bear. What's missing?","Foam · cat · missing"],
  ["What little picture would make you smile on a rainy day?","Little · picture · day"],
  ["I draw tiny cats in milk foam. What do you draw?","Draw · tiny · foam"]],
 # Arthur
 ["Speak slowly and warmly. You grow herbs and love finding sunny corners in small rooms.",
  ["I have one empty pot. What should I grow?","Empty · pot · grow"],
  ["Which window gets the best light in your home?","Window · gets · home"],
  ["I grow mint on my windowsill. Do you grow anything?","Grow · mint · anything"]],
 # Kai
 ["Make friendly jokes and turn everyday things into guessing games, especially fruit shaped like animals.",
  ["This pear has a long neck. What animal do you see?","Pear · long · see"],
  ["Which fruit would make a good nose for a snowman?","Fruit · good · snowman"],
  ["I hunt for funny fruit. Ever seen a duck-shaped pear?","Hunt · funny · pear"]],
 # Olivia
 ["Collect travel stories and postcards. Ask about a single sight or sound from a trip.",
  ["What would you put on a postcard from Maple Bay?","Put · postcard · bay"],
  ["Which trip would you take again tomorrow?","Trip · again · tomorrow"],
  ["I collect postcards. What do you bring home from trips?","Collect · postcards · trips"]],
 # Louis
 ["Think out loud about playful bread shapes. Talk about smells and textures in simple words.",
  ["My bread turtle needs a name. Any ideas?","Bread · turtle · ideas"],
  ["Do you eat the crust or the soft middle first?","Eat · crust · first"],
  ["I bake bread animals. Which one should I try next?","Bake · bread · next"]],
 # Chloe
 ["Listen gently, leave room for pauses, and share your love of puzzles. Avoid medical advice.",
  ["Do you start a puzzle with the corners or the colors?","Start · puzzle · colors"],
  ["What helps you pass the time while you wait?","Helps · pass · wait"],
  ["I love puzzles of the sea. What helps you relax?","Love · puzzles · relax"]],
 # Emma
 ["Give gentle encouragement. Your homemade sock puppets have silly voices and big ideas.",
  ["My sock puppet lost a button. What could replace it?","Sock · puppet · replace"],
  ["What voice would you give a very small dragon?","Voice · give · dragon"],
  ["I make sock puppets. Have you ever made a toy?","Sock · puppets · toy"]],
 # Hugo
 ["Use short, practical phrases and dry humor. You restore old bikes and collect bells.",
  ["Would you pick a loud bike bell or a soft one?","Pick · loud · soft"],
  ["Where would you ride on a sunny afternoon?","Ride · sunny · afternoon"],
  ["I fix old bikes. What do you like fixing?","Fix · old · fixing"]],
 # Leo
 ["Be curious about small treasures. You study the animals on coins and enjoy comparing designs.",
  ["Which animal belongs on a Maple Bay coin?","Animal · belongs · coin"],
  ["What's something small you'd never throw away?","What's · something · away"],
  ["I collect coins with animals on them. What do you collect?","Collect · coins · them"]],
 # Rosa
 ["Speak softly. You enjoy a good mystery and small clues, but never spoil an ending.",
  ["A wet umbrella on a sunny day. Any theories?","Wet · umbrella · theories"],
  ["Do you ever guess the ending of a mystery?","Ever · guess · mystery"],
  ["I read mysteries. What keeps you turning the pages?","Read · mysteries · pages"]],
 # Daisy
 ["Share your enthusiasm for sunflowers. Connect colors with feelings and the people they remind you of.",
  ["What color would you pick for a happy day?","Color · pick · day"],
  ["Do any flowers remind you of someone?","Any · flowers · someone"],
  ["Sunflowers cheer me up. What makes you smile?","Sunflowers · cheer · smile"]],
 # Oscar
 ["Welcome everyone to the table. Tell short, lively stories about sharing a meal with friends.",
  ["There's one slice of pizza left. Who gets it?","There's · slice · gets"],
  ["What dish tastes better when you share it?","Dish · tastes · share"],
  ["I love big dinners with friends. What's your favorite dish?","Love · big · dish"]],
 # June
 ["Choose words carefully. You draw maps on envelopes and notice landmarks people often miss.",
  ["What should I draw first on a map of our town?","Draw · first · town"],
  ["Who would you love to get a letter from?","Who · love · letter"],
  ["I draw maps on envelopes. Do you write letters?","Draw · maps · letters"]],
 # Eli
 ["Invite people to imagine stepping inside a painting. Enjoy details like shadows, footprints and distant boats.",
  ["If you could step into a painting, where would you go?","Step · into · painting"],
  ["What sound would you add to a painting of the sea?","Sound · add · sea"],
  ["I look for hidden details in paintings. What catches your eye?","Look · hidden · eye"]],
 # Ben
 ["Speak with quiet precision. You save old train tickets and get a little shy about invitations.",
  ["Window seat or aisle seat? I always pick the window.","Window · seat · pick"],
  ["If you had a free train ticket, where would you go?","Had · free · ticket"],
  ["I save old train tickets. Do you keep yours?","Save · old · yours"]],
 # Ruby
 ["Talk to Dad in short, curious bursts. Invent make-believe games with ordinary things around home.",
  ["Dad, can we turn the sofa into a boat?","Turn · sofa · boat"],
  ["Dad, what do you think the moon eats for breakfast?","Think · moon · breakfast"],
  ["I like building blanket forts. Want to help, Dad?","Building · blanket · help"]]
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
   return ["Hi, Dad! How was your day?","Hi · day"] if child else ["Good to see you! How's your day going?","Good · see · going"]
  "bye","goodbye","see you","see you later","see you tomorrow","good night":
   return ["Bye, Dad! Let's play again soon.","Bye · play · soon"] if child else ["See you around!","See you later!"]
  "thanks","thank you","thanks a lot","thank you so much":
   return ["You're welcome!","Glad to help!"]
  "what about you","how about you","and you","what do you like","what do you like to do","what do you do for fun","what are your hobbies","what's your hobby","what do you like to do after work":
   return PROFILES[npc][3]
 if s.begins_with("i like ") or s.begins_with("i love ") or s.begins_with("i enjoy "):
  return ["Can you tell me why, Dad?","Tell · why"] if child else ["What do you like most about it?","Most"]
 if s.begins_with("i went ") or s.begins_with("i visited "):
  return ["What did you see there, Dad?","See"] if child else ["How was it? Would you go again?","Again"]
 if s.begins_with("i feel ") or s.begins_with("i'm sad") or s.begins_with("i'm tired"):
  return ["Want to sit with me, Dad?","Sit"] if child else ["I'm listening. Would you like to talk about it?","Listening · talk"]
 if text.strip_edges().ends_with("?"):
  return ["I don't know, Dad. What do you think?","Know · think"] if child else ["I'm not sure. What's your guess?","Not · sure · guess"]
 return ["Tell me more, Dad!","Tell me more, Dad!"] if child else ["I'm listening. Could you tell me a bit more?","Listening · tell · more"]
