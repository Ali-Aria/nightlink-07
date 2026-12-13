"""Generate all non-visual assets for the night service. No recordings or sound banks."""
from pathlib import Path
import numpy as np
from math import pi
import wave

assets=Path(__file__).resolve().parents[2]/'game'/'assets'/'Nightlink07'
hz=24000
rng=np.random.default_rng(707)
def output(name,a,level=.75):
    a=np.nan_to_num(a)
    a=a*level/max(.000001,abs(a).max())
    with wave.open(str(assets/(name+'.wav')),'wb') as f:
        f.setframerate(hz)
        f.setnchannels(1 if a.ndim==1 else 2)
        f.setsampwidth(2)
        f.writeframes((a*32767).astype('<i2').tobytes())
def clock(duration):
    return np.arange(int(duration*hz))/hz
def osc(t,f):
    return np.sin(2*pi*f*t)
def filtered(t,n):
    w=np.hanning(n)
    a=np.convolve(rng.standard_normal(len(t)),w/sum(w),mode='same')
    return a/a.std()
def note(m):
    return 440*2**((m-69)/12)
def envelope(t,d):
    return np.minimum(1,t/.012)*np.exp(-t/d)*np.clip((t[-1]-t)/.064,0,1)
def bell(t,m,d=.32):
    f=note(m)
    return (osc(t,f)+.32*osc(t,f*2.002)+.18*osc(t,f*2.98)*np.exp(-t*14)+.1*osc(t,f*.501))*envelope(t,d)
def sig(name,melody,d=.28,level=.7):
    a=np.zeros(int((melody[-1][0]+d*5)*hz))
    for tm,m in melody:
        t=clock(d*4.7)
        start=int(hz*tm)
        a[start:start+len(t)]+=bell(t,m,d)
    output(name,a,level)
sig('start',[(0,64),(.175,69),(.415,71),(.68,76)],.47)
sig('warn',[(0,80),(.138,80)],.064)
sig('alarm',[(0,77),(.133,73),(.31,77),(.443,73)],.116)
sig('board',[(0,73),(.086,76)],.09,.44)
sig('switch',[(0,57),(.052,64),(.132,73)],.145)
sig('arrival',[(0,76),(.27,71),(.49,69),(.96,66),(1.185,69),(1.5,73),(1.68,76),(2.2,81)],.8)
t=clock(4)
a=osc(t,71)+.47*osc(t,142)*(.88+.12*osc(t,2))+.152*osc(t,284)+.106*osc(t,426)*osc(t,1)+.065*osc(t,1029)
output('induction',a,.6)
t=clock(5)
a=filtered(t,282)*.69+filtered(t,53)*.24+filtered(t,10)*.08
a*=np.minimum(1,t/.3)*np.minimum(1,(5-t)/.3)
output('slip',a,.78)
t=clock(3)
a=filtered(t,68)*.345+osc(t,301)*.21+osc(t,602)*.04+osc(t,86)*.55+filtered(t,15)*.07
output('regen',a*np.minimum(1,t/.025)*np.minimum(1,(3-t)/.03))
t=clock(.925)
env=np.exp(-((t-.34)/.222)**2)
a=(filtered(t,62)*.28+filtered(t,289)*.56+osc(t,129.-44*t)*.55)*env
output('pass',np.stack([a*(1-t),a*t],axis=1))
for closed in [False,True]:
    t=clock(1.45)
    a=(filtered(t,38)*.22+osc(t,218.-24*t)*.14)*np.sin(np.clip((t-.10)/.92,0,1)*pi)
    a+=np.exp(-((t-.97)/.044)**2)*(osc(t,78)+filtered(t,66)*.18)
    a+=bell(t,78 if closed else 69,.18)*.57
    a+=np.roll(bell(t,73 if closed else 76,.21),int(.21*hz))*.55
    output('close' if closed else 'open',a)
# Soft keys with overlapping releases. The eight-bar progression repeats with a second melody.
length=64
a=np.zeros((hz*length,2))
def add(when,signal,pan):
    i=int(when*hz)
    for j,volume in enumerate((1-pan,pan)):
        arr=signal*np.sqrt(volume)
        size=min(len(arr),len(a)-i)
        a[i:i+size,j]+=arr[:size]
        if len(arr)>size:a[:len(arr)-size,j]+=arr[size:]
harmonies=[[38,54,57,61,64],[40,52,56,59,66],[37,52,56,59,61],[42,54,57,61,68],
           [35,50,54,57,61],[40,52,56,59,62],[45,49,56,59,64],[33,52,57,59,64]]
for bar in range(16):
    chord=harmonies[bar%8]
    for j,m in enumerate(chord):
        t=clock(7.)
        f=note(m)
        level=.39 if j==0 else .16
        add(4*bar,(osc(t,f)+.28*osc(t,f*1.004)+.27*osc(t,f*2))*(np.sin(pi*t/7)**2)*level,.5 if j==0 else rng.uniform(.2,.8))
        if j!=0 and (j+bar)%3:
            add(4*bar+(j-1)*.75,bell(clock(2.4),m,.68)*.32,rng.uniform(.31,.69))
    if bar%4 in [0,2,3]:
        for j in range(4):
            if (j+bar)%5==0:continue
            m=chord[[2,3,4,1][(bar+j)%4]]+12
            add(bar*4+[.5,1.25,2.5,3][j],bell(clock(4.),m,.655)*rng.uniform(.155,.432),rng.uniform(.28,.72))
    for j in [0,1.5,2,3.5]:
        t=clock(.38)
        add(4*bar+j,osc(t,62+24*np.exp(-15*t))*envelope(t,.092)*.185,.5)
for k in range(5):
    a+=np.roll(a[:,::-1],int((.231+.163*k)*hz),axis=0)*.13
output('crossing',a,.67)
