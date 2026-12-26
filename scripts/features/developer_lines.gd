extends RefCounted

# The index matches the permanent ticket number in tickets.json, starting at 101.
static var tickets=JSON.parse_string(FileAccess.get_file_as_string("res://data/tickets.json"))
const CHANGES=[
 {"value":35,
  "request":["Can we offer free delivery on orders of $35 or more?","Free delivery from $35?"],
  "reply":["Got it. Delivery will be free on orders of at least $35.","Include $35."],
  "opposite":["Sure. Only orders over $35 will get free delivery.","Above $35 only."],
  "tip":"Or more includes $35.",
  "check":["Does an order of exactly $35 qualify?","Exactly $35?"],
  "result":["Yes. The test shows free delivery at exactly $35.","Yes, free at $35."],
  "wrong":["No. The customer still pays for delivery at $35.","No, still charged."],
  "release":["Tests passed. Orders of $35 or more get free delivery.","Passed. Free from $35."]},
 {"value":14,
  "request":["Let's limit junior tickets to children under 14.","Child tickets under 14."],
  "reply":["Sure. Junior tickets are only for children under 14.","Below 14 only."],
  "opposite":["I'll allow junior tickets for ages 14 and under.","Include age 14."],
  "tip":"Under 14 excludes age 14.",
  "check":["Can someone buy a junior ticket on their 14th birthday?","On a 14th birthday?"],
  "result":["No. The test rules out anyone who has turned 14.","No, age 14 excluded."],
  "wrong":["Yes. They can still get a junior ticket at 14.","Yes, include age 14."],
  "release":["Tests passed. Only kids under 14 can get junior tickets.","Passed. Under 14 only."]},
 {"value":8,
  "request":["Please send an alert when we have 8 items or fewer left.","Alert at 8 or fewer."],
  "reply":["Got it. We'll send an alert at 8 items or fewer.","Include 8."],
  "opposite":["I'll wait until stock drops below 8 items.","Below 8 only."],
  "tip":"Or fewer includes 8.",
  "check":["Will we get an alert with exactly 8 items left?","Exactly 8?"],
  "result":["Yes. The alert went out with exactly 8 left.","Yes, alert sent."],
  "wrong":["No. The alert only goes out when we get down to 7.","No, first alert at 7."],
  "release":["All tests passed. We now get alerts at 8 items or fewer.","Passed. Alert at 8 or fewer."]},
 {"value":5,
  "request":["Charge a fee only if a book is over 5 days overdue.","Fee after 5 days late."],
  "reply":["Understood. Fees apply only after 5 full days.","Over 5 days only."],
  "opposite":["I'll start charging on the fifth day.","Start on day 5."],
  "tip":"Over 5 means fees start on day 6.",
  "check":["Is there a fee if the book is exactly 5 days late?","Exactly 5 days?"],
  "result":["No. The test shows no fee on day 5.","No fee yet."],
  "wrong":["Yes. The test shows a fee on day 5.","Fee starts on day 5."],
  "release":["Tests passed. Late fees start on the sixth day.","Passed. Charge from day 6."]},
 {"value":10,
  "request":["Let's allow groups of up to 10 to book the meeting room.","Room limit of 10."],
  "reply":["Got it. The room can be booked for up to 10 people.","Up to 10."],
  "opposite":["I'll only allow groups of fewer than 10.","Below 10 only."],
  "tip":"Up to 10 includes 10.",
  "check":["Did a group of exactly 10 get a booking?","Group of 10?"],
  "result":["Yes. The booking went through for all 10 people.","Booking accepted."],
  "wrong":["No. A group of 10 was turned down.","Booking refused."],
  "release":["Tests passed. Groups of up to 10 can book the room.","Passed. Up to 10 guests."]},
 {"value":8,
  "request":["Keep the express lane for baskets with fewer than 8 items.","Express under 8 items."],
  "reply":["Sure. Only baskets with under 8 items can use it.","Below 8 only."],
  "opposite":["I'll let shoppers with 8 items or fewer use it.","Include 8."],
  "tip":"Fewer than 8 means 7 at most.",
  "check":["Can I use the express lane with exactly 8 items?","Exactly 8 items?"],
  "result":["No. The test blocked a basket with 8 items.","Express denied."],
  "wrong":["Yes. The test let all 8 items through.","Express allowed."],
  "release":["Tests passed. The express lane now takes 7 items or fewer.","Passed. Maximum 7 items."]},
 {"value":120,
  "request":["Let's give a voucher to members with at least 120 points.","Coupon at 120 points."],
  "reply":["Sure. Members qualify when they reach 120 points.","Include 120."],
  "opposite":["I'll require more than 120 points for a voucher.","Over 120 only."],
  "tip":"At least includes exactly 120.",
  "check":["Did a member with exactly 120 points get a voucher?","Exactly 120?"],
  "result":["Yes. The voucher was issued at exactly 120 points.","Coupon issued."],
  "wrong":["No. A member with 120 points missed out.","No coupon."],
  "release":["Tests passed. Members get a voucher at 120 points or more.","Passed. Coupons from 120."]},
 {"value":23,
  "request":["Add an extra fee only for bags weighing over 23 kg.","Fee over 23 kg."],
  "reply":["Got it. Only bags over 23 kg will cost extra.","Above 23 kg only."],
  "opposite":["I'll charge extra for bags weighing 23 kg or more.","Include 23 kg."],
  "tip":"Over 23 kg excludes 23 kg.",
  "check":["Did the test add a fee for a bag weighing exactly 23 kg?","Exactly 23 kg?"],
  "result":["No. There was no extra charge at exactly 23 kg.","No extra fee."],
  "wrong":["Yes. A 23 kg bag triggered the extra fee.","Extra fee charged."],
  "release":["Tests passed. Only bags over 23 kg cost extra.","Passed. Fee over 23 kg."]}
]

static func original(i):
 return tickets[i].duplicate()

static func revised(i):
 var t=original(i)
 var change=CHANGES[i]
 t.previous=t.value
 t.value=change.value
 # A step of one can make two different inequalities equivalent on integers.
 t.step=absi(int(t.previous)-t.value)
 t.en=change.request[0]
 t.cn=change.request[1]
 t.done=change.release[0]
 t.wrong=change.opposite[0]
 return t

static func question(i,step):
 var c=CHANGES[i]
 var t=tickets[i]
 var old=[t.done,t.cn]
 match step:
  "change":
   return {"ask":c.request[0],"cn":c.request[1],"answers":[c.reply,c.opposite,old],"tip":c.tip}
  "review":
   return {"ask":c.check[0],"cn":c.check[1],"answers":[c.result,c.wrong,
    ["I only checked values far from the cutoff.","Tested far from cutoff only."]],"tip":c.tip}
 var outdated=["Tests passed. "+[
  "Orders of $30 or more get free delivery.",
  "Only kids under 12 can get junior tickets.",
  "We now get alerts at 5 items or fewer.",
  "Late fees start on the eighth day.",
  "Groups of up to 8 can book the room.",
  "The express lane now takes 9 items or fewer.",
  "Members get a voucher at 100 points or more.",
  "Only bags over 20 kg cost extra."][i],"Pass · "+old[1]]
 return {"ask":"What did you verify before this release?","cn":"What did you check?",
  "answers":[c.release,outdated,["I changed the rule but haven't run the tests yet.","Rule changed. No tests."]],
  "tip":"Use the new rule and test results."}

# Plain-language reading of a passing comparison at its exact cutoff.
static func boundary(i,value):
 return ["Free delivery at $%d","No child ticket at age %d","Alert at %d left",
  "No fee on day %d","Booking allowed for %d","No express with %d items",
  "Coupon at %d points","No fee at %d kg"][i]%int(value)
