"""Mint city bike. The rotating wheels are centred at the origin, axle along X."""
from math import sin, cos, tau, radians
from mesh import Model

R=.266
REAR=(0,R,-.460)
FRONT=(0,R,.550)
BAR=(.268,.956,.350)
SADDLE=(0,.630,-.015)
GREEN='29b69b'
MINT='68e1bc'
TEAL='197b72'
CREAM='ffefc3'
GOLD='ffb442'
COPPER='c08340'
RUBBER='313443'
INK='242d3d'
METAL='b2c9c3'
LEATHER='a35430'
BARK='64312c'
RED='ff5745'

def along(m,points,color,radius,n=7):
    for a,b in zip(points,points[1:]):
        m.beam(a,b,radius,color,n)
    for pt in points[1:-1]:
        m.ball(pt,radius,color,n,3)

def tire(m,profile,colors,range_a=0,range_b=360,n=24,y=0,z=0,cap=False):
    """Revolve a tyre, rim or mudguard around X."""
    def section(a):
        angle=radians(a)
        return [(x,y+r*cos(angle),z+r*sin(angle)) for x,r in profile]
    rings=[section(range_a+i*(range_b-range_a)/n) for i in range(n+1)]
    for p,q in zip(rings,rings[1:]):
        for j,c in enumerate(colors):
            m.quad(p[j],p[j+1],q[j+1],q[j],c)
    if cap:
        m.poly(rings[0][:-1][::-1],colors[0])
        m.poly(rings[-1][:-1],colors[0])

def wheel():
    m=Model()
    shape=[(.037,.220),(.042,.236),(.036,.253),(.020,.264),(0,R),
           (-.020,.264),(-.036,.253),(-.042,.236),(-.037,.220),
           (-.022,.209),(-.020,.186),(.020,.186),(.022,.209),(.037,.220)]
    tire(m,shape,[CREAM,CREAM,RUBBER,RUBBER,RUBBER,RUBBER,CREAM,CREAM,INK,
                  METAL,TEAL,METAL,INK],n=24)
    for j in range(12):
        a=j*tau/12
        u=sin(a)
        v=cos(a)
        m.beam((.022*(-1)**j,.023*v,.023*u),(0,.196*v,.196*u),.005,CREAM,4)
        if j in (2,8):
            m.box((0,.143*v,.143*u),(.023,.052,.031),GOLD,rot=(j*30,0,0))
    m.cyl((0,0,0),.037,.108,TEAL,10,rot=(0,0,90))
    m.cyl((0,0,0),.021,.149,COPPER,8,rot=(0,0,90))
    return m

def mudguard(m,z,start,stop):
    profile=[(.049,.280),(.050,.292),(.030,.305),(-.030,.305),
             (-.050,.292),(-.049,.280),(.049,.280)]
    tire(m,profile,[TEAL,GREEN,MINT,GREEN,TEAL,TEAL],start,stop,12,R,z,True)
    a=radians(stop if z>0 else start)
    for s in (-1,1):
        m.beam((.061*s,R,z),(.044*s,R+.284*cos(a),z+.284*sin(a)),.009,METAL,5)

def drivetrain(m, parked):
    # Chain, chainwheel and cream-coloured guard.
    for s in (-1,1):
        m.beam((.062,R+s*.049,-.46),(.062,.247+s*.092,.189),.009,INK,5)
    for x,y,z,r,t,c in ((.061,R,-.460,.052,.016,INK),(.066,.247,.189,.097,.027,CREAM),
                        (.082,.247,.189,.068,.012,TEAL),(.091,.247,.189,.027,.021,GOLD)):
        m.cyl((x,y,z),r,t,c,14,rot=(0,0,90))
    m.beam((.073,R+.051,-.46),(.073,.339,.189),.016,CREAM,6)
    m.beam((-.094,.247,.189),(.095,.247,.189),.021,METAL,7)
    # The rideable model has separate cranks and pedals in coast_cycle.gd.
    if not parked:return
    for s in (-1,1):
        v=(s*.086,.213,.186+s*.074)
        m.beam((s*.086,.247,.189),v,.016,METAL,6)
        m.box((s*.133,.209,v[2]),(.116,.035,.084),INK)
        m.box((s*.192,.209,v[2]),(.006,.019,.045),GOLD)

def basket(m):
    # Wicker slats with horizontal bindings and contrasting inner lining.
    for s in (-1,1):
        m.beam((s*.105,.679,.427),(s*.166,.807,.675),.013,TEAL,6)
        m.beam((s*.089,.776,.449),(s*.129,1.014,.427),.012,COPPER,6)
    m.box((0,.810,.601),(.474,.048,.293),COPPER,bevel=.019)
    m.box((0,.943,.601),(.493,.234,.290),'a46539',bevel=.038)
    for k in range(11):
        x=(k-5)*.0492
        c='e4a052' if k%2 else 'efb85d'
        m.beam((x*.88,.806,.729),(x*1.044,1.094,.778),.023,c,5)
        m.beam((x*.88,.806,.465),(x*1.044,1.094,.421),.023,c,5)
    for s in (-1,1):
        for k in range(-3,4):
            m.beam((s*.224,.806,.600+k*.042),(s*.266,1.094,.600+k*.054),.024,
                   'db9149' if k%2 else 'edb25c',5)
    for y,w,d,c in [(.833,.242,.152,'fabc66'),(.942,.260,.164,'fed581'),
                    (1.024,.273,.176,'ffca73'),(1.096,.284,.194,'f5bc60')]:
        for s in (-1,1):
            m.box((0,y,.6+s*d),(2*w,.035,.026),c)
            m.box((s*w,y,.6),(.026,.035,2*d+.025),c)
    # Folded cream cloth and a dark inset inside the basket.
    m.box((0,1.062,.600),(.506,.038,.328),BARK,bevel=.016)
    m.box((-.101,1.077,.599),(.258,.047,.299),CREAM,bevel=.018)
    for z in (.515,.531,.69):
        m.box((-.101,1.102,z),(.232,.005,.009),RED)
    m.box((.111,1.071,.604),(.145,.024,.232),LEATHER)
    m.box((.111,1.086,.604),(.04,.015,.232),COPPER)
    # Enamel maple badge.
    for r,z,col in [(.095,.795,TEAL),(.078,.805,GREEN)]:
        m.cyl((0,.963,z),r,.027,col,12,rot=(90,0,0))
    for s in (-1,1):
        half=[(0,.929,.823),(.039*s,.943,.823),(.059*s,.985,.823),(0,.967,.823)]
        m.poly(half[::s],GOLD)
    m.box((0,.981,.823),(.055,.055,.006),GOLD,rot=(0,0,45))
    m.box((0,.941,.823),(.011,.053,.006),GOLD)

def frame(parked=True):
    m=Model()
    mudguard(m,FRONT[2],-79,44)
    mudguard(m,REAR[2],-86,62)
    for s in (-1,1):
        along(m,[(s*.058,R,.55),(s*.066,.409,.495),(s*.057,.536,.432),(0,.594,.404)],GREEN,.025)
        m.beam((s*.064,R,-.46),(s*.024,.494,.036),.021,GREEN)
        m.beam((s*.064,R,-.46),(s*.039,.247,.189),.021,TEAL)
        for z in (REAR[2],FRONT[2]):
            m.cyl((.076*s,R,z),.029,.024,GOLD,7,rot=(0,0,90))
    m.beam((0,.246,.189),(0,.575,.007),.032,GREEN,9)
    m.beam((0,.479,.061),(0,.599,-.010),.025,METAL,8)
    m.beam((0,.468,.067),(0,.502,.051),.038,TEAL)
    along(m,[(0,.247,.189),(0,.288,.267),(0,.383,.328),(0,.633,.396)],GREEN,.039)
    along(m,[(0,.387,.106),(0,.377,.170),(0,.386,.247),(0,.428,.298),(0,.649,.390)],CREAM,.022)
    m.beam((0,.571,.413),(0,.759,.361),.044,GREEN,9)
    m.beam((0,.720,.372),(0,.771,.358),.045,GOLD,9)
    m.beam((0,.755,.365),(0,.929,.325),.024,METAL,9)
    m.beam((0,.907,.334),(0,.930,.327),.040,TEAL)
    for s in (-1,1):
        along(m,[(0,.926,.328),(s*.145,.926,.328),(s*.192,.956,.350),
                 (s*.329,.956,.350)],CREAM,.018)
        m.beam((s*.201,.956,.350),(s*.330,.956,.350),.030,LEATHER,8)
        for x in (.201,.330):
            m.cyl((s*x,.956,.350),.032,.014,GOLD,8,rot=(0,0,90))
    m.ball((.169,.982,.334),(.043,.039,.044),GOLD,8,4)
    m.cyl((.169,.996,.334),.035,.020,CREAM,8)
    # Seat, headlight, rack and rear reflector.
    m.ball((0,.583,-.044),(.136,.047,.119),LEATHER,12,4)
    m.ball((0,.580,.029),(.087,.038,.126),LEATHER,10,4)
    m.ball((0,.567,-.038),(.132,.029,.124),BARK,10,4)
    m.beam((0,.639,.468),(0,.682,.589),.025,TEAL)
    m.cyl((0,.684,.604),.076,.116,BARK,10,rot=(90,0,0))
    m.cyl((0,.684,.667),.071,.020,GOLD,10,rot=(90,0,0))
    m.ball((0,.684,.682),(.061,.061,.026),'fff7b1',10,4)
    for s in (-1,1):
        m.beam((.076*s,R,-.46),(.079*s,.602,-.605),.011,METAL,5)
        m.beam((.076*s,R,-.46),(.079*s,.602,-.344),.011,METAL,5)
        m.beam((s*.079,.596,-.339),(s*.038,.510,.018),.012,TEAL,5)
    for k in range(3):
        m.box(((k-1)*.063,.608,-.467),(.052,.021,.339),CREAM)
    for z in (-.627,-.313):
        m.box((0,.595,z),(.199,.020,.026),GREEN)
    m.box((0,.569,-.635),(.098,.051,.039),RED,bevel=.011)
    drivetrain(m, parked)
    basket(m)
    return m

if __name__=='__main__':
    import sys
    if '--coast' in sys.argv:
        import mesh
        mesh.out=mesh.out.parent / 'coast' / 'mesh'
        print('rider_frame',frame(parked=False).save('rider_frame'))
    else:
        print('bicycle',frame().save('bicycle'),'wheel',wheel().save('wheel'))
