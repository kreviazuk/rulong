"""Small original illustrated signs for the HUD."""
from PIL import Image,ImageDraw
from pathlib import Path
from math import *
root=Path(__file__).resolve().parents[1]/'assets'
ink='#28444a'
iv='#fff8dc'
gold='#ffc04b'
red='#f76948'
mint='#59cfaa'
blue='#74d5ee'
S=5
def item():
 global im,d
 im=Image.new('RGBA',(64*S,64*S));d=ImageDraw.Draw(im)
def rect(coords,c,r=0,o=ink,w=3):
 d.rounded_rectangle(tuple(int(x*S) for x in coords),r*S,fill=c,outline=o,width=w*S)
def line(coords,c=ink,w=3):
 a=[(round(x*S),round(y*S)) for x,y in coords];d.line(a,c,width=round(w*S),joint='curve')
 for x,y in (a[0],a[-1]):d.ellipse((x-w*S/2,y-w*S/2,x+w*S/2,y+w*S/2),c)
def circ(a,c,o=ink,w=3):
 x,y,r=a;d.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),c,o,w*S)
def poly(points,c,o=ink,w=3):
 d.polygon([(x*S,y*S) for x,y in points],c)
 if o:line(points+[points[0]],o,w)
def save(tag):im.resize((128,128),Image.Resampling.LANCZOS).save(root/(tag+'.png'))
item()
rect((5,25,52,48),'#b86d39',5);rect((6,22,52,39),gold,4)
circ((34,31,23),gold);circ((34,30,17),'#f3a435','#ffde64',3)
poly([(34,19),(37,26),(44,28),(39,33),(40,40),(34,37),(27,40),(28,33),(23,28),(31,26)],'#fff0a0',None)
save('cash')
item()
poly([(29,4),(49,4),(37,25),(54,25),(24,60),(28,36),(12,36)],gold)
line([(23,29),(32,12)],'#ffefab',4);save('bolt')
item()
poly([(5,15),(23,8),(41,15),(59,8),(59,49),(41,56),(23,49),(5,56)],'#ffeeae')
poly([(8,18),(21,13),(21,33),(8,46)],mint,None)
poly([(25,31),(41,41),(56,22),(56,45),(41,52),(25,46)],'#81c979',None)
line([(6,39),(25,25),(44,37),(58,19)],blue,4)
for i,y in [(23,9),(41,16)]:line([(i,y),(i,y+39)],ink,2.2)
circ((37,20,13),red);poly([(26,27),(48,27),(37,42)],red,None);line([(26,27),(37,42),(48,27)]);circ((37,20,5),iv,None)
save('map')
item();rect((14,4,50,60),'#387477',8);rect((18,10,46,51),'#a1e2da',4,None)
for i,c in enumerate([red,gold,iv,'#5291d8']):rect((21+i%2*12,16+i//2*13,30+i%2*12,25+i//2*13),c,2,None)
line([(28,55),(36,55)],iv,2);save('phone')
item();rect((6,16,58,52),'#b87c56',4)
for x,j in [(7,1),(57,-1)]:
 poly([(x,11),(x+j*12,9),(32,14),(32,51),(x+j*13,45),(x,47)],iv)
 for i in range(3):line([(x+j*6,20+i*8),(x+j*18,21+i*8)],'#daae7a',2.7)
line([(39,13),(39,28)],red,5);save('book')
item();rect((12,23,49,54),'#fff4e8',5);rect((40,29,58,45),gold,7);rect((10,23,48,53),iv,8)
line([(18,39),(40,39)],'#60b9a3',8)
for i in (21,32,42):line([(i-1,17),(i+2,11),(i,6)],'#d07a4b',3.5)
save('cup')
item();circ((32,32,15),gold)
for i in range(8):
 x,y=cos(i*pi/4),sin(i*pi/4);line([(32+21*x,32+21*y),(32+27*x,32+27*y)],'#f9ad36',4)
save('sun')
item();circ((28,33,23),gold);circ((39,22,20),(0,0,0,0),None);circ((46,20,5),iv,None);save('moon')
item()
for x,y,r in [(17,30,12),(46,29,13),(30,21,16)]:circ((x,y,r),'#dcf2ed')
rect((13,23,50,39),'#dcf2ed',4,None)
for x in (18,31,44):line([(x,47),(x-3,55)],blue,4)
save('rain')
item()
poly([(7,24),(20,24),(36,10),(36,53),(20,40),(7,40)],gold)
for i in [0,1]:d.arc(tuple(x*S for x in (18-i*7,15-i*6,49+9*i,49+6*i)),-48,48,ink,4*S)
save('sound')
item();rect((13,24,51,55),iv,3);poly([(5,29),(32,6),(59,29),(54,34),(32,17),(10,34)],red);rect((26,35,38,55),'#37ac95',3);save('house')
item();circ((32,32,26),iv);poly([(20,44),(26,26),(45,18),(38,37)],'#ff7d57');circ((32,32,4),gold);save('compass')
item();rect((9,11,55,46),mint,12);poly([(21,43),(20,56),(35,43)],mint,None)
line([(21,46),(20,56),(32,46)])
for x in [20,32,44]:circ((x,28,2.6),ink,None)
save('chat')
item()
rect((0,0,64,64),'#69c9c2',0,None);circ((42,23,14),'#ffdf91',None)
poly([(0,46),(21,29),(54,44),(64,36),(64,64),(0,64)],'#438f6d',None)
rect((16,30,47,51),iv,3);poly([(10,33),(32,15),(54,33),(49,37),(32,24),(15,37)],red)
rect((26,36,37,51),'#399c94',3)
for x in [15,38]:line([(x,56),(x+10,56)],'#86eedb',2)
im.resize((512,512),Image.Resampling.LANCZOS).save(root/'icon.png')
