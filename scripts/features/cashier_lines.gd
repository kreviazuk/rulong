extends RefCounted

# The customer comments on the live receipt. Index zero is the best reply.
const COMPLAINTS={
 "missing":{
  "ask":"Excuse me, I don't think you scanned this one.",
  "cn":"打扰一下，这件好像漏扫了。",
  "answers":[
   ["Thanks for catching that. I'll scan it now.","谢谢您提醒，我现在补扫。"],
   ["I'll take it off your bill.","我从账单里把它去掉。"],
   ["The discount is already included.","这个价格已经打过折了。"]
  ],
  "tip":"漏扫时先感谢提醒，再补扫顾客指出的商品。"
 },
 "extra":{
  "ask":"There's an item on my bill that isn't mine.",
  "cn":"账单上有一件商品不是我的。",
  "answers":[
   ["Sorry about that. I'll take it off your bill.","抱歉，我帮您把这件去掉。"],
   ["I'll ring that one up for you now.","我现在帮您把这件扫进去。"],
   ["I'll put it in a separate bag for you.","我帮您把它单独装袋。"]
  ],
  "tip":"take it off 在这里指撤销多扫的商品。"
 },
 "coupon":{
  "ask":"Did my coupon go through? The total hasn't changed.",
  "cn":"我的优惠券用上了吗？总价好像没变。",
  "answers":[
   ["Sorry, I missed it. I'll apply it now.","抱歉，我漏用了，现在帮您抵扣。"],
   ["It went through. That's the discounted total.","用上了，这就是优惠后的总价。"],
   ["I'll remove the item from your order.","我帮您把这件商品去掉。"]
  ],
  "tip":"go through 在这里指优惠券是否生效。"
 },
 "short":{
  "ask":"I don't think I got enough change. Could you check?",
  "cn":"找给我的钱好像少了点，能核对一下吗？",
  "answers":[
   ["Sorry. Let me count it again and make up the rest.","抱歉，我再数一遍，把差额补给您。"],
   ["Could you give me the extra change back?","能把多找的钱还给我吗？"],
   ["I'll add the difference to your bill.","我把差额加到您的账单上。"]
  ],
  "tip":"少找时重新点钱，再把差额补给顾客。"
 },
 "over":{
  "ask":"Hang on, I think you gave me too much change.",
  "cn":"等一下，您好像多找钱给我了。",
  "answers":[
   ["Thanks for telling me. Let's count it again.","谢谢您提醒，我们再数一遍吧。"],
   ["Sorry, I still owe you a little more.","抱歉，我还得再找您一点钱。"],
   ["That's fine. You can keep the extra cash.","没事，多出来的钱您留着吧。"]
  ],
  "tip":"too much change 指多找了钱，要重新核对。"
 }
}

# Kai's hypothetical cases never depend on the basket or cash in the till.
const EXAM=[
 [
  {
   "ask":"What would you say if a barcode wouldn't scan?",
   "cn":"如果条形码扫不出来，你会怎么跟顾客说？",
   "answers":[
    ["One moment, please. I'll enter the code by hand.","请稍等，我来手动输入条码。"],
    ["I'll scan a similar item instead.","我换个相似的商品扫一下。"],
    ["It must be free. I'll put it in your bag.","这件肯定免费，我帮您装袋吧。"]
   ],
   "tip":"by hand 表示手动操作，扫不出就手动输码。"
  },
  {
   "ask":"What if you scanned the same carton of milk twice?",
   "cn":"假如同一盒牛奶扫了两次，你会怎么处理？",
   "answers":[
    ["I'd void one charge and check the total.","我会撤销其中一笔，再核对总价。"],
    ["I'd take both charges off the bill.","我会把两笔都从账单里去掉。"],
    ["I'd charge for two and bag just one.","我会收两盒的钱，只装一盒。"]
   ],
   "tip":"void 是撤销，重复扫码只撤销多收的一笔。"
  }
 ],
 [
  {
   "ask":"A coupon is valid only on tea. What if they buy just coffee?",
   "cn":"假设一张券只限买茶时用，顾客只买咖啡怎么办？",
   "answers":[
    ["I'd explain that the coupon only covers tea.","我会解释这张券只适用于茶。"],
    ["I'd apply it to any hot drink.","只要是热饮，我都会帮顾客用券。"],
    ["I'd ring up the coffee as tea.","我会把咖啡按茶来结账。"]
   ],
   "tip":"only on tea 限定了可以用券的商品。"
  },
  {
   "ask":"What would you say if a customer's card was declined?",
   "cn":"如果顾客刷卡被拒，你会怎么说？",
   "answers":[
    ["Would you like to try another payment method?","您想换种方式付款吗？"],
    ["Your payment went through. Here's your receipt.","付款成功了，这是您的小票。"],
    ["I'll charge the card again after you leave.","等您离开后，我会再刷一次。"]
   ],
   "tip":"declined 表示付款没成功，可以询问其他付款方式。"
  }
 ],
 [
  {
   "ask":"Say it's thirteen dollars and they pay with a twenty. What now?",
   "cn":"假设总价是十三美元，顾客给了二十美元，你怎么说？",
   "answers":[
    ["Here's seven dollars in change.","找您七美元。"],
    ["You still owe me seven dollars.","您还差七美元。"],
    ["Here's thirteen dollars back.","找您十三美元。"]
   ],
   "tip":"实收减去总价，找零时可以说 in change。"
  },
  {
   "ask":"If someone asks for five dollars in ones, what do you hand them?",
   "cn":"如果顾客想把五美元找成一美元的纸币，你会怎么给？",
   "answers":[
    ["I'd give them five one-dollar bills.","我会给五张一美元的纸币。"],
    ["I'd give them a single five-dollar bill.","我会给一张五美元的纸币。"],
    ["I'd give them two twos and a one.","我会给两张两美元和一张一美元。"]
   ],
   "tip":"in ones 指全部用一美元面额的纸币。"
  }
 ]
]
