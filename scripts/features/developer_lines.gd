extends RefCounted

# The index matches the permanent ticket number in tickets.json, starting at 101.
static var tickets=JSON.parse_string(FileAccess.get_file_as_string("res://data/tickets.json"))
const CHANGES=[
 {"value":35,
  "request":["Can we offer free delivery on orders of $35 or more?","订单满 35 美元就免配送费，可以吗？"],
  "reply":["Got it. Delivery will be free on orders of at least $35.","明白，订单满 35 美元就免配送费。"],
  "opposite":["Sure. Only orders over $35 will get free delivery.","好，只有超过 35 美元才免配送费。"],
  "tip":"or more 表示及以上，正好 35 美元也算。",
  "check":["Does an order of exactly $35 qualify?","正好 35 美元的订单符合条件吗？"],
  "result":["Yes. The test shows free delivery at exactly $35.","符合。测试显示正好 35 美元免配送费。"],
  "wrong":["No. The customer still pays for delivery at $35.","不符合。35 美元仍需支付配送费。"],
  "release":["Tests passed. Orders of $35 or more get free delivery.","测试通过，满 35 美元的订单免配送费。"]},
 {"value":14,
  "request":["Let's limit junior tickets to children under 14.","把儿童票改为仅限未满 14 岁的孩子吧。"],
  "reply":["Sure. Junior tickets are only for children under 14.","好的，只有未满 14 岁才能买儿童票。"],
  "opposite":["I'll allow junior tickets for ages 14 and under.","我会让 14 岁及以下的孩子买儿童票。"],
  "tip":"under 14 是未满 14 岁，不含 14 岁。",
  "check":["Can someone buy a junior ticket on their 14th birthday?","过 14 岁生日当天还能买儿童票吗？"],
  "result":["No. The test rules out anyone who has turned 14.","不能。测试确认满 14 岁就不能买。"],
  "wrong":["Yes. They can still get a junior ticket at 14.","能，14 岁仍可购买儿童票。"],
  "release":["Tests passed. Only kids under 14 can get junior tickets.","测试通过，儿童票仅限未满 14 岁的孩子。"]},
 {"value":8,
  "request":["Please send an alert when we have 8 items or fewer left.","库存剩 8 件或更少时请发提醒。"],
  "reply":["Got it. We'll send an alert at 8 items or fewer.","收到，库存剩 8 件或更少就提醒。"],
  "opposite":["I'll wait until stock drops below 8 items.","我会等库存降到 8 件以下再提醒。"],
  "tip":"or fewer 表示或更少，刚好剩 8 件就提醒。",
  "check":["Will we get an alert with exactly 8 items left?","正好剩 8 件时会收到提醒吗？"],
  "result":["Yes. The alert went out with exactly 8 left.","会。测试中刚好剩 8 件就发了提醒。"],
  "wrong":["No. The alert only goes out when we get down to 7.","不会，剩 7 件才开始提醒。"],
  "release":["All tests passed. We now get alerts at 8 items or fewer.","测试全通过，库存剩 8 件或更少就提醒。"]},
 {"value":5,
  "request":["Charge a fee only if a book is over 5 days overdue.","图书逾期超过 5 天才收费。"],
  "reply":["Understood. Fees apply only after 5 full days.","明白，逾期超过 5 天才收费。"],
  "opposite":["I'll start charging on the fifth day.","我会从逾期第 5 天开始收费。"],
  "tip":"over 5 days 表示超过 5 天，第 6 天开始收费。",
  "check":["Is there a fee if the book is exactly 5 days late?","图书刚好逾期 5 天要收费吗？"],
  "result":["No. The test shows no fee on day 5.","不用。测试显示第 5 天还不收费。"],
  "wrong":["Yes. The test shows a fee on day 5.","要。测试显示第 5 天开始收费。"],
  "release":["Tests passed. Late fees start on the sixth day.","测试通过，图书逾期第 6 天开始收费。"]},
 {"value":10,
  "request":["Let's allow groups of up to 10 to book the meeting room.","把会议室预订人数上限改成 10 人吧。"],
  "reply":["Got it. The room can be booked for up to 10 people.","收到，最多 10 人可以预订这间会议室。"],
  "opposite":["I'll only allow groups of fewer than 10.","我会只允许不足 10 人的小组预订。"],
  "tip":"up to 10 表示最多 10 人，包含 10 人。",
  "check":["Did a group of exactly 10 get a booking?","正好 10 人的小组预订成功了吗？"],
  "result":["Yes. The booking went through for all 10 people.","成功了。10 人的预订通过了。"],
  "wrong":["No. A group of 10 was turned down.","没有，10 人的预订被拒绝了。"],
  "release":["Tests passed. Groups of up to 10 can book the room.","测试通过，最多 10 人可以预订会议室。"]},
 {"value":8,
  "request":["Keep the express lane for baskets with fewer than 8 items.","快速通道改为仅限商品不足 8 件的顾客。"],
  "reply":["Sure. Only baskets with under 8 items can use it.","好的，只有不足 8 件才能走快速通道。"],
  "opposite":["I'll let shoppers with 8 items or fewer use it.","我会让买 8 件或更少的顾客通过。"],
  "tip":"fewer than 8 表示少于 8 件，最多 7 件。",
  "check":["Can I use the express lane with exactly 8 items?","正好买 8 件能走快速通道吗？"],
  "result":["No. The test blocked a basket with 8 items.","不能。测试中买 8 件就没通过。"],
  "wrong":["Yes. The test let all 8 items through.","能。测试中 8 件商品都通过了。"],
  "release":["Tests passed. The express lane now takes 7 items or fewer.","测试通过，快速通道最多允许 7 件商品。"]},
 {"value":120,
  "request":["Let's give a voucher to members with at least 120 points.","给积分至少 120 分的会员送优惠券吧。"],
  "reply":["Sure. Members qualify when they reach 120 points.","好的，会员积分达到 120 分就能领券。"],
  "opposite":["I'll require more than 120 points for a voucher.","我会要求积分超过 120 分才能领券。"],
  "tip":"at least 表示至少，正好 120 分就符合条件。",
  "check":["Did a member with exactly 120 points get a voucher?","正好 120 分的会员领到券了吗？"],
  "result":["Yes. The voucher was issued at exactly 120 points.","领到了。正好 120 分就发券了。"],
  "wrong":["No. A member with 120 points missed out.","没有。120 分的会员没能领到券。"],
  "release":["Tests passed. Members get a voucher at 120 points or more.","测试通过，会员积分满 120 分就能领券。"]},
 {"value":23,
  "request":["Add an extra fee only for bags weighing over 23 kg.","仅对超过 23 千克的行李加收费用。"],
  "reply":["Got it. Only bags over 23 kg will cost extra.","明白，只有超过 23 千克才额外收费。"],
  "opposite":["I'll charge extra for bags weighing 23 kg or more.","我会对达到 23 千克的行李额外收费。"],
  "tip":"over 23 kg 表示超过 23 千克，不含 23 千克。",
  "check":["Did the test add a fee for a bag weighing exactly 23 kg?","测试中正好 23 千克的行李要加钱吗？"],
  "result":["No. There was no extra charge at exactly 23 kg.","不用。正好 23 千克没有额外费用。"],
  "wrong":["Yes. A 23 kg bag triggered the extra fee.","要。23 千克的行李产生了额外费用。"],
  "release":["Tests passed. Only bags over 23 kg cost extra.","测试通过，行李超过 23 千克才额外收费。"]}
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
    ["I only checked values far from the cutoff.","我只测了远离临界值的数值。"]],"tip":c.tip}
 var outdated=["Tests passed. "+[
  "Orders of $30 or more get free delivery.",
  "Only kids under 12 can get junior tickets.",
  "We now get alerts at 5 items or fewer.",
  "Late fees start on the eighth day.",
  "Groups of up to 8 can book the room.",
  "The express lane now takes 9 items or fewer.",
  "Members get a voucher at 100 points or more.",
  "Only bags over 20 kg cost extra."][i],"测试通过，"+old[1]]
 return {"ask":"What did you verify before this release?","cn":"这次上线前你验证了什么？",
  "answers":[c.release,outdated,["I changed the rule but haven't run the tests yet.","我改了规则，但还没有运行测试。"]],
  "tip":"说明测试结果和新规则，别沿用旧工单里的数字。"}

# Plain-language reading of a passing comparison at its exact cutoff.
static func boundary(i,value):
 return ["满 %d 美元可以免配送费","满 %d 岁不能买儿童票","剩 %d 件就会提醒",
  "逾期 %d 天还不收费","%d 人可以预订","买 %d 件不能走快速通道",
  "满 %d 分就能领券","正好 %d 千克不加收费用"][i]%int(value)
