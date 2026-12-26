extends RefCounted

# IDs persist in the family's review history. Keep them stable across copy edits.
# The two variants must put exactly the same items in the cart as the main line.
const ROWS = {
 0: [
  {
   "id": "cafe-small-hot-latte",
   "cue": "Dad, could you get Grandma a small hot latte?", "cue_zh": "Small hot latte for Grandma.",
   "say": "Can I get one small hot latte, please?", "zh": "One small hot latte.",
   "other": "Can I get one large hot latte, please?", "other2": "I'll take two small iced lattes, please.",
   "variants": ["I'd like a small hot latte, please.", "Could we have one small hot latte, please?"]
  },
  {
   "id": "cafe-two-iced-teas",
   "cue": "Let's get two medium iced teas with less sugar.", "cue_zh": "Two medium iced teas, less sugar.",
   "say": "Two medium iced teas with less sugar, please.", "zh": "Two medium, iced, less sugar.",
   "other": "Two medium iced teas with no sugar, please.", "other2": "One large iced tea with less sugar, please.",
   "variants": ["Can we get two medium iced teas with less sugar?", "I'll take two medium iced teas with less sugar."]
  },
  {
   "id": "cafe-large-iced-americano",
   "cue": "How about a large iced Americano with no sugar, Dad?", "cue_zh": "Large iced Americano, no sugar.",
   "say": "I'll have one large iced Americano with no sugar.", "zh": "Large, iced, sugar-free.",
   "other": "I'll have one small iced Americano with no sugar.", "other2": "Can I get one large hot Americano, please?",
   "variants": ["Could I get a large iced Americano, no sugar?", "I'd like a large iced Americano without sugar."]
  },
  {
   "id": "cafe-three-hot-mochas",
   "cue": "Can you get three hot mochas for our friends?", "cue_zh": "Three hot mochas for friends.",
   "say": "We'd like three hot mochas, please.", "zh": "Three hot mochas.",
   "other": "We'd like two hot mochas, please.", "other2": "Can I get three iced mochas, please?",
   "variants": ["Could we have three hot mochas?", "Three hot mochas, please."]
  }
 ],
 2: [
  {
   "id": "market-dinner",
   "cue": "Let's get a meal kit and cook together tonight!", "cue_zh": "Cook together tonight.",
   "say": "I'd like to buy one meal kit, please.", "zh": "Meal kit for two.",
   "other": "I'd like to buy two meal kits, please.", "other2": "Could I get three meal kits?",
   "variants": ["Can I get a meal kit, please?", "One meal kit, please."]
  },
  {
   "id": "market-guests",
   "cue": "Grandma and Grandpa are coming. Let's get two meal kits!", "cue_zh": "Two kits for grandparents.",
   "say": "Could we get two meal kits, please?", "zh": "Two meal kits.",
   "other": "Could we get three meal kits, please?", "other2": "I need one meal kit, please.",
   "variants": ["We'll take two meal kits, please.", "Can I buy two meal kits?"]
  },
  {
   "id": "market-trip",
   "cue": "Dad, let's get three meal kits for our trip.", "cue_zh": "Three kits for the trip.",
   "say": "I'll take three meal kits, please.", "zh": "Three meal kits.",
   "other": "I'll take two meal kits, please.", "other2": "Can I get one meal kit?",
   "variants": ["Can we get three meal kits?", "I'd like three meal kits, please."]
  },
  {
   "id": "market-easy",
   "cue": "It's just us tonight. One meal kit is enough!", "cue_zh": "One kit for two.",
   "say": "Can we get just one meal kit?", "zh": "Just one meal kit.",
   "other": "Can we get three meal kits?", "other2": "I'd like two meal kits, please.",
   "variants": ["Just one meal kit, please.", "We'll take one meal kit, please."]
  }
 ],
 4: [
  {
   "id": "bakery-one-bread-roll",
   "cue": "Dad, can I have a roll for a snack?", "cue_zh": "A roll as a snack.",
   "say": "Could I please have one bread roll?", "zh": "One bread roll.",
   "other": "Could I please have two bread rolls?", "other2": "I'd like three rolls, please.",
   "variants": ["A bread roll, please.", "Can I get one roll, please?"]
  },
  {
   "id": "bakery-road-trip",
   "cue": "Let's get two rolls for the drive, Dad.", "cue_zh": "Two rolls for the drive.",
   "say": "Could we have two bread rolls, please?", "zh": "Two bread rolls.",
   "other": "Could we have three bread rolls, please?", "other2": "I'll take one bread roll, please.",
   "variants": ["I'd like two rolls, please.", "Two bread rolls, please."]
  },
  {
   "id": "bakery-three-rolls-picnic",
   "cue": "Dad, can we get three rolls for our picnic?", "cue_zh": "Three rolls for the picnic.",
   "say": "We'd like three bread rolls, please.", "zh": "Three bread rolls.",
   "other": "We'd like two bread rolls, please.", "other2": "Can we get one roll, please?",
   "variants": ["Could we buy three rolls?", "I'll take three bread rolls."]
  },
  {
   "id": "bakery-two-bread-rolls",
   "cue": "One roll each, Dad. That makes two!", "cue_zh": "One roll each.",
   "say": "May I have two rolls, please?", "zh": "Two rolls.",
   "other": "May I have one roll, please?", "other2": "Could I have three bread rolls, please?",
   "variants": ["I'll take two bread rolls, please.", "Could you give me two rolls, please?"]
  }
 ],
 7: [
  {
   "id": "bike-direct-buy",
   "cue": "Dad, can we buy a bike to ride by the beach?", "cue_zh": "Bike for beach rides.",
   "say": "I'd like to buy a bike.", "zh": "Buy a bike.",
   "other": "Could we rent a bike for an hour?", "other2": "How much does a bike cost here?",
   "variants": ["I want to buy a bike.", "Can I buy a bike, please?"]
  },
  {
   "id": "bike-polite-request",
   "cue": "Can we finally get a bike today, Dad?", "cue_zh": "Get a bike today.",
   "say": "Could we get a bike today, please?", "zh": "A bike today.",
   "other": "Can my daughter take a bike for a test ride?", "other2": "Do you fix bikes here?",
   "variants": ["May I buy a bike today?", "I'd like to buy a bike today."]
  },
  {
   "id": "bike-firm-selection",
   "cue": "Look, Dad! Let's buy that bike over there.", "cue_zh": "That bike over there.",
   "say": "I would like to buy that bike.", "zh": "Buy that bike.",
   "other": "Could I rent that bike?", "other2": "Is that bike still available?",
   "variants": ["I'll buy that bike, please.", "We'll take that bike, please."]
  },
  {
   "id": "bike-closing-decision",
   "cue": "Dad, let's get the bike! I love it!", "cue_zh": "Ruby loves this bike.",
   "say": "We'll take the bike, please.", "zh": "Take this bike.",
   "other": "Could you tune up our bike today?", "other2": "Could you hold this bike for us?",
   "variants": ["I'll take the bike, please.", "We'd like to buy the bike."]
  }
 ],
 10: [
  {
   "id": "florist-one-bouquet",
   "cue": "Dad, can we get a bouquet for my teacher?", "cue_zh": "Flowers for a teacher.",
   "say": "I'd like one bouquet of flowers, please.", "zh": "One bouquet.",
   "other": "I'd like two bouquets of flowers, please.", "other2": "Could I buy three bouquets today?",
   "variants": ["Could I get one bouquet of flowers?", "I want to buy one bouquet."]
  },
  {
   "id": "florist-two-bouquets",
   "cue": "Let's bring two bouquets, one for Mia and one for Rosa.", "cue_zh": "Flowers for Mia and Rosa.",
   "say": "Can we get two bouquets of flowers?", "zh": "Two bouquets.",
   "other": "Can we get one bouquet of flowers?", "other2": "I'll take three bouquets, please.",
   "variants": ["Could I have two bouquets, please?", "We'd like two bouquets of flowers."]
  },
  {
   "id": "florist-three-bouquets",
   "cue": "Dad, I want three bouquets for Zoe, Theo, and Finn.", "cue_zh": "Flowers for three friends.",
   "say": "May I please have three bouquets?", "zh": "Three bouquets.",
   "other": "May I please have one bouquet?", "other2": "I'd like to buy two bouquets of flowers.",
   "variants": ["I'd like to buy three bouquets of flowers.", "Could we get three bouquets of flowers, please?"]
  },
  {
   "id": "florist-gift-bouquet",
   "cue": "Dad, could you get me a bouquet this time?", "cue_zh": "Flowers for Ruby.",
   "say": "A bouquet for my daughter, please.", "zh": "Bouquet for my daughter.",
   "other": "Three bouquets for my daughter, please.", "other2": "I'd like two bouquets for my daughter.",
   "variants": ["I'd like a bouquet for my daughter.", "Can I get one bouquet for my daughter?"]
  }
 ],
 11: [
  {
   "id": "diner-one-dinner",
   "cue": "I'm hungry, Dad! Can you order one dinner for me?", "cue_zh": "Dinner for Ruby.",
   "say": "I'd like to order one dinner for my daughter.", "zh": "One dinner for my daughter.",
   "other": "Could we see a menu first, please?", "other2": "We would like to order two dinners.",
   "variants": ["Could I get one dinner for my daughter?", "One dinner for my daughter, please."]
  },
  {
   "id": "diner-dinner-special",
   "cue": "Ooh, Dad, let's try the dinner special!", "cue_zh": "Try the special.",
   "say": "We'll have the dinner special, please.", "zh": "One special.",
   "other": "How much is the dinner special tonight?", "other2": "Can we reserve a table for dinner?",
   "variants": ["May I order one dinner special?", "Could I get the dinner special, please?"]
  },
  {
   "id": "diner-share",
   "cue": "Dad, let's share one dinner. I'm still full from lunch.", "cue_zh": "Share dinner.",
   "say": "Can we get one dinner to share?", "zh": "One dinner to share.",
   "other": "Could we order two dinners, please?", "other2": "Do you have a menu we can look at?",
   "variants": ["One dinner to share, please.", "We'd like one dinner to share."]
  },
  {
   "id": "diner-for-one",
   "cue": "I've already eaten, Dad. Just order dinner for yourself.", "cue_zh": "Dinner for Dad only.",
   "say": "I'd like to order dinner for one.", "zh": "Dinner for one.",
   "other": "How much is dinner for one?", "other2": "I'd like to make a dinner reservation for tonight.",
   "variants": ["Dinner for one, please.", "Could I have dinner for one, please?"]
  }
 ]
}

# Personal shopping notes use exactly the same shop, cart and review ID.
# Override only the fields that depend on who is going shopping.
const LIST = {
 "cafe-small-hot-latte": ["A small hot latte would be nice before work.", "Small hot latte before work."],
 "cafe-two-iced-teas": ["Two medium iced teas for the team, both with less sugar.", "Two medium iced teas for work. Less sugar."],
 "cafe-large-iced-americano": ["It's hot out. A large iced Americano, no sugar.", "Large unsweetened iced Americano."],
 "cafe-three-hot-mochas": ["Three hot mochas for the morning shift.", "Three hot mochas for work."],
 "market-dinner": ["One meal kit will cover dinner and tomorrow's lunch.", "One kit for two meals."],
 "market-guests": ["Friends are coming over. I'll need two meal kits.", "Two kits for guests."],
 "market-trip": ["Three meal kits should last me through the weekend.", "Three kits for the weekend."],
 "market-easy": ["Just one meal kit. There's not much room in the fridge.", "One kit only."],
 "bakery-one-bread-roll": ["A bread roll would make a good snack.", "One snack roll."],
 "bakery-road-trip": ["Two rolls for the bus ride.", "Two rolls for the bus."],
 "bakery-three-rolls-picnic": ["Three rolls for the picnic by the bay.", "Three picnic rolls."],
 "bakery-two-bread-rolls": ["One roll for now and another for breakfast tomorrow.", "Two rolls for two meals."],
 "bike-direct-buy": ["Time to buy a bike for the ride to work.", "Bike for work."],
 "bike-polite-request": ["I've saved enough. I'd like to buy a bike today.", "Buy a bike today."],
 "bike-firm-selection": ["That bike by the window is the one I want to buy.", "That bike by the window."],
 "bike-closing-decision": ["The seat feels just right. I'll take the bike.", "Buy this bike."],
 "florist-one-bouquet": ["One bouquet for my new apartment.", "Bouquet for home."],
 "florist-two-bouquets": ["Two bouquets, one for Mia and one for Rosa.", "Two bouquets for friends."],
 "florist-three-bouquets": ["Three bouquets to thank Zoe, Theo and Finn.", "Three thank-you bouquets."],
 "florist-gift-bouquet": ["One bouquet to brighten up my desk.", "Bouquet for the desk."],
 "diner-one-dinner": ["I'm hungry after work. One dinner, please.", "Dinner after work."],
 "diner-dinner-special": ["I'd like to try the dinner special tonight.", "Dinner special tonight."],
 "diner-share": ["One dinner to go. I'll eat it by the sea.", "Dinner to go."],
 "diner-for-one": ["A quiet evening out. Just dinner for one.", "One quiet dinner."]
}

const PERSONAL = {
 "cafe-three-hot-mochas": {"say":"I'd like three hot mochas, please.", "zh":"Three hot mochas."},
 "market-guests": {"say":"Could I get two meal kits, please?", "zh":"Two meal kits."},
 "market-easy": {"say":"Can I get just one meal kit?", "zh":"Just one kit."},
 "bakery-road-trip": {"say":"Could I have two bread rolls, please?", "zh":"Two bread rolls."},
 "bakery-three-rolls-picnic": {"say":"I'd like three bread rolls, please.", "zh":"Three bread rolls."},
 "bike-polite-request": {"say":"Could I get a bike today, please?", "zh":"A bike today.",
  "other":"Can I take a bike for a test ride?"},
 "bike-closing-decision": {"say":"I'll take the bike, please.", "zh":"Take this bike.",
  "variants":["I'd like to buy the bike.", "Can I buy the bike, please?"]},
 "florist-two-bouquets": {"say":"Can I get two bouquets of flowers?", "zh":"Two bouquets."},
 "florist-gift-bouquet": {"say":"A bouquet to go, please.", "zh":"One bouquet to go.",
  "other":"Three bouquets to go, please.", "other2":"I'd like two bouquets.",
  "variants":["I'd like a bouquet to go.", "Can I get one bouquet to go?"]},
 "diner-one-dinner": {"say":"I'd like to order one dinner.", "zh":"One dinner.",
  "variants":["Could I get one dinner?", "One dinner, please."]},
 "diner-dinner-special": {"say":"I'll have the dinner special, please.", "zh":"Dinner special."},
 "diner-share": {"say":"Can I get one dinner to go?", "zh":"One dinner to go.",
  "variants":["One dinner to go, please.", "I'd like one dinner to go."]}
}

static func for_trip(entry,with_ruby):
 if with_ruby:return entry
 var card=entry.duplicate()
 var note=LIST[entry.id]
 card.cue=note[0]
 card.cue_zh=note[1]
 card.merge(PERSONAL.get(entry.id,{}),true)
 return card
