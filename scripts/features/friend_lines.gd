extends RefCounted

# Life.PEOPLE IDs. Each entry holds an activity, a preference and a shared
# memory. Specific dishes, flowers and paintings can change on each visit.
const FRIENDS={
 1:[1, # Mia
  ["I love getting ideas for latte art while we arrange flowers.","Love · getting · flowers"],
  ["I keep trying to draw our little bouquet in milk foam.","Keep · trying · foam"]],
 2:[1, # Arthur
  ["I like making bouquets together and imagining where they'd go on my windowsill.","Making · bouquets · windowsill"],
  ["I can just picture our flowers in the sunshine beside my mint.","Picture · flowers · mint"]],
 3:[2, # Kai
  ["I love looking for funny animal shapes in paintings with you.","Love · looking · paintings"],
  ["I had a blast hunting for duck-shaped pears in those paintings with you!","Had · blast · paintings"]],
 4:[2, # Olivia
  ["I love guessing which paintings would make good postcards when we visit the museum.","Love · guessing · museum"],
  ["I'd send you a postcard of that painting we framed together.","Send · postcard · together"]],
 5:[0, # Louis
  ["I love grabbing a bite together and dreaming up new bread shapes.","Love · grabbing · shapes"],
  ["Our meal gave me an idea for tiny turtle buns!","Meal · gave · buns"]],
 6:[1, # Chloe
  ["I love arranging flowers with you because it feels like solving a puzzle.","Love · arranging · puzzle"],
  ["I felt so peaceful putting that bouquet together with you.","Felt · peaceful · together"]],
 7:[1, # Emma
  ["I love making bouquets together and giving each flower a silly puppet voice.","Love · making · voice"],
  ["I bet my sock puppets would fight over the ribbon we picked for our flowers!","Bet · sock · flowers"]],
 8:[0, # Hugo
  ["I like grabbing a bite with you after a long day fixing bikes.","Grabbing · bite · bikes"],
  ["I enjoyed our meal so much I forgot all about that stubborn bike chain.","Enjoyed · meal · chain"]],
 9:[2, # Leo
  ["I like finding tiny details in paintings with you, just like I do on coins.","Finding · tiny · coins"],
  ["I'd put the picture we framed together on a coin.","Put · picture · coin"]],
 10:[2, # Rosa
  ["I love hunting for clues in paintings with you.","Love · hunting · paintings"],
  ["I'm still wondering what clues we missed in that painting at the museum.","Still · wondering · museum"]],
 11:[1, # Daisy
  ["I love arranging flowers with you and finding colors as cheerful as sunflowers.","Love · arranging · sunflowers"],
  ["Every time I see that ribbon color, I smile and think of our bouquet.","Every · time · bouquet"]],
 12:[0, # Oscar
  ["I love sharing a meal with you because the stories get better with every bite.","Love · sharing · bite"],
  ["After that meal together, I'd save you a seat at the diner any day!","After · meal · day"]],
 13:[2, # June
  ["I like visiting the museum together to find landmarks for my little envelope maps.","Visiting · museum · maps"],
  ["The painting we framed together would look lovely on the back of an envelope.","Painting · framed · envelope"]],
 14:[2, # Eli
  ["I love seeing an exhibit together and imagining we could step inside a painting.","Love · seeing · painting"],
  ["I still want to step through that frame we chose and explore the painting with you.","Still · step · painting"]],
 15:[0, # Ben
  ["I like quiet meals with you when I can forget the train schedule.","Quiet · meals · schedule"],
  ["I nearly tucked the receipt from our meal in with my train tickets.","Nearly · tucked · tickets"]],
 17:[1, # Frank
  ["I like making bouquets with you and matching the petals to my seashells.","Making · bouquets · seashells"],
  ["I know just the shell to go with the flowers we arranged together.","Know · shell · together"]],
 18:[0, # Ivy
  ["I love refueling at the diner with a friend after a run.","Love · refueling · run"],
  ["I liked our meal so much I'm tempted to finish every run at the diner.","Liked · meal · diner"]],
 19:[0, # Noah
  ["I love hearing music in the clatter when we eat at the diner.","Love · hearing · diner"],
  ["I've been tapping out the rhythm I heard over our meal at the diner.","I've · been · diner"]],
 20:[1, # Lily
  ["I love picking colors for my next painting as we arrange flowers.","Love · picking · flowers"],
  ["I'm still trying to mix the exact shade of those petals in our bouquet.","Still · trying · bouquet"]]
}
const MEMORIES=[
 ["I loved catching up with you over a meal at Sunset Diner.","Loved · catching · diner"],
 ["I loved choosing a ribbon for the flowers we arranged together.","Loved · choosing · together"],
 ["I still remember the painting we framed together at the museum.","Still · remember · museum"]
]

static func favorite(who)->int:
 return FRIENDS[int(who)][0] if FRIENDS.has(int(who)) else -1

static func reason(who)->Array:
 return FRIENDS[int(who)][1] if FRIENDS.has(int(who)) else []

static func memory(who,kind)->Array:
 if not FRIENDS.has(int(who)) or int(kind)<0 or int(kind)>=MEMORIES.size():return []
 return FRIENDS[int(who)][2] if favorite(who)==kind else MEMORIES[int(kind)]
