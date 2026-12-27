"""The score. Every stem is 256 beats at 96 BPM over the same sixteen chords, so any of them can play together.
Usage: score.py <bank.npz> [stem or cue names…]"""
import sys,json,numpy as np
from concurrent.futures import ProcessPoolExecutor
from synth import *
OUT='game/assets/audio/'; BPM=96; L=256; ROOTS=[0,0,5,0,3,-2,0,0,5,3,-2,0,3,5,-2,0]
CH={0:[2,5,9,0,4],5:[7,11,2,4,9],3:[5,9,0,4,7],-2:[0,4,7,2,11]}   # pitch classes, most important first
TH=[[(0,62,3),(3,64,1),(4,69,4)],[(0,67,2),(2,65,2),(4,64,4)],[(0,71,3),(3,69,1),(4,67,2),(6,62,2)],[(0,65,3),(3,64,1),(4,62,4)],[(0,69,3),(3,67,1),(4,72,4)],[(0,71,2),(2,67,2),(4,64,4)],[(0,65,2),(2,64,2),(4,62,2),(6,60,2)],[(0,57,4),(4,62,4)],
    [(0,74,3),(3,72,1),(4,71,4)],[(0,72,2),(2,69,2),(4,65,4)],[(0,64,2),(2,67,2),(4,72,2),(6,71,2)],[(0,69,8)],[(0,69,2),(2,72,2),(4,76,4)],[(0,74,3),(3,71,1),(4,67,4)],[(0,64,2),(2,65,1),(3,67,1),(4,64,4)],[(4,64,4)]]   # never comes home: it hangs on the ninth
B=None
def mix(seed,beats=L,bpm=BPM,loop=True,tail=0.): return Mix(B,beats,bpm,seed,loop,tail)
def near(pc,at): return at+((pc-at+6)%12)-6
def lead(n,lo,hi,seed,col=5):
    """n voices moving as little as possible through the 32 chords"""
    r=np.random.default_rng(seed); prev=np.linspace(lo,hi,n); out=[]
    for i in range(32):
        pcs=CH[ROOTS[i%16]][:col]; v=[]
        for j in range(n):
            want=prev[j]*.8+np.linspace(lo,hi,n)[j]*.2; c=[near(p,int(round(want)))+o for p in pcs for o in (-12,0,12)]; c=[x for x in c if lo-2<=x<=hi+2 and all(abs(x-y)>2 for y in v)] or [int(want)]
            v.append(min(c,key=lambda x:abs(x-want)+r.uniform(0,.8)+.35*pcs.index(x%12)))
        v.sort(); out.append(v); prev=np.array(v,float)
    return out
def scale(i): return [0,2,4,5,7,9,11][i%7]+12*(i//7)
def bars(m,ps,f): 
    for i in range(ps*16) : f(i,i*8,38+ROOTS[i%16],i//16)
def tune(which): return [(i*8+b,k,d) for i in which for b,k,d in TH[i%16]]

# ------------------------------------------------------------------ pads: one country each
def pad0():
    m=mix(10); V=lead(4,45,69,1); 
    for i,v in enumerate(V):
        for j,k in enumerate(v): m.sus('cello',k,i*8-.6+j*.25,8.4,.52-.03*j,-.5+.33*j,.5,1.6,2.4,swell=.35,layers=3,lp=4200)
        m.sus('bass',38+ROOTS[i%16]-(12 if ROOTS[i%16]>2 else 0),i*8-.3,8,.42,0,.3,1.4,2,layers=1,lp=900)
        if i%2==0: m.hit('pianof',50+ROOTS[i%16],i*8,.34,-.2,.6,lp=1500); m.hit('pianof',57+ROOTS[i%16],i*8+4,.24,.25,.7,lp=1400)
        if i%4==2: m.sus('vbow',v[-1]+12,i*8+1,6,.26,.5,.8,2,3,layers=1)
    m.air(200,900,.012); return m.out(4.5,.5,.9,rms=-23)
def pad1():
    m=mix(11); V=lead(4,50,72,2)
    for i,v in enumerate(V):
        for j,k in enumerate(v): m.sus('bflute' if k<74 else 'aflute',k,i*8+[0,1.5,3,.7][j]+m.rng.uniform(0,.5),[5.5,6,4.5,7][j],.46,[-.7,.5,-.2,.8][j],.7,1.4,2.2,swell=.7,layers=2,det=9)
        if i%2==0: m.choir(38+ROOTS[i%16],i*8,15,.3,0,.5,'oh',3,4,4,lp=900)
        if i%4==1: m.sus('vbow',v[2]+12,i*8,7,.3,.3,.9,2,3,layers=1)
        if i%4==3: m.sus('vbow',v[1]+19 if (v[1]+19)%12 in CH[ROOTS[i%16]] else v[1]+12,i*8+2,6,.24,-.4,.9,2,3,layers=1)
    m.air(300,1500,.03,5); m.air(70,240,.03,3); return m.out(5.5,.35,1.1,rms=-23)
def pad2():
    m=mix(12); V=lead(4,53,77,3)
    for i,v in enumerate(V):
        for j,k in enumerate(v): m.sus('vbow',k,i*8+j*.5,7,.42,-.6+.4*j,.6,1.8,2.6,swell=.4,layers=1)
        for q,b in enumerate((0,1.5,3,4.5,6)): m.hit('vibesp',v[q%4]+(12 if q>2 else 0),i*8+b,.3-.03*q,-.4+.2*q,.7)
        m.sus('cello',38+ROOTS[i%16],i*8-.4,8,.4,0,.4,1.4,2,layers=2,lp=1400)
    return m.out(4.8,.3,1.,rms=-23)
def pad3():
    m=mix(13); V=lead(3,41,62,4)
    for i,v in enumerate(V):
        for j,k in enumerate(v): m.sus('cello',k,i*8-.5,8.6,.5,-.6+.6*j,.5,2,2.6,lp=1100,layers=2,det=14,trem=[2.4,3.2,0][j])
        m.sus('bass',26+ROOTS[i%16]+(12 if ROOTS[i%16]<0 else 0),i*8,8,.55,0,.3,1.6,2,layers=1,lp=500)
        if i%2: m.hit('kalimba',v[2]+12,i*8+4,.42,.5,1.,rev=True)
        if i%4==2: m.hit('bflute',v[1]+12,i*8+3,.3,-.6,1.,4,2.)
        if i%8==6: m.raw('tamtam',2,i*8+8,.34,.7,rev=True,lp=1200,dur=6)
    m.air(120,500,.035,7); return m.out(5.,.7,1.1,rms=-23,lp=6500)
def pad4():
    m=mix(14); V=lead(4,64,86,5)
    for i,v in enumerate(V):
        for j,k in enumerate(v): 
            m.sus('vbow',min(k,88),i*8+j,6.5,.34,-.7+.45*j,.8,2,3,layers=1)
            for b in (j*1.0,j*1.0+4): m.hit('glass',k,i*8+b+m.rng.choice([0,.5]),.26,-.8+.5*j,.9)
        m.sus('aflute',v[0],i*8,7,.36,.1,.7,1.8,2.6,layers=2,swell=.5); m.sus('cello',50+ROOTS[i%16],i*8,8,.36,0,.5,2,2.4,layers=2,lp=1800)
    m.air(4000,9000,.006,9); return m.out(5.5,.1,1.1,rms=-24)
def pad5():
    m=mix(15); V=lead(3,43,60,6,4)
    for i,v in enumerate(V):
        for j,k in enumerate(v): m.sus('hornf' if k<48 else 'horn' if k>=61 else 'cellof',k,i*8-.4,8.2,.42,-.5+.5*j,.55,1.8,2.6,swell=.65,lp=1500,layers=2)
        m.sus('bassf',26+ROOTS[i%16]+(12 if ROOTS[i%16]<0 else 0),i*8,8,.55,0,.35,1,2,layers=2,lp=700)
        if i%4==0: m.drum(i*8,.62,40,0,.8,.9,.05)
        if i%8==4: m.raw('tamtam',[4,6,3,5][(i//8)%4],i*8,.42,.75,lp=1800,send=.6,dur=9)
    m.air(60,220,.06,5); return m.out(5.,.75,.9,rms=-22.5,lp=8000)
def pad6():
    m=mix(16); V=lead(4,50,70,7)
    for i,v in enumerate(V):
        for j,k in enumerate(v): m.choir(k,i*8-.5+j*.3,8,.42,-.5+.33*j,.7,['oo','oo','oh','oo'][j],2,2.8,5)
        m.sus('cello',38+ROOTS[i%16],i*8-.3,8,.42,0,.4,1.6,2.2,layers=2,lp=1200)
        for b in (0,1): m.drum(i*8+b*.75,.4-.1*b,44,0,.3,.4,.0)
        if i%2: m.hit('kalimba',v[3]+12,i*8+2,.3,.6,1.); m.hit('kalimba',v[2]+12,i*8+2.75,.24,-.6,1.); m.hit('kalimba',v[1]+12,i*8+3.5,.18,.3,1.)
    return m.out(4.6,.6,1.,rms=-23)
def pad7():
    m=mix(17); V=lead(3,69,84,8)
    for i,v in enumerate(V):
        for j,k in enumerate(v): m.sus('cello' if k<82 else 'vbow',k,i*8+j*.8,7,.32,-.7+.7*j,.8,2.4,3.2,layers=2,det=4,swell=.5)
        m.hit('glass',v[2]+(0 if v[2]>=70 else 12),i*8+4,.24,.6,1.); m.sus('cello',38+ROOTS[i%16],i*8,8,.3,0,.5,2,2.6,layers=1,lp=900)
        if i%4==0: m.hit('pianof',86,i*8+2,.2,-.5,1.2)
    m.air(1800,7000,.02,5); return m.out(7.,.05,1.2,rms=-24)
def pad8():
    m=mix(18); P=[38,45,50,52,57,62,64,69,71]
    for q,k in enumerate(P):
        per=[32,24,40,28,36,44,32,52,64][q]; b=q*3.
        while b<L-4: 
            d=min(per*.75,L-b); m.choir(k,b,d,.4,-.8+.2*q,.8,['oo','oh','oo','ah'][q%4],5,6,4); m.sus('cello' if k<76 else 'vbow',k,b+4,d*.8,.36,.8-.2*q,.8,4,5,layers=2); b+=per
    for i in range(4): m.raw('tamtam',[5,7,3,7][i],i*64+32,.4,.5,rev=i%2==1,lp=2400,send=.8,dur=11)
    m.air(60,300,.03,3); return m.out(8.,.4,1.3,rms=-23)

# ------------------------------------------------------------------ leads: the same tune, remembered differently
def lead0():
    m=mix(20)
    for b,k,d in tune(range(0,8))+tune(range(8,16)): m.hit('pianof',k,b,.52,-.15,.7,d+1.5,1.2,lp=3800); m.hit('pianof',k-12,b+.02,.26,.15,.6,d+1,1.,lp=1800)
    for b,k,d in tune([18,19,22,23,24,25,26,27]): m.sus('aflute',k+(0 if k>66 else 12),b,d,.55,.25,.7,.18,.5,layers=1,det=3)
    for i in (16,17,20,21,28,29,30): 
        for j in range(8): m.hit('pianof',CH[ROOTS[i%16]][[0,2,4,1,3,2,4,1][j]]+60+(12 if j in(2,4,6) else 0),i*8+j,.27,.1*(j%3),.8,1.5,.8,lp=3000)
    return m.out(4.,.45,.9,rms=-22)
def lead1():
    m=mix(21)
    for b,k,d in tune([0,1,2,3,8,9,10,11]): m.sus('bflute',k-12,b,d*1.05,.62,-.2,.8,.25,.7,layers=1,det=4); m.sus('bflute',k-12+(-5 if (k-17)%12 in (0,2,4,5,7,9,11) else -4),b+.5,d,.36,.5,.9,.4,.9,layers=1)
    for b,k,d in tune([20,21,22,23,28,29,30]): m.sus('aflutef' if k>66 else 'aflute',k,b,d,.5,.3,.9,.15,.6,layers=1); m.hit('marimba',k,b+4,.3,-.5,.8)
    for i in range(4,8): m.hit('marimba',38+ROOTS[i],i*8,.42,0,.6); m.hit('marimba',45+ROOTS[i],i*8+3,.34,.4,.6); m.hit('marimba',50+ROOTS[i],i*8+4.5,.3,-.4,.6)
    return m.out(5.5,.35,1.1,rms=-22.5)
def lead2():
    m=mix(22)
    for i in range(32):
        if i%8 in (6,7) or i in (3,11): continue
        c=CH[ROOTS[i%16]]; s=[c[0]+60,c[1]+60,c[2]+60,c[3]+72,c[1]+72,c[2]+60,c[4]+72 if c[4]<9 else c[4]+60,c[2]+72]; s=sorted(s) if i%3==0 else s
        for j,k in enumerate(s): m.hit('vibes',k,i*8+j*(1 if i<16 else .75),.42-.02*j,-.6+.17*j,.5,3,1.5); 
    for b,k,d in tune([8,9,12,13,24,25,28,29]): m.hit('vibesp',k+(12 if k<71 else 0),b,.6,.1,.8,d+3,2); m.hit('vibesp',k+(12 if k<71 else 0),b+1.5,.26,-.7,1.,d+2,2)
    return m.out(4.6,.25,.95,rms=-22.5)
def lead3():
    m=mix(23)
    for i in range(32):
        if i%4==3: continue
        c=[x+60 for x in CH[ROOTS[i%16]]]; pat=[(0,0),(1.5,2),(2.5,1),(4,3),(4.75,2),(6.5,0)] if i%2 else [(0,2),(3,0),(3.5,1),(5,2)]
        for b,j in pat: k=c[j]; k=k if k<73 else k-12; m.hit('kalimba',k,i*8+b,.55,-.4+.25*j,.6); m.hit('kalimba',k,i*8+b+.75,.24,.7,.9); m.hit('kalimba',k,i*8+b+1.5,.14,-.8,1.)
    for b,k,d in tune([4,5,6,20,21,22]): m.sus('bflute',k-12,b,d,.46,.2,.9,.3,.8,layers=1,det=8,lp=2400)
    return m.out(4.6,.6,1.,rms=-22.5)
def lead4():
    m=mix(24)
    for b,k,d in tune([0,1,4,5,8,9,12,13,16,18,20,21,24,26,28,29]): m.hit('glass',min(k+12,88),b,.5,.3,.9); m.hit('vibesp',k+12 if k+12<84 else k,b+.02,.4,-.1,.7,d+2,1.5); m.hit('glass',min(k+12,88),b+3,.2,-.8,1.2)
    for i in range(0,32,2): m.raw('crotale',[2,4,3,5,1][i%5] if ROOTS[i%16]!=5 else 5,i*8+6,.2,.5,pan=-.5+.1*(i%9),send=1.,dur=5)
    for i in (6,7,14,15,22,23,30,31): m.sus('aflute',62+ROOTS[i%16]+7 if ROOTS[i%16]!=3 else 72,i*8,6,.44,0,.9,.5,1.5,layers=1)
    return m.out(5.6,.05,1.1,rms=-23.5)
def lead5():
    m=mix(25)
    for b,k,d in tune([0,1,2,3,8,9,12,13,14]): m.sus('hornf' if k>60 else 'horn',k if 61<=k<=76 else k-12 if k>76 else 62,b,d*1.02,.62,-.1,.7,.12,.7,layers=2,det=5,lp=2600,spread=.5)
    for b,k,d in tune([20,21,22,24,25,28,29,30]): m.sus('cellof',k-12,b,d,.66,.2,.6,.15,.6,layers=2,det=5,spread=.2)
    for i in range(16,32,4): m.drum(i*8,.5,46,-.3,.7); m.drum(i*8+3,.36,58,.4,.7); m.drum(i*8+3.5,.4,52,.1,.7)
    return m.out(4.8,.6,.95,rms=-22.5)
def lead6():
    m=mix(26)
    for i in range(32):
        if i%8>5: continue
        c=[x+72 for x in CH[ROOTS[i%16]]]
        for b,j in ([(0,0),(1,2),(2.5,1),(5,3)] if i%2 else [(0,1),(.5,2),(1.5,4),(4,0),(6,2)]):
            k=c[j]; k=k if k<=84 else k-12
            for e,g in ((0,.4),(1.5,.24),(3,.15)): m.hit('glass' if k>=70 else 'kalimba',k,i*8+b+e,g,[-.6,.7,0][int(e/1.5)],.8,lp=5200)
    for b,k,d in tune([4,5,6,7,12,13,14,24,25,26,27]): m.choir(k-(12 if k>72 else 0),b,d,.5,0,.8,'ah',.35,.9,3)
    return m.out(4.6,.5,1.,rms=-23)
def lead7():
    m=mix(27)
    for b,k,d in tune([0,2,4,6,8,11,12,15,16,17,20,21,24,25,28,30]): m.hit('pianof',k+12,b,.42,.1,1.,d+4,2.,lp=4200); m.hit('pianof',k+24 if k<72 else k+12,b+4,.14,-.7,1.3,d+3,2.)
    for i in range(1,32,4): m.sus('cello',69 if ROOTS[i%16] in (0,3) else 71 if ROOTS[i%16]==5 else 67,i*8,7,.4,.5,.9,1.2,2,layers=1,det=3)
    return m.out(7.,.05,1.15,rms=-23.5)
def lead8():
    m=mix(28)
    for b,k,d in tune([0,1,3,4,6,7]): m.sus('cellof',k-12,b*1.0+16,d*1.05,.62,0,.8,.2,.8,layers=1,det=3)
    for b,k,d in tune([8,9,11,12,13,15]): m.sus('cellof',k-12,b+72,d*1.05,.64,0,.8,.2,.8,layers=1,det=3); m.choir(k,b+72.1,d,.3,0,1.,'ah',.6,1.4,3)
    return m.out(7.,.35,1.15,rms=-22.5)

# ------------------------------------------------------------------ shared layers
def night():
    m=mix(30); r=m.rng
    for i in range(32):
        c=CH[ROOTS[i%16]]
        for q in range(3): b=i*8+r.integers(0,16)/2; k=c[r.integers(0,5)]+72; m.hit('glass' if k>=70 else 'vibesp',min(k,88),b,.3,r.uniform(-.9,.9),1.1); m.hit('glass',min(k,88),b+1.5,.15,r.uniform(-.9,.9),1.2)
        if i%4==0: m.raw('crotale',[2,4,3][(i//4)%3],i*8+5,.17,.25,pan=.4,send=1.2,dur=6)
        if i%8==5: m.sus('bflute',50+7,i*8,3,.4,-.5,1.2,.3,1,layers=1); m.sus('bflute',50+5,i*8+3,4,.36,-.5,1.2,.3,1.6,layers=1)
    return m.out(6.,.2,1.2,rms=-25)
def pulse():
    m=mix(31); PT=[0,3,6,8,11,14]
    for i in range(32):
        r=ROOTS[i%16]; c=[x+48 for x in CH[r]]; 
        for q in range(16):
            b=i*8+q*.5
            if q in PT: m.hit('marimba',38+r+(12 if q in(6,14) else 0),b,.5 if q==0 else .4,-.25,.25)
            if q%2==1 or q in (4,12): m.hit('marimba',c[(q*3+i)%4]+(12 if q>8 else 0),b,.27+.05*(q%4==1),.3,.35)
            if i>=8: m.shake(b,.16+.07*(q%2),.45 if q%2 else -.45)
        m.drum(i*8,.5,50,0,.2,.35,.1); m.drum(i*8+3,.3,50,0,.2,.3,.1); m.drum(i*8+5.5,.34,50,0,.2,.3,.1)
        if i>=16 and i%2: m.hit('kalimba',[69,71,72,67][i//2%4] if r!=5 else 71,i*8+6.5,.36,.5,.7)
    return m.out(2.2,.5,.7,rms=-23)
def works():
    m=mix(32); O=[0,2,1,3,2,4,1,2]
    for i in range(32):
        r=ROOTS[i%16]; c=[x+48 for x in CH[r]]
        for q in range(32):
            if (q*5+i)%8 in (0,2,3,5,6): m.hit('marimba',c[O[(q+i)%8]]+(12 if (q//4)%2 else 0),i*8+q*.25,.3+.12*(q%4==0),-.5+(q%8)*.14,.25)
        for q in range(8): m.sus('cellof',38+r,i*8+q,.32,.6 if q%4==0 else .46,-.2,.25,.02,.12,layers=1,det=4,lp=2600)
        if i%4 in (2,3): m.sus('hornf',[62,64,65,67,69][[0,2,3,4][(i//4)%4]] if (62+[0,3,5,7][(i//4)%4])%12 in CH[r] else CH[r][0]+60 if CH[r][0]+60>60 else 67,i*8,7.4,.5,.2,.6,1.4,1.4,layers=2,swell=.6,lp=2800)
        m.drum(i*8,.72,48,-.1,.4,.5,.35); m.drum(i*8+4,.55,48,.1,.4,.45,.3)
        for b in (2.5,3.5,6.5,7,7.5) if i%2 else (3,6): m.drum(i*8+b,.36,72,.35,.4,.25,.3)
        for q in range(16): m.shake(i*8+q*.5,.2 if q%2 else .12,-.4+.1*(q%8),4200)
        if i%8==7: m.raw('cymroll',[1,3,5,0][i//8],i*8+8,.3,rev=False,send=.5,dur=5) if False else m.raw('cymbow',i//8,i*8+8,.3,rev=True,send=.5,dur=5)
    return m.out(2.8,.5,.75,rms=-22)
def danger():
    m=mix(33); 
    for i in range(32):
        r=ROOTS[i%16]; base=38+(r if r!=-2 else 1)
        for q in range(16):
            k=base+[0,0,12,0,1,0,0,7,0,0,12,0,3,1,0,6][q]; m.sus('cellof' if k<62 else 'cellof',k,i*8+q*.5,.2,.66 if q%4==0 else .5,-.3 if q%2 else .3,.3,.015,.1,layers=2,det=10,lp=3400)
        for b,v,f in ((0,.9,44),(.75,.5,52),(1.5,.7,44),(3,.6,60),(4,.85,44),(5.5,.7,48),(6.5,.5,60),(7,.6,66),(7.5,.65,72)): m.drum(i*8+b,v,f,m.rng.uniform(-.4,.4),.45,.6,.5)
        if i%2==0: 
            for j,k in enumerate((base+12,base+13,base+18)): m.sus('hornf' if k<48 else 'cellof',k,i*8,6 if i%4 else 14,.55,-.6+.6*j,.7,.05,2.5,layers=2,det=12,swell=.2)
        if i%4==3: m.raw('cymroll',[1,3,5,0,2,4,6,7][i//4],i*8+1,.42,1.,send=.5,dur=5); m.raw('tamtam',1+2*(i//8),i*8+8,.4,.8,send=.5,dur=6)
    return m.out(3.4,.55,.85,rms=-20.5,drive=1.4)

# ------------------------------------------------------------------ cues
def title():
    bpm=80; m=mix(40,256,bpm); V=lead(4,50,72,9)
    for i in range(32):
        r=ROOTS[i%16]; c=CH[r]; b=i*8; full=i>=16
        m.hit('pianof',38+r if r!=-2 else 36,b,.5,-.2,.5,7,2.,lp=2600); 
        for q,j in enumerate((2,1,4,2,3,1,4)): m.hit('pianof',c[j]+48+(12 if j in (1,3) else 0),b+1+q,.26+.03*full,-.1+.08*q,.6,2.5,1.2,lp=3000)
        if i>=8:
            for j,k in enumerate(V[i]): m.sus('cello',k-(12 if j==0 and k>57 else 0),b-.4,8.4,.36 if not full else .5,-.6+.4*j,.6,1.6,2.4,layers=3 if full else 2,swell=.3)
        if full:
            m.sus('bass',26+r+(12 if r<2 else 0),b-.2,8,.5,0,.4,1.2,2,layers=2,lp=900)
            if i>=20: [m.choir(k,b,8,.36,-.4+.3*j,.8,'ah' if i>=24 else 'oo',1.8,2.6,5) for j,k in enumerate(V[i][1:])]
            if i%8==0: m.raw('tamtam',5,b,.34,.8,lp=2500,send=.7,dur=9)
        elif i%4==0: m.sus('bflute',57 if r!=5 else 59,b,7,.34,.5,.9,1.6,2.4,layers=1)
    for b,k,d in tune(range(16)): m.hit('pianof',k,b,.62,.05,.55,d+2,1.4,lp=5200)
    for b,k,d in tune(range(16,32)): m.sus('cellof',k-12,b,d*1.04,.62,-.15,.55,.14,.6,layers=2,det=4,spread=.3); m.hit('pianof',k+12,b,.34,.3,.8,d+2,1.4); (m.sus('hornf',k if k<=76 else 76,b,d,.42,.35,.8,.2,.8,layers=2,lp=2600) if b>=192 else None)
    return m.out(4.8,.4,.95,rms=-19.5)
def at(k): 
    c=json.load(open('game/data/story.json'))['cuts'][k]; t=[0.]
    for s in c: t.append(t[-1]+s['dur'])
    return t
def intro():
    T=at('intro'); m=mix(41,T[-1]+7,60,False)
    m.raw('tamtam',7,0,.55,.5,send=.8,dur=12,lp=1800); m.sus('bass',26,0,T[2],.6,0,.5,4,1,layers=2,lp=600)
    for j,k in enumerate((50,57,62,64,69)): m.choir(k,1+j*1.4,T[2]-2-j*1.2,.42,-.6+.3*j,.9,'oo',4,2,5)
    for b,k,d in ((2.5,74,2),(4.5,76,.8),(5.3,81,3.5),(8.8,79,1.6),(10.4,77,1.6),(12,76,3)): m.hit('pianof',k,b,.4,.2,1.2,d+4,3.)
    t0,t1=T[2],T[3]; q=np.arange(t0,t1,.25)
    for i,b in enumerate(q): m.drum(b,.4+.5*i/len(q),44+i%3*8,m.rng.uniform(-.5,.5),.4)
    for j,k in enumerate((50,51,56,62,63)): m.sus('cellof',k,t0-.5,t1-t0+.5,.62,-.7+.35*j,.5,t1-t0,.15,layers=3,det=25,trem=6)
    m.raw('cymroll',3,t1-4,.6,send=.5,dur=4.3,fade=.05); m.raw('tamtam',5,t1,.9,.6,send=.7,dur=12); m.drum(t1,1.,34,0,.9,1.2,.7); m.drum(t1+.08,.9,46,0,.9,1.,.6)
    m.sus('cello',50,t1+3.5,7,.4,0,.9,3,3,layers=2,lp=1200); return m.out(5.5,.5,1.,rms=-18.5,drive=1.2)
def rise():
    T=at('phase1'); m=mix(42,T[-1]+7,60,False); a=T[1]; r=[(0,[38,50,57,62]),(a*.5,[41,53,57,60]),(a,[43,55,59,62,67]),(a+3.2,[36,52,55,64,67]),(a+6.4,[38,50,57,64,69])]
    for i,(b,v) in enumerate(r):
        d=(r[i+1][0] if i+1<len(r) else T[-1]+2)-b
        for j,k in enumerate(v): m.sus('cellof' if i>1 else 'cello',k,b-.2,d+.6,.5+.05*i,-.7+.35*j,.6,1 if i<2 else .3,1.4,layers=3); (m.sus('hornf',k,b,d,.55,.4-.2*j,.7,.3,1.4,layers=2,lp=3000) if i>1 and 61<=k<=76 else None); (m.choir(k,b,d,.42,-.4+.2*j,.8,'ah',.6,1.6,5) if i>1 and k>48 else None)
        m.sus('bassf' ,v[0]-12 if v[0]>40 else v[0],b,d,.62,0,.4,.6,1.4,layers=2,lp=900)
    for i,b in enumerate(np.arange(a*.4,a,.3125)): m.drum(b,.3+.45*i/(a*.6/.3125),46+(i%4)*6,m.rng.uniform(-.4,.4),.4)
    m.raw('cymroll',3,a-4.2,.55,send=.5,dur=4.4,fade=.2); m.raw('tamtam',5,a,.6,.9,send=.6,dur=10); [m.drum(a+q*1.6,.85,42,0,.6,.9) for q in range(5)]
    for b,k,d in ((a,74,1.2),(a+1.2,76,.4),(a+1.6,81,1.6),(a+3.2,79,.8),(a+4,77,.8),(a+4.8,76,1.6),(a+6.4,76,5)): m.sus('cellof',k-12,b,d,.7,0,.6,.1,.5,layers=3,det=5); m.hit('vibes',min(k,83),b,.5,.3,.8)
    return m.out(4.6,.4,.95,rms=-18.5,drive=1.2)
def gates():
    T=at('phase3'); m=mix(43,T[-1]+8,60,False); g=T[2]
    m.sus('bassf',26,0,T[-1],.65,0,.4,3,3,layers=2,lp=500); m.raw('tamtam',7,T[1],.7,.55,send=.8,dur=14,lp=2500)
    for i,b in enumerate(np.arange(T[1],g,.42)): m.drum(b,.4+.4*i/18,38+(i%3)*7,m.rng.uniform(-.5,.5),.6,.8)
    for i,(b,v) in enumerate(((g,[38,50,57,62,65,69]),(g+4,[41,53,60,65,69,72]),(g+8,[36,48,55,64,67,74]),(g+12,[38,50,57,62,64,76]))):
        for j,k in enumerate(v): m.choir(k,b,4.4 if i<3 else 6,.55,-.7+.28*j,.8,'ah',.5,2,5); (m.sus('hornf',k,b,4.2,.62,.5-.2*j,.6,.12,1.6,layers=3,lp=3400) if 61<=k<=76 else m.sus('cellof',k,b,4.4,.6,-.5+.2*j,.6,.2,1.6,layers=2) if k<77 else None)
        m.drum(b,1.,36,0,.8,1.1,.6); m.raw('tamtam',5 if i%2==0 else 3,b,.62,.7,send=.6,dur=8)
    m.raw('cymroll',5,g-4,.6,send=.5,dur=4.2,fade=.1); return m.out(6.5,.45,1.,rms=-18,drive=1.25)
def reveal():
    T=at('phase4'); m=mix(44,T[-1]+7,60,False)
    for i,(b,v) in enumerate(((0,[38,50,57,62]),(T[1],[37,49,56,61,64]),(T[1]+6,[36,48,55,63,67]),(T[2]+2,[34,46,53,62,69]),(T[3],[33,45,52,61,64,69]),(T[3]+5,[38,45,53,62,64]))):
        for j,k in enumerate(v): m.sus('cello',k,b-.3,7.5,.52,-.7+.33*j,.8,1.6,2.6,layers=3,det=9); (m.choir(k,b+.5,7,.36,.6-.3*j,1.,'oo',2,3,5) if k>48 and i else None)
        m.sus('bass',v[0]-12 if v[0]>36 else v[0],b,7,.5,0,.5,1.5,2.5,layers=1,lp=600)
    for b,k,d in ((T[1]+1,74,1.5),(T[1]+2.5,76,.5),(T[1]+3,80,3),(T[1]+7,79,1.5),(T[1]+8.5,75,1.5),(T[1]+10,72,3),(T[2]+3,74,2),(T[2]+5,69,4),(T[3]+1,73,2),(T[3]+3,76,2),(T[3]+6,77,2),(T[3]+8,76,6)): m.hit('pianof',k,b,.46,.15,1.1,d+4,3.,lp=4200); m.hit('glass',min(88,k+12),b+.75,.18,-.6,1.2)
    m.raw('tamtam',7,T[1]-6,.42,.5,rev=True,dur=6,send=.6); m.raw('tamtam',7,T[1],.5,.45,send=.9,dur=14,lp=1500); return m.out(6.5,.45,1.05,rms=-20)
def end_metronome():
    T=at('end_metronome'); e=T[-1]; m=mix(45,e+4,60,False); b=0.
    while b<e: 
        i=int(b*2+.01); m.hit('marimba',74 if i%4==0 else 69,b,.5,0,.25,hum=0); m.shake(b,.3,0,3000,.02); b+=.5
    for i in range(int(e/2)):
        r=[0,3,5,-2][i%4] if i<e/2-3 else 0
        for q in range(8): m.sus('cellof',38+r+(12 if q%4==2 else 0),i*2+q*.25,.12,.42+.02*i,-.3+.08*q,.3,.015,.08,layers=2,lp=2200+80*i)
        for j,k in enumerate(CH[r][:3]): m.sus('hornf',k+(60 if k+60>60 else 72),i*2,2,.3+.025*i,-.5+.5*j,.6,.2,.5,layers=2,lp=2600)
        m.drum(i*2,.5+.03*i,42,0,.4); m.drum(i*2+1,.3+.03*i,42,0,.4)
    for b,k,d in ((T[2],62,1.5),(T[2]+1.5,64,.5),(T[2]+2,69,2),(T[2]+4,67,1),(T[2]+5,65,1),(T[2]+6,64,2)): m.choir(k,b,d,.6,0,.7,'ah',.2,.5,6)
    y=m.out(2.6,.4,.8,rms=-18.5,drive=1.2); c=int((e-1.0)*SR); y[c:c+400]*=np.linspace(1,0,400)[:,None]; y[c+400:]=0
    n=mix(46,e+4,60,False); [n.hit('marimba',69,e-1+q,.5,0,.05,hum=0) for q in range(4)]; return y+n.out(1.,.5,.2,rms=-30)
def end_dacapo():
    T=at('end_dacapo'); e=T[-1]; m=mix(47,e+9,60,False); s=e/8.6; r=[(0,[38,50,57,62]),(5,[43,55,59,62]),(3,[41,53,57,60]),(-2,[36,48,55,64]),(0,[38,50,57,65]),(5,[43,55,62,67]),(-2,[36,52,60,67]),(0,[38,50,57,62,66,69,74])]
    for i,(q,v) in enumerate(r):
        b=i*s; d=s if i<7 else 8
        for j,k in enumerate(v): m.sus('cellof' if i>3 else 'cello',k,b-.2,d+.5,.44+.035*i,-.7+.3*j,.6,.8,1.6 if i<7 else 5,layers=3); (m.choir(k,b,d,.24+.04*i,-.5+.25*j,.8,'ah',.8,1.8 if i<7 else 5,5) if i>1 and k>47 else None); (m.sus('hornf',k,b,d,.3+.05*i,.4,.7,.4,1.4 if i<7 else 4,layers=2,lp=3200) if i>4 and 61<=k<=76 else None)
        m.sus('bassf',v[0]-(12 if v[0]>40 else 0),b,d,.55,0,.4,.5,2,layers=2,lp=900); [m.hit('pianof',k+12,b+j*s/6,.36,.2,.8,4,2) for j,k in enumerate(v[1:])]
        if i>4: m.drum(b,.7,42,0,.6,.9); m.raw('tamtam',3 if i<7 else 5,b,.34+.1*(i==7),.9,send=.6,dur=9)
    u=s/4
    for i,ph in enumerate(([(0,62,1.5),(1.5,64,.5),(2,69,2)],[(0,67,1),(1,65,1),(2,62,2)],[(0,65,1),(1,69,1),(2,72,2)],[(0,71,1),(1,67,1),(2,64,2)],[(0,69,1.5),(1.5,67,.5),(2,65,2)],[(0,74,1.5),(1.5,72,.5),(2,71,2)],[(0,72,1),(1,67,1),(2,64,1),(3,64,1)],[(0,62,1),(1,66,1),(2,69,1),(3,74,8)])):
        for b,k,d in ph: m.sus('cellof',k-(12 if i<4 else 0),i*s+b*u,d*u,.66,-.05,.6,.12,.7 if i<7 else 4,layers=3,det=5,spread=.3); (m.hit('vibes',k if k<83 else k-12,i*s+b*u,.42,.4,.8) if i>2 else None)
    return m.out(5.5,.35,1.,rms=-18,drive=1.2)
def end_fermata():
    T=at('end_fermata'); e=T[-1]; m=mix(48,e+10,60,False)
    for j,k in enumerate((38,45,50,57,62,64,69,71,74)): m.choir(k,.4+j*1.1,e-3-j*1.6,.44,-.8+.2*j,.9,'oo' if j<5 else 'ah',4,5,5); m.sus('cello' if k<76 else 'vbow',k,1+j*1.1,e-5-j*1.7,.42,.8-.2*j,.8,4,5,layers=2)
    for b,k,d in ((T[1]+1,50,2.4),(T[1]+3.4,52,.8),(T[1]+4.2,57,4),(T[2]+.6,55,1.8),(T[2]+2.4,53,1.8),(T[2]+4.2,52,3.4),(T[2]+7.8,50,8)): m.sus('cellof',k,b,d,.68,0,.8,.2,1. if d<8 else 5,layers=2,det=3,spread=.15)
    m.hit('pianof',74,e+1,.4,0,1.2,7,4); m.hit('pianof',50,e+1.02,.34,0,1.,7,4); return m.out(8.,.35,1.1,rms=-20)
def death():
    m=mix(49,11,60,False); m.raw('tamtam',7,3,.6,.7,rev=True,dur=3.5); [m.sus('cello',k,0,5,.55,-.5+.33*j,.8,.6,4,layers=3,det=20,lp=1600) for j,k in enumerate((38,45,51,56))]; m.choir(50,2.5,4,.5,0,1.,'oo',1.5,4); m.hit('pianof',62,3.2,.5,0,1.,5,3); m.drum(3.,.8,34,0,.8,1.); return m.out(5.5,.6,1.1,rms=-21)
STEMS=['pad%d'%i for i in range(9)]+['lead%d'%i for i in range(9)]+['night','pulse','works','danger']; CUES=['title','intro','rise','gates','reveal','end_metronome','end_dacapo','end_fermata','death']
def go(n):
    global B
    import time,traceback; t=time.time()
    try:
        B=Bank(sys.argv[1]); y=globals()[n](); save(y,OUT+('cue/' if n in CUES else 'score/')+n+'.ogg',4 if n in STEMS else 6); return '%s %.1fs peak %.2f in %.0fs'%(n,len(y)/SR,np.abs(y).max(),time.time()-t)
    except Exception: return n+' FAILED '+traceback.format_exc()[-500:]
if __name__=='__main__':
    want=sys.argv[2:] or CUES+STEMS
    with ProcessPoolExecutor(4) as ex:
        for r in ex.map(go,want): print(r,flush=True)
