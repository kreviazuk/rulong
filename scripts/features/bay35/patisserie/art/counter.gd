extends "confection.gd"

const SKIN = "ffbf90"

func workbench():
	# Soft maple planks and a stitched gingham runner.
	b(0,-.12,.9,15.,.2,5.4,"9d5b3a")
	for i in 12:
		var z = i*.45-1.55
		b(0,-.032,z,15.,.064,.444,["e79b66","e8a268","eeb377","f1b877"][i%4])
		for j in 5:
			var x = sin(i*4.+j)*.77+(j-2.)*1.6
			oval(x,.001,z+.18*sin(i*17.+j),.51+.31*cos(j*3.+i),.001,.005,"cf8754")
	b(0,-.015,-1.789,15.,.056,.04,BRASS)
	var x0 = -2.45
	b(x0,.005,.13,1.82,.007,3.67,"fff4d9")
	for ix in 9:
		var xx = x0+(ix-4)*.202
		b(xx,.01,.13,.1,.003,3.67,"f5a69a")
		for iz in 18:
			var zz = (iz-8.5)*.202+.13
			if ix==0:
				b(x0,.012,zz,1.82,.003,.1,"f5a69a")
			b(xx,.014,zz,.1,.003,.1,"de706a")
	for i in 42:
		var a = i*2.4
		var d = 1.51+.76*absf(cos(4.38*i))
		var r = .009+.015*absf(sin(a))
		oval(cos(a)*d,.018,sin(a)*d,r,r*.7,r*.8,["f5bf5a","c0681b","ffefaa"][i%3])
	# Ingredients share one draw call with the worktop.
	var tray = Vector3(-1.93,.018,-.35)
	turn(tray,[[.02,0],[.34,.01],[.54,.24],[.541,.27,BRASS],[.51,.27,CREAM],[.46,.175,CREAM],[.001,.17,"fee6c2"]],TEAL)
	for i in 9:
		var a = i*2.4
		var r = .31 if i<7 else .115
		_strawberry(tray+Vector3(r*cos(a),.174 if i<7 else .26,r*sin(a)),.119)
	for i in 4:
		_lemon(Vector3(-1.98+.1*i,.022+i*.045,.63+.025*i),.19)
	var honey = Vector3(1.93,.002,-.62)
	turn(honey,[[.18,0.],[.29,.03],[.32,.084],[.316,.51],
		[.247,.577],[.24,.616,BRASS],[.273,.645,BRASS],[.25,.674,"b85a0d"],[.02,.658,"db7321"]],"ee8e19",32)
	bead(honey+Vector3.UP*.142,.316,.012,"ffd25e")
	turn(honey,[[.326,.222],[.326,.431]],CREAM,32)
	for i in 3:
		oval(honey.x+.04*(i-1),.325,honey.z+.328,.027,.051,.009,BRASS if i!=1 else "743417")
	for i in [-1,1]:
		oval(honey.x+.034*i,.39,honey.z+.328,.036,.026,.009,TEAL,-i*29.)
	tube(2.02,.86,-.62,.027,.77,"b66026",-25.)
	for i in 5:
		tube(2.106+.014*i,1.058+.031*i,-.62,.113,.022,"e79842",-25.)
	var bowl = Vector3(1.91,.007,.64)
	turn(bowl,[[.14,0.],[.33,.14],[.39,.32],[.39,.35,CREAM],[.37,.356,CREAM],[.32,.254,"efb290"],[.02,.245,CREAM]],"e26154")
	for i in 8:
		_rosette(bowl+Vector3(.214*cos(i*.79),.245,.214*sin(i*.79)),"cream",.07)
	_rosette(bowl+Vector3.UP*.29,"cream",.114)
	packed(self,"PastryCounter")
	_contact_shadow(self,"chair")
	var shade = get_child(-1)
	shade.name = "SoftShadow"
	shade.position = Vector3(.04,.003,.06)
	shade.scale = Vector3(3.26/shade.mesh.size.x,1.,3.26/shade.mesh.size.y)
	turn(Vector3.ZERO,[[.01,.006],[.81,.006],[.87,.037],[.88,.065],[.852,.083,BRASS],[.73,.11],[.708,.15]],TEAL,72)
	packed(self,"Pedestal")

func board(parent):
	turn(Vector3.ZERO,[[.01,.109],[1.27,.109,"87452a"],[1.29,.127,"cb8555"],[1.31,.15,BRASS],
		[1.305,.172,"ffdf97"],[1.29,.18,CREAM],[1.18,.18,CREAM],[1.062,.18,"ead6bd"],[.996,.18,"b78461"],[.01,.18,"e9bb87"]],CREAM,96)
	bead(Vector3.UP*.18,1.266,.006,BRASS,96)
	bead(Vector3.UP*.18,1.112,.005,"bb8a42",96)
	for i in 72:
		var a = TAU*i/72.
		var major = i%6==0
		b(cos(a)*1.19,.182,sin(a)*1.19,.091 if major else .038,.003,.012,TEAL if major else BRASS,0,-rad_to_deg(a))
	oval(0,.185,1.193,.04,.006,.039,"d53932")
	return packed(parent,"Board")

func shop():
	# Window bench, distant trees and hanging shades behind the counter.
	b(0,-.828,-2.545,16.,.08,1.83,"935e41")
	b(0,-.36,-3.41,16.,1.23,.29,"498781")
	b(0,.248,-3.38,16.,.094,.43,"be6b3c")
	for i in 7:
		b((i-3)*1.67,1.49,-3.68,.087,4.33,.129,CREAM)
	b(0,1.21,-3.69,14.,.076,.136,CREAM)
	for side_sign in [-1,1]:
		var x = side_sign*3.71
		b(x,1.2,-3.43,2.83,3.86,.19,"825037")
		for i in 3:
			var y = .312+i*.91
			b(x,y,-3.13,2.88,.089,.56,"dc9560")
			for j in 4:
				var jar = Vector3(x+(j-1.5)*.629,y+.05,-3.09)
				var col = ["dc7258","5f998e","f09741","ffddb5"][(i+j)%4]
				turn(jar,[[.144,0],[.202,.071],[.21,.382],[.148,.462],[.163,.48,BRASS],
					[.162,.542,"ba662b"],[.001,.545,"c37e33"]],col,16)
				oval(jar.x,jar.y+.246,jar.z+.207,.112,.085,.017,CREAM)
		var lamp = Vector3(side_sign*1.96,2.02,-2.55)
		turn(lamp,[[.01,-.012,CREAM],[.349,0],[.35,.043],[.144,.275],[.066,.306,BRASS],
			[.055,.386],[.014,.405],[.013,2.6]],TEAL)
		oval(lamp.x,lamp.y-.018,lamp.z,.11,.094,.11,"fff6c5")
	# Cooling brioche and a small floral arrangement.
	for i in 6:
		var x = 1.17+.242*(i%3)
		var z = -3.38+.214*(i/3)
		oval(x,.414,z,.125,.145,.119,"ca6528")
		oval(x,.523,z,.082,.066,.068,"f7a23e")
	turn(Vector3(.568,.299,-3.38),[[.12,0.],[.199,.14],[.088,.35],[.102,.44]],"8cc4a9",24)
	for i in 7:
		var stem = Vector3(.568+.27*cos(2.4*i),1.066+.179*sin(i*3.4),-3.32+.18*sin(i*2.4))
		var root = Vector3(.568,.64,-3.38)
		var rise = stem-root
		stamp(1,(root+stem)*.5,Vector3(.012,rise.length(),.012),"4d8b4c",Basis(Quaternion(Vector3.UP,rise.normalized())).get_euler()*180./PI)
		for j in 6:
			var a = j*TAU/6
			oval(stem.x+.074*cos(a),stem.y+.074*sin(a),stem.z,.062,.065,.052,CREAM if i%2 else "f79273")
		oval(stem.x,stem.y,stem.z+.046,.055,.055,.046,BRASS)
	var wall = packed(self,"HoneyBakery")
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 17:
		oval((i-8)*.61,.09+.39*sin(6.9*i),-6.4+.37*cos(i),1.02,1.21,.8,
			["98c787","bdd890","86b990","e8d391"][i%4])
	var orchard = packed(self,"Orchard")
	orchard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Each tool's origin is its working edge. The curled fingers and thumb grip
# opposite sides of the handle; the whole assembly follows the active pointer.
func _hand(x,y,z,r):
	oval(x+r*.81,y,z,r*1.01,r*1.37,r*.88,SKIN)
	for i in 4:
		var h = y+(1.36-i)*r*.53
		oval(x-r*.21,h,z-r*.62,r*1.16,r*.329,r*.39,"ffb379",0,-17.)
		oval(x-r*.94,h,z-.091*r,r*.368,r*.301,r*.695,SKIN,0,22.)
	oval(x+r*.29,y+r*.48,z+r*.746,r*.996,r*.425,r*.426,"ffd1a0",-26.)
	oval(x-r*.357,y+r*.707,z+r*1.11,r*.281,r*.22,r*.049,"ffe4c5",-26.)
	oval(x+1.87*r,y-.13*r,z+r*.58,r*1.2,r*.93,r*.89,SKIN,0,-31.)
	oval(x+2.7*r,y-.22*r,z+1.26*r,r*1.04,r*1.15,r*1.134,CREAM,0,-38.)
	oval(x+3.81*r,y-.31*r,z+2.31*r,r*1.96,r*1.288,r*1.306,TEAL,0,-41.)

func bag(parent):
	turn(Vector3.ZERO,[[.022,0.],[.028,.044],[.074,.201],[.076,.213],[.091,.232,BRASS],
		[.091,.253,BRASS],[.084,.266]],STEEL,24,7)
	turn(Vector3.ZERO,[[.081,.25],[.117,.349],[.201,.77],[.191,.89],[.061,1.06],
		[.045,1.096],[.176,1.27],[.149,1.295],[.004,1.21,"e8b08c"]],CREAM,42,7)
	bead(Vector3.UP*.377,.126,.012,"e28c7d")
	bead(Vector3.UP*1.072,.061,.021,"dc5151")
	_hand(.014,.79,0.,.172)
	return packed(parent,"StarNozzle")

func tool_knife(parent, blade):
	if blade:
		b(0.,.124,.528,.016,.243,1.06,STEEL)
		b(0.,.014,.528,.017,.023,1.06,"f4ffff")
		b(0.,.247,.545,.022,.021,1.072,BRASS)
		b(.03,.188,1.452,.118,.12,.877,"683820")
		_hand(.03,.186,1.57,.124)
	else:
		b(.091,.022,0.,.492,.026,.263,STEEL)
		oval(-.144,.021,0.,.071,.013,.132,"d4e4e4")
		b(.425,.103,0.,.282,.034,.142,"d7e7e3",36.)
		oval(.731,.184,0.,.267,.073,.082,"a0522d")
		oval(.552,.184,0.,.07,.08,.087,BRASS)
		_hand(.693,.204,0.,.132)
	return packed(parent,"SliceKnife" if blade else "Spatula")
