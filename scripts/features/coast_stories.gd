extends RefCounted

const PEOPLE = [
 {"id": "zoe", "name": "Zoe", "role": "Florist", "area": "Café"},
 {"id": "theo", "name": "Theo", "role": "Bike Courier", "area": "Coast Avenue"},
 {"id": "finn", "name": "Finn", "role": "Artist", "area": "Marina"}
]

# Keep one story and one learning key per encounter. Only change lines
# that refer to two visitors when Alex is exploring on his own.
const SOLO = {
 "ribbon-knot": {
  "zh": "Can you keep the ribbon in place?",
  "answer": "Sure, I'll hold it while you tie the bow.",
  "meaning": "I'll steady it while you make the bow.",
  "others": ["Sure, I'll count the boats.", "I can check the address."],
 },
 "morning-ladybug": {"zh": "Where's the little bug on my flowers?"},
 "parcel-number": {
  "zh": "What's the house number on the parcel?",
  "others": ["I can tie the ribbon.", "I see three sailboats."],
  "thanks_zh": "You found the right house. Thanks!",
 },
 "puddle-detour": {"others": ["I can count the petals.", "The shop opens at nine."]},
 "breezy-sketchbook": {
  "zh": "Could you hold the corner of my sketchbook?",
  "answer": "Sure! I'll keep the page flat for you.",
  "meaning": "I'll stop the page from moving.",
  "others": ["I can read the label.", "Let's count the streetlights."],
 },
 "morning-sails": {
  "zh": "How many boats are by the pier?",
  "answer": "One, two, three! I see three sailboats.",
  "meaning": "I count three!",
 },
 "sunset-water": {"others": ["I'll hold the page still.", "The label says number twelve."]},
}

const EVENTS = [
 {
  "id": "ribbon-knot",
  "who": 0,
  "when": "any",
  "title": "A Bow for the Bouquet",
  "ask": "Can you hold this ribbon around the flowers?",
  "zh": "Can you two keep this ribbon in place?",
  "answer": "Sure, we'll hold it while you tie the bow.",
  "meaning": "We'll steady it while you tie the bow.",
  "others": ["Sure, we'll count the boats.", "We can check the address."],
  "thanks": "Look at the bow we made together!",
  "thanks_zh": "We made a lovely bow together!"
 },
 {
  "id": "morning-ladybug",
  "who": 0,
  "when": "morning",
  "title": "Good Morning, Ladybug",
  "ask": "Can you spot the ladybug on my bouquet?",
  "zh": "Can you two see a little bug on my flowers?",
  "answer": "Yes! It's napping on that yellow daisy.",
  "meaning": "It's asleep on the yellow flower.",
  "others": ["Yes, the shop is open.", "There's a boat by the pier."],
  "thanks": "Shall we let our little guest sleep in?",
  "thanks_zh": "Let's let it rest a bit longer."
 },
 {
  "id": "evening-lantern",
  "who": 0,
  "when": "evening",
  "title": "Lantern Flowers",
  "ask": "How do my flowers look under this lamp?",
  "zh": "Do the flowers look nice in this light?",
  "answer": "The warm light makes every petal glow!",
  "meaning": "Every petal is glowing!",
  "others": ["The sail is white.", "The box feels light."],
  "thanks": "They're like tiny lanterns, aren't they?",
  "thanks_zh": "They look like little lights!"
 },
 {
  "id": "awning-drips",
  "who": 0,
  "when": "rain",
  "title": "Dry Petals",
  "ask": "Is any rain dripping onto my bouquet?",
  "zh": "Are my flowers getting wet?",
  "answer": "No, it's dry under the awning.",
  "meaning": "The awning keeps them dry.",
  "others": ["The boats are by the pier.", "The parcel goes next door."],
  "thanks": "Good, the paper won't get soggy!",
  "thanks_zh": "That means the wrapping paper is safe!"
 },
 {
  "id": "parcel-number",
  "who": 1,
  "when": "any",
  "title": "The Right Door",
  "ask": "Can you read the number on this package?",
  "zh": "Which house is this parcel for?",
  "answer": "It says twelve, just like that door!",
  "meaning": "It's number twelve, the same as that house!",
  "others": ["We can tie the ribbon.", "We see three sailboats."],
  "thanks": "Thanks for helping me find the right door!",
  "thanks_zh": "You two found the right house. Thanks!"
 },
 {
  "id": "morning-open-sign",
  "who": 1,
  "when": "morning",
  "title": "Open for Business",
  "ask": "I've got a delivery. Is the shop open yet?",
  "zh": "Can I deliver this package yet?",
  "answer": "Yes, the sign says it's open!",
  "meaning": "Yes, the sign says Open.",
  "others": ["The parcel is dry.", "Your hat looks great."],
  "thanks": "Great, I can drop off this package now!",
  "thanks_zh": "Now I can make my delivery!"
 },
 {
  "id": "evening-parcel-arrow",
  "who": 1,
  "when": "evening",
  "title": "This Way Up",
  "ask": "Is this package upside down?",
  "zh": "Is the parcel the wrong way up?",
  "answer": "No, the arrow's pointing straight up!",
  "meaning": "No! The arrow points up.",
  "others": ["The flowers smell sweet.", "There's a cloud over the bay."],
  "thanks": "Good, there's a cake inside!",
  "thanks_zh": "Good! There's a cake inside."
 },
 {
  "id": "puddle-detour",
  "who": 1,
  "when": "rain",
  "title": "Puddle Detour",
  "ask": "How can I get around that puddle?",
  "zh": "Where can I walk to avoid the water?",
  "answer": "There's a dry spot by the wall.",
  "meaning": "Try the dry spot by the wall.",
  "others": ["We can count the petals.", "The shop opens at nine."],
  "thanks": "Great, my package and my socks will stay dry!",
  "thanks_zh": "My socks and parcel will stay dry!"
 },
 {
  "id": "breezy-sketchbook",
  "who": 2,
  "when": "any",
  "title": "A Breezy Sketch",
  "ask": "Could you hold down this corner of my sketchbook?",
  "zh": "Can you two hold my sketchbook still?",
  "answer": "Sure! We'll keep the page flat for you.",
  "meaning": "We'll hold the page down.",
  "others": ["We can read the label.", "Let's count the streetlights."],
  "thanks": "Now the wind can't turn the page!",
  "thanks_zh": "Now the wind can't turn the page!"
 },
 {
  "id": "morning-sails",
  "who": 2,
  "when": "morning",
  "title": "Morning Sails",
  "ask": "Can you count the sailboats by the pier?",
  "zh": "How many boats can you two see by the pier?",
  "answer": "One, two, three! We see three sailboats.",
  "meaning": "We count three!",
  "others": ["There's a bow on the bouquet.", "The sketchbook is blue."],
  "thanks": "I'll draw all three in my sketchbook!",
  "thanks_zh": "I'll draw all three of them."
 },
 {
  "id": "sunset-water",
  "who": 2,
  "when": "evening",
  "title": "Sunset Colors",
  "ask": "What colors should I use to paint the sunset?",
  "zh": "Which colors should I use for the sunset?",
  "answer": "Try peach and gold like the glowing water!",
  "meaning": "Peach and gold, like the water!",
  "others": ["We'll hold the page still.", "The label says number twelve."],
  "thanks": "Look, even the sails are glowing now!",
  "thanks_zh": "Even the sails are glowing now!"
 },
 {
  "id": "raindrop-cloud",
  "who": 2,
  "when": "rain",
  "title": "A Cloud in the Rain",
  "ask": "What does this raindrop in my sketchbook look like?",
  "zh": "What does this drop on my page remind you of?",
  "answer": "It looks like a fluffy rain cloud!",
  "meaning": "A soft, fluffy cloud!",
  "others": ["The boats are tied up.", "The flowers are under the awning."],
  "thanks": "The rain just finished my picture for me!",
  "thanks_zh": "The rain added the finishing touch!"
 }
]

static func dialogue(index:int,with_ruby:bool)->Dictionary:
 var row=EVENTS[index]
 if with_ruby or not SOLO.has(row.id):return row
 return row.merged(SOLO[row.id],true)
