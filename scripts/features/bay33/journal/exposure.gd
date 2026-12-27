extends RefCounted

# Pocket Phone gets a disposable host. In particular, its automatic pop_back()
# and its save() run only against the draft, even when the phone is full.
const Phone = preload("res://scripts/features/lights/phone.gd")
var data = {}
var sim
var s
var saved = false
var message = ""
var photo = []
var view

func save():
 saved = true

func toast(value):
 message = value

func expose(g,source,place,mock):
 sim = g.sim
 s = g.s
 data = source.duplicate(true)
 var phone = Phone.new()
 phone.start(self)
 phone.mount(self,g)
 if not phone.ready(self,0): return false
 if DisplayServer.get_name()=="headless" and g.testing and mock.is_valid():
  var encoded = mock.call()
  if not Phone.Walk.photo_ok(encoded): return false
  photo = [int(s.day),int(s.time),Phone.Daily.age(s),Phone.Daily.name_of(s),phone.street,encoded]
  view = decode(photo)
 else:
  phone.take(self)
  if not saved: return false
  photo = data.album[0]
  view = phone.view
 # Preserve the six-field layout. Use the specific destination when
 # standing at a door, otherwise the district returned by phone.mount().
 if not place.is_empty(): photo[4] = place
 return view != null and fits(view.get_width(),view.get_height())

static func fits(w,h):
 return w == 420 and h > 0 and h <= 420

# The legacy validator checks JPEG markers and size, not image dimensions.
# Inspect bounds before feeding an old, possibly damaged photo to the decoder.
static func decode(row):
 if not row is Array or row.size() != 6 or not Phone.Walk.photo_ok(row[5]): return null
 var bytes = Marshalls.base64_to_raw(row[5])
 var pos = 2
 var frame = false
 while pos + 4 < bytes.size():
  if bytes[pos] != 255: return null
  if bytes[pos+1] == 255:
   pos += 1
   continue
  var tag = bytes[pos+1]
  var length = (bytes[pos+2]<<8) + bytes[pos+3]
  if length < 2 or pos+length+2 >= bytes.size(): return null
  if tag in [192,193,194]:
   if length < 11 or frame: return null
   var h = (bytes[pos+5]<<8) + bytes[pos+6]
   var w = (bytes[pos+7]<<8) + bytes[pos+8]
   if not fits(w,h): return null
   frame = true
  if tag == 218 and frame and length >= 6:
   var img = Image.new()
   if img.load_jpg_from_buffer(bytes) == OK and fits(img.get_width(),img.get_height()):
    return ImageTexture.create_from_image(img)
   return null
  pos += length+2
 return null
