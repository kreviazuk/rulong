extends RefCounted

# Four copies of each tile. The numbered suits occupy three disjoint runs
# of nine. Winds and dragons never form a sequence.
const SUITS=["C","D","B"]
const NUM=["1","2","3","4","5","6","7","8","9"]
const HONORS=["East","South","West","North","Red","Green","White"]
const ENDS=[0,8,9,17,18,26,27,28,29,30,31,32,33]

static func label(t):
 return NUM[t%9]+SUITS[t/9] if t<27 else HONORS[t-27]

static func counts(hand):
 var n=[]
 n.resize(34)
 n.fill(0)
 for t in hand:n[t]+=1
 return n

static func _sets(n,i):
 while i<34 and n[i]==0:i+=1
 if i==34:return true
 if n[i]>=3:
  n[i]-=3
  var ok=_sets(n,i)
  n[i]+=3
  if ok:return true
 if i<27 and i%9<7 and n[i+1] and n[i+2]:
  n[i]-=1
  n[i+1]-=1
  n[i+2]-=1
  var ok=_sets(n,i)
  n[i]+=1
  n[i+1]+=1
  n[i+2]+=1
  return ok
 return false

# A kong uses one meld slot. Two pairs of the same tile count for seven
# pairs. Both special hands must be closed, without even a concealed kong.
static func winning(hand,opened=0):
 if opened<0 or opened>4 or hand.size()!=14-3*opened:return ""
 for t in hand:
  if not t is int or t<0 or t>=34:return ""
 var n=counts(hand)
 if n.max()>4:return ""
 if opened==0:
  if n.count(2)+2*n.count(4)==7:return "Seven Pairs"
  var ends=0
  var pair=false
  for t in ENDS:
   if n[t]:ends+=1
   if n[t]==2:pair=true
  if ends==13 and pair:return "Thirteen Orphans"
 for i in 34:
  if n[i]<2:continue
  n[i]-=2
  if _sets(n,0):return "Mahjong"
  n[i]+=2
 return ""

static func choices(hand,opened,t,upstream,can_draw):
 var opts=[]
 if winning(hand+[t],opened)!="":opts.append({"kind":"win","tiles":[t]})
 if not can_draw:return opts
 var same=hand.count(t)
 if same>=3:opts.append({"kind":"kan","tiles":[t,t,t,t]})
 if same>=2:opts.append({"kind":"pon","tiles":[t,t,t]})
 if upstream and t<27:
  for start in range(t-2,t+1):
   if start<0 or start%9>6:continue
   var tiles=[start,start+1,start+2]
   var rest=tiles.duplicate()
   rest.erase(t)
   if rest[0] in hand and rest[1] in hand:opts.append({"kind":"chi","tiles":tiles})
 return opts

static func kongs(hand,melds):
 var result=[]
 var n=counts(hand)
 for t in 34:
  if n[t]==4:result.append({"kind":"hidden","tile":t})
 for i in melds.size():
  var m=melds[i]
  if m.kind=="pon" and n[m.tiles[0]]:result.append({"kind":"add","tile":m.tiles[0],"index":i})
 return result

static func after_claim(hand,tiles,t):
 var copy=hand.duplicate()
 var used=tiles.duplicate()
 used.erase(t)
 for u in used:copy.erase(u)
 return copy

# Distance to a ready hand. Enumerate disjoint sets, incomplete runs and
# pairs. At most one pair is the head, all others occupy incomplete slots.
static func _distance(n,i,melds,runs,pairs,best):
 while i<34 and n[i]==0:i+=1
 var slots=4-melds
 if i==34 or slots==0:
  var head=pairs>0 or (i<34 and n[i]>=2)
  return mini(best,2*slots-mini(slots,runs+maxi(0,pairs-1))-int(head))
 if n[i]>=3:
  n[i]-=3
  best=_distance(n,i,melds+1,runs,pairs,best)
  n[i]+=3
 if i<27 and i%9<7 and n[i+1] and n[i+2]:
  n[i]-=1
  n[i+1]-=1
  n[i+2]-=1
  best=_distance(n,i,melds+1,runs,pairs,best)
  n[i]+=1
  n[i+1]+=1
  n[i+2]+=1
 if best<=0:return best
 if n[i]>=2:
  n[i]-=2
  best=_distance(n,i,melds,runs,pairs+1,best)
  n[i]+=2
 n[i]-=1
 if i<27 and runs<slots:
  for step in [1,2]:
   if i%9+step>=9 or not n[i+step]:continue
   n[i+step]-=1
   best=_distance(n,i,melds,runs+1,pairs,best)
   n[i+step]+=1
 # All identical tiles form the same candidate groups. Skip the remaining
 # copies together once every group containing the first tile was tried.
 best=_distance(n,i+1,melds,runs,pairs,best)
 n[i]+=1
 return best

static func distance(hand,opened):
 var n=counts(hand)
 var best=8
 if opened==0:
  best=6-n.count(2)-n.count(3)-2*n.count(4)
  var unique=0
  var pair=false
  for t in ENDS:
   if n[t]:unique+=1
   if n[t]>=2:pair=true
  best=mini(best,13-unique-int(pair))
 return _distance(n,0,opened,0,0,best)

# Visible counts include our own tiles, every discard and all public melds.
# Neither hints nor opponents inspect hidden hands or the order of the wall.
static func waits(hand,opened,visible):
 var result=[]
 for t in 34:
  if visible[t]<4 and winning(hand+[t],opened)!="":result.append(t)
 return result

static func best_discard(hand,opened,visible):
 var result={}
 var score=-INF
 var tried=[]
 for i in hand.size():
  var t=hand[i]
  if t in tried:continue
  tried.append(t)
  var left=hand.duplicate()
  left.remove_at(i)
  var d=distance(left,opened)
  if d>result.get("distance",9):continue
  var outs=waits(left,opened,visible) if d==0 else []
  var rank=-1000*d
  for u in outs:rank+=100*(4-visible[u])
  # Prefer losing an isolated honor or terminal to breaking a flexible run.
  rank-=left.count(t)*12+4-visible[t]
  if t<27:
   rank-=mini(t%9,8-t%9)
   for u in left:
    if u/9==t/9 and absi(u-t) in [1,2]:rank-=8 if absi(u-t)==1 else 4
  if rank>score:
   score=rank
   result={"index":i,"distance":d,"waits":outs}
 return result

static func ai_claim(opts,hand,opened,t):
 if opts.is_empty():return {}
 if opts[0].kind=="win":return opts[0]
 var target=distance(hand,opened)
 var best={}
 for op in opts:
  var d=distance(after_claim(hand,op.tiles,t),opened+1)
  if d<target or (d==target and op.kind=="kan"):
   best=op
   target=d
 return best
