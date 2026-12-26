extends RefCounted

# Life.PEOPLE IDs. Keep the two choices in the same order as their replies
# so that the same conversation can be read again from a saved trip.
const STORIES={
 1:{ # Mia
  "start":["I tried drawing a campfire in milk foam.","I made a picture of a fire on my coffee."],
  "ask":["It looks like a fox. Can we save it?","Can we fix the fox shape?"],
  "choices":[["Give it a fluffy tail.","Draw a soft, bushy tail."],
             ["Add two logs underneath.","Draw firewood below it."]],
  "replies":[["A little cinnamon would make it a red fox!","Cinnamon will give it some color!"],
             ["Oh! The ears could be little flames.","The ears can look like fire!"]]},
 2:{ # Arthur
  "start":["I still have Dad's dented camping mug.","I kept my father's old, bent cup."],
  "ask":["Can you guess why it smells like mint?","Why does it smell so fresh?"],
  "choices":[["Was mint tea his favorite?","Did he like drinking mint tea?"],
             ["Did you plant mint in it?","Are you growing herbs in it?"]],
  "replies":[["It was. I grow my mint in his old mug now.","Yes! His cup is a planter now."],
             ["Yes! The handle makes it easy to move.","Yes! The handle makes it easy to move."]]},
 3:{ # Kai
  "start":["A kid called my bananas a bunch of moons.","A kid thought my bananas looked like moons."],
  "ask":["What could I sell as stars?","What fruit could be stars?"],
  "choices":[["Star fruit, of course!","Try star fruit."],
             ["Little yellow grapes.","Try little golden grapes."]],
  "replies":[["One slice per star. I'll need a bigger sky!","Each slice is a star. What a sky!"],
             ["Perfect. You can buy a whole constellation!","A whole bunch of stars at once!"]]},
 4:{ # Olivia
  "start":["A guest sent a postcard from this very spot.","A guest sent me a card from this very spot."],
  "ask":["It says, 'Save me a seat.' What do I write back?","They want a seat. What should I write?"],
  "choices":[["There's room by the fire.","There's room near the fire."],
             ["The gulls got here first!","A bird got there first!"]],
  "replies":[["I'll draw a little chair next to our tent.","I'll draw a seat by our tent."],
             ["I'll draw one with a napkin around its neck.","I'll draw a gull all ready to eat."]]},
 5:{ # Louis
  "start":["I baked bear-shaped buns for my first campout.","I made bear-shaped rolls on my first trip."],
  "ask":["By dinner, every ear was gone. Who ate them?","Who ate the ears before dinner?"],
  "choices":[["You got hungry on the hike.","Did you need a snack on the way?"],
             ["Mice with a sweet tooth?","Was it a mouse with a sweet tooth?"]],
  "replies":[["Guilty! I can't resist those crispy edges.","It was me! I love the crust."],
             ["One big mouse in a baker's hat. Me!","A big mouse in a baker's hat. Me!"]]},
 6:{ # Chloe
  "start":["My sea puzzle is down to one last wave.","One last wave will finish my puzzle."],
  "ask":["Who should I save that piece for?","Who should put in the last piece?"],
  "choices":[["Let's put it in together.","Let's finish it together."],
             ["Someone who had a rough day.","Save it for someone having a bad day."]],
  "replies":[["One finger each. I love that little click.","One finger each! I love that click."],
             ["Maybe I'll leave it in the waiting room.","I'll take it to the waiting room."]]},
 7:{ # Emma
  "start":["My sock dragon is scared of campfires.","My sock puppet is scared of the fire."],
  "ask":["What could I whisper to him?","How can I comfort him?"],
  "choices":[["It's just a dragon's sneeze.","Tell him a dragon sneezed."],
             ["You can hide in my pocket.","He can hide in my pocket."]],
  "replies":[["He says that dragon needs a big tissue.","He says that dragon needs a huge tissue."],
             ["He's peeking out. That's a big step for him.","He's brave enough to peek out now."]]},
 8:{ # Hugo
  "start":["My bike squeaked all the way to camp.","My bike made a noise all the way here."],
  "ask":["A bird sang back. Should I fix the squeak?","A bird sang along. Should I fix the bike?"],
  "choices":[["Yes. Learn the tune first.","Yes, but learn the song first."],
             ["Keep the duet going.","Let them sing together."]],
  "replies":[["I'll whistle it on the way home.","I'll whistle the tune on the ride home."],
             ["Fine. The bird can pedal next time.","Next time the bird can pedal!"]]},
 9:{ # Leo
  "start":["My lucky coin has an owl on one side.","My coin has a picture of an owl."],
  "ask":["There's a bat on the other. Who gets the tent?","There's a bat too. Who gets the tent?"],
  "choices":[["The owl. It brought a book.","The owl came ready to read."],
             ["The bat. It can hang inside.","The bat can sleep upside down."]],
  "replies":[["I'll lend it my little reading light.","It can borrow my reading light."],
             ["Good. More floor space for us.","More floor space for us!"]]},
 10:{ # Rosa
  "start":["I once found tiny paw prints in my tent.","I once saw tiny tracks in my tent."],
  "ask":["Both my socks were missing. Any suspects?","Who took my socks?"],
  "choices":[["A fox with cold feet.","Maybe a fox with cold feet."],
             ["A squirrel gathering nuts.","Maybe a squirrel collecting nuts."]],
  "replies":[["Then it still needs two more socks.","It'll need another pair!"],
             ["Two little bags with room for acorns!","My socks make great bags for nuts."]]},
 11:{ # Daisy
  "start":["Those sparks remind me of Mom's sunflowers.","The sparks remind me of Mom's flowers."],
  "ask":["What color makes you think of home?","What color makes you think of home?"],
  "choices":[["The gold of a kitchen light.","Warm yellow lights in the kitchen."],
             ["The blue of an old quilt.","The blue of an old blanket."]],
  "replies":[["I can almost see someone waving us in.","I can almost see someone waving us in."],
             ["I know a little blue flower just that soft.","I know a soft flower in that shade."]]},
 12:{ # Oscar
  "start":["Nine of us once shared a tiny camp table.","Nine of us once shared a tiny camp table."],
  "ask":["How many plates do you think we had?","How many plates did we have?"],
  "choices":[["Nine, I hope!","One each, I hope!"],
             ["One very big one?","Did you all share one?"]],
  "replies":[["Just one. Luckily, we had nine forks!","Only one, but we each had a fork!"],
             ["Exactly! We ate our way to the middle.","Yes! We ate our way to the middle."]]},
 13:{ # June
  "start":["As a kid, I drew maps for lost stars.","As a kid I drew directions for lost stars."],
  "ask":["Where should I mark our campsite?","Where should I draw our tents?"],
  "choices":[["At the end of the Milky Way.","Where the Milky Way ends."],
             ["Right under a shooting star.","Below a shooting star."]],
  "replies":[["I'll add a bridge so they can cross over.","I'll add a bridge so they can visit."],
             ["I'd better use a pencil. They move fast!","I'll need a pencil. They move so fast!"]]},
 14:{ # Eli
  "start":["A boy asked me how to step into a painting.","A boy wanted to step into my painting."],
  "ask":["How would you get into a picture of our camp?","How would you enter a painted camp?"],
  "choices":[["I'd follow my nose to dinner.","I'd follow the smell of food."],
             ["I'd slip in with the shadows.","I'd slip in with my shadow."]],
  "replies":[["Right through the frame and up to the grill!","Right through the frame to the food!"],
             ["I'd look for your shadow by the fire.","I'll look for your shadow by the fire."]]},
 15:{ # Ben
  "start":["I used to make train tickets for my toys.","I used to let my toys ride the train."],
  "ask":["Want a seat on the Campfire Express?","Want a ride on my camp train?"],
  "choices":[["Two window seats, please.","Two seats with a view, please."],
             ["Can my bear come too?","May my teddy come too?"]],
  "replies":[["Two? Oh, one's for me. I'll get my bag.","Oh, one's for me! I'll get my bag."],
             ["Of course. Bears travel free after dinner.","Of course! Bears ride free after dinner."]]},
 17:{ # Frank
  "start":["I reached for a shell and it walked away.","A shell moved just as I went to pick it up."],
  "ask":["What do you say to a shy hermit crab?","What would you tell the little crab?"],
  "choices":[["Sorry, I should've knocked.","Sorry I didn't knock first."],
             ["I love what you've done here.","I like your home!"]],
  "replies":[["It waved one claw as if to say, 'Come in!'","It waved me in with its claw!"],
             ["That striped roof really suits it.","That striped roof looks good on it."]]},
 18:{ # Ivy
  "start":["I came in last on my first trail run.","I came last in my first trail race."],
  "ask":["Know what got me across the finish line?","What kept me running?"],
  "choices":[["Did someone wait for you?","Was someone waiting at the finish?"],
             ["Could you smell dinner?","Could you smell the food?"]],
  "replies":[["The whole team. They ran the last bit twice.","My team ran back to finish with me."],
             ["Better. I heard the whole team cheering!","Even better! I heard my team cheering."]]},
 19:{ # Noah
  "start":["I recorded the waves here last year.","I made a recording of the sea last year."],
  "ask":["Can you guess which sound I almost cut out?","What did I almost edit out?"],
  "choices":[["Was it the wind?","Did you hear the wind?"],
             ["Let me guess. You sneezed.","Was it a sneeze?"]],
  "replies":[["My sneeze! It came right on the beat.","I sneezed right on the beat!"],
             ["Twice! The second one got a gull to join in.","Twice! A gull joined in the second time."]]},
 20:{ # Lily
  "start":["I used up all my orange on the sunset.","I used all my orange paint on the sunset."],
  "ask":["How can I paint our campfire now?","How can I paint our fire now?"],
  "choices":[["Paint the glow on our faces.","Show the light on our faces."],
             ["Want some ketchup?","How about ketchup?"]],
  "replies":[["I can do that with a little pink and gold.","A bit of pink and gold will do."],
             ["Only if you promise not to eat my painting!","Only if you promise not to eat it!"]]}
}

static func story(who:int)->Dictionary:
 return STORIES.get(who,{})
