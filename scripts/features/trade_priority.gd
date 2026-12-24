extends RefCounted

# The legacy family deck uses index 15, while numeric deck 15 is the beach.
const PLACES={"cafe":0,"hearth":1,"market":2,"bakery":4,"bike":7,"florist":10,"diner":11}
static func _topic(id:String):
 if id.is_valid_int():return floori(float(id)/200.)
 if id.begins_with("b:"):
  var area=int(id.substr(2).get_slice("-",0))
  return "ruby" if area==15 else area
 var prefix=id.trim_prefix("shop-").get_slice("-",0).get_slice("_",0).get_slice(":",0)
 return PLACES.get(prefix,prefix)

enum {MISTAKE,LATE,LEVEL,PIN,ID,TOPIC}

static func _to_set(arr:Array,prefix:String="")->Dictionary:
 var out={}
 for id in arr:out[prefix+id]=true
 return out

static func arrange(s,ids:Array)->Array:
 var day=int(s.get("day",1))
 var learn=s.get("extensions",{}).get("learning",{})
 var rev=learn.get("reviews",{})
 var bad=_to_set(s.get("bad",[]),"b:")
 var fav=_to_set(learn.get("saved",[]))
 var items=[]
 for id in _to_set(ids):
  var r=rev.get(id)
  var ok=r is Array and r.size()>=2
  var late=maxi(0,day-int(r[0])) if ok else 0
  items.append([bad.has(id),late,int(r[1]) if ok else 0,fav.has(id),id,_topic(id)])
 items.sort_custom(_cmp)
 return _interleave(items,10)

static func _cmp(a:Array,b:Array)->bool:
 if a[MISTAKE]!=b[MISTAKE]:return a[MISTAKE]
 if a[LATE]!=b[LATE]:return a[LATE]>b[LATE]
 if a[LEVEL]!=b[LEVEL]:return a[LEVEL]<b[LEVEL]
 if a[PIN]!=b[PIN]:return a[PIN]
 return a[ID]<b[ID]

# Only break ties. Prefer an unseen topic, then the least recently seen one.
# At most ten scans of the sorted deck, leaving the tail in priority order.
static func _interleave(items:Array,cap:int)->Array:
 var n=items.size()
 var used={}
 var last={}
 var out=[]
 var head=0
 for i in mini(cap,n):
  while head<n and used.has(head):head+=1
  var pick=head
  var h=items[head]
  var stamp=last.get(h[TOPIC],-1)
  if stamp>=0:
   for j in range(head+1,n):
    if used.has(j):continue
    var c=items[j]
    if c[MISTAKE]!=h[MISTAKE] or c[LATE]!=h[LATE] or c[LEVEL]!=h[LEVEL] or c[PIN]!=h[PIN]:break
    var previous=last.get(c[TOPIC],-1)
    if previous<stamp:
     pick=j
     stamp=previous
     if previous<0:break
  used[pick]=true
  out.append(items[pick][ID])
  last[items[pick][TOPIC]]=i
 for k in range(head,n):
  if not used.has(k):out.append(items[k][ID])
 return out
