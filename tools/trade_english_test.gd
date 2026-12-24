extends SceneTree

const English=preload("res://scripts/features/trade_english.gd")
var checks=0
var failures=0

func check(a:String,b:String,ok:bool):
 checks+=1
 if English.equivalent(a,b)==ok:return
 failures+=1
 if failures<10:print("FAIL ",ok," ",a," vs ",b)

func verify_sentence(s:String):
 check(s,s,true)
 check(s,s.to_upper().rstrip(".,!?")+"!",true)
 check(s,s.replace(",","").replace("'","’").replace("\"","").rstrip(".?!"),true)
 check(s,s+" not",false)

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var expressions=JSON.parse_string(FileAccess.get_file_as_string("res://data/expressions.json"))
 var dialogues=JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues.json"))
 var rows=0
 for group in expressions.values():
  for row in group:
   rows+=1
   for i in [0,2]:verify_sentence(row[i])
 var talks=0
 for group in dialogues:
  for row in group:
   talks+=1
   for i in [0,3,4,5]:verify_sentence(row[i])
   for i in [4,5]:check(row[3],row[i],false)
 if rows!=5000 or talks!=500:failures+=1
 word_variants()
 edge_cases()
 print("Trade English: ",rows," expressions, ",talks," dialogues, ",checks," checks, failures=",failures)
 quit(1 if failures else 0)

func word_variants():
 var acc=[
  ["Do not run.","Don't run."],["I cannot go.","I can't go."],["It is fine.","It's fine."],
  ["We will wait.","We'll wait."],["Can I have water?","Could I have water?"],["Can I have water?","May I have water?"],["Can I have water?","Can I get water?"],
  ["Could I get water?","May I get water?"],["Pass the salt.","Please pass the salt."],["Pass the salt.","Pass the salt, please."],["Wait here.","Kindly wait here."],
  ["My bike is red.","My bicycle is red."]
 ]
 for p in acc:check(p[0],p[1],true)
 var nums=["one","two","three","four","five","six","seven","eight","nine","ten"]
 for i in nums.size():
  check("I want %s cups."%nums[i],"I want %d cups."%(i+1),true)
  check("I want %d cups."%(i+1),"I want %s cups."%nums[i],true)
 var rej=[
  ["I need 2 apples.","I need 3 apples."],["Buy three eggs.","Buy four eggs."],["It costs $5.","It costs $6."],["Total is $12.50.","Total is $12.00."],
  ["Meet at 3:00.","Meet at 4:00."],["Open at 8 pm.","Open at 9 pm."],["I like tea.","I do not like tea."],["I can go.","I can't go."],
  ["I like tea.","Ilike tea."],["My notebook is new.","My note book is new."],["I help you.","You help me."],["He called her.","She called him."],
  ["Hello.",""],["","Hello."],["Hello.","   "]
 ]
 for p in rej:check(p[0],p[1],false)

func edge_cases():
 for pair in [
  ["I would like a sandwich, please.","I’d like a sandwich"],
  ["Could I have a cup of tea?","Can I get a cup of tea please"],
  ["May I have two rolls?","Could I please get 2 rolls?"],
  ["Can we get a ticket?","May we kindly have a ticket?"],
  ["May I order lunch?","Could I please order lunch?"],
  ["Meet at gate 12A.","MEET at gate 12a!"],
  ["That's $.50.","That is $.50!"],
  ["I'm ready.","I am ready"],
  ["Let's go to the park!","Let us go to the park."],
  ["I'd like to buy a bike.","I would like to buy a bicycle."],
  ["We can't stay.","We cannot stay."],
  ["Can you help me?","Could you please help me?"],
  ["What's your name?","What is your name?"],
  ["He's been here.","He has been here."],
  ["Thanks!","Thank you."],
  ["Have you met my mum?","Have you met my mother?"],
  ["I'll pay $1,200.50.","I will pay $1,200.50!"],
  ["Total: $3.00.","Total: $ 3.00!"],
  ["See you at 7:15PM.","See you at 7:15 p.m.!"],
  ["Ask Mr. O’Neil at Maple Café.","Ask Mr O'Neil at Maple Cafe."],
  ["The “After Rain” show opens at 9:30.","The After Rain show opens at 9:30!"],
 ]:check(pair[0],pair[1],true)
 for pair in [
  ["I don't want a bike.","I want a bike."],["We can't stay.","We can stay."],
  ["I want 2 rolls","I want 20 rolls"],["a part","apart"],["a board","aboard"],
  ["Call me","Don't call me"],["I need two tickets","I need two tickets or one"],
  ["Can I help you?","Can you help me?"],["Where is my pen?","Where is the pen?"],
  ["I am at 3.5","I am at 35"],["I would like coffee","I'd like coffee without milk"],
  ["Pick it up","Pick it up later"],["I ordered tea","I'd like tea"],["I'd go","I would go"],
  ["I paid $3.50.","I paid $350!"],["I paid $5.","I paid €5."],
  ["I paid $.50.","I paid $50."],["Gate 12B","Gate 12A"],
  ["Can I buy a bike?","Can I get a bike?"],
  ["I paid $5.","I paid 5."],["Meet at 8:30.","Meet at 830."],
  ["Meet at 8:30am.","Meet at 8:30pm."],["The animals' food.","The animals food."],
  ["Meet Dad.","Meet Mom."],["Could we get tea?","Can I get tea?"],
  ["Please go.","Please go now."],["She spoke kindly.","She spoke."],
  ["...","..."],["",""],["中文","中文"],["OK.","OK! 中文"],
 ]:check(pair[0],pair[1],false)

