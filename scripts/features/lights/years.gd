extends RefCounted

# One day normally adds two quarters of a year. Store the date of each
# rate change so an older resident never gets younger when the rate changes.
const RATES=[2,1,0]
const NAMES=["1 year every 2 days","1 year every 4 days","Stop aging"]

static func age(s,born,day=-1):
 var last=int(s.day) if day<0 else day
 var at=int(born)
 if last<=at:return 0
 var rate=2
 var q=0
 for row in s.get("extensions",{}).get("lights",{}).get("years",[]):
  var when=int(row[0])
  if when>=last:break
  if when>at:
   q+=(when-at)*rate
   at=when
  rate=int(row[1])
 return (q+(last-at)*rate)/4

static func switch_rate(sim):
 var history=sim.extension_state("lights").get_or_add("years",[])
 var day=sim.s.day
 var n=(choice(sim.s)+1)%3
 if not history.is_empty() and history.back()[0]==day:history.pop_back()
 if choice(sim.s)!=n:history.append([day,RATES[n]])

static func choice(s):
 var history=s.extensions.get("lights",{}).get("years",[])
 return 0 if history.is_empty() else RATES.find(int(history.back()[1]))

static func valid(s):
 var d=s.get("extensions",{}).get("lights",{})
 if not d is Dictionary or not d.get("years",[]) is Array:return false
 var prev=0
 for row in d.get("years",[]):
  if not row is Array or row.size()!=2:return false
  for n in row:
   if not (n is int or n is float) or not is_finite(n) or int(n)!=n:return false
  if row[0]<=prev or row[0]>s.day or not int(row[1]) in RATES:return false
  prev=row[0]
 return true
