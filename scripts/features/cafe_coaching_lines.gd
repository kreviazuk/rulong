extends RefCounted

# The note recalls the actual ticket. Mia plays a new customer in the drill.
# Index zero is the best response before the choices are shuffled.
const LESSONS={
 "Sam":{
  "note":"Latte and blueberry muffin to go.",
  "ask":"Could I get a mocha and a croissant to go?",
  "cn":"Mocha and croissant to go.",
  "answers":[
   ["Sure. I'll pack both for you.","Pack both."],
   ["I'll bring both to your table.","Serve both here."],
   ["Just the croissant to go, then?","Pack only the croissant?"]
  ],
  "tip":"To go means pack both the drink and the snack."
 },
 "Lena":{
  "note":"Strawberry cake with two forks.",
  "ask":"We're sharing a muffin. Could we get two plates?",
  "cn":"One muffin to share on two plates.",
  "answers":[
   ["Of course. I'll get you two plates.","Bring two plates."],
   ["Sure. Two muffins on one plate.","Two muffins, one plate."],
   ["One plate and two forks, coming right up.","One plate with two forks."]
  ],
  "tip":"Two refers to plates. There's only one muffin."
 },
 "Dev":{
  "note":"Cold brew and a croissant for here.",
  "ask":"The tea is for here, but can I take the cookie to go?",
  "cn":"Tea for here. Cookie to go.",
  "answers":[
   ["Sure. I'll put just the cookie in a bag.","Bag only the cookie."],
   ["I'll pack the tea and the cookie together.","Pack both items."],
   ["Tea to go and the cookie for here, right?","Tea to go, cookie for here?"]
  ],
  "tip":"For here means dine in. Only the cookie goes in a bag."
 },
 "Kim":{
  "note":"Switch to mocha. Keep the cookie.",
  "ask":"Can I switch my tea to a latte and keep the muffin?",
  "cn":"Change tea to latte. Keep the muffin.",
  "answers":[
   ["A latte and the same muffin. Got it.","Latte with muffin."],
   ["I'll add a latte to your tea and muffin.","Add a latte to the order."],
   ["I'll swap the muffin for a latte.","Swap muffin for latte."]
  ],
  "tip":"Switch replaces a drink. Keep leaves the muffin alone."
 },
 "Robin":{
  "note":"Swap croissant for cinnamon roll. Keep tea.",
  "ask":"A cookie instead of the cake, please. Same coffee.",
  "cn":"Cookie instead of cake. Keep coffee.",
  "answers":[
   ["Coffee and a cookie, then.","Coffee and cookie."],
   ["Coffee and cake. No cookie.","Coffee and cake, no cookie."],
   ["I'll add a cookie to the coffee and cake.","Add a cookie to coffee and cake."]
  ],
  "tip":"The item after instead of is the one to replace."
 },
 "Ava":{
  "note":"Cappuccino instead. Keep the cake.",
  "ask":"Make that a tea, not a mocha. I'd still like the roll.",
  "cn":"Tea instead of mocha. Keep the roll.",
  "answers":[
   ["One tea and a cinnamon roll. Got it.","Tea with a roll."],
   ["One tea. I'll take the roll off.","Tea without a roll."],
   ["I'll add a tea to your mocha and roll.","Add tea to mocha and roll."]
  ],
  "tip":"Make that gives the new choice. Still keeps the roll."
 },
 "Iris":{
  "note":"Americano received. Muffin missing.",
  "ask":"I got my cake, but the tea I paid for is missing.",
  "cn":"Paid for tea. Only cake arrived.",
  "answers":[
   ["Sorry about that. I'll get your tea now.","Bring the missing tea."],
   ["Sorry. I'll bring another slice of cake.","Bring extra cake."],
   ["Would you like to buy a tea, too?","Sell another tea?"]
  ],
  "tip":"Paid for means the tea just needs to be served."
 },
 "Jules":{
  "note":"Latte instead of cold brew. Roll correct.",
  "ask":"The cake is right, but I ordered a latte, not tea.",
  "cn":"Got tea instead of latte. Cake correct.",
  "answers":[
   ["I'm sorry. I'll replace the tea with a latte.","Swap tea for latte."],
   ["Sorry. I'll get you a fresh cup of tea.","Remake the tea."],
   ["I'll swap the cake for a latte.","Swap cake for latte."]
  ],
  "tip":"Replace the drink with a latte. Keep the cake."
 },
 "Max":{
  "note":"Cake instead of croissant. Drink correct.",
  "ask":"I got a muffin instead of a cookie. The latte is fine.",
  "cn":"Muffin instead of cookie. Latte correct.",
  "answers":[
   ["Sorry. I'll bring the cookie right over.","Bring the cookie."],
   ["Sorry. I'll make you another latte.","Make another latte."],
   ["I'll bring a fresh muffin right away.","Replace the muffin."]
  ],
  "tip":"Got means received. The guest wanted a cookie."
 }
}
