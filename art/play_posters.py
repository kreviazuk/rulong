"""Draw seven enamel playhouse tickets using plain SVG geometry.

Run python3 art/play_posters.py to regenerate the game assets.
The optional --preview flag uses macOS sips to rasterize the contact sheet.
"""
from math import cos, pi, sin, sqrt
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
INK = "593045"
NAVY = "263663"
CREAM = "fff5cf"
GOLD = "ffcb4e"
WHITE = "fffef2"


def n(x):
    return f"{x:.2f}".rstrip("0").rstrip(".")


class Medal:
    def __init__(self, name, sky, horizon):
        self.name = name
        self.lines = []
        self.defs = []
        self.grad("sky", sky, horizon)
        self.grad("metal", "fff096", "ee8c32")
        self.grad("sun", "fff799", "ffae38")
        self.grad("red", "ff7662", "db294b")
        self.grad("honey", "ffbd63", "cb682f")
        self.grad("sea", "49dbcc", "348bd7")
        self.grad("lawn", "d2ed68", "51b457")
        self.circle(120, 120, 100, "@sky")

    def color(self, c):
        if c == "-":
            return "none"
        if c.startswith("@"):
            return f"url(#{self.name}_{c[1:]})"
        return "#" + c

    def grad(self, key, a, b):
        self.defs.append(f'<linearGradient id="{self.name}_{key}" x1="0%" y1="0%" x2="0%" y2="100%">'
                         f'<stop offset="0%" stop-color="#{a}"/><stop offset="100%" stop-color="#{b}"/></linearGradient>')

    def add(self, item, color, edge=None, width=4):
        ink = f' stroke="{self.color(edge)}" stroke-width="{n(width)}"' if edge else ""
        self.lines.append(f'<{item} fill="{self.color(color)}"{ink}/>')

    def path(self, d, color, edge=None, width=4):
        self.add(f'path d="{d}"', color, edge, width)

    def line(self, d, edge, width=4):
        self.path(d, "-", edge, width)

    def circle(self, x, y, r, *paint):
        self.add(f'circle cx="{n(x)}" cy="{n(y)}" r="{n(r)}"', *paint)

    def oval(self, x, y, rx, ry, *paint):
        self.add(f'ellipse cx="{n(x)}" cy="{n(y)}" rx="{n(rx)}" ry="{n(ry)}"', *paint)

    def box(self, x, y, w, h, r, *paint):
        self.add(f'rect x="{n(x)}" y="{n(y)}" width="{n(w)}" height="{n(h)}" rx="{n(r)}"', *paint)

    def begin(self, x, y, scale=1, angle=0):
        self.lines.append(f'<g transform="translate({n(x)} {n(y)}) rotate({n(angle)}) scale({n(scale)})">')

    def end(self):
        self.lines.append("</g>")

    def land(self, y, up, color):
        # Closed circular segment. The rim will overlap the last three pixels.
        half = sqrt(97**2 - (120 - y)**2)
        d = (f"M{n(120-half)} {n(y)} Q120 {n(y-2*up)} {n(120+half)} {n(y)} "
             f"A97 97 0 {int(y<120)} 1 {n(120-half)} {n(y)}Z")
        self.path(d, color)

    def star(self, x, y, r, color=CREAM, edge=None, width=2):
        self.begin(x, y, r / 10)
        self.path("M0 -11 Q1 -2 9 0 Q1 2 0 11 Q-1 2 -9 0 Q-1 -2 0 -11Z", color, edge, width)
        self.end()

    def sparkle(self, x, y, r, color=CREAM):
        self.star(x, y, r, color)
        self.circle(x+r*.91, y-r*.8, r*.19, WHITE)

    def cloud(self, x, y, s=1, color=WHITE):
        self.begin(x, y, s)
        self.path("M-18 6 C-28 6 -27 -4 -18 -5 Q-17 -13 -7 -12 C0 -26 18 -17 16 -5 C28 -5 29 6 18 6Z", color)
        self.end()

    def flower(self, x, y, size, color=WHITE):
        for j in range(5):
            a = 2*pi*j/5 - pi/2
            self.circle(x+cos(a)*size*.59, y+sin(a)*size*.59, size*.45, color)
        self.circle(x, y, size*.4, GOLD)

    def waves(self, y, color):
        for x, w in [(53, 14), (102, 19), (156, 11), (177, 9)]:
            if (x-120)**2+(y-120)**2 > 93**2:
                continue
            self.box(x-w/2, y, w, 3, 1.5, color)

    def finish(self):
        # Wide cloisonne rim with a tiny engraved star at the lower point.
        self.circle(120, 120, 99, "-", INK, 17)
        self.circle(120, 120, 99, "-", "@metal", 12)
        self.circle(120, 120, 97, "-", CREAM, 5)
        self.line("M33 66 Q56 29 97 20 M110 18 L123 17", WHITE, 3)
        for side in [-1, 1]:
            for i in range(2):
                self.circle(120+side*(26+i*11), 217-i*4, 2.6, INK)
                self.circle(120+side*(26+i*11), 216-i*4, 2.2, CREAM)
        self.circle(120, 218, 11.3, "@metal", INK, 2.7)
        self.star(120, 217, 7.6, WHITE, "c5762c", 1.2)
        self.star(49, 49, 14, "fff692", "924329", 1.4)
        self.circle(46, 46, 2.3, WHITE)
        self.star(195, 180, 10, WHITE, "b26630", 1.6)

    def svg(self):
        body = "\n".join(self.lines)
        return ("<defs>" + "".join(self.defs) + "</defs>\n"
                '<g stroke-linecap="round" stroke-linejoin="round">\n' + body + "\n</g>")


def meadow():
    p = Medal("meadow", "47bff4", "fffdd7")
    for rad, color in [(79,"ff5867"), (70,"ff9940"), (61,"ffe670"), (52,"6cde9b"), (43,"5a90ed")]:
        p.line(f"M{120-rad} 133 Q{120-rad} {133-rad} 120 {133-rad} Q{120+rad} {133-rad} {120+rad} 133", color, 10)
    p.cloud(54, 122, 1.42)
    p.cloud(186, 122, 1.26)
    p.cloud(86, 52, .8)
    p.star(153, 48, 9)
    p.land(140, 21, "56c790")
    p.land(159, 24, "@lawn")
    p.oval(120, 177, 57, 8, "60b459")
    for x, y, angle in [(106, 84, -9), (134, 88, 9)]:
        p.begin(x, y, .94, angle)
        if x<120:
            p.lines.append('<g transform="scale(-1 1)">')
        shape = "M5 9 H45 V53 H58 C83 53 83 86 60 86 H26 Q5 86 5 66Z"
        p.path(shape, "@red", INK, 4.5)
        p.path("M8 67 Q13 79 28 79 L62 79 Q73 75 73 65 Q77 84 59 84 H26 Q10 84 8 67", "b31d46")
        p.path("M6 55 Q32 58 24 85 Q5 82 6 64Z", "ffae60")
        p.path("M61 54 Q46 60 54 84 Q76 86 74 68 Q73 56 61 54", "ffe393")
        p.path(shape, "-", INK, 4.5)
        p.box(0, 0, 50, 23, 7, WHITE, INK, 4)
        p.line("M8 14 H42", "ef5657", 5)
        p.line("M13 30 V44", "ffb68b", 4)
        p.star(30, 40, 9, WHITE)
        if x<120:
            p.end()
        p.end()
    for x,y,s in [(49,138,5), (71,185,8), (157,188,6), (131,196,4), (187,138,5)]:
        p.flower(x,y,s)
    p.finish()
    return p


def forest():
    p = Medal("forest", "282665", "6699d7")
    p.circle(130, 52, 21, "@sun")
    p.circle(141, 46, 19, "353b7e")
    for x,y,s in [(85,51,9), (101,36,4), (171,65,7), (66,80,5), (142,51,5), (180,96,4)]:
        p.star(x,y,s,"fff7ad")
    for x, y, s, c in [(73,81,.9,"276097"), (170,92,.92,"246b9e"), (46,82,.8,"144973"), (193,84,.71,"194778")]:
        p.begin(x,y,s)
        p.path("M0 -5 L-15 35 H-7 L-24 62 H-14 L-33 87 H33 L14 62 H24 L7 35 H15Z",c)
        p.line("M-9 31 L0 11 L4 22", "388eaa", 4)
        p.end()
    p.land(157, 17, "238e82")
    p.land(170, 8, "175063")
    p.oval(120,171,47,32,"@honey",INK,5)
    p.oval(120,182,29,20,"ffdd99")
    for x in (77, 160):
        p.circle(x, 98, 24, "e98e40", INK, 4.5)
        p.circle(x, 99, 13, "843c28")
    p.path("M58 128 Q60 78 118 78 Q176 78 180 128 Q180 161 118 161 Q58 161 58 128Z", "@honey", INK, 5)
    p.line("M85 94 Q101 83 118 85","ffdb86",5)
    for x in (90,147):
        p.oval(x,119,6.5,9,"40273b")
        p.circle(x-2,116,2.6,WHITE)
    for x in (78,160):
        p.oval(x,134,9,5,"fe875d")
    p.oval(119,138,23,17,"ffdda1")
    p.path("M110 132 C107 124 131 124 128 132 Q119 144 110 132",INK)
    p.line("M119 136 V142 Q112 150 108 143 M119 142 Q125 150 130 143",INK,3)
    p.path("M77 153 Q116 166 164 153 Q175 172 149 173 L159 193 L139 196 L132 176 Q69 178 77 153Z","eb4253",INK,4)
    p.line("M85 161 Q114 171 152 162","ffb664",4)
    for x in (79,160):
        p.oval(x,178,15,13,"e59041",INK,4)
    p.sparkle(51,145,10,"fff290")
    p.star(187,149,7,"fff290")
    p.finish()
    return p


def castle():
    p = Medal("castle","9585ec","ffe2b6")
    p.cloud(79,81,.91)
    p.cloud(169,75,.9)
    p.land(138,20,"c768a5")
    p.land(162,25,"6d6eb6")
    p.land(172,12,"42aa8d")
    p.land(187,25,"94d770")
    p.path("M112 151 Q141 168 105 184 Q80 196 100 213 L152 206 Q117 196 141 185 Q163 173 132 151Z","fff2b3")
    p.line("M120 70 V35",INK,4)
    p.path("M120 34 L151 41 L120 52Z","ff4769",INK,3.5)
    p.circle(120,34,3.7,GOLD)

    def tower(x,y,scale):
        p.begin(x,y,scale)
        p.box(-23,0,46,83,3,"ffedaf",INK,4.5)
        p.path("M-19 3 H19 V79 H8 V19 L-19 18Z","e89874")
        p.box(-24,0,48,13,3,"fff4d6",INK,4)
        p.path("M-29 1 Q-13 -12 -4 -42 Q0 -50 4 -42 Q13 -12 29 1Z","@red",INK,4.5)
        p.line("M-14 -8 L-6 -22","ffc58e",4)
        p.circle(0,-45,5,GOLD,INK,3)
        p.path("M-8 49 V31 Q0 16 8 31 V49Z","3e5c94",INK,3.6)
        p.line("M-3 32 V40","8cf0ed",3.6)
        p.box(4,56,13,5,2,"c96c61")
        p.box(-14,62,13,5,2,"e8a161")
        p.end()

    tower(120,97,1)
    for x in (66,174):
        tower(x,111,.75)
    p.path("M83 176 V124 H99 V133 H112 V124 H128 V133 H141 V124 H157 V176Z", "ffeab1", INK, 4.5)
    p.path("M87 137 H153 V143 H87Z","fbac72")
    p.path("M101 176 V161 A19 19 0 1 1 139 161 V176Z", "894347",INK,4)
    p.line("M111 160 V173 M120 154 V173 M129 160 V173","cb6651",4)
    for x in (74,160):
        p.circle(x,177,11,"3aab74")
        p.circle(x+8,182,8,"84cd5d")
    p.star(48,116,7)
    p.sparkle(84,56,8)
    p.star(183,77,7)
    p.finish()
    return p


def market():
    p = Medal("market","ffc162","fff2b0")
    p.cloud(69,79,.92)
    p.cloud(173,77,.99)
    p.land(141,31,"79c664")
    p.land(170,20,"318b69")
    p.land(182,9,"f2b562")
    p.oval(120,190,55,10,"ca7548")
    p.box(62,93,116,52,8,"955041",INK,4)
    for x in (58,169):
        p.box(x,93,13,64,3,"f2ab4d",INK,3)
    p.box(60,142,120,38,8,"@honey",INK,4)
    p.line("M66 165 H173 M77 153 V170 M162 154 V170","b46837",4)
    for x in (79,161):
        p.circle(x,179,16,"965340",INK,4)
        p.circle(x,179,7,"ffdb7a",INK,3)
    for x,y,color in [(98,121,"ef3f53"),(136,121,"88d348"),(71,134,"ffa525"),(104,135,"f8c827"),
                      (135,135,"f74145"),(166,133,"8ad843")]:
        p.begin(x,y)
        p.line("M0 -9 L-3 -21",INK,4)
        p.path("M0 -15 Q5 -28 17 -25 Q17 -14 1 -14Z","67be59",INK,2.8)
        p.path("M-1 -13 C-20 -23 -24 17 0 17 C21 17 22 -24 -1 -13Z",color,INK,3.2)
        p.oval(-7,-4,3.9,5.4,CREAM)
        p.end()
    p.box(48,144,144,12,5,"ffdc79",INK,4)
    p.path("M46 91 L68 60 Q71 56 76 56 H164 Q169 56 172 60 L194 91Z","@red",INK,4.4)
    for i in (1,3):
        p.path(f"M{68+i*20} 58 L{46+29.6*i} 92 H{46+29.6*(i+1)} L{68+(i+1)*20} 58Z",WHITE)
    for i in range(5):
        x = 46+i*29.6
        p.path(f"M{x} 89 h29.6 v8 a14.8 13 0 0 1 -29.6 0Z",WHITE if i%2 else "ee3e4a",INK,3.5)
    p.line("M74 59 H162","fff4b5",4)
    p.sparkle(124,40,10)
    p.star(44,121,7)
    p.star(196,115,6)
    p.finish()
    return p


def island():
    p = Medal("island","29b5e2","e6ffff")
    p.circle(162,83,27,"@sun")
    p.cloud(174,98,1.18)
    p.cloud(73,102,.82)
    p.land(123,1,"@sea")
    p.waves(131,WHITE)
    p.waves(170,"b7fff1")
    p.oval(118,157,79,25,"befcf1")
    p.oval(118,151,77,26,"e99747")
    p.oval(118,146,76,24,"ffdf7f")
    p.oval(132,154,43,9,"d89048")
    p.path("M64 148 Q91 117 82 76 L96 74 Q113 119 81 151Z", "@honey", INK,4)
    p.line("M82 126 L93 129 M88 108 L97 110","ad562b",4)
    for r1, r2, color in [(-145, .69, "6cd26b"), (-94,.82,"8cdd60"), (-32,.96,"38c680"),
                          (11,.87,"149b69"), (-182,.94,"10aa70"), (-227,.77,"48c860")]:
        p.begin(89,79,r2,r1)
        p.path("M0 0 Q31 -36 62 10 Q46 2 40 3 L35 -4 L34 4 Q18 2 0 7Z",color,"225653",4)
        p.end()
    p.circle(82,88,8,"b76332",INK,3)
    p.circle(96,88,8,"d28342",INK,3)
    p.begin(143,135,1,-6)
    p.path("M-40 -12 V-32 Q-40 -49 -24 -49 H24 Q40 -49 40 -32 V-12Z","cd5c31",INK,4)
    p.box(-36,-37,72,27,7,"713741",INK,3)
    p.box(-24,-49,10,13,1,GOLD,INK,2.7)
    p.box(16,-49,10,13,1,GOLD,INK,2.7)
    for x,y in [(-28,-14),(1,-27),(20,-23),(30,-14),(-14,-22),(8,-15)]:
        p.circle(x,y,9,"@sun","ac5729",2)
        p.star(x,y,4,WHITE)
    p.path("M-41 -9 H41 L36 21 H-36Z","be5537",INK,4)
    for x in (-27,17):
        p.box(x,-12,10,33,1,GOLD,INK,3)
    p.box(-43,-14,86,9,3,GOLD,INK,3.4)
    p.box(-10,-10,20,20,4,"ffcf3d",INK,3.3)
    p.circle(0,0,4,INK)
    p.end()
    p.sparkle(186,81,11)
    p.sparkle(75,181,6)
    p.star(130,68,7)
    p.line("M98 189 h23 M135 194 h15",WHITE,4)
    p.finish()
    return p


def train():
    p = Medal("train","49c5f2","ffebbc")
    p.circle(69,91,24,"@sun")
    p.cloud(49,111,.95)
    p.land(130,16,"339e8b")
    p.land(130,0,"@sea")
    p.waves(144,WHITE)
    p.land(174,0,"8a5d48")
    p.land(187,0,"52b66e")
    p.line("M38 166 H202",NAVY,9)
    p.line("M38 164 H202","fde7a7",3)
    for x,y,r in [(153,71,6),(144,58,10),(124,49,14),(98,49,17),(79,54,12)]:
        p.circle(x,y,r,"d4eaf9")
        p.circle(x,y-4,r,WHITE)
    p.box(59,88,66,61,4,"@red",INK,4.5)
    p.box(70,93,37,32,5,CREAM,INK,4)
    p.box(76,99,25,21,4,"72daec")
    p.line("M80 114 L90 104 M90 116 L97 109",WHITE,3.4)
    p.box(49,76,80,14,6,"273c69",INK,4)
    p.line("M57 80 H120","5b94bf",3)
    p.box(122,94,15,20,7,"@sun",INK,3)
    p.path("M144 82 L148 113 H166 L170 82Z","284364",INK,4)
    p.box(138,76,38,14,4,"@sun",INK,4)
    p.box(111,107,72,39,11,"168f9f",INK,4)
    p.box(117,115,52,8,3,"52dace")
    p.box(164,104,15,39,5,"@sun",INK,4)
    p.circle(183,114,10,GOLD,INK,3)
    p.circle(186,112,5,WHITE)
    p.path("M57 135 H179 L193 155 H57Z","ed5941",INK,4)
    for x,y,r in [(84,146,22),(132,149,17),(165,149,17)]:
        p.circle(x,y,r,NAVY,INK,4)
        p.circle(x,y,r*.65,GOLD,INK,3)
        p.circle(x,y,r*.3,"e34244")
    p.line("M84 146 L132 149 L165 149",INK,8)
    p.line("M84 146 L132 149 L165 149",CREAM,3.5)
    p.sparkle(110,195,8)
    p.flower(147,188,6)
    p.finish()
    return p


def stars():
    p = Medal("stars","242166","955cc3")
    p.path("M28 105 Q97 33 202 80 Q86 63 27 130Z","644599")
    p.cloud(63,137,1.11,"b191f1")
    p.cloud(173,128,.95,"dca6eb")
    p.circle(80,83,21,"@sun")
    p.circle(88,75,17,"4e388b")
    for x,y,r in [(47,119,6),(65,73,4),(90,45,7),(166,75,9),(151,63,3),(185,97,6),(53,97,4),(184,117,5)]:
        p.star(x,y,r,"fff59e")
    p.land(157,19,"3c69b7")
    p.line("M120 48 V158",INK,8)
    p.line("M120 48 V158","f4ab56",3.3)
    p.path("M121 48 Q135 36 159 47 L151 54 L158 62 Q142 56 121 65Z","@red",INK,3.6)
    p.circle(120,46,6,GOLD,INK,3)
    p.path("M113 66 Q103 96 56 134 Q79 128 113 136Z","@sun",INK,4)
    p.path("M126 69 Q167 92 181 136 Q150 129 126 135 Q147 109 126 69Z", CREAM,INK,4)
    p.path("M94 110 L107 93 L107 120Z","fff9ba")
    p.star(152,112,11,"fa6958")
    p.path("M49 141 Q118 152 191 137 Q171 171 153 178 H90 Q62 168 49 141Z","@red",INK,4.5)
    p.line("M57 145 Q120 156 183 141",GOLD,6)
    for x in (94,120,146):
        p.circle(x,163,6.5,NAVY,CREAM,3)
    p.path("M39 163 Q61 162 71 172 Q97 153 125 172 Q151 155 169 165 Q186 152 202 158 L179 181 L111 196 L61 181Z","80eced")
    p.path("M43 173 Q60 168 71 180 Q97 160 125 180 Q151 161 169 173 Q184 162 194 166 L174 188 L88 198 L63 187Z","1cbac7")
    p.land(187,9,"3158b0")
    p.line("M74 189 Q91 177 109 190 M135 195 Q149 184 159 190","59bfef",5)
    p.sparkle(122,194,8)
    p.finish()
    return p


def main():
    badges = [f() for f in (meadow,forest,castle,market,island,train,stars)]
    def header(w, h):
        return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n'
    for p in badges:
        (ROOT / "assets" / f"play_{p.name}.svg").write_text(header(240,240)+p.svg()+"\n</svg>\n")
    if "--preview" in sys.argv:
        out = ROOT / "output"
        out.mkdir(exist_ok=True)
        sheet = [header(960,584),'<rect width="960" height="584" fill="#fff6db"/>']
        for i,p in enumerate(badges):
            x,y = 240*(i%4)+(120 if i>=4 else 0), 240*(i//4)
            sheet.append(f'<g transform="translate({x} {y})">{p.svg()}</g>')
        sheet.append('<rect y="480" width="960" height="104" fill="#1b4551"/>')
        for i,p in enumerate(badges):
            glyphs = p.svg().split("</defs>")[1]
            sheet.append(f'<g transform="translate({108+i*112} 496) scale(0.3)">{glyphs}</g>')
        sheet.append("</svg>")
        src = out / "play_posters.svg"
        src.write_text("\n".join(sheet))
        subprocess.run(["sips", "-s", "format", "png", str(src), "--out", str(src.with_suffix(".png"))],check=True)


if __name__ == "__main__":
    main()
