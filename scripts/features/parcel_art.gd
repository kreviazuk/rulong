extends RefCounted

# Draw from local vector artwork once per place. Keep the common perforated
# paper separate, so that the pictures can bleed right to their own edges.
const INK="22445a"
const IVORY="fff7d8"
const SUN="ffcd58"
const RED="ec5846"
const JADE="138681"
const SKY="6ad2d6"
const DARK="203858"

var frames={}
var prints={}
var swatch=RegEx.create_from_string("#[A-Fa-f0-9]{6}")

func stamp(g,x,y,w,h,place,earned=true):
 var at=g.origin+Vector2(x,y)
 var size=Vector2(w,h)
 var pad=size/Vector2(22,220./15.)
 g.ui.draw_texture_rect(paper(),Rect2(at,size),false)
 g.ui.draw_texture_rect(picture(place,earned),Rect2(at+pad,size-2.*pad),false)

func _render(body,w,h):
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 %s %s" stroke-linecap="round" stroke-linejoin="round">'%[w,h,w,h]+body+'</svg>'
 var image=Image.new()
 if image.load_svg_from_string(svg,1.6)!=OK:
  push_error("Cannot rasterize delivery artwork")
  return null
 image.generate_mipmaps()
 return ImageTexture.create_from_image(image)

func paper():
 if not frames.is_empty():return frames.paper
 var d="M2 2"
 # Half circles cut into all four edges.
 for j in 16:d+="h5a5 5 0 0 0 10 0h5"
 d+="h6v3"
 for j in 10:d+="v5a5 5 0 0 0 0 10v5"
 d+="v13h-3"
 for j in 16:d+="h-5a5 5 0 0 0 -10 0h-5"
 d+="h-3v-8"
 for j in 10:d+="v-5a5 5 0 0 0 0 -10v-5"
 d+="z"
 frames.paper=_render(_p("fffdf0",d,"bcab89",1.7)+_r(13,13,304,194,"d4bea0"),330,220)
 return frames.paper

func picture(place,earned=true):
 var key=place if earned else "blank/"+place
 if not prints.has(key):
  var art=_scene(place)
  if not earned:
   var muted={}
   for match_color in swatch.search_all(art):
    var hex=match_color.get_string()
    if muted.has(hex):continue
    var c=Color(hex)
    var grey=.54+.45*(c.r*.3+c.g*.57+c.b*.13)
    muted[hex]="#"+Color(grey,grey+.012,grey-.03).lerp(c,.14).to_html(false)
   for hex in muted:art=art.replace(hex,muted[hex])
  prints[key]=_render(art,300,190)
 return prints[key]

func _p(fill,d,stroke="",width=3):
 var edge=' stroke="#%s" stroke-width="%s"'%[stroke,width] if stroke!="" else ""
 return '<path fill="%s" d="%s"%s/>'%["#"+fill if fill!="" else "none",d,edge]
func _line(color,width,d):return _p("",d,color,width)
func _r(x,y,w,h,c,r=0):return '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="#%s"/>'%[x,y,w,h,r,c]
func _e(x,y,w,h,c):return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#%s"/>'%[x,y,w,h,c]
func _c(x,y,r,c):return _e(x,y,r,r,c)
func _at(x,y,scale,art,angle=0):return '<g transform="translate(%s %s) rotate(%s) scale(%s)">%s</g>'%[x,y,angle,scale,art]
func _sky(c):return _r(0,0,300,190,c)
func _cloud(x,y,s,c="fff6d9"):
 return _at(x,y,s,_p(c,"M0 0q1-11 15-11c6-24 29-25 36-3q23-6 25 14Z"))
func _spark(x,y,s=1,c=IVORY):
 return _at(x,y,s,_p(c,"M0-13Q1-1 10 0Q1 1 0 13Q-1 1-10 0Q-1-1 0-13"))
func _tree(x,y,s,leaf):
 return _at(x,y,s,_p(leaf,"M0 0C-36 0-20-65 0-68C20-65 36 0 0 0Z")+_line(INK,4,"M0 15V-43M0-13L-9-23M0-24L8-32"))
func _canopy(a,b):
 var t=""
 for j in 10:
  t+=_at(j*30,0,1,_p(a if j%2==0 else b,"M0-2H30V17C31 34-1 34 0 17Z"))
 return t
func _scene(place):
 match place:
  "cafe":return _cafe()
  "home":return _home()
  "market":return _market()
  "inn":return _inn()
  "bakery":return _bakery()
  "clinic":return _clinic()
  "school":return _school()
  "garage":return _garage()
  "bank":return _bank()
  "library":return _library()
  "florist":return _florist()
  "diner":return _diner()
  "post":return _post()
  "museum":return _museum()
  _:return _station()

func _cafe():
 var t=_sky("3db6ac")+_cloud(220,71,1)+_cloud(6,94,.7)
 t+=_p("238783","M-1 100Q66 77 129 111T301 85V191H-1Z")
 t+=_r(0,125,300,65,"e87743")+_r(0,125,300,28,"ffb856")+_canopy("db4a3d",IVORY)
 t+=_e(152,155,96,19,"aa513c")+_e(143,148,99,19,"ffe8aa")+_e(143,145,95,15,"fffef5")
 t+=_line(IVORY,14,"M210 98C268 70 253 144 198 130")
 t+=_p("ffe8ac","M68 92H215Q211 153 142 153Q73 153 68 92")
 t+=_p("ffffed","M68 92H183Q188 143 127 148Q78 144 68 92")
 t+=_e(142,92,74,21,IVORY)+_e(142,93,65,16,"873c2b")+_e(142,94,49,12,"da8841")
 t+=_p("fff5cd","M142 103C128 97 108 94 113 90Q120 83 142 91Q163 83 171 90C176 94 156 99 142 103")
 t+=_line(IVORY,5,"M128 59C110 47 136 45 123 36M150 64C133 51 162 46 149 33M169 61C155 53 181 48 168 39")
 t+=_spark(55,58,1.1)+_spark(210,51,.72)
 for pos in [[39,163,-28],[259,154,35],[253,172,-29]]:
  t+=_at(pos[0],pos[1],1,_e(0,0,12,7,"642d22")+_line("ce8754",2,"M-9-1C-3-5 2 5 9 0"),pos[2])
 return t

func _home():
 var t=_sky("7fdadc")+_c(229,48,32,"fff29d")+_cloud(-12,59,1.2)+_cloud(244,89,.9)
 t+=_p("298d90","M0 125Q49 98 98 121T300 109V190H0Z")+_p("99c55b","M0 157L300 134V190H0Z")
 t+=_tree(31,145,1.23,"378e58")+_tree(282,147,.8,"176d5b")
 t+=_r(68,30,16,44,"b44e43")+_r(63,25,26,9,IVORY)
 t+=_r(58,68,174,95,"ffcc7b")+_r(63,80,161,10,"e19753")
 t+=_p("cf493f","M41 80L72 41H209L250 80Z")+_line("ff8460",6,"M65 65H229M74 52H215")
 for x in [71,99,171,200]:
  for y in [94,128]:
   t+=_r(x,y,20,27,IVORY,1)+_r(x+4,y+3,12,18,INK,1)+_r(x+3,y+10,15,3,"8acdc2")
 t+=_p("fff4c8","M107 164V72L145 37L182 72V164Z")+_line(RED,10,"M98 77L145 34L191 77")
 t+=_c(145,79,13,"e99b57")+_c(145,79,9,INK)
 t+=_p("127678","M124 164V126C124 98 166 98 166 126V164Z")+_c(153,142,3,SUN)
 t+=_p("ffe29b","M126 163H165L201 191H91Z")+_tree(244,153,1.3,"59a645")
 for x in [5,29,55,84,213,236,259,281,305]:
  t+=_c(x,177+(x%2)*6,21,"157c61")+_c(x+4,172,4,"fd9561")+_c(x-6,165,3,SUN)
 return t

func _market():
 var t=_sky("137f70")+_r(8,0,284,121,"19585d")
 t+=_r(18,0,12,129,"cd7337")+_r(268,0,12,129,"cd7337")
 t+=_line(SUN,3,"M9 11Q150 111 294 11")
 for x in [45,96,150,204,255]:
  var y=62.-pow((x-150.)/18.,2)
  t+=_c(x,y,8,"ffe699")+_c(x,y,4,"fffce7")
 t+=_canopy("ffad37","fff3c8")
 for j in 3:
  var x=17+j*91
  for a in 2:
   for b in (2+a):
    var ix=x+26+36*b-18*a
    var iy=92+29*a+4*(b%2)
    var fruit=[RED,"ffb91d","88c73a"][j]
    t+=_c(ix,iy,20,["b33832","db762a","529347"][j])+_c(ix,iy-3,17,fruit)
    t+=_at(ix,iy-16,.8,_p("35a466","M0 0Q0-15 24-18Q22-1 0 0Z"))
    t+=_e(ix-6,iy-8,4,3,IVORY)
  t+=_r(x-7,130,89,60,"ab5128")+_r(x-7,130,89,19,"ffcd71")+_r(x-7,154,89,17,"e99440")+_r(x-7,177,89,17,"e99440")
  t+=_r(x+14,137,45,25,"fff3cb",2)
  t+=_p(["ca4532","eb8831","49984b"][j],"M%d 154q9-11 19-9q-6 12-19 9"%int(x+26))
 return t

func _inn():
 var t=_sky("343768")+_c(48,46,26,"ffdd74")+_c(58,37,24,"343768")
 for v in [[24,85,.65],[101,29,.85],[237,27,.7],[278,66,.84],[88,80,.45],[64,15,.36]]:
  t+=_spark(v[0],v[1],v[2])
 t+=_p("5e589b","M-1 121L35 92L80 119L157 70L224 110L259 86L300 128V190H-1Z")
 t+=_r(0,152,300,38,"3a659b")
 for x in [2,45,136,252,286]:
  t+=_p("193e59","M%d 161l20-58 20 58Z"%x)
 t+=_r(115,81,149,75,"b76474")+_r(145,45,85,111,"ed926c")
 t+=_p("6e385b","M105 82L127 63H254L274 82M131 45L187 11L244 45Z")
 t+=_line("ffbe6b",4,"M132 45H244M107 82H145M230 82H274")
 for x in [123,154,181,208,240]:
  for y in [54,88,118]:
   if y==54 and x in [123,240] or y==118 and x in [154,181,208]:continue
   t+=_r(x,y,15,21,"913b56")+_r(x+2,y+2,11,16,"fff08c")
 t+=_r(163,117,48,39,"68365a")+_r(170,126,34,30,"fece6a")+_r(185,123,4,35,"793967")
 t+=_p("c33952","M145 123L155 108H219L229 123Z")+_line("ffdd70",3,"M146 123H228")
 t+=_r(151,155,72,6,"f08d67")+_r(142,162,90,6,"be646c")+_e(80,177,71,8,"203858")
 t+=_line("f7b761",7,"M55 126V109Q55 102 60 102H83Q90 102 90 109V125")
 t+=_r(17,115,110,60,"8e3a46",9)+_r(20,115,102,55,"e66048",9)
 t+=_r(39,115,10,57,"ffbe53")+_r(95,115,10,57,"ffbe53")
 return t+_c(71,142,17,IVORY)+_at(71,142,.95,_spark(0,0,1.3,JADE))

func _bakery():
 var t=_sky("ffa76d")+_c(115,91,75,"ffe89c")+_cloud(-12,53,1.)+_cloud(211,78,1.46)
 t+=_p("ffd067","M0 93Q66 84 149 116T300 102V190H0Z")
 for k in [0,1]:
  var stalk=_line("c06431",4,"M0 0V106")
  for j in 5:
   stalk+=_at(0,10+j*14,1,_p("ed8b26","M0 0Q-18 0-18-18Q-2-14 0 0Q3-15 18-18Q17 0 0 0Z"))
  t+=_at(40+k*229,67,1,stalk,-14 if k==0 else 14)
 t+=_r(0,157,300,33,"d56744")+_e(149,165,113,15,"a94738")
 for j in 3:
  var loaf=_r(-21,-119,42,142,"c75b26",20)+_r(-19,-119,35,136,"ef8d2d",18)
  for i in 3:
   loaf+=_at(-3,-91+i*27,1,_e(0,0,18,6,"ffe699"),-30)
  t+=_at(127+j*23,129,.94 if j==1 else 1.05,loaf,j*29-18)
 t+=_p("914523","M57 99H244L218 165H82Z")+_p("cd7036","M62 99H233L210 154H87Z")
 for j in 3:
  t+=_r(70+6*j,111+j*17,158-12*j,9,"ffb454",3)
 t+=_r(54,94,192,17,"9c4525",8)+_r(56,94,188,11,"ffc974",5)
 t+=_p("fff7dc","M87 93L151 108L109 139Z")+_line(RED,4,"M100 105L111 130L139 111")
 return t+_spark(53,31)+_spark(245,29,.8)

func _clinic():
 var t=_sky("79ddd0")+_c(150,93,80,"caefcb")+_cloud(-4,72,.87)+_cloud(220,52,.94)
 t+=_p("37ad91","M0 185Q70 105 148 153Q227 110 300 152V190H0Z")
 for j in 2:
  var x=39+214*j
  var leaf=_p("11605f","M0 0Q-20-21 0-54Q20-22 0 0Z")+_line("82dca8",2,"M0-35V12")
  t+=_at(x,150,1,leaf,-34)+_at(x,150,.86,leaf,18)
 t+=_p("ec4d57","M155 153C40 85 107-2 155 49C201-2 272 86 155 153Z")
 t+=_p("ff7968","M142 121C50 54 115 12 148 54Q171 79 142 121")
 t+=_r(140,53,30,70,"fffbe4",4)+_r(120,73,70,30,"fffbe4",4)
 t+=_line("fffbe4",5,"M77 58Q40 67 59 109Q69 129 88 107L93 102")
 t+=_line(INK,7,"M71 117C69 180 214 201 231 113")
 t+=_c(230,102,20,INK)+_c(230,102,14,IVORY)+_c(230,102,8,JADE)
 return t+_spark(32,36,1.44)+_spark(257,76,.66)+_spark(195,155,.88)


func _school():
 var t=_sky("54bcee")+_c(65,50,26,"ffdb58")+_cloud(-11,63,1.3)+_cloud(203,67,1.5)
 t+=_p("8fd87e","M0 125Q85 77 154 133Q247 98 300 116V190H0Z")
 t+=_r(39,95,222,68,"fad776")+_p("dd5548","M26 96L45 75H255L274 96Z")
 t+=_r(149,7,3,39,INK)+_p(RED,"M152 8H188L180 15L188 22H152Z")
 t+=_p("fc964f","M100 166V77L150 38L201 77V166Z")
 t+=_line("ae3f37",11,"M95 78L150 35L206 78")+_line(RED,7,"M95 76L150 33L206 76")
 t+=_c(150,78,19,INK)+_c(150,78,16,IVORY)+_line(INK,3,"M150 66V78L159 83")
 for j in [51,74,208,231]:
  for k in [105,131]:
   t+=_r(j,k,16,21,IVORY)+_r(j+2,k+2,12,15,"27698d")
 t+=_r(123,113,54,53,INK)+_r(128,118,44,49,SKY)+_r(148,116,4,48,INK)
 t+=_r(116,107,68,11,RED)+_r(0,162,300,28,"57b369")+_p("fee4a2","M124 162H176L214 190H84Z")
 for x in [25,65,235,276]:
  t+=_tree(x,158,1.33 if x in [25,276] else .72,"25865c" if x in [25,276] else "91d64d")
 t+=_line(IVORY,2,"M0 16Q42 62 114 34M300 16Q255 62 187 34")
 for k in range(5):
  var y=[25,35,40,42,40][k]
  t+=_at(11+k*20,y,.9,_p([RED,SUN,IVORY,JADE,RED][k],"M-9 0H9L0 16Z"),24-k*10)
  t+=_at(289-k*20,y,.9,_p([IVORY,RED,SUN,JADE,SUN][k],"M-9 0H9L0 16Z"),k*10-24)
 return t

func _garage():
 var t=_sky("ffbc5e")+_c(222,58,42,"fff3b2")+_cloud(12,60,.8)
 t+=_p("f7844a","M0 82L41 56L114 95L205 73L245 90L300 59V190H0Z")
 t+=_p("cb5955","M0 106L101 78L132 99L185 93L230 108L300 91V190H0Z")
 t+=_r(0,138,300,52,"344963")+_line("ffd05b",5,"M-10 176H42M77 176H163M213 176H270")
 t+=_e(145,150,127,10,DARK)
 t+=_at(96,68,1,_p("657488","M-12-53Q22-44 7-16V28Q23 39 14 60L0 42L-8 43L-6 65Q-30 48-6 27V-16Q-27-24-21-48L-9-30L0-31Z",IVORY,4),53)
 t+=_p("137681","M27 128V84H128L144 56H195L219 87L251 97Q265 101 265 113V138H27Z",INK,4)
 t+=_p("54c7b6","M26 91H139L151 63H192L215 95L255 104V116H26Z")
 t+=_p(INK,"M146 90L156 65H190L206 90Z")+_p("a7e1d7","M152 87L159 69H181L161 87Z")
 t+=_r(24,84,109,9,IVORY,2)+_r(146,99,17,5,INK,2)+_r(250,105,15,12,IVORY,3)
 t+=_r(15,125,29,12,IVORY,4)+_r(241,125,32,12,IVORY,4)+_r(23,97,13,11,RED,2)
 for x in [66,211]:
  t+=_c(x,136,25,DARK)+_c(x,136,14,IVORY)+_c(x,136,8,"659399")
 return t+_spark(274,109,.9)+_spark(179,30,.75)

func _coin(x,y,s):
 return _at(x,y,s,_c(0,3,34,"b56325")+_c(0,0,34,"ffe083")+_c(0,0,28,"ec8e22")+_c(0,2,26,"ffbf2d")+_p("ffe782","M0-21L6-7L21-6L9 4L13 19L0 11L-13 19L-9 4L-21-6L-6-7Z"))

func _bank():
 var t=_sky("298884")+_c(109,76,56,"53b69c")+_cloud(212,59,.98,"7bdaba")
 t+=_r(0,151,300,39,"1b665e")+_r(43,74,154,76,"335562")
 for x in [45,85,125,165]:
  t+=_r(x,72,24,78,"ebbd7e")+_r(x,72,15,78,"fff3c7")+_r(x-5,70,34,11,"fff5d2",3)+_r(x-5,137,34,12,"ffe9ad",3)
 t+=_p("ffda98","M16 69L117 16L218 69V76H16Z")+_p("d58c3b","M44 64L117 26L190 64Z")
 t+=_line(IVORY,6,"M15 69L117 15L219 69")+_line("fff2cc",4,"M17 70H217")
 t+=_coin(117,47,.5)+_r(31,146,174,11,"ffe29b")+_r(20,156,192,13,"f2bb6a")+_r(10,167,214,12,"fff0be")
 t+=_e(228,168,66,11,"174f52")
 for j in range(6):
  t+=_r(192,155-j*11,89,11,"c16c25",5)+_r(192,153-j*11,89,9,"ed9d26",4)+_r(201,153-j*11,37,8,SUN,2)
 t+=_coin(194,133,1.34)+_coin(237,74,.96)
 return t+_spark(225,28,1.1)+_spark(277,75,.75)+_spark(30,105,.74)

func _library():
 var t=_sky("496195")+_c(184,83,66,"8bbce7")+_r(118,83,132,63,"8bbce7")
 t+=_c(209,52,18,"fff499")+_cloud(155,92,1.1,"abdbfc")
 t+=_r(182,15,5,115,"354772")+_r(115,76,136,5,"354772")
 t+=_r(0,122,300,68,"974e37")+_r(0,126,300,23,"db7e3d")
 for j in 4:
  var x=192+j%2*14
  var y=144-j*21
  t+=_r(x,y,110,21,[JADE,RED,SUN,"255583"][j],6)+_r(x+32,y+4,72,13,IVORY,5)
 t+=_e(68,147,53,11,"713f34")+_r(54,65,12,79,"163c51")+_r(56,65,4,74,"e89432")
 t+=_e(60,139,32,8,"e89432")+_p("ffb944","M22 77L36 23H76L98 77Z")+_p("ffe597","M41 77L47 23H60L71 77Z")
 t+=_e(60,76,38,7,IVORY)+_c(60,80,13,"ffe380")+_r(50,18,15,7,INK,4)
 t+=_e(136,174,100,10,"703846")
 t+=_p("e55c44","M36 117Q100 102 136 127Q168 103 236 117V170Q169 160 136 178Q98 161 36 170Z",INK,3)
 t+=_p("ffe7a0","M42 107Q106 91 136 122Q174 94 230 107V164Q167 152 136 172Q99 154 42 164Z")
 t+=_p("fff7d4","M52 99Q98 88 136 117Q177 87 219 99V155Q170 146 136 166Q96 149 52 155Z")
 t+=_line("dcad69",3,"M136 120V164M66 115Q94 111 121 126M66 127Q94 123 121 138M66 139Q94 135 121 150M151 126Q178 111 206 115M151 138Q178 123 206 127M151 150Q178 135 206 139")
 return t+_p(RED,"M158 105L170 101V153L164 145L158 156Z")+_spark(109,53,.84)+_spark(145,69,.72)


func _flower(x,y,r,c):
 var f=""
 for a in 6:f+=_e(13*cos(a*PI/3),13*sin(a*PI/3),10,10,c)
 return _at(x,y,r,f+_c(0,0,10,"df7c2f")+_c(0,0,7,"ffdc4e"))

func _florist():
 var t=_sky("ffa099")+_c(150,103,93,"ffdbaf")
 var leaf=_p("167463","M0 0Q-22-21-2-68Q24-24 0 0Z")+_line("80c780",2,"M0-44V2")
 for k in 6:t+=_at(123+k*12,88 if k in [2,3] else 107,1.2,leaf,-64+26*k)
 t+=_p("159283","M76 76L165 185L233 82Z")
 t+=_flower(84,58,1.22,"ae3970")+_flower(130,47,1.38,"ef5148")+_flower(181,50,1.24,"ed678c")
 t+=_flower(221,72,1.2,"ed5149")+_flower(114,83,1.04,"fff7e1")+_flower(167,88,1.34,"fffde7")
 t+=_p("ffcc6a","M61 83L178 129L122 190Z")+_p("fff0bb","M241 88L125 129L177 190Z")
 t+=_r(120,136,60,12,"ba4367",4)+_p("ea4958","M150 141Q99 93 95 127Q92 165 150 141Q204 163 200 123Q196 98 150 141Z")
 t+=_p("ab3861","M144 146L112 160L120 162L118 175ZM155 145L187 159L184 166L193 172Z")+_c(150,140,11,"e13750")
 return t+_spark(257,29,1.3)+_spark(30,107)+_spark(233,148,.78)+_spark(33,42,.61)

func _diner():
 var t=_sky("e9544a")+_c(204,77,94,"fb7c52")
 t+=_r(0,130,300,60,"fff5d1")
 for j in 3:
  for i in 8:t+=_r(40*i+20*(j%2),130+j*20,20,20,"32a9ae")
 t+=_e(153,154,129,17,"9d5646")
 t+=_line(IVORY,9,"M228 64L243 21L274 16")
 t+=_p("199398","M182 46H269L256 149H198Z")+_p("45d6cf","M185 50H246L237 145H198Z")
 t+=_r(179,43,92,13,IVORY,5)+_spark(231,86,1.2)
 t+=_e(118,151,102,16,"ffdc89")+_e(118,146,102,16,IVORY)
 t+=_r(42,115,153,33,"eb8329",16)+_r(47,119,143,23,"ffb732",14)
 t+=_r(34,95,167,31,"763222",11)+_p("ffda34","M43 95H189V104H157L127 123L99 104H43Z")
 t+=_r(42,83,155,16,"cd3927",8)
 for j in 8:t+=_e(45+j*21,82+(j%2)*3,15,12,"70bc37")
 t+=_p("ffa72f","M36 74C40 10 190 3 200 74Z")+_line("f18929",6,"M36 74H200")
 for x in [68,95,122,149,176]:t+=_at(x,47+abs(x-120)*.25,.94,_e(0,0,6,2.7,IVORY),-28)
 return t+_spark(37,30,1.23)+_spark(279,100,.9)

func _post():
 var t=_sky("6cafde")+_cloud(-9,108,1.48)+_cloud(217,63,1.27)+_cloud(97,76,.61)
 t+=_p("349399","M0 139Q83 115 162 149Q231 96 300 139V190H0Z")+_r(0,165,300,25,"185c73")
 t+=_r(197,125,21,64,"783b34")+_r(202,125,7,64,"c47645")
 t+=_p("c13a41","M121 128V107Q121 74 157 74H226Q265 74 265 110V128Z")
 t+=_p("fc6555","M125 110Q127 74 157 74H226Q265 74 265 110Z")
 t+=_p("822940","M121 131V108C121 62 191 62 191 108V131Z",IVORY,5)
 t+=_r(216,47,7,56,INK)+_c(220,102,8,"ffe293")+_r(216,45,40,21,RED,3)
 t+=_at(27,105,.96,_r(0,0,122,73,"ffcf91",4)+_p("fff9d9","M0 0H122L61 49Z")+_p("fff1cd","M0 73L48 32L63 41L77 32L122 73Z")+_line("bf8456",3,"M0 0L61 44L122 0")+_c(61,42,11,"f35342"),-11)
 t+=_p(IVORY,"M37 38L148 9L105 59L79 43L68 66L63 46Z")+_p("2e6590","M63 46L148 9L79 43L68 66Z")
 return t+_spark(180,37,.94)+_spark(23,72,.68)+_spark(272,135,.79)

func _museum():
 var t=_sky("3b779a")+_c(150,90,116,"8ed1d1")+_c(150,90,104,"326187")
 t+=_r(0,137,300,53,"245575")+_r(33,120,234,37,"33678a")+_r(43,150,213,18,"163954")+_r(25,167,250,14,"517b99")
 t+=_line("c09465",5,"M104 81V148M207 103V148")
 t+=_line("ffe3a1",10,"M22 121Q53 128 87 83C126 31 172 73 205 82L223 53")
 for k in 9:
  t+=_at(89+13*k,[81,69,62,61,62,65,70,77,82][k],1,_line("fff3ca",5,"M0 0Q21 18 1 37"))
 t+=_line("ffdc92",9,"M110 81L93 112L122 122L110 144H125M181 96L192 108L189 137H202")
 t+=_p("fff3cf","M203 56Q197 12 231 14L274 31L279 48L232 46L242 56L274 53L261 67L224 65Z")
 t+=_c(222,34,9,INK)+_e(259,38,5,3,INK)
 t+=_p("ffdbc0","M246 46L251 53L256 46L262 52L267 46Z")
 return t+_spark(79,37,1.22)+_spark(240,108,.88)+_spark(41,72,.71)+_spark(160,35,.77)

func _station():
 var t=_sky("1c98ba")+_c(233,55,37,"ffdb69")+_cloud(24,51,.98)+_cloud(197,80,1.4)
 t+=_p("87dacf","M-2 104Q55 53 148 91T300 98V190H-2Z")
 t+=_r(0,112,300,78,"2fb9b1")+_line("9ce3ca",3,"M176 128H212M231 146H269M194 159H224M260 175H300")
 t+=_p("196268","M202 130L227 108L277 117L300 126V137Z")
 t+=_p(IVORY,"M226 116H270L259 36H237Z")+_p(RED,"M230 96L266 72L262 52L233 75Z")
 t+=_r(234,25,28,21,INK)+_r(240,26,16,15,SUN)+_p(RED,"M226 26L248 9L270 26Z")+_r(228,42,40,7,INK)
 t+=_p("ffb44b","M0 146L147 135L231 190H0Z")+_line(INK,6,"M0 181L85 141L144 141L179 190")
 t+=_r(-15,69,143,76,"f6d491",9)+_r(-1,114,125,25,RED)
 for x in [-8,23,54]:t+=_r(x,82,23,25,INK,5)
 t+=_r(65,46,104,114,INK,26)+_r(65,41,104,105,"ec4d43",22)+_r(71,51,91,71,IVORY,20)
 t+=_r(77,59,79,44,"215478",13)+_r(114,59,5,47,IVORY)
 t+=_p("458ab2","M82 89L107 59H96L81 77ZM121 98L148 61H135L121 76Z")
 t+=_c(84,125,12,INK)+_c(84,125,8,IVORY)+_c(148,125,12,INK)+_c(148,125,8,IVORY)
 return t+_spark(130,19,.88)+_spark(189,85,.85)+_spark(281,41,.82)

