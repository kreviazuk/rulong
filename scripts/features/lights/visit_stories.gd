extends RefCounted

# A saved reply refers to the original scene and choice. Keep these indices
# stable even when adding more stories. Rows come in morning/noon/night sets.
# Choice fields: action, minutes, expense, skill, receipt, next-day note,
# return gift (groceries, cash or a skill), optionally invite the visitor in.
const SCENES=[
 ["A loose screw","My basket drops off when I ring the bell. Got a wrench?",
  ["Fix the bike",30,0,"coding","Three rings and the basket held firm.","First delivery, cake! Yours is in the basket.","food"],
  ["Visit the bike shop",15,4,"sport","We pushed it through the breeze. The mechanic replaced the screw.","The part was free. Here's your change and a little thank-you.","cash"]],
 ["Runaway suds","The laundry room is full of bubbles. Who used the whole bag?",
  ["Add a scoop",25,0,"coding","We drew a red line on the scoop.","Perfect measure! Have this waterproof parts box.","coding"],
  ["Mop up",15,0,"sport","We finally caught the last bubble.","Our photo in bubble hats is up in the laundry room.","painting"]],
 ["Upstairs drummer","That thumping at night is drum practice upstairs. Hear it too?",
  ["Rehearse together",30,0,"music","The drummer agreed to use a practice pad at night.","We saved you two front-row seats in the square.","music"],
  ["Give a soft mat",10,5,"","The floor was still. So was the tea.","We slept so well! Here’s everyone's share for the mat.","cash"]],
 ["What's that smell?","My first maple rolls! Try one. What's missing?",
  ["Invite in for tea",25,0,"cooking","Hot tea brought out the maple scent.","Sea salt worked! The first box is yours.","food",true],
  ["Try one outside",10,0,"","Sticky fingers, big smiles and a neatly folded bag.","Sold out! Here are my handwritten baking notes.","cooking"]],
 ["Power cut","Repairs cut the power. My ice pops are melting! Any ideas?",
  ["Share them",25,0,"sport","An ice pop party broke out just in time.","The kids drew you a picture of our ice pop party.","painting"],
  ["Borrow a cooler",15,3,"","Together we filled the cooler next door.","Power's back! These are yours. Freeze them soon.","food"]],
 ["A late surprise","The lighthouse keeper's still on duty. Join our surprise party?",
  ["Draw a card",25,0,"painting","We drew ourselves in the lighthouse windows.","He put it by his telescope and saved you some cake.","food"],
  ["Lead the song",15,0,"music","Our voices carried. A telescope turned our way.","He sent a handwritten book of seaside rhymes. Let's learn them!","music"]],
 ["A furry visitor","A ginger cat followed me home. The name's worn off. Can you help?",
  ["Look for clues",20,0,"coding","A closer look at the collar revealed a phone number.","The cat's home! Please take this little gift.","cash",true],
  ["Make a poster",25,0,"painting","The owner came just as we drew the whiskers.","The owner sent brushes for your next cat portrait.","painting"]],
 ["Charcoal cookies","We forgot the tray. Every cookie is burnt and tea starts soon!",
  ["Bake again",30,4,"cooking","The next batch had golden edges.","I saved two cookies and slipped in the new recipe.","food"],
  ["Make a fruit plate",15,0,"painting","Apple boats sailed past grape buoys.","Our plate made the local front page. Here's the clipping.","painting"]],
 ["Last bus in the rain","The bus is gone and my paper bag's soaked. Will you wait with me?",
  ["Offer shelter",25,0,"","We found dry towels and listened to the rain.","A shell survived in the bag. Try it as a guitar pick.","music",true],
  ["Share an umbrella",20,0,"sport","We splashed through puddles with the bag safe between us.","Sunny today! Fancy a walk? Here's a map.","sport"]],
 ["A green window","My new mint almost covers the window! Help me trim it?",
  ["Split the plants",20,0,"sport","Every seedling found a home.","New leaves! I picked a handful for your tea.","food"],
  ["Make mint sauce",25,2,"cooking","We sealed the jars. Our hands smelled cool and fresh.","The sauce sold well. Here's your share.","cash"]],
 ["Lost parcel","The sea breeze took the label. We know the street, but which house?",
  ["Ask around",25,0,"sport","Someone knew the parcel at the third house.","Thanks for walking half the street with me. Breakfast is on me!","food"],
  ["Check the tracking ID",15,0,"coding","A note from the sender led us to the florist.","The florist showed us how to track orders by number.","coding"]],
 ["One short","We're one short for the show in the square. No instrument needed!",
  ["Keep the beat",25,0,"music","Kids in the crowd clapped along.","When can you rehearse again? Here's our new rhythm.","music"],
  ["Set the lights",20,0,"painting","A little lighthouse appeared on the white curtain.","We got tips at curtain call. Here's your share.","cash"]]
]
