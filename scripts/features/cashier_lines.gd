extends RefCounted

# The customer comments on the live receipt. Index zero is the best reply.
const COMPLAINTS={
 "missing":{
  "ask":"Excuse me, I don't think you scanned this one.",
  "cn":"Missed item.",
  "answers":[
   ["Thanks for catching that. I'll scan it now.","Scan it now."],
   ["I'll take it off your bill.","Remove it."],
   ["The discount is already included.","Already discounted."]
  ],
  "tip":"Thank them, then scan the missing item."
 },
 "extra":{
  "ask":"There's an item on my bill that isn't mine.",
  "cn":"Wrong item on bill.",
  "answers":[
   ["Sorry about that. I'll take it off your bill.","Remove it."],
   ["I'll ring that one up for you now.","Scan it."],
   ["I'll put it in a separate bag for you.","Bag it separately."]
  ],
  "tip":"Take it off means remove a charge."
 },
 "coupon":{
  "ask":"Did my coupon go through? The total hasn't changed.",
  "cn":"Coupon didn't work?",
  "answers":[
   ["Sorry, I missed it. I'll apply it now.","Apply discount."],
   ["It went through. That's the discounted total.","Already discounted."],
   ["I'll remove the item from your order.","Remove item."]
  ],
  "tip":"Go through means take effect."
 },
 "short":{
  "ask":"I don't think I got enough change. Could you check?",
  "cn":"Too little change?",
  "answers":[
   ["Sorry. Let me count it again and make up the rest.","Count again and pay the difference."],
   ["Could you give me the extra change back?","Ask for money back."],
   ["I'll add the difference to your bill.","Add it to the bill."]
  ],
  "tip":"Count again and give the missing amount."
 },
 "over":{
  "ask":"Hang on, I think you gave me too much change.",
  "cn":"Too much change?",
  "answers":[
   ["Thanks for telling me. Let's count it again.","Thank them and recount."],
   ["Sorry, I still owe you a little more.","Give more change."],
   ["That's fine. You can keep the extra cash.","Let them keep it."]
  ],
  "tip":"Too much change means you should count again."
 }
}

# Kai's hypothetical cases never depend on the basket or cash in the till.
const EXAM=[
 [
  {
   "ask":"What would you say if a barcode wouldn't scan?",
   "cn":"Barcode won't scan.",
   "answers":[
    ["One moment, please. I'll enter the code by hand.","Enter manually."],
    ["I'll scan a similar item instead.","Scan a similar item."],
    ["It must be free. I'll put it in your bag.","Bag for free."]
   ],
   "tip":"By hand means manually."
  },
  {
   "ask":"What if you scanned the same carton of milk twice?",
   "cn":"Milk scanned twice.",
   "answers":[
    ["I'd void one charge and check the total.","Cancel one charge."],
    ["I'd take both charges off the bill.","Remove both."],
    ["I'd charge for two and bag just one.","Charge twice for one."]
   ],
   "tip":"Void just the extra charge."
  }
 ],
 [
  {
   "ask":"A coupon is valid only on tea. What if they buy just coffee?",
   "cn":"Tea coupon for coffee?",
   "answers":[
    ["I'd explain that the coupon only covers tea.","Tea only."],
    ["I'd apply it to any hot drink.","All hot drinks."],
    ["I'd ring up the coffee as tea.","Ring up as tea."]
   ],
   "tip":"Only on tea limits the discount to tea."
  },
  {
   "ask":"What would you say if a customer's card was declined?",
   "cn":"Card declined.",
   "answers":[
    ["Would you like to try another payment method?","Offer another payment method."],
    ["Your payment went through. Here's your receipt.","Give receipt."],
    ["I'll charge the card again after you leave.","Try again later."]
   ],
   "tip":"Declined means payment failed."
  }
 ],
 [
  {
   "ask":"Say it's thirteen dollars and they pay with a twenty. What now?",
   "cn":"$20 paid on $13 total.",
   "answers":[
    ["Here's seven dollars in change.","$7 change."],
    ["You still owe me seven dollars.","$7 short."],
    ["Here's thirteen dollars back.","$13 change."]
   ],
   "tip":"Subtract the total from payment. Say in change."
  },
  {
   "ask":"If someone asks for five dollars in ones, what do you hand them?",
   "cn":"Five dollars in ones?",
   "answers":[
    ["I'd give them five one-dollar bills.","Five $1 bills."],
    ["I'd give them a single five-dollar bill.","One $5 bill."],
    ["I'd give them two twos and a one.","Two $2 bills and one $1."]
   ],
   "tip":"In ones means all $1 bills."
  }
 ]
]
