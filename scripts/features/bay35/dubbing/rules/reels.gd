extends RefCounted

# The two actors alternate throughout. Each beat has a dramatic intention,
# a model line and two plausible ways of getting that particular beat wrong.
static func films() -> Array:
	return [
		_film("The Last Ferry", [
			_beat("ask", "Check the original time", "Are we still meeting at five?",
				"Are we still meeting at four?", "Are we still meeting tomorrow?",
				{"meet": "meet|meeting|see you|still on|on for|getting together|plans|still good",
				 "five": "five"}, "not|never|six|four|tomorrow|half|quarter|thirty|five am|five a m"),
			_beat("think", "Suggest a later time", "Could we meet at six instead?",
				"Could we meet at five instead?", "Could we meet earlier?",
				{"six": "six", "suggest a time": "meet|meeting|make it|how about|what about|how does|what if|move|push|switch|change|instead|later|at six|six works|six work|six ok|six okay|six sound|six good|six fine|six better|say six|do six|try six|around six|six please|see you|lets|could we|can we|can you|would six|six is fine|six is good|free at|six be|six sounds"},
				"not six|not at six|instead of six|rather than six|cant|cannot|dont|wont|never|too late|too early|earlier|half|quarter|thirty|fifteen|six am|six a m|tomorrow|five|seven|six is bad|six is impossible|six doesnt|six wont|six is too|six isnt"),
			_beat("ask", "Accept and check the ferry", "Six works. Is the ferry still running?",
				"Six is too late. Is the ferry still running?", "Six works. Is the train still running?",
				{"agree": "six|works|fine|ok|okay|great|sure|yes|good|perfect|deal|alright|all right",
				 "ferry": "ferry|boat|ferries"}, "cant|too late|doesnt|not|wont|five"),
			_beat("calm", "Give the last departure", "Yes, the last one leaves at seven.",
				"Yes, the last one leaves at six.", "The last one just left.",
				{"seven": "seven", "departure": "last|leaves|sails|departs|ferry|boat|at seven"},
				"not|no|six|first|half|quarter|thirty|seven am|seven a m"),
			_beat("ask", "Offer to take photos", "Shall I bring my camera?",
				"Shall I bring my guitar?", "Should I leave my camera at home?",
				{"camera": "camera|pictures|photos|pics|photographs",
				 "offer": "shall|should|bring|take|need|want|pack|can i|could i|ill|let me|how about"},
				"leave|forget|not|wont|cant|dont"),
			_beat("smile", "Ask for discretion", "Please do. Can you keep a secret?",
				"Please do. Can you tell everyone?", "Please do. Can you keep the camera?",
				{"keep it private": "keep a secret|keep it a secret|keep this a secret|keep a surprise|between us|between you and me|keep it quiet|keep this quiet|keep quiet|dont tell|not tell|keep it to yourself|zip your lips"},
				"cant|dont keep|wont keep"),
			_beat("think", "Ask what is going on", "Of course. What's up?",
				"Of course. What time is it?", "Of course. Who's driving?",
				{"ask for details": "whats up|what is up|whats going on|what is going on|tell me|whats happening|what is happening|whats the secret|what is the secret|whats it about|what is it|what happened|what are you planning|whats the plan|fill me in"},
				"dont|cant|no"),
			_beat("smile", "Reveal the surprise", "We're throwing Ben a surprise party!",
				"We're throwing Mia a surprise party!", "Ben is throwing me a party!",
				{"Ben": "ben|bens", "a surprise": "surprise|surprising|secret party"},
				"not|no|cancelled|canceled")
		]),
		_film("A Cup for Two", [
			_beat("smile", "Order a large shake politely", "Could I get a large milkshake, please?",
				"Could I get a small milkshake, please?", "Give me a large milkshake.",
				{"large": "large|big|biggest|largest", "milkshake": "milkshake|milk shake|shake",
				 "polite request": "please|could|may|can i|can we|id like|i would like|wed like|would you"},
				"small|no|dont|not"),
			_beat("ask", "Offer two flavors", "Sure. Strawberry or vanilla?",
				"Sure. Chocolate or vanilla?", "Sure. Strawberry or banana?",
				{"strawberry": "strawberry|strawberries", "vanilla": "vanilla"}, "no|not|neither"),
			_beat("smile", "Pick a flavor and ask for straws", "Strawberry, please. Could we get two straws?",
				"Vanilla, please. Could we get two straws?", "Strawberry, please. Could we get one straw?",
				{"strawberry": "strawberry|strawberries", "two": "two|a pair|a couple",
				 "straws": "straws|straw"}, "one|three|no|not|vanilla|without"),
			_beat("surprise", "Double-check the order", "Two shakes, right?",
				"Three shakes, right?", "Two sandwiches, right?",
				{"two": "two|a pair|a couple", "shakes": "milkshakes|milkshake|shakes|shake|drinks"},
				"no|not|one|three|straws"),
			_beat("calm", "Correct the quantity", "Just one. We're sharing.",
				"Just two. One each.", "Just one. I'm not sharing.",
				{"one": "one|single", "share": "sharing|share|split|for both|between us|for the two of us"},
				"not|wont|dont|each|two shakes|two milkshakes"),
			_beat("ask", "Guess who it's for", "Oh, a date?",
				"Oh, a party?", "Oh, your boss?",
				{"a date": "date|romantic|sweetheart|girlfriend|boyfriend|someone special"}, "not|no"),
			_beat("smile", "Explain who is with you", "No, it's for my grandpa and me.",
				"No, it's for my grandma and me.", "No, it's for my brother and me.",
				{"grandpa": "grandpa|grandfather|grandad|granddad|gramps|grand father|grand pa"},
				"not for|isnt for|without"),
			_beat("smile", "Offer an extra treat", "Then I'll add two cherries!",
				"Then I'll add one cherry!", "Then I'll add two spoons!",
				{"two": "two|a pair|a couple|one each|each|one for each",
				 "cherries": "cherries|cherry"}, "no|not|without|wont|three")
		]),
		_film("The Other Umbrella", [
			_beat("surprise", "Claim the umbrella", "Hey, that's my umbrella!",
				"Hey, that's your umbrella!", "Hey, that's my coat!",
				{"belonging to me": "my umbrella|my parasol|umbrella is mine|umbrella belongs to me|umbrella you have is mine|youve got mine|thats mine|that is mine"},
				"not|isnt|wasnt"),
			_beat("think", "Explain the mix-up", "Sorry, I thought it was mine.",
				"Sorry, I thought it was yours.", "Sorry, I thought it was Ben's.",
				{"thought": "thought|mistook|assumed|believed|mixed up|mixed it up|looked like|looks like|took it for|confused|took yours",
				 "mine": "mine|my own|my umbrella"}, "wasnt|not mine|was yours"),
			_beat("calm", "Describe the handle", "Mine has a red handle.",
				"Mine has a blue handle.", "Mine has a red stripe.",
				{"red": "red|scarlet|crimson", "handle": "handle|grip|handled"}, "no|not|blue|green"),
			_beat("ask", "Check for damage", "So does this one. Is yours broken?",
				"So does this one. Is yours new?", "So does this one. Is yours wet?",
				{"damage": "broken|damaged|stuck|work|working|wrong with|close|fold|shut|faulty",
				 "ask about theirs": "yours|your|does it|is it|can it|will it|whats wrong"}, "isnt broken|not broken"),
			_beat("think", "Explain the fault", "Yes, it won't close.",
				"Yes, it won't open.", "Yes, it closes just fine.",
				{"cannot": "wont|doesnt|cant|cannot|not|unable|impossible|stuck|trouble|hard to|refuses|broken",
				 "close": "close|fold|shut|closing|folding|shutting|stuck open"}, "cant open|wont open|cannot open"),
			_beat("calm", "Direct Alex to the door", "This one closes. Look by the door.",
				"This one closes. Look by the window.", "This one closes. Look under the table.",
				{"by the door": "door|entrance|doorway|exit|front gate",
				 "look nearby": "look|check|try|see|search|by|at|near|beside|next to|over|behind|around"},
				"not|dont|window"),
			_beat("surprise", "Admit the mistake", "Oh, there's mine. My mistake!",
				"Oh, there's mine. Your mistake!", "Oh, there's mine. It's your fault!",
				{"take responsibility": "my mistake|my fault|my bad|i was wrong|i got it wrong|sorry|apologize|apologies|apologise|i mixed|i made a mistake|i was mistaken"},
				"not|your mistake|your fault|you were wrong"),
			_beat("smile", "Offer shelter together", "Come on. Let's share mine.",
				"Come on. Let's share yours.", "Come on. I'll go alone.",
				{"share": "share|sharing|both|together|join me|come under|room for two|under my",
				 "mine": "mine|my umbrella|my parasol|my own|this one"}, "not|dont|cant|wont|alone|yours")
		])
	]


static func _film(title: String, lines: Array) -> Dictionary:
	for i in lines.size():
		lines[i].actor = i % 2
	return {"title": title, "roles": ["Alex", "Mia"], "lines": lines}


static func _beat(mood: String, hint: String, text: String, first: String, second: String,
		concepts: Dictionary, conflicts: String) -> Dictionary:
	var choices := [first, second]
	# Stable while a player is rehearsing, without disturbing the host's RNG.
	choices.insert(posmod(text.hash(), 3), text)
	return {"text": text, "mood": mood, "hint": hint, "choices": choices,
			"concepts": concepts, "conflicts": conflicts}


# Whole words only. Normalize spoken/typed hours without turning 6:30 into 6.
static func _words(answer: String) -> String:
	var s := answer.to_lower().replace("’", "").replace("'", "")
	var tokens := RegEx.new()
	tokens.compile("[0-9]+(?::[0-9]+)?|[a-z]+")
	var numbers := {"1": "one", "2": "two", "3": "three", "5": "five", "6": "six",
			"7": "seven", "17": "five", "18": "six", "19": "seven"}
	var words := PackedStringArray()
	for m in tokens.search_all(s):
		var word: String = m.get_string().trim_suffix(":00")
		words.append(numbers.get(word, word))
	return " " + " ".join(words) + " "


static func _has(s: String, alternatives: String) -> bool:
	for phrase in alternatives.split("|", false):
		if s.contains(" " + phrase + " "):
			return true
	return false


# Cue timing is coaching only. Never calculate an acoustic score or retain input.
static func check(line: Dictionary, answer: String, seconds: float) -> Dictionary:
	var timing := "early" if seconds < 0.0 else ("late" if seconds > 3.5 else "good")
	var result := {"ok": false, "key": line.get("hint", ""), "timing": timing}
	var s := _words(answer)
	var concepts: Dictionary = line.get("concepts", {})
	if concepts.is_empty():
		return result
	for key in concepts:
		if not _has(s, concepts[key]):
			result.key = key
			return result
	# Explicitly replacing the old appointment is not a conflicting time.
	if concepts.has("suggest a time"):
		for old_time in ["instead of five", "rather than five", "not five", "from five to six"]:
			s = s.replace(" " + old_time + " ", " ")
	if _has(s, line.conflicts):
		return result
	result.ok = true
	result.key = " + ".join(concepts.keys())
	return result
