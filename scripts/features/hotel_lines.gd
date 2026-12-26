extends RefCounted

# Stable case keys are saved in the shift record. Shuffle replies only for display.
const CASES={
 "arrival":{
  "ask":"Hi, I have no reservation. Any rooms available tonight?",
  "cn":"Walk-in tonight?",
  "answers":[
   ["Welcome! Let me check tonight's availability for you.","Check open rooms."],
   ["Breakfast is served in the lobby every morning.","Explain breakfast."],
   ["No, you must book online before walking in here.","Online bookings only."]
  ],
  "tip":"Availability means open rooms."
 },
 "early":{
  "ask":"I arrived early. Could I store my bags here for now?",
  "cn":"Store bags early?",
  "answers":[
   ["Of course! We can hold your bags safely until check-in.","Hold until check-in."],
   ["The Wi-Fi password is printed on your key card sleeve.","Give Wi-Fi details."],
   ["Sorry, just leave them outside by the front door.","Leave bags outside."]
  ],
  "tip":"Hold bags means store them temporarily."
 },
 "checkin":{
  "ask":"I have a reservation. What ID do I need to check in?",
  "cn":"ID needed?",
  "answers":[
   ["Just a valid photo ID, like a passport or driver's license.","Valid photo ID."],
   ["Check-out time is noon tomorrow at the front desk.","Explain checkout."],
   ["We don't check IDs here, so you can head straight up.","No ID needed."]
  ],
  "tip":"A passport or driver's license counts as photo ID."
 },
 "twin":{
  "ask":"Could we switch from a double to twin beds and keep the view?",
  "cn":"Twin beds, same view?",
  "answers":[
   ["Let me check for a twin room with the same view.","Check twins with same view."],
   ["The laundry room is right down the hall to your left.","Laundry directions."],
   ["No problem, I'll switch you to a room without a view.","Room with no view."]
  ],
  "tip":"Twin means two single beds. Keep the view."
 },
 "double":{
  "ask":"Can we switch our twin room to a double and keep the view?",
  "cn":"Double, same view?",
  "answers":[
   ["I'll look for a double room with the same view.","Find double with same view."],
   ["Fresh towels are available anytime at the front desk.","Offer towels."],
   ["Just push the two twin beds together yourself tonight.","Push beds together."]
  ],
  "tip":"A double has one large bed. Keep the view."
 },
 "extend":{
  "ask":"Can I extend my stay one more night in the same room type?",
  "cn":"Same room type, extra night?",
  "answers":[
   ["I'll check availability for one more night.","Check extension."],
   ["The shared kitchen closes late every evening.","Kitchen hours."],
   ["Sure, I'll cancel your reservation right away for you.","Cancel booking."]
  ],
  "tip":"Add one night to the original stay."
 },
 "noise":{
  "ask":"My street-facing room is too loud. Can I get a quieter one?",
  "cn":"Quieter room?",
  "answers":[
   ["I'm sorry. I'll find a quieter room of the same type.","Apologize and match room type."],
   ["There is a great coffee shop right around the corner.","Recommend café."],
   ["Sorry, we'll upgrade you to a suite and refund tonight.","Free upgrade and refund."]
  ],
  "tip":"Apologize and find a quieter room of the same type."
 },
 "ac":{
  "ask":"The AC in my room isn't working. Could I change rooms?",
  "cn":"Broken AC.",
  "answers":[
   ["I'm very sorry! I'll help switch you to a similar room.","Apologize and offer same type."],
   ["There's free parking behind the inn.","Free parking."],
   ["Just open the window. We can't help with that.","Open window."]
  ],
  "tip":"AC means air conditioning. Apologize and offer a move."
 },
 "leak":{
  "ask":"There's a leak in the bathroom. Could I change rooms?",
  "cn":"Bathroom leak.",
  "answers":[
   ["So sorry about that! I'll help move you to a similar room.","Apologize and offer a move."],
   ["The airport shuttle leaves from the main gate every hour.","Shuttle schedule."],
   ["Sorry, I'll refund your whole stay and upgrade you for free.","Refund and free upgrade."]
  ],
  "tip":"A leak means escaping water. Apologize and arrange a move."
 },
}
