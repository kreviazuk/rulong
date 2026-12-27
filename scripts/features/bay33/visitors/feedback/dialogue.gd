extends RefCounted

const Visit = preload("res://scripts/features/lights/visit_book.gd")
const WORDS = preload("letters.tres")
const HEADERS = {"visit":"Knock, knock!", "wedding":"Wedding invitation", "help":"Missed call"}
const ENDINGS = {"visit":"Share tea or play together", "wedding":"Cheers!", "help":"Thanks for helping!"}
const QUESTIONS = [
	"Can you help me sort my books?",
	"Could you help repot my plants?",
	"Could you help fix my toy car?",
	"Can you help me make dinner?",
	"Could you help fix my wind chime?"
]
const ANSWERS = {
	"visit":["Come in! I'll put the kettle on.", "How about tea tomorrow?", "Sorry, I can't today."],
	"wedding":["I'd love to! Let's go.", "May I join tomorrow's party?", "Sorry, please send my love!"],
	"help":["Sure! I'll be right over.", "Can we do it tomorrow?", "Sorry, I can't make it."]
}
const OUTCOMES = ["Books sorted", "Plants repotted", "Car tuned up", "Dinner ready", "Chime repaired"]
const THANKS = [
	"Look! We found my favorite book.",
	"More room for those little roots!",
	"Listen to that motor purr!",
	"I packed a meal for you, too!",
	"Now the wind can play it again."
]
const REPLIES = [
	"My shelves look great. Thanks!",
	"The mint has a new leaf already!",
	"That little car flies now!",
	"That stew really hit the spot!",
	"I woke up to the sound of chimes."
]

static func title(event):
	if event.phase == "reply": return "New message"
	if event.phase == "expired": return "Change of plans"
	if event.story == "wedding" and event.rescheduled: return "Wedding gathering"
	return HEADERS[event.story]

static func line(g, m):
	var story = m.event.story
	var task = Visit.personality(g.s, m.event.id)
	match m.panel:
		"offer":
			if story == "visit": return "Any chance I could pop in for tea?"
			if story == "wedding":
				return "Join us for a wedding toast?" if m.event.rescheduled else "Join me at my cousin's wedding?"
			return QUESTIONS[task]
		"result":
			if m.choice == "defer":
				return "I'll save you a seat tomorrow." if story == "wedding" else "Tomorrow sounds good!"
			if m.choice == "decline": return "Of course. See you around!"
			if story == "visit": return "I brought cookies to share!"
			if story == "wedding": return "Here's to a lifetime of laughter!"
			return THANKS[task]
		"reply":
			match m.event.choice:
				"accept":
					if story == "visit": return "The tea was lovely. So was the company."
					if story == "wedding": return "Your toast made my cousin beam!"
					return REPLIES[task]
				"defer":
					if story == "visit": return "Nice breeze today! Ready for tea?"
					if story == "wedding": return "A toast by the bay today. Coming?"
					return "Still up for lending a hand today?"
				"decline":
					if story == "visit": return "No worries. Let's catch up another day."
					if story == "wedding": return "I passed on your good wishes!"
					return "I got it sorted. Thanks for calling!"
	return "Let's find another time."

static func detail(g, m):
	if m.choice == "defer": return "Check back tomorrow"
	if m.choice == "decline": return "Your plans stay the same."
	if m.event.story == "wedding": return "A toast together"
	if m.event.story == "help": return OUTCOMES[Visit.personality(g.s, m.event.id)]
	return "Guest until %s"
