extends "res://scripts/features/service_dialogue.gd"

const Book=preload("res://scripts/features/developer_coaching.gd")
const UI=preload("res://scripts/features/service_ui.gd")
const NEXT={"change":"Update the rule","review":"Prepare release notes","report":"Submit and view pay"}
const NUMBER={"change":2,"review":4,"report":5}
var exam=false
var ticket
var issues=[]

func _init(index,assessment):
 ticket=index
 exam=assessment

func record(step):
 if step not in issues:issues.append(step)

func open(g,f,step):
 f.stage=step
 ask(g,f,Book.Lines.question(f.index,step))

func settle(sim,pay):
 Book.finish(sim,pay,ticket,issues,help,exam)

func command(g,f,op):
 var slot=Book.ASSISTED.find(f.stage)
 if checking_help:
  if op not in ["ask","cancel"]:return
  if op=="ask":help[slot]=true
  checking_help=false
  g.display(f.PAGE)
  return
 if op=="help":
  if slot<0 or (f.passed if f.stage=="edit" else answered) or help[slot]:return
  if exam and not help.has(true):checking_help=true
  else:help[slot]=true
  g.display(f.PAGE)
  return
 if op=="continue" and answered:
  question={}
  match f.stage:
   "change":
    f.ticket=Book.Lines.revised(f.index)
    f.editor(g)
   "review":open(g,f,"report")
   "report":
    if wrong<0:f.score+=1
    f.complete(g)
  return
 respond(g,f,op)
 if wrong>=0:record(f.stage)

func editor_header(g,f):
 if f.passed or help[1]:
  g.txt("Tests passed" if f.passed else "Rosa helped",504,35,17,g.TEAL,1,130)
 else:g.button(433,12,143,46,"Ask Rosa",f.CMD+"help",g.MINT,"chat",16)

func draw(g,f):
 if checking_help:
  UI.confirm_help(g,f,"Rosa","  H / X")
  return
 var stage=f.stage
 var label=("Test" if exam else "Dev shift")+"   ·   %d / 5"%NUMBER[stage]
 UI.header(g,f,Book.TOPICS[stage],label)
 var change=stage=="change"
 var hint=change and (answered or help[0])
 var info=Book.Lines.revised(f.index) if hint else f.ticket
 var marker=info.unit+str(int(info.value))
 g.card(g.rect(20,70,283,374),g.NAVY,16,2)
 g.pic("terminal",60,108,39)
 g.txt("ROSA   /   #%d"%(101+f.index),95,108,20,g.GOLD)
 g.ui.draw_dashed_line(g.origin+Vector2(40,141),g.origin+Vector2(282,141),g.SLATE,2,7)
 g.txt(info.title,41,170,22,g.WHITE,0,244)
 g.txt(info.zh,41,200,16,g.MINT,0,244)
 g.txt(("New rule" if hint else "Old rule") if change else "Tested rule",41,245,15,g.MINT)
 g.txt(info.metric+"  "+info.op+"  "+marker,41,276,20,g.GOLD,0,243)
 if change:
  if hint:g.txt("Original   "+info.unit+str(int(info.previous)),41,314,17,g.WHITE)
  else:g.txt("Confirm the change before editing.",41,314,16,g.CREAM,0,242)
 else:
  g.txt("✓  %d / %d   tests passed"%[f.rows.size(),f.rows.size()],41,314,17,g.MINT)
 var slot=Book.ASSISTED.find(stage)
 if slot>=0 and not answered and not help[slot]:
  g.button(40,365,243,55,"Ask Rosa   H / X",f.CMD+"help",g.MINT,"chat",17)
 elif change:
  g.txt("Rosa",41,366,16,g.GOLD)
  g.txt("Does the new limit count?",41,403,16,g.WHITE,0,244)
 else:
  g.txt("Cutoff   "+marker,41,366,16,g.GOLD)
  g.txt(Book.Lines.boundary(f.index,info.value),41,402,17,g.WHITE,0,242)
 UI.replies(g,f,"Rosa",NEXT[stage],"Choose a reply for Rosa.")
