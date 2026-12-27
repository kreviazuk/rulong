extends RefCounted

# The current shift is never resumed after process death. Keep just the
# last paid ticket with the wallet to reject a repeated closing request.
const KEY="bay34_foodtruck"

static func valid(d,_s):
 if not d is Dictionary or d.size()!=1 or not d.get("id") is String:return false
 var fields=d.id.split(":")
 return fields.size()==3 and fields[0]=="foodtruck" and d.id.length()<=60 \
  and fields[1].is_valid_int() and fields[2].is_valid_int()
