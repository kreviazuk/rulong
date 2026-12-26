"""Sunset Diner. Two breakfast booths, soda bar, pie stand and jukebox."""
from math import sin, cos, pi
from visit_town import Hall
from interiors import (GOLD, CREAM, MILK, SUN, TEAL, SKY, LEAF, RED, INK, RUBY,
                       IRON, HONEY, COCOA, CORAL, SAND, OAK, MINT, WOOD)

class Diner(Hall):
    def shake(self,x,y,z,flavour):
        self.post(x,y+.036,z,.154,.072,IRON)
        self.post(x,y+.13,z,.066,.162,MILK)
        self.post(x,y+.354,z,.115,.422,flavour,12,.195)
        self.post(x,y+.56,z,.201,.036,MILK,12)
        for k in range(3):
            self.m.ball((x,y+.583+.061*k,z),(.184-.046*k,.076,.184-.046*k),MILK,10,5)
        self.m.ball((x+.036,y+.798,z),.057,RED)
        self.rod((x-.06,y+.58,z),(x-.208,y+.923,z),.024,RUBY)

    def booth(self,x,brunch):
        z=2.30
        self.bench(x,1.48,3.63,RUBY,INK)
        for j in range(-5,6):
            self.m.box((x+.309*j,1.01,1.234),(.303,.755,.313),RED,bevel=.056)
        self.b(x,1.269,1.402,3.45,.044,.046,CREAM)
        for s in (-1,1):
            self.post(x+s,.41,z,.116,.82,IRON)
            self.post(x+s,.074,z,.31,.145,INK,12,.176)
        self.m.box((x,.829,z),(3.27,.18,1.22),TEAL,bevel=.066)
        self.m.box((x,.92,z),(3.29,.085,1.23),CREAM,bevel=.032)
        for s in (-1,1):
            u=x+s*.585
            self.post(u,.988,z,.468,.059,MILK,20)
            self.shake(x+s*1.271,.964,z-.239,'FC9CA0' if s<0 else 'D98D63')
            if brunch:
                for j in range(4):
                    self.post(u,1.066+j*.092,z,.344,.091,HONEY,16,.328)
                    self.post(u,1.096+j*.092,z,.344,.024,SAND,16)
                self.post(u,1.391,z,.259,.016,'B85926',12)
                self.b(u+.025,1.433,z,.242,.075,.191,SUN,18)
            else:
                for y,r,h,c in [(1.083,.32,.124,HONEY),(1.171,.353,.072,LEAF),
                                (1.259,.331,.114,WOOD),(1.355,.313,.091,RED)]:
                    self.post(u,y,z,r,h,c,14)
                self.b(u,1.311,z,.531,.033,.531,GOLD,23*s)
                self.m.ball((u,1.417,z),(.336,.155,.336),'EE9642',14,7)
                for j in range(7):
                    self.m.ball((u+.169*cos(j*.9),1.55,z+.169*sin(j*.9)),(.021,.013,.04),CREAM,6,3)
        for s in (-1,1):
            self.post(x+.111*s,1.147,z-.275,.095,.364,RED if s<0 else GOLD)
            self.post(x+.111*s,1.38,z-.275,.073,.104,MILK,8,.031)

    def jukebox(self,x,z):
        for i,(r,c) in enumerate([(1.05,WOOD),(.96,GOLD),(.858,RED),(.777,MILK),(.693,TEAL),(.578,INK)]):
            depth=.934-i*.055
            self.dot(x,1.627,z+i*.054,r,c,depth,28)
            self.b(x,.824,z+i*.054,r*2,1.62,depth,c)
        for r,c,t in [(.464,'27344C',.62),(.368,INK,.65),(.179,CORAL,.67),(.049,GOLD,.69)]:
            self.dot(x,1.63,z+t,r,c,.04,24)
        self.board(x,1.02,1.44,.344,RUBY,GOLD,z+.70)
        self.type('JUKEBOX',x,1.02,z+.757,.196,MILK)
        for i in range(9):
            self.b(x+(i-4)*.104,.53,z+.629,.053,.556,.056,GOLD)
        for s in (-1,1):
            for j in range(8):
                self.dot(x+s*.895,.285+.239*j,z+.512,.051,SUN)
        self.m.box((x,.114,z+.123),(2.21,.228,1.27),INK,bevel=.06)

    def make(self):
        self.room('FFD999',RUBY,'6FC7BB','FFF0CA','89A7A9',MILK)
        self.counter('BC353A',MILK,TEAL,w=4.39,flowers=False)
        self.board(0,2.418,5.35,1.856,INK,GOLD)
        self.type('SUNSET',0,2.703,-3.61,.686,MILK)
        self.type('D I N E R',0,1.941,-3.61,.354,SUN)
        for s in (-1,1):
            self.window(4.039*s,2.339,TEAL)
            for j in range(6):
                self.dot(s*2.428,1.80+j*.256,-3.606,.059,SUN)
            for x in (1.93*s,5.576*s):
                self.post(x,3.443,-1.069,.025,1.14,INK)
                self.post(x,2.901,-1.069,.36,.351,RED,12,.106)
                self.post(x,2.737,-1.069,.372,.068,SUN,12)
        self.shake(-1.332,1.07,-1.034,'F69590')
        self.shake(-.785,1.07,-1.06,MINT)
        self.stop((0,-1.034,4.57,.96,1.98),(0,.84),'Order counter','Order counter',
                  'Can we get a table for two?', 'Table')
        x=-4.804
        self.island(x,-.936,3.831,1.115,.951)
        self.b(x,1.616,-1.29,3.13,1.30,.326,IRON)
        self.board(x,2.14,3.354,.628,TEAL,MILK,-.99)
        self.type('SODA BAR',x,2.144,-.932,.311,MILK)
        for k,c in enumerate(('FF9285',MINT,SAND,SKY,'CE9165')):
            u=x+.626*(k-2)
            self.b(u,1.761,-1.072,.46,.171,.326,INK)
            self.post(u,1.60,-.937,.048,.182,INK)
            self.dot(u,1.85,-.845,.121,c)
            self.post(u,1.161,-.769,.14,.421,c,12,.183)
            self.post(u,1.369,-.769,.186,.035,MILK)
        self.stop((x,-.936,3.87,1.16,2.47),(x,.464),'Soda fountain','Soda fountain',
                  'Could I have a cherry soda with ice?', 'Cherry · soda · ice')
        x=4.81
        self.island(x,-.936,3.808,1.449,.816)
        self.b(x,1.028,-1.266,3.76,.425,.654,TEAL)
        self.board(x,1.93,3.231,.574,RUBY,CREAM,-1.576)
        self.type('FRESH PIES',x,1.938,-1.507,.257,MILK)
        for j in (-1,1):
            self.b(x+j*1.533,1.485,-1.56,.078,.59,.079,OAK)
        for k in (-1,0,1):
            for y,z in ((.817,-.61),(1.247,-1.299)):
                u=x+k*1.174
                self.post(u,y+.031,z,.394,.066,MILK,16)
                self.post(u,y+.152,z,.297,.178,HONEY,16,.357)
                self.post(u,y+.246,z,.309,.022,(RUBY,'704158',CORAL)[k+1],16)
                for s in (-1,1):
                    for t in (-1,0,1):
                        self.b(u+.135*t,y+.274+s*.012,z,.037,.017,.56 if t==0 else .49,SAND,0)
                        self.b(u,y+.274+s*.012,z+.135*t,.56 if t==0 else .49,.017,.037,SAND)
        self.stop((x,-.936,3.86,1.48,2.24),(x,.464),'Pie stand','Pie stand',
                  'Would you like a slice of peach pie?', 'Slice · peach · pie')
        self.booth(-5.34,False)
        self.booth(5.34,True)
        self.stop((-5.34,2.04,3.71,1.96,1.91),(-5.34,3.811),'Burger booth','Burger booth',
                  'I would like a cheeseburger, please.', 'Cheeseburger')
        self.stop((5.34,2.04,3.71,1.96,1.91),(5.34,3.811),'Pancakes','Pancakes',
                  'The pancakes come with maple syrup.', 'Pancakes · maple · syrup')
        self.jukebox(-5.95,5.54)
        self.stop((-5.95,5.661,2.276,1.316,2.694),(-5.95,7.064),'Jukebox','Jukebox',
                  'Which record would you pick?', 'Record · pick')
        self.island(5.04,5.61,3.47,1.151,.77)
        for k in (-1,0,1):
            x=5.04+k*1.098
            self.b(x,1.233,5.48,.801,.927,.467,SAND)
            for s in (-1,1):
                self.b(x+s*.163,1.801,5.48,.042,.24,.065,OAK)
            self.b(x,1.918,5.48,.363,.045,.066,OAK)
            self.dot(x,1.309,5.728,.224,RUBY)
            self.oval(x,1.314,5.761,.149,.066,SUN)
            self.b(x,.942,5.96,.841,.342,.342,MILK)
            self.b(x,.987,5.96,.864,.061,.365,RED)
        self.stop((5.04,5.61,3.54,1.188,1.968),(5.04,7.079),'Takeout shelf','Takeout shelf',
                  'Could you pack this up to go?', 'Pack')

def build():
    r=Diner(11)
    r.make()
    return r.m,r.stops
