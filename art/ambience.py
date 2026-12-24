"""Synthesize the bay's foley and a short original kalimba theme. No samples."""
import array
import math
from pathlib import Path
from random import Random
import wave

ROOT=Path(__file__).resolve().parents[1]/"assets"
RATE=22050
PI=math.pi
rng=Random(1016)

def save(name,a):
    peak=max(map(abs,a))
    assert 0.01<peak<20
    samples=array.array("h",(int(24000*s/peak) for s in a))
    with wave.open(str(ROOT/("bay_"+name+".wav")),"wb") as target:
        target.setparams((1,2,RATE,0,"NONE","NONE"))
        target.writeframes(samples.tobytes())

def breeze():
    low,high=0.,0.
    stream=[]
    for i in range(7*RATE):
        t=i/RATE
        n=rng.uniform(-1,1)
        low=low*.962+n*.038
        high=high*.69+n*.31
        strength=.46+.19*math.cos(t*4*PI/7)+.11*math.sin(t*6*PI/7)
        stream.append((low+.12*high)*strength)
    save("breeze",stream)

def rain():
    stream=[rng.gauss(0,.045) for _ in range(5*RATE)]
    for _ in range(800):
        at=rng.randrange(len(stream))
        f=rng.uniform(660,2950)
        level=rng.uniform(.012,.13)
        for j in range(730):
            t=j/RATE
            stream[(at+j)%len(stream)]+=math.sin(2*PI*f*t*(1+t*1.4))*math.exp(-160*t)*level
    save("rain",stream)

def step():
    a=[]
    x=0
    for i in range(int(.17*RATE)):
        t=i/RATE
        x=x*.62+rng.uniform(-1,1)*.38
        burst=math.exp(-t*36)+.33*math.exp(-abs(t-.052)*91)
        a.append((x+.44*math.sin(2*PI*(130-220*t)*t))*burst*min(1,t*1500))
    save("step",a)

def chirp():
    a=[0.]*(RATE*2)
    for start,f,to,length in [(.12,1840,2840,.18),(.38,2410,1660,.14),(.63,2010,2560,.24),(1.05,2900,2020,.12)]:
        for j in range(int(length*RATE)):
            t=j/RATE
            phase=2*PI*(f*t+.5*(to-f)*t*t/length)+.84*math.sin(88*t)
            a[int(start*RATE)+j]=.19*math.sin(phase)*math.sin(PI*t/length)**1.5
    save("bird",a)

def melody():
    a=[0.]*(24*RATE)
    bass=[50,45,47,43,50,52,43,45]
    motif=[[66,69,74,73],[64,69,71,69],[62,66,71,69],[62,67,69,67],
           [66,69,78,76],[67,71,76,74],[62,67,71,69],[64,69,73,69]]
    def note(at,pitch,v):
        f=440*2**((pitch-69)/12)
        for j in range(3*RATE):
            t=j/RATE
            x=2*PI*t*f
            wavelet=math.sin(x)+.36*math.sin(2.001*x)*math.exp(-3*t)+.13*math.sin(3.994*x)*math.exp(-8*t)
            a[(int(at*RATE)+j)%len(a)]+=v*wavelet*math.exp(-t*2.55)*(1-math.exp(-t*223))
    for i,p in enumerate(bass):
        note(i*3,p,.34)
        note(i*3+1.5,p+7,.21)
        for j,m in enumerate(motif[i]):
            at=3*i+[0,.75,1.125,2.25][j]
            note(at,m,[.29,.21,.25,.19][j])
            note(at+.34,m,.047)
    save("theme",a)

if __name__=="__main__":
    breeze()
    rain()
    chirp()
    step()
    melody()
