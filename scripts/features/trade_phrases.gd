extends RefCounted

# IDs persist in the family's review history. Keep them stable across copy edits.
# The two variants must put exactly the same items in the cart as the main line.
const ROWS = {
 0: [
  {
   "id": "cafe-small-hot-latte",
   "cue": "Dad, could you get Grandma a small hot latte?", "cue_zh": "爸爸，帮奶奶买杯小杯热拿铁好吗？",
   "say": "Can I get one small hot latte, please?", "zh": "麻烦来一杯小杯热拿铁。",
   "other": "Can I get one large hot latte, please?", "other2": "I'll take two small iced lattes, please.",
   "variants": ["I'd like a small hot latte, please.", "Could we have one small hot latte, please?"]
  },
  {
   "id": "cafe-two-iced-teas",
   "cue": "Let's get two medium iced teas with less sugar.", "cue_zh": "咱们买两杯中杯冰茶，少放点糖吧。",
   "say": "Two medium iced teas with less sugar, please.", "zh": "请给我两杯中杯少糖冰茶。",
   "other": "Two medium iced teas with no sugar, please.", "other2": "One large iced tea with less sugar, please.",
   "variants": ["Can we get two medium iced teas with less sugar?", "I'll take two medium iced teas with less sugar."]
  },
  {
   "id": "cafe-large-iced-americano",
   "cue": "How about a large iced Americano with no sugar, Dad?", "cue_zh": "爸爸，来杯大杯冰美式，不加糖，怎么样？",
   "say": "I'll have one large iced Americano with no sugar.", "zh": "我要一杯大杯冰美式，不加糖。",
   "other": "I'll have one small iced Americano with no sugar.", "other2": "Can I get one large hot Americano, please?",
   "variants": ["Could I get a large iced Americano, no sugar?", "I'd like a large iced Americano without sugar."]
  },
  {
   "id": "cafe-three-hot-mochas",
   "cue": "Can you get three hot mochas for our friends?", "cue_zh": "给咱们的朋友买三杯热摩卡，好吗？",
   "say": "We'd like three hot mochas, please.", "zh": "麻烦给我们三杯热摩卡。",
   "other": "We'd like two hot mochas, please.", "other2": "Can I get three iced mochas, please?",
   "variants": ["Could we have three hot mochas?", "Three hot mochas, please."]
  }
 ],
 2: [
  {
   "id": "market-dinner",
   "cue": "Let's get a meal kit and cook together tonight!", "cue_zh": "咱们买套食材包，今晚一起做饭吧！",
   "say": "I'd like to buy one meal kit, please.", "zh": "我想买一套双人食材包。",
   "other": "I'd like to buy two meal kits, please.", "other2": "Could I get three meal kits?",
   "variants": ["Can I get a meal kit, please?", "One meal kit, please."]
  },
  {
   "id": "market-guests",
   "cue": "Grandma and Grandpa are coming. Let's get two meal kits!", "cue_zh": "爷爷奶奶要来，咱们买两套食材包吧！",
   "say": "Could we get two meal kits, please?", "zh": "麻烦给我们两套双人食材包。",
   "other": "Could we get three meal kits, please?", "other2": "I need one meal kit, please.",
   "variants": ["We'll take two meal kits, please.", "Can I buy two meal kits?"]
  },
  {
   "id": "market-trip",
   "cue": "Dad, let's get three meal kits for our trip.", "cue_zh": "爸爸，咱们买三套食材包，路上带着吧。",
   "say": "I'll take three meal kits, please.", "zh": "给我拿三套双人食材包吧。",
   "other": "I'll take two meal kits, please.", "other2": "Can I get one meal kit?",
   "variants": ["Can we get three meal kits?", "I'd like three meal kits, please."]
  },
  {
   "id": "market-easy",
   "cue": "It's just us tonight. One meal kit is enough!", "cue_zh": "今晚就咱俩，一套食材包就够啦！",
   "say": "Can we get just one meal kit?", "zh": "我们就买一套双人食材包，可以吗？",
   "other": "Can we get three meal kits?", "other2": "I'd like two meal kits, please.",
   "variants": ["Just one meal kit, please.", "We'll take one meal kit, please."]
  }
 ],
 4: [
  {
   "id": "bakery-one-bread-roll",
   "cue": "Dad, can I have a roll for a snack?", "cue_zh": "爸爸，我想吃个餐包当点心，好吗？",
   "say": "Could I please have one bread roll?", "zh": "请给我一个餐包，好吗？",
   "other": "Could I please have two bread rolls?", "other2": "I'd like three rolls, please.",
   "variants": ["A bread roll, please.", "Can I get one roll, please?"]
  },
  {
   "id": "bakery-road-trip",
   "cue": "Let's get two rolls for the drive, Dad.", "cue_zh": "爸爸，咱们买两个餐包路上吃吧。",
   "say": "Could we have two bread rolls, please?", "zh": "麻烦给我们两个餐包。",
   "other": "Could we have three bread rolls, please?", "other2": "I'll take one bread roll, please.",
   "variants": ["I'd like two rolls, please.", "Two bread rolls, please."]
  },
  {
   "id": "bakery-three-rolls-picnic",
   "cue": "Dad, can we get three rolls for our picnic?", "cue_zh": "爸爸，咱们买三个餐包去野餐，好不好？",
   "say": "We'd like three bread rolls, please.", "zh": "麻烦给我们三个餐包。",
   "other": "We'd like two bread rolls, please.", "other2": "Can we get one roll, please?",
   "variants": ["Could we buy three rolls?", "I'll take three bread rolls."]
  },
  {
   "id": "bakery-two-bread-rolls",
   "cue": "One roll each, Dad. That makes two!", "cue_zh": "爸爸，咱俩一人一个餐包，就是两个！",
   "say": "May I have two rolls, please?", "zh": "请给我拿两个餐包，好吗？",
   "other": "May I have one roll, please?", "other2": "Could I have three bread rolls, please?",
   "variants": ["I'll take two bread rolls, please.", "Could you give me two rolls, please?"]
  }
 ],
 7: [
  {
   "id": "bike-direct-buy",
   "cue": "Dad, can we buy a bike to ride by the beach?", "cue_zh": "爸爸，咱们买辆自行车去海边骑，好吗？",
   "say": "I'd like to buy a bike.", "zh": "我想买辆自行车。",
   "other": "Could we rent a bike for an hour?", "other2": "How much does a bike cost here?",
   "variants": ["I want to buy a bike.", "Can I buy a bike, please?"]
  },
  {
   "id": "bike-polite-request",
   "cue": "Can we finally get a bike today, Dad?", "cue_zh": "爸爸，咱们今天终于能买辆自行车了吗？",
   "say": "Could we get a bike today, please?", "zh": "我们今天想买辆自行车，可以吗？",
   "other": "Can my daughter take a bike for a test ride?", "other2": "Do you fix bikes here?",
   "variants": ["May I buy a bike today?", "I'd like to buy a bike today."]
  },
  {
   "id": "bike-firm-selection",
   "cue": "Look, Dad! Let's buy that bike over there.", "cue_zh": "爸爸你看，咱们买那边那辆自行车吧！",
   "say": "I would like to buy that bike.", "zh": "我想买那辆自行车。",
   "other": "Could I rent that bike?", "other2": "Is that bike still available?",
   "variants": ["I'll buy that bike, please.", "We'll take that bike, please."]
  },
  {
   "id": "bike-closing-decision",
   "cue": "Dad, let's get the bike! I love it!", "cue_zh": "爸爸，就买这辆自行车吧！我好喜欢！",
   "say": "We'll take the bike, please.", "zh": "我们就买这辆自行车，谢谢。",
   "other": "Could you tune up our bike today?", "other2": "Could you hold this bike for us?",
   "variants": ["I'll take the bike, please.", "We'd like to buy the bike."]
  }
 ],
 10: [
  {
   "id": "florist-one-bouquet",
   "cue": "Dad, can we get a bouquet for my teacher?", "cue_zh": "爸爸，能给老师买束花吗？",
   "say": "I'd like one bouquet of flowers, please.", "zh": "麻烦给我一束花。",
   "other": "I'd like two bouquets of flowers, please.", "other2": "Could I buy three bouquets today?",
   "variants": ["Could I get one bouquet of flowers?", "I want to buy one bouquet."]
  },
  {
   "id": "florist-two-bouquets",
   "cue": "Let's bring two bouquets, one for Mia and one for Rosa.", "cue_zh": "带两束花吧，米娅和罗莎一人一束。",
   "say": "Can we get two bouquets of flowers?", "zh": "能给我们两束花吗？",
   "other": "Can we get one bouquet of flowers?", "other2": "I'll take three bouquets, please.",
   "variants": ["Could I have two bouquets, please?", "We'd like two bouquets of flowers."]
  },
  {
   "id": "florist-three-bouquets",
   "cue": "Dad, I want three bouquets for Zoe, Theo, and Finn.", "cue_zh": "爸爸，我想买三束花，送给佐伊、西奥和芬恩。",
   "say": "May I please have three bouquets?", "zh": "请问可以给我三束花吗？",
   "other": "May I please have one bouquet?", "other2": "I'd like to buy two bouquets of flowers.",
   "variants": ["I'd like to buy three bouquets of flowers.", "Could we get three bouquets of flowers, please?"]
  },
  {
   "id": "florist-gift-bouquet",
   "cue": "Dad, could you get me a bouquet this time?", "cue_zh": "爸爸，这次能给我买一束花吗？",
   "say": "A bouquet for my daughter, please.", "zh": "请给我一束花，送给我女儿。",
   "other": "Three bouquets for my daughter, please.", "other2": "I'd like two bouquets for my daughter.",
   "variants": ["I'd like a bouquet for my daughter.", "Can I get one bouquet for my daughter?"]
  }
 ],
 11: [
  {
   "id": "diner-one-dinner",
   "cue": "I'm hungry, Dad! Can you order one dinner for me?", "cue_zh": "爸爸，我饿啦！能帮我点份晚餐吗？",
   "say": "I'd like to order one dinner for my daughter.", "zh": "我想给女儿点一份晚餐。",
   "other": "Could we see a menu first, please?", "other2": "We would like to order two dinners.",
   "variants": ["Could I get one dinner for my daughter?", "One dinner for my daughter, please."]
  },
  {
   "id": "diner-dinner-special",
   "cue": "Ooh, Dad, let's try the dinner special!", "cue_zh": "哇，爸爸，咱们尝尝特色晚餐吧！",
   "say": "We'll have the dinner special, please.", "zh": "请给我们来一份特色晚餐。",
   "other": "How much is the dinner special tonight?", "other2": "Can we reserve a table for dinner?",
   "variants": ["May I order one dinner special?", "Could I get the dinner special, please?"]
  },
  {
   "id": "diner-share",
   "cue": "Dad, let's share one dinner. I'm still full from lunch.", "cue_zh": "爸爸，中午吃得有点撑，晚餐咱俩分一份吧。",
   "say": "Can we get one dinner to share?", "zh": "能给我们一份晚餐，两个人分着吃吗？",
   "other": "Could we order two dinners, please?", "other2": "Do you have a menu we can look at?",
   "variants": ["One dinner to share, please.", "We'd like one dinner to share."]
  },
  {
   "id": "diner-for-one",
   "cue": "I've already eaten, Dad. Just order dinner for yourself.", "cue_zh": "爸爸，我吃过啦，点你自己那份晚餐就好。",
   "say": "I'd like to order dinner for one.", "zh": "我想点一份单人晚餐。",
   "other": "How much is dinner for one?", "other2": "I'd like to make a dinner reservation for tonight.",
   "variants": ["Dinner for one, please.", "Could I have dinner for one, please?"]
  }
 ]
}
