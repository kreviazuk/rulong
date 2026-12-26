extends RefCounted

# Stable furniture ID -> example, translation, first-person clue.
const LINES={
 "pot":["Put the lid on the soup pot.","Cover the soup pot.","I hold a big batch of stew under my lid."],
 "pan":["Crack an egg into the frying pan.","Break an egg into the pan.","I have a long handle and a sizzling egg."],
 "kettle":["I'll put the kettle on for tea.","I'll boil water for tea.","I boil water and pour it through my spout."],
 "toaster":["Pop two slices of bread in the toaster.","Toast two slices of bread.","I pop your bread up when it's golden."],
 "coffee":["Fill the coffee maker with water.","The coffee maker needs water.","I brew a hot drink from ground beans."],
 "blender":["Let's make a smoothie in the blender.","Blend some fruit for a smoothie.","I use spinning blades to mix fruit and milk."],
 "rice":["The rice cooker is keeping dinner warm.","Dinner is staying warm in the rice cooker.","I steam grains and keep them warm."],
 "oven":["Take the muffins out of the oven.","The muffins are ready to come out.","I bake cakes behind a glass door."],
 "board":["Chop the tomatoes on the cutting board.","Use the board to cut the tomatoes.","I protect the counter when you chop food."],

 "sofa":["There's room for all three of us on the sofa.","We can all sit on this sofa.","I have three soft seats in a row."],
 "armchair":["I love to curl up in this armchair.","This chair is a cozy spot to read.","I'm a cozy padded seat for just one."],
 "table":["Set your mug on the coffee table.","Set your cup on the low table.","I'm low and hold a mug and a magazine."],
 "rug":["Let's roll out the rug.","Unroll the rug on the floor.","I lie flat and keep your feet warm."],
 "lamp":["Could you switch on the floor lamp?","Could you switch on the standing lamp?","I stand tall and light up a dark corner."],
 "tv":["What's on TV tonight?","What can we watch on TV tonight?","I show you cartoons and the evening news."],
 "tank":["The fish tank needs fresh water.","The fish need fresh water.","I have glass walls and tiny swimmers."],
 "kitty":["Hug the cat cushion while we read.","Cuddle the cat pillow while we read.","I'm soft with whiskers, but I can't meow."],
 "plant":["Does this houseplant need more sun?","Does this plant need more light?","I grow new leaves when you care for me."],

 "bed":["Let's put clean sheets on the bed.","Let's put clean sheets on the bed.","I have pillows and a blanket for sleeping."],
 "stand":["Leave my glasses on the nightstand.","Leave my glasses by the bed.","I hold a little light beside your bed."],
 "wardrobe":["Hang your coat in the wardrobe.","Put your coat on a hanger in the closet.","I keep coats on hangers behind two doors."],
 "dresser":["I brush my hair at the dresser.","I brush my hair at the vanity.","I have a mirror and drawers for your comb."],
 "bear":["My teddy bear needs a hug.","My teddy wants a cuddle.","I'm a furry toy with two round ears."],
 "chair":["Pull up a chair and sit with me.","Get a chair and sit beside me.","I have a back and slide under a desk."],
 "desk":["I do my homework at this desk.","This is where I study.","I hold an open notebook and a study light."],
 "bookshelf":["Put the storybook back on the bookshelf.","Return the book to its shelf.","I keep four rows of novels in order."],
 "cart":["Roll the book cart over here, please.","Bring the book cart over here.","I carry your favorite stories on wheels."],

 "canvas":["Set the canvas on the easel.","Set the canvas on the easel.","I hold your painting up as you work."],
 "globe":["Can you find Japan on the globe?","Can you point to Japan on the globe?","I'm a round map you can spin."],
 "piano":["I practice the piano after school.","I play piano after school.","I make music with black and white keys."],
 "computer":["I write code at my computer desk.","I use the desk for coding.","I hold a monitor and a keyboard."],
 "runner":["I walk on the treadmill on rainy days.","When it rains, I walk on the treadmill.","I let you run indoors without moving ahead."],
 "bath":["Fill the bathtub with warm water.","Run a warm bath.","I let you soak in warm water and bubbles."],
 "toilet":["Please flush the toilet when you're done.","Remember to flush the toilet.","I have a seat and a bowl that you flush."],
 "maple_fox":["I won this Maple fox plush at the arcade.","The arcade prize was a Maple Fox.","I'm a cuddly prize with two pointy ears."]}
