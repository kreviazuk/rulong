extends RefCounted

# Leave the three approaches visible. The intermediate stops are labelled on
# the seaward side between the club labels, with pins on the actual deck.
const OFFSETS={
 "festival":Vector2(-33,-38),"grooming":Vector2(-22,-38),
 "camp":Vector2(1,-38),"islet":Vector2(20,-38),
 "league":Vector2(-48,39),"foodtruck":Vector2(5,54),
 "forecast":Vector2(0,39),"craft":Vector2(-12,54),"marina":Vector2(35,39)}

static func reserve(view,harbor,occupied):
 for x in harbor.LINKS:
  var start=view.screen(Vector2(x-2.5,16.))
  var end=view.screen(Vector2(x+2.5,33.))
  occupied.append(Rect2(start,end-start))
