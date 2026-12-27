"""Every sound effect, ambience bed and machine note. Usage: sfx.py <bank.npz> [names…]
Struck metal, glass and stone are modal synthesis; air, water and creatures are filtered noise and formants; gongs and cymbals are recordings."""
import sys,numpy as np
from concurrent.futures import ProcessPoolExecutor
from synth import *
from scipy.signal import fftconvolve
OUT='game/assets/audio/'; B=None; R=np.random.default_rng(7); TAU=2*np.pi
T=lambda s: np.arange(int(s*SR))/SR
def noise(s,lo=None,hi=None,o=2):
    y=R.standard_normal(int(s*SR))
    if lo and hi: y=sosfilt(butter(o,[lo,hi],'band',fs=SR,output='sos'),y)
    elif hi: y=sosfilt(butter(o,hi,'low',fs=SR,output='sos'),y)
    elif lo: y=sosfilt(butter(o,lo,'high',fs=SR,output='sos'),y)
    return y/(np.abs(y).max()+1e-9)
def env(s,a,d,p=1.): t=T(s); return np.minimum(1,t/max(a,1e-4))**p*np.exp(-np.maximum(0,t-a)/d)
def modal(s,f0,ratios,dec,bright=.7,det=.004,strike=.002):
    t=T(s); y=np.zeros(len(t))
    for i,r in enumerate(ratios): f=f0*r*(1+R.normal(0,det)); y+=(bright**i)*np.sin(TAU*f*t+R.uniform(0,6))*np.exp(-t/(dec/(1+.35*i))) if f<18000 else 0
    y*=np.minimum(1,t/strike); return y/(np.abs(y).max()+1e-9)
METAL=[1,1.51,2.27,2.76,3.62,4.31,5.4,6.13,7.5,8.93]; PLATE=[1,1.34,1.72,2.11,2.59,3.17,3.9,4.7,5.5,6.8]; GLASS=[1,2.32,4.25,6.63,9.38]; STONE=[1,1.83,2.41,3.3]; BELL=[.5,1,1.19,1.5,2,2.51,2.66,3.01,4.17,5.43]
def sweep(s,f0,f1,shape=1.): t=T(s); f=f0*(f1/f0)**((t/s)**shape); return np.sin(TAU*np.cumsum(f)/SR)
def mixs(s,*l):
    y=np.zeros(int(s*SR))
    for x,at,g in l: i=int(at*SR); n=min(len(x),len(y)-i); y[i:i+n]+=x[:n]*g
    return y
def verb(y,sec=1.2,wet=.25,dark=.5,tail=None):
    h=ir(sec,R,dark,.008); x=np.repeat(y[:,None],2,1) if y.ndim==1 else y; n=len(x)+int((sec if tail is None else tail)*SR); x=np.vstack([x,np.zeros((n-len(x),2))]); return x+wet*np.stack([fftconvolve(x[:,c],h[:,c])[:n] for c in (0,1)],1)
def norm(y,pk=.85): y=y-y.mean(0); f=min(len(y),600); e=np.linspace(1,0,f); y=y.copy(); y[-f:]*=e if y.ndim==1 else e[:,None]; return (y/np.abs(y).max()*pk).astype('float32')
def smooth_rand(s,rate,lo,hi): n=int(s*SR); k=int(s*rate)+3; return np.interp(np.arange(n)/n*(k-1),np.arange(k),R.uniform(lo,hi,k))
def loop(y,x=.6):
    """crossfade the tail into the head so the file loops"""
    f=int(x*SR); w=np.sqrt(np.linspace(0,1,f)); w=w if y.ndim==1 else w[:,None]; h=y[:f]*w+y[-f:]*w[::-1]; return np.concatenate([h,y[f:-f]])
def smp(ins,k): x,r=B.get(ins,k,R); return rs(x,r)
def st(y): return y if y.ndim==2 else np.repeat(y[:,None],2,1)
def add(a,b,at=0.,g=1.): a=st(a); b=st(b); n=max(len(a),int(at*SR)+len(b)); o=np.zeros((n,2)); o[:len(a)]+=a; o[int(at*SR):int(at*SR)+len(b)]+=b*g; return o
S={}
def fx(n,var=1,st_=False,q=4):
    def d(f): S[n]=(f,var,st_,q); return f
    return d
# ---- interface: small glass and reed sounds, all in D dorian
def gl(k,s=.5,d=.18,b=.35): return modal(s,440*2**((k-69)/12),GLASS,d,b)
@fx('hover')
def _(i): return gl(86,.12,.03,.2)
@fx('tick')
def _(i): return mixs(.12,(gl(81,.12,.025,.3),0,1),(noise(.02,3000,9000)*env(.02,.001,.004),0,.4))
@fx('click')
def _(i): return mixs(.3,(gl(74,.3,.05,.4),0,1),(gl(81,.25,.07,.3),.025,.6))
@fx('select')
def _(i): return mixs(.5,(gl(74,.4,.08),0,.8),(gl(81,.4,.12),.05,1))
@fx('back')
def _(i): return mixs(.4,(gl(79,.3,.06),0,.8),(gl(74,.35,.09),.05,.9))
@fx('open',1,True)
def _(i): return verb(mixs(.6,(gl(74,.5,.12),0,.7),(gl(81,.5,.14),.045,.7),(gl(88,.5,.16),.09,.6),(noise(.3,2000,9000)*env(.3,.12,.06),0,.12)),1.2,.3)
@fx('deny')
def _(i): t=T(.35); return mixs(.4,(np.tanh(3*np.sin(TAU*147*t))*env(.35,.004,.09),0,.6),(np.tanh(3*np.sin(TAU*155.6*t))*env(.35,.004,.09),0,.6))
@fx('pickup',3)
def _(i): return mixs(.4,(gl([81,83,84][i],.35,.07,.3),0,.7),(noise(.06,800,5000)*env(.06,.002,.015),0,.7),(modal(.2,300+60*i,STONE,.03),0,.6))
@fx('craft_hit',3)
def _(i): return mixs(.45,(modal(.4,420+i*55,METAL,.08,.8),0,.8),(noise(.05,1500,9000)*env(.05,.001,.01),0,.8),(modal(.2,150,STONE,.04),0,.7))
@fx('craft',1,True)
def _(i): return verb(mixs(.8,(modal(.7,587,METAL,.18,.6),0,.6),(gl(81,.5,.16),.06,.6),(gl(86,.5,.2),.12,.6)),1.,.3)
@fx('deliver',1,True)
def _(i): return verb(mixs(1.2,(noise(.5,300,2500)*env(.5,.2,.08),0,.4),(modal(.5,110,PLATE,.12),.3,1),(gl(74,.6,.2),.36,.5),(gl(81,.6,.2),.46,.5),(gl(86,.6,.25),.56,.5)),1.3,.3)
@fx('ship',1,True)
def _(i): return verb(mixs(3.,(noise(2.4,80,900)*env(2.4,.7,.5),0,.8),(sweep(2.,70,340,1.5)*env(2.,.6,.5),0,.4),(modal(.6,90,PLATE,.2),0,.8)),2.2,.4)
@fx('goal',1,True)
def _(i):
    y=np.zeros((SR,2)); 
    for j,k in enumerate((74,76,81)): y=add(y,smp('vibes',k),j*.17,.6); y=add(y,smp('glass',k),j*.17,.3)
    return verb(y[:int(3.2*SR)],2.5,.35)
@fx('unlock',1,True)
def _(i):
    y=np.zeros((SR,2))
    for j,k in enumerate((62,69,74,76,81)): y=add(y,smp('vibes',k),j*.11,.55); y=add(y,smp('pianof',k),j*.11,.35)
    y=add(y,smp('vbow',69),0,.3); return verb(y[:int(4.5*SR)],3,.4)
@fx('discover',1,True)
def _(i):
    y=np.zeros((SR,2))
    for j,k in enumerate((50,57,62,64,69,76)): y=add(y,smp('vbow',max(k,50)),j*.35,.4); y=add(y,smp('cello',k),j*.35,.3)
    y=add(y,rs(B.raw('tamtam',7),1.)[:int(6*SR)],0,.3); return verb(y[:int(7*SR)],5,.6)
@fx('overtone',1,True)
def _(i):
    y=np.zeros((SR,2))
    for j,k in enumerate((62,69,74,78,81,86)): y=add(y,smp('vbow',k),.12*j,.35); y=add(y,smp('glass',min(88,max(70,k))),.12*j,.4)
    return verb(y[:int(5.5*SR)],5,.7,.1)
@fx('scan',1,True)
def _(i): t=T(1.6); y=sum(np.sin(TAU*f*t*(1+.004*np.sin(TAU*5*t)))*env(1.6,.02+.05*j,.35-.05*j)*(.7**j) for j,f in enumerate((587,1175,1760,2349))); return verb(y+noise(1.6,2000,8000)*env(1.6,.3,.2)*.12,3,.7,.2)
@fx('tape',1,True)
def _(i): return verb(mixs(1.4,(modal(.3,240,PLATE,.05),0,.8),(noise(1.2,500,3500)*env(1.2,.1,.5)*.4,.1,.5),(sweep(.5,180,420)*env(.5,.15,.1),.12,.25),(modal(.2,330,STONE,.03),1.1,.6)),.6,.15)
@fx('grave',1,True)
def _(i): y=add(smp('pianof',50)*.8,smp('cello',57),.2,.4); y=add(y,smp('glass',76),.9,.3); return verb(y[:int(5*SR)],5,.7)
@fx('act',1,True)
def _(i): y=rs(B.raw('tamtam',5),.8)[:int(9*SR)]*.8; y=add(y,smp('cello',38),0,.5); y=add(y,smp('cello',45),0,.4); return verb(y,5,.5)
@fx('shutter')
def _(i): return mixs(.3,(noise(.04,1500,9000)*env(.04,.001,.008),0,1),(modal(.1,700,PLATE,.015),0,.6),(noise(.05,1000,7000)*env(.05,.001,.01),.09,.8),(modal(.1,520,PLATE,.02),.09,.5))
@fx('hurt',3)
def _(i): return mixs(.7,(sweep(.4,150,55)*env(.4,.003,.1),0,1),(noise(.25,200,1800)*env(.25,.002,.05),0,.7),(modal(.6,1250+200*i,GLASS,.12,.5),.01,.25))
@fx('heal',1,True)
def _(i): return verb(mixs(1.5,*[(gl(k,1.,.35,.2),j*.09,.5) for j,k in enumerate((69,74,76,81,86))]),2,.5)
@fx('reload')
def _(i): return mixs(.7,(modal(.2,380,PLATE,.03),0,.8),(noise(.12,800,5000)*env(.12,.04,.03),.12,.5),(modal(.3,250,PLATE,.05),.32,1),(modal(.2,900,METAL,.03),.34,.4))
@fx('kestrel',1,True)
def _(i): t=T(3.4); f=90+260*np.clip(t/2.4,0,1)**2; y=np.tanh(2*np.sin(TAU*np.cumsum(f)/SR)+np.sin(TAU*np.cumsum(f*1.503)/SR))*np.minimum(1,t/.5)*np.minimum(1,(3.4-t)/.8); return verb(sosfilt(butter(2,1800,'low',fs=SR,output='sos'),y)*.6+noise(3.4,300,3000)*np.minimum(1,t/2)*np.minimum(1,(3.4-t)/.8)*.4,2,.3)
@fx('launch_big',1,True,5)
def _(i): n=11.; t=T(n); e=np.minimum(1,t/1.2)*np.minimum(1,(n-t)/6); y=noise(n,None,160,2)*1.+noise(n,120,1400)*.5*smooth_rand(n,14,.5,1)+noise(n,1500,9000)*.16*smooth_rand(n,30,.2,1); return verb(np.tanh(y*e*1.8),4,.35)
@fx('launch',1,True,5)
def _(i): n=8.; t=T(n); e=np.minimum(1,t/.4)*np.minimum(1,(n-t)/5); return verb(np.tanh((noise(n,None,180)+noise(n,150,1800)*.5*smooth_rand(n,18,.4,1))*e*1.7),3,.3)
@fx('ignite',1,True)
def _(i): return verb(mixs(3.5,(noise(3.,60,900)*env(3.,.15,.8),0,1),(sweep(1.5,60,30)*env(1.5,.05,.5),0,.9),(noise(1.,1500,8000)*env(1.,.02,.15),0,.4)),2,.3)
@fx('impact',1,True)
def _(i): y=mixs(6.,(sweep(3.,95,24,.4)*env(3.,.004,.8),0,1.2),(noise(3.,40,900)*env(3.,.004,.5),0,1),(modal(5.,58,PLATE,1.1,.9),0,.6)); 
@fx('quake',1,True)
def _(i): n=9.; t=T(n); return verb(np.tanh(noise(n,None,90)*np.sin(np.pi*t/n)*smooth_rand(n,9,.3,1)*2.2+mixs(n,*[(modal(.4,R.uniform(120,320),STONE,.05),R.uniform(1,8),R.uniform(.1,.4)) for _ in range(60)])),3,.35)
@fx('impact',1,True)
def _(i): return verb(np.tanh(1.3*mixs(6.,(sweep(3.,95,24,.4)*env(3.,.004,.8),0,1.2),(noise(3.,40,900)*env(3.,.004,.5),0,1),(modal(5.,58,PLATE,1.1,.9),0,.6))),4,.5)
# ---- world, tools and building
@fx('wire')
def _(i): return mixs(.8,(modal(.7,196,[1,2,3.01,4.03,5.06],.2,.7),0,.8),(noise(.05,2000,9000)*env(.05,.001,.01),0,.5),(modal(.5,392,[1,2,3.01],.12),.08,.4))
@fx('build',3,True)
def _(i): return verb(mixs(1.1,(sweep(.3,130,60)*env(.3,.002,.07),.06,1),(modal(.6,[180,205,165][i],PLATE,.12,.8),.06,.8),(noise(.2,400,5000)*env(.2,.06,.02),0,.4),(modal(.3,[620,560,700][i],METAL,.05),.16,.35),(gl(74,.5,.14,.3),.12,.25)),.8,.2)
@fx('dismantle',2,True)
def _(i): return verb(mixs(.9,(noise(.5,500,6000)*env(.5,.02,.12),0,.5),(modal(.4,240+40*i,PLATE,.07),0,.8),(modal(.4,170,PLATE,.08),.12,.8),(sweep(.4,300,90)*env(.4,.01,.1),0,.4)),.8,.2)
@fx('slide')
def _(i): t=T(1.); return noise(1.,250,3200)*np.minimum(1,t/.05)*(1-t)**1.5
@fx('jump',2)
def _(i): return mixs(.3,(noise(.18,200,2200)*env(.18,.02,.04),0,.7),(sweep(.12,120,80)*env(.12,.004,.03),0,.6))
@fx('land',3)
def _(i): return mixs(.45,(sweep(.25,110,50)*env(.25,.002,.06),0,1),(noise(.3,150,2400)*env(.3,.002,.05),0,.6))
@fx('rustle',3)
def _(i): return noise(.7,1500,9000)*smooth_rand(.7,30,0,1)**2*env(.7,.08,.2)
@fx('chop',3)
def _(i): return mixs(.5,(modal(.4,210+25*i,STONE,.05,.8),0,1),(noise(.15,500,6000)*env(.15,.001,.025),0,.8))
def rock(i,g=1.): return mixs(.8,(modal(.4,340+45*i,STONE,.045,.9),0,.8),(modal(.6,1300+170*i,METAL,.09,.8),0,.35*g),(noise(.2,300,7000)*env(.2,.001,.03),0,.9),*[(modal(.12,R.uniform(500,1500),STONE,.015),R.uniform(.08,.5),R.uniform(.05,.25)) for _ in range(9)])
@fx('mine',4)
def _(i): return rock(i)
@fx('mine_beat',2,True)
def _(i): return verb(add(rock(i),gl([74,81][i],.9,.3,.35),.0,.5),2,.4,.2)
@fx('swing',3)
def _(i): t=T(.35); return noise(.35,300+100*i,2600)*np.sin(np.pi*t/.35)**3
@fx('ring',3,True)
def _(i): return verb(mixs(1.2,(modal(1.1,460+70*i,METAL,.25,.82),0,.9),(noise(.03,2000,9000)*env(.03,.001,.006),0,.5)),1.,.2)
@fx('thud',3)
def _(i): return mixs(.4,(modal(.3,140+18*i,STONE,.04),0,1),(noise(.15,120,1500)*env(.15,.001,.03),0,.7))
@fx('shot',3,True)
def _(i): return verb(mixs(.9,(sweep(.25,900,80,.5)*env(.25,.001,.05),0,.9),(noise(.25,200,6000)*env(.25,.001,.04),0,.9),(modal(.7,330+15*i,[1,2,3,4.02],.13,.6),0,.5)),1.6,.35)
@fx('bell',1,True,5)
def _(i): return verb(mixs(9.,(modal(8.5,146.8,BELL,3.2,.86,.001),0,1),(modal(8.,73.4,BELL,4.,.7,.001),0,.5),(noise(.08,500,5000)*env(.08,.001,.02),0,.3)),7,.6,.4)
@fx('note',1,True)
def _(i): return verb(mixs(4.,(modal(3.6,293.7,BELL,1.3,.75,.001),0,1),(modal(3.,587.3,GLASS,.8,.4,.001),0,.5)),5,.7,.2)
@fx('crate',1,True)
def _(i): return verb(mixs(1.6,(noise(.9,600,5000)*env(.9,.03,.25),0,.5),(modal(.5,130,PLATE,.12),.1,.9),(modal(.4,260,PLATE,.08),.42,.7),(gl(81,.6,.2),.55,.35)),1,.25)
@fx('gate',1,True,5)
def _(i): n=13.; t=T(n); e=np.minimum(1,t/.6)*np.minimum(1,(n-t)/2.); y=noise(n,None,130)*e*smooth_rand(n,6,.5,1)*1.3+noise(n,200,1400)*e*smooth_rand(n,12,0,1)**2*.5; f=52+6*smooth_rand(n,2,-1,1); y+=np.tanh(3*np.sin(TAU*np.cumsum(f)/SR))*e*.25; y+=mixs(n,(modal(6.,62,PLATE,1.8,.9),0,1.2),(modal(3.,55,PLATE,1.,.9),11.6,1.3)); return verb(np.tanh(y),5,.45)
@fx('burst',2,True)
def _(i): return verb(np.tanh(1.5*mixs(2.4,(sweep(1.,140,32,.5)*env(1.,.002,.25),0,1.1),(noise(1.6,60,4500)*env(1.6,.002,.2),0,1),*[(modal(.2,R.uniform(400,1800),STONE,.03),R.uniform(.1,1.6),R.uniform(.05,.3)) for _ in range(26)])),2.4,.35)
@fx('hit',3)
def _(i): return mixs(.4,(sweep(.2,190,70)*env(.2,.001,.05),0,.9),(modal(.35,820+140*i,GLASS,.05,.6),0,.4),(noise(.1,400,5000)*env(.1,.001,.02),0,.8))
@fx('shatter',2,True)
def _(i): return verb(mixs(2.2,(noise(.3,1500,12000)*env(.3,.001,.05),0,.7),*[(modal(.6,R.uniform(1200,5200),GLASS,R.uniform(.05,.2),.5),abs(R.normal(0,.35)),R.uniform(.08,.4)) for _ in range(46)]),2.2,.4,.1)
@fx('fall',2,True)
def _(i): return verb(mixs(1.8,(sweep(.6,100,38)*env(.6,.004,.15),.3,1),(noise(.6,100,1500)*env(.6,.01,.12),.3,.7),(sweep(.7,320-60*i,90)*smooth_rand(.7,40,.3,1)*env(.7,.08,.2),0,.5)),1.6,.3)
@fx('strike',2,True)
def _(i): return verb(mixs(1.6,(modal(1.2,95+12*i,PLATE,.25,.9),0,1),(sweep(.4,130,40)*env(.4,.002,.1),0,1),(noise(.3,200,4000)*env(.3,.001,.05),0,.7)),1.6,.35)
@fx('alert',2,True)
def _(i): t=T(1.2); f=420*2**((np.minimum(t/.12,1)*7-3*np.clip((t-.2)/1.,0,1)*2)/12)*(1+.02*np.sin(TAU*23*t)); return verb(np.tanh(2*np.sin(TAU*np.cumsum(f)/SR)+.7*np.sin(TAU*np.cumsum(f*2.01)/SR))*env(1.2,.02,.3)*.7+noise(1.2,1200,5000)*env(1.2,.02,.15)*.3,2.6,.5)
# ---- creatures: a throat is a buzz pushed through moving formants
def throat(s,f,form,rough=.0,breath=.15,h=26):
    t=T(s); ph=TAU*np.cumsum(f)/SR; y=np.zeros(len(t))
    if rough: ph=ph+rough*np.interp(t,np.linspace(0,s,int(s*70)+2),R.normal(0,1,int(s*70)+2))
    for k in range(1,h):
        a=sum(g*np.exp(-.5*((k*f-F)/B_)**2) for F,g,B_ in form); y+=a/k**.3*np.sin(k*ph)
    y/=np.abs(y).max()+1e-9; return y+breath*noise(s,300,5000)*np.abs(y)**.5
def curve(s,p): t=T(s)/s; x,y=zip(*p); return np.interp(t,x,y)
V={}
@fx('voice_mumbler',3,True)
def _(i): n=2.6; f=curve(n,[(0,72),(.2,96),(.5,84+8*i),(.8,104),(1,66)]); return verb(throat(n,f,[(curve(n,[(0,260),(.4,520),(.7,340),(1,240)]),1,90),(900,.3,160)],.25)*np.sin(np.pi*T(n)/n)**.6,2,.35)
@fx('voice_lanternback',3,True)
def _(i): n=3.8; f=curve(n,[(0,110),(.3,147),(.6,146.8+[0,18,-16][i]),(1,98)]); return verb(throat(n,f,[(curve(n,[(0,300),(.5,420),(1,280)]),1,100)],.05,.08)*np.sin(np.pi*T(n)/n)+.4*np.sin(TAU*np.cumsum(f*3)/SR)*np.sin(np.pi*T(n)/n)**2,5,.7)
@fx('voice_skein',3,True)
def _(i): n=1.5; y=mixs(n,*[(np.sin(TAU*np.cumsum(curve(.22,[(0,1500+200*i),(.5,2300),(1,1700)]))/SR)*np.sin(np.pi*T(.22)/.22)**2,q*.17+R.uniform(0,.04),R.uniform(.4,1)) for q in range(6)]); return verb(y,3,.6,.2)
@fx('voice_thimblewick',3,True)
def _(i): n=.9; y=mixs(n,*[(np.sin(TAU*np.cumsum(curve(.09,[(0,900),(1,1700+150*i)]))/SR)*np.sin(np.pi*T(.09)/.09),q*.13,1-.15*q) for q in range(4)]); return verb(y,1.2,.3)
@fx('voice_glasshound',3,True)
def _(i): n=1.7; f=curve(n,[(0,95),(.25,190+20*i),(.6,150),(1,70)]); y=throat(n,f,[(700,1,220),(1900,.7,350),(3300,.4,500)],.9,.3)*np.sin(np.pi*T(n)/n)**.5; return verb(np.tanh(2*y)+mixs(n,*[(modal(.3,R.uniform(2200,5200),GLASS,.05,.5),R.uniform(0,1.3),.12) for _ in range(16)]),2,.35)
@fx('voice_spitter',3,True)
def _(i): n=1.6; f=curve(n,[(0,60),(.3,84),(1,48)]); return verb(np.tanh(1.8*throat(n,f,[(380,1,150),(1300,.5,260)],1.4,.4)*smooth_rand(n,22,.2,1))*np.sin(np.pi*T(n)/n)**.5,1.8,.3)
@fx('voice_warden',2,True)
def _(i): n=3.4; f=curve(n,[(0,36),(.3,52+4*i),(1,33)]); return verb(np.tanh(2.4*throat(n,f,[(170,1,80),(520,.6,160),(1200,.25,240)],.8,.35,34))*np.sin(np.pi*T(n)/n)**.6+.4*modal(n,73,PLATE,.9),4,.5)
@fx('voice_rimewalker',2,True)
def _(i): n=2.6; f=curve(n,[(0,210),(.4,300+30*i),(1,160)]); return verb(throat(n,f,[(900,1,200),(2600,.8,300),(4200,.4,500)],.3,.5)*np.sin(np.pi*T(n)/n)+.15*noise(n,3000,9000)*np.sin(np.pi*T(n)/n),4.5,.7,.05)
@fx('voice_unstrung',2,True)
def _(i): n=4.2; y=sum(np.tanh(2*np.sin(TAU*np.cumsum(curve(n,[(0,a),(.4,a*1.06),(1,a*.7)]))/SR+R.uniform(0,6))) for a in (73,77.8,110,116.5,155.6)); y*=np.sin(np.pi*T(n)/n)**.7; y=sosfilt(butter(2,2600,'low',fs=SR,output='sos'),y); return verb(np.tanh(y*.5)+.3*modal(n,146,BELL,1.6),5,.6)
@fx('voice_leviathan',2,True,5)
def _(i): n=11.; f=curve(n,[(0,41),(.2,62),(.45,55),(.7,82+8*i),(1,36)]); y=throat(n,f,[(curve(n,[(0,120),(.4,300),(.7,220),(1,110)]),1,70),(620,.25,150)],.12,.08,20)*np.sin(np.pi*T(n)/n)**.8; y+=.35*np.sin(TAU*np.cumsum(f*4*(1+.004*np.sin(TAU*4.6*T(n))))/SR)*np.sin(np.pi*T(n)/n)**2; return verb(y,9,1.,.5)
# ---- footsteps
def foot(lo,hi,d,thump=.6,grit=0,gf=2500): return mixs(.32,(noise(.25,lo,hi)*env(.25,.006,d),0,.9),(sweep(.12,130,70)*env(.12,.003,.03),0,thump),*[(noise(.02,gf,gf*3)*env(.02,.001,.004),R.uniform(0,.12),R.uniform(.1,.5)) for _ in range(grit)])
for n_,a in {'st_grass':(700,5200,.045,.45,6,2600),'st_stone':(500,4200,.018,.7,3,2200),'st_mud':(150,1300,.06,.8,0),'st_sand':(900,6500,.05,.35,10,3500),'st_snow':(1100,5000,.055,.4,16,2300)}.items(): fx(n_,5)(lambda i,a=a: foot(*a))
@fx('st_metal',5)
def _(i): return mixs(.4,(modal(.35,R.uniform(230,300),PLATE,.05,.8),0,.8),(noise(.05,500,5000)*env(.05,.001,.012),0,.6),(sweep(.1,130,70)*env(.1,.003,.03),0,.5))
@fx('st_water',5)
def _(i): return mixs(.6,(noise(.5,350,3800)*env(.5,.03,.1),0,.8),*[(np.sin(TAU*np.cumsum(curve(.06,[(0,R.uniform(500,900)),(1,R.uniform(900,1700))]))/SR)*np.sin(np.pi*T(.06)/.06),R.uniform(.02,.4),R.uniform(.1,.35)) for _ in range(9)])
# ---- machine loops
def lp_(n,f): fx(n,1,False,3)(lambda i: loop(f(),.5))
def hum(s,f,h,d=.8): t=T(s); return sum(np.sin(TAU*round(f*k*(s-.5))/(s-.5)*t+R.uniform(0,6))*(d**k) for k in range(1,h))
def thump(s,per,f,g): return mixs(s,*[(sweep(.18,f*1.7,f)*env(.18,.004,.05),q*per,g) for q in range(int(s/per))])
lp_('l_machine',lambda: hum(5.5,55,9,.7)*.25+noise(5.5,150,900)*.2+thump(5.5,.625,70,.7)+mixs(5.5,*[(modal(.2,520,PLATE,.03),.3125+q*.625,.18) for q in range(8)]))
lp_('l_drill',lambda: np.tanh(hum(5.5,41,14,.85)*.5)*(.7+.3*np.sin(TAU*8*T(5.5)))+noise(5.5,250,3000)*.35*smooth_rand(5.5,18,.3,1))
lp_('l_furnace',lambda: noise(6.5,None,240)*.9*smooth_rand(6.5,7,.6,1)+noise(6.5,300,2200)*.22*smooth_rand(6.5,16,.2,1)+mixs(6.5,*[(noise(.03,1500,7000)*env(.03,.001,.006),R.uniform(0,6.3),R.uniform(.1,.4)) for _ in range(40)]))
lp_('l_steam',lambda: noise(6.5,700,7000)*.5*smooth_rand(6.5,5,.4,1)+noise(6.5,None,200)*.6+hum(6.5,49,6)*.15)
lp_('l_pump',lambda: noise(5.5,120,700)*.3+hum(5.5,61,7,.7)*.2+mixs(5.5,*[(noise(.4,250,1500)*np.sin(np.pi*T(.4)/.4)**2,q*.625,.6) for q in range(8)])+thump(5.5,.625,58,.6))
lp_('l_electric',lambda: np.tanh(hum(5.5,100,16,.88)*.6)*.4+noise(5.5,3000,9000)*.05*smooth_rand(5.5,25,0,1)+hum(5.5,293.66,4,.4)*.2)
lp_('l_hub',lambda: hum(6.5,73.42,8,.6)*.35+hum(6.5,110,5,.5)*.2+noise(6.5,200,1500)*.12*smooth_rand(6.5,3,.4,1))
lp_('skim',lambda: np.tanh(hum(5.5,82,14,.86)*.6)*.6+noise(5.5,200,2500)*.4*smooth_rand(5.5,10,.6,1))
@fx('l_choir',1,True,3)
def _(i): m=Mix(B,16,96,3); [m.choir(k,0,16,.5,p,.4,'oo',.01,.01,5) for k,p in ((50,-.4),(57,.4),(62,0))]; return m.dry[:int(10*SR)]
# ---- notes the machines play, already in key
def nt(n,ins,k,s,rel=.5,send=.35,sec=1.8,lp=None):
    def f(i): x=smp(ins,k)[:int(s*SR)].copy(); q=min(len(x),int(rel*SR)); x[-q:]*=np.linspace(1,0,q)[:,None]; x=filt(x,'low',lp) if lp else x; return verb(x,sec,send,tail=.9)
    fx(n,2,True)(f)
nt('n_marimba','marimba',50,1.2); nt('n_kalimba','kalimba',62,1.6); nt('n_vibes','vibes',62,2.6); nt('n_piano','pianof',50,2.4,lp=3500); nt('n_glass','glass',74,1.4,sec=3,send=.6); nt('n_pipe','bflute',50,1.6,.7,.5,2.4)
@fx('n_bass',2,True)
def _(i): t=T(1.4); y=np.tanh(1.8*np.sin(TAU*73.42*t)+.7*np.sin(TAU*146.8*t))*env(1.4,.006,.3); return verb(y,1.2,.15)
@fx('n_gong',2,True)
def _(i): return verb(modal(2.6,146.83,[1,1.5,2,2.52,3.4,4.1,5.2],.55,.62,.002)+.4*np.concatenate([env(.05,.001,.01)*noise(.05,300,3000),np.zeros(int(2.6*SR)-int(.05*SR))]),2.5,.4)
@fx('n_voice',2,True)
def _(i): m=Mix(B,4,60,5+i,False,1); m.choir(50,0,1.3,.6,0,.5,['ah','oo'][i],.18,.9,5); return m.out(2.5,.4,.8)[:int(3.2*SR)]
# ---- ambience beds, forty seconds each
def bed(n,f): fx('amb/'+n,1,True,3)(lambda i: loop(f(42.),2.))
def sp(y,w=.0,r=.13): p=(1+np.clip(w+smooth_rand(len(y)/SR,r,-.7,.7),-1,1))*np.pi/4; return np.stack([y*np.cos(p),y*np.sin(p)],1)
def wide(s,lo,hi,rate,a,b): return np.stack([noise(s,lo,hi)*smooth_rand(s,rate,a,b) for _ in (0,1)],1)
def peeps(s,n,mk,gmin=.05,gmax=.4,sec=3.,wet=.7):
    y=np.zeros((int(s*SR),2))
    for _ in range(n): c=mk(); i=R.integers(0,len(y)-len(c)-1); p=(R.uniform(-1,1)+1)*np.pi/4; y[i:i+len(c)]+=c[:,None]*np.array([np.cos(p),np.sin(p)])*R.uniform(gmin,gmax)
    return verb(y,sec,wet,tail=0)
chirp=lambda f0,f1,d,w=1: np.sin(TAU*np.cumsum(np.linspace(f0,f1,int(d*SR))*(1+.03*np.sin(TAU*w*18*T(d))))/SR)*np.sin(np.pi*T(d)/d)**2
bed('wind',lambda s: wide(s,120,700,.35,.15,1)+wide(s,600,2600,.5,0,.35)+sp(noise(s,440,520,2)*smooth_rand(s,.4,0,1)**3*.5))
bed('rain',lambda s: wide(s,900,12000,2,.7,1)*.5+wide(s,120,700,.6,.4,.8)*.4+peeps(s,900,lambda: noise(.03,1500,6000)*env(.03,.001,.006),.1,.5,.4,.2))
bed('day',lambda s: wide(s,200,900,.3,.1,.4)*.3+peeps(s,46,lambda: np.concatenate([chirp(R.uniform(1200,2600),R.uniform(1400,3400),R.uniform(.06,.2)) for _ in range(R.integers(1,5))]),.05,.35)+peeps(s,14,lambda: chirp(R.uniform(380,640),R.uniform(420,820),R.uniform(.5,1.2),.3),.05,.25,5,1.))
bed('night',lambda s: wide(s,200,700,.2,.1,.3)*.2+sp(np.sin(TAU*3100*T(s))*np.clip(np.sin(TAU*7*T(s)),0,1)**2*smooth_rand(s,.5,0,1)**2*.1)+peeps(s,60,lambda: chirp(R.uniform(2600,3200),R.uniform(2500,3300),.05,0),.03,.15)+peeps(s,12,lambda: chirp(R.uniform(260,420),R.uniform(200,330),R.uniform(.7,1.4),.2),.08,.35,6,1.2))
def pipes(s):
    y=wide(s,150,900,.4,.1,.5)*.35
    for f in (73.4,110,146.8,164.8,220,293.7,329.6): t=T(s); q=noise(s,f*.985,f*1.015,1)*smooth_rand(s,.16,0,1)**2.5; y=y+sp(q,R.uniform(-.6,.6))*.55
    return y
bed('pipes',pipes)
bed('fen',lambda s: wide(s,100,500,.3,.2,.6)*.3+peeps(s,150,lambda: np.sin(TAU*np.cumsum(np.linspace(R.uniform(140,300),R.uniform(350,800),int(.09*SR)))/SR)*np.sin(np.pi*T(.09)/.09)**2,.1,.6,1.2,.3)+peeps(s,24,lambda: throat(.7,curve(.7,[(0,90),(.5,120),(1,80)]),[(400,1,120),(1100,.4,200)],.5)*np.sin(np.pi*T(.7)/.7),.05,.2,3))
bed('velvet',lambda s: sp(noise(s,40,140)*smooth_rand(s,.3,.3,1))*.5+peeps(s,90,lambda: gl(R.choice([74,76,79,81,83,86]),.5,R.uniform(.05,.2),.25),.02,.14,5,1.)+peeps(s,40,lambda: chirp(R.uniform(500,900),R.uniform(300,600),R.uniform(.1,.3)),.03,.16,4,.9)+wide(s,1500,5000,.7,0,.2)*.08)
bed('kiln',lambda s: wide(s,30,160,.6,.4,1)*.8+wide(s,300,2000,.8,0,.5)*.25+peeps(s,220,lambda: noise(.04,900,6000)*env(.04,.001,.008),.05,.4,.8,.3)+peeps(s,10,lambda: sweep(1.2,70,40)*env(1.2,.05,.3),.3,.8,3,.5))
bed('glass',lambda s: wide(s,300,1500,.4,.05,.4)*.25+peeps(s,120,lambda: gl(R.choice([81,83,84,86,88,91,93,95]),.9,R.uniform(.1,.35),.2),.02,.16,4,.8))
def ferm(s):
    t=T(s); y=np.zeros((len(t),2))
    for k in (38,45,50,57,64,69): f=440*2**((k-69)/12); y+=sp(np.sin(TAU*np.round(f*(s-2))/(s-2)*t+.8*np.sin(TAU*.11*t+k)))*smooth_rand(s,.1,0,1)[:,None]**2*.3
    return y+sp(noise(s,30,90)*smooth_rand(s,.5,.5,1))*.5+peeps(s,20,lambda: gl(R.choice([74,81,88]),2.,.7,.2),.02,.08,8,1.5)
bed('fermata',ferm)
bed('shore',lambda s: sum(sp(noise(s,lo,hi)*(np.clip(np.sin(TAU*np.round((s-2)/p)/(s-2)*T(s)+a),0,1)**2),w) for lo,hi,p,a,w in ((250,2200,8,0,-.5),(400,4000,8,.5,.4),(200,1500,11,2,.2)))*.7+wide(s,200,1200,.5,.2,.4)*.3)
bed('under',lambda s: wide(s,30,220,.4,.5,1)+peeps(s,70,lambda: np.sin(TAU*np.cumsum(np.linspace(R.uniform(200,400),R.uniform(500,1000),int(.07*SR)))/SR)*np.sin(np.pi*T(.07)/.07),.03,.2,2,.6))
def go(n):
    global B,R
    import traceback,zlib; f,var,ster,q=S[n]; o=[]
    try:
        B=B or Bank(sys.argv[1]); R=np.random.default_rng(zlib.crc32(n.encode()))
        for i in range(var):
            y=norm(np.asarray(f(i)),.5 if n.startswith('amb/') else .8 if n.startswith('l_') else .88)
            if not ster and y.ndim==2: y=y.mean(1)
            if n[:6]!='launch' and not n.startswith(('l_','amb/')) and n!='skim':
                e=np.abs(y).max(1) if y.ndim==2 else np.abs(y); k=np.nonzero(e>.0012)[0]; y=y[:k[-1]+200]
            save(y,OUT+(n if '/' in n else 'sfx/'+n+('~%d'%i if var>1 else ''))+'.ogg',q)
        return ''
    except Exception: return n+' FAILED '+traceback.format_exc()[-400:]
if __name__=='__main__':
    want=[n for n in S if not sys.argv[2:] or any(n.startswith(a) for a in sys.argv[2:])]
    with ProcessPoolExecutor(4) as ex: bad=[r for r in ex.map(go,want) if r]
    print(len(want),'sounds,',len(bad),'failed'); print('\n'.join(bad))
