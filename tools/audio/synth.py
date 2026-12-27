"""Sampler, choir, drums, reverb and a circular mixer: everything a seamless loop needs."""
import numpy as np,subprocess,os
from scipy.signal import butter,sosfilt,sosfiltfilt,fftconvolve
SR=44100
class Bank:
    def __init__(s,p): s.z=np.load(p); s.c={}
    def get(s,ins,k,rng):
        if ins not in s.c: s.c[ins]=(s.z[ins+'_k'],{})
        ks,d=s.c[ins]; o=np.argsort(np.abs(ks-k)); o=o[np.abs(ks[o]-k)<abs(ks[o[0]]-k)+.55]; i=int(rng.choice(o[:2]))
        if i not in d: d[i]=s.z['%s_%d'%(ins,i)].astype('float32')/32767
        return d[i],2**((k-ks[i])/12)
    def raw(s,ins,i): return s.z['%s_%d'%(ins,i)].astype('float32')/32767
def rs(x,r,n=None,off=0.):
    m=int((len(x)-1-off)/r); m=m if n is None else min(m,n)
    if m<2: return np.zeros((2,2),'float32')
    t=off+np.arange(m)*r; i=t.astype(int); f=(t-i)[:,None].astype('float32'); i=np.minimum(i,len(x)-2); return x[i]*(1-f)+x[i+1]*f
def filt(x,kind,f,o=2): return sosfilt(butter(o,f,kind,fs=SR,output='sos'),x,axis=0).astype('float32')
def ir(sec,rng,dark=.5,pre=.02,width=1.):
    """stereo reverb tail whose highs die sooner than its lows"""
    n=int(sec*SR); t=np.arange(n)/SR; out=np.zeros((n,2),'float32')
    for lo,hi,k in ((60,300,1.15),(300,1200,1.),(1200,4000,.75-.25*dark),(4000,11000,.45-.3*dark)):
        w=rng.standard_normal((n,2)).astype('float32'); w=filt(w,'band',[lo,hi]); out+=w*np.exp(-6.9*t/(sec*max(.12,k)))[:,None]*{60:1.,300:.9,1200:.6-.25*dark,4000:.35-.25*dark}[lo]
    at=np.minimum(1,t/.06)[:,None]; out*=at; m=out.mean(1,keepdims=True); out=m+(out-m)*width; out/=np.sqrt((out**2).sum()/2)
    return np.vstack([np.zeros((int(pre*SR),2),'float32'),out.astype('float32')])
class Mix:
    def __init__(s,bank,beats,bpm,seed=1,loop=True,tail=0.):
        s.b=bank; s.bpm=bpm; s.rng=np.random.default_rng(seed); s.loop=loop; s.n=int(round(beats*60/bpm*SR))+int(tail*SR); s.dry=np.zeros((s.n,2),'float32'); s.wet=np.zeros((s.n,2),'float32')
    def put(s,y,sec,g=1.,pan=0.,send=.3,dry=1.):
        a=(pan+1)*np.pi/4; y=y*np.array([np.cos(a),np.sin(a)],'float32')*1.414*g; i=int(sec*SR)
        if s.loop:
            i%=s.n
            while len(y):
                k=min(len(y),s.n-i); s.dry[i:i+k]+=y[:k]*dry; s.wet[i:i+k]+=y[:k]*send; y=y[k:]; i=0
        elif i<s.n: i=max(0,i); y=y[:s.n-i]; s.dry[i:i+len(y)]+=y*dry; s.wet[i:i+len(y)]+=y*send
    def hit(s,ins,k,beat,v=.7,pan=0.,send=.3,dur=None,rel=.4,lp=None,hum=.012,dry=1.,rev=False,off=0.):
        x,r=s.b.get(ins,k,s.rng); y=rs(x,r*2**(s.rng.normal(0,2)/1200),None if dur is None else int((dur*60/s.bpm+rel)*SR),off*SR).copy()
        if dur is not None: f=min(len(y),int(rel*SR)); y[-f:]*=(np.linspace(1,0,f)**1.6)[:,None]
        if lp: y=filt(y,'low',lp)
        t=beat*60/s.bpm+s.rng.normal(0,hum)
        if rev: y=y[::-1]; t-=len(y)/SR
        s.put(y,t,v*v,pan,send,dry)
    def sus(s,ins,k,beat,dur,v=.5,pan=0.,send=.45,atk=1.2,rel=1.8,lp=None,layers=2,det=6,trem=0.,spread=.35,dry=1.,swell=0.):
        sec=dur*60/s.bpm+rel; n=int(sec*SR); 
        for l in range(layers):
            y=np.zeros((n+SR,2),'float32'); p=0; first=True
            while p<n:
                x,r=s.b.get(ins,k,s.rng); r*=2**((s.rng.uniform(-det,det))/1200); a=.12 if first else min(.55,len(x)/SR*.2); m=max(.5,len(x)/SR-a-.35)
                g=rs(x,r,int(min(m,s.rng.uniform(2.6,5.5))*SR),a*SR).copy(); f=min(len(g)//2,int(.55*SR)); w=np.sqrt(np.linspace(0,1,f))[:,None]; g[:f]*=w; g[-f:]*=w[::-1]; q=min(len(g),len(y)-p); y[p:p+q]+=g[:q]; p+=len(g)-f; first=False
            y=y[:n]; t=np.arange(n)/SR; e=np.minimum(1,t/atk)**1.3*np.minimum(1,(sec-t)/rel)**1.3
            if swell: e*=1-swell+swell*np.sin(np.pi*np.clip(t/sec,0,1))**1.5
            if trem: e*=1-.55*(.5+.5*np.sin(2*np.pi*trem*t+s.rng.uniform(0,6)))
            y*=e[:,None].astype('float32')
            if lp: y=filt(y,'low',lp)
            s.put(y,beat*60/s.bpm+s.rng.uniform(0,.06),v*v/np.sqrt(layers),np.clip(pan+(l-(layers-1)/2)*spread,-1,1),send,dry)
    def choir(s,k,beat,dur,v=.4,pan=0.,send=.6,vow='oo',atk=1.8,rel=2.4,voices=6,dry=.8,lp=5000):
        sec=dur*60/s.bpm+rel; n=int(sec*SR); t=np.arange(n)/SR; f0=440*2**((k-69)/12); y=np.zeros((n,2)); V={'oo':((330,1,70),(760,.32,90),(2300,.05,160)),'ah':((680,1,110),(1120,.6,120),(2550,.16,180)),'oh':((470,1,80),(880,.45,100),(2450,.09,170)),'ee':((300,1,70),(2150,.3,150),(2900,.16,180))}[vow]
        for q in range(voices):
            vib=s.rng.uniform(4.6,5.9); dep=s.rng.uniform(8,20); c=s.rng.normal(0,7)+dep*np.sin(2*np.pi*vib*t+s.rng.uniform(0,6))*np.minimum(1,t/1.5)+6*np.interp(t,np.arange(0,sec+1,.4),s.rng.normal(0,1,len(np.arange(0,sec+1,.4)))); f=f0*2**(c/1200); ph=2*np.pi*np.cumsum(f)/SR+s.rng.uniform(0,6); z=np.zeros(n); h=1
            while h*f0<6500 and h<48:
                a=sum(g*np.exp(-.5*((h*f0-F)/(B*1.6))**2) for F,g,B in V)+.012; z+=a/h**.35*np.sin(h*ph+h*q); h+=1
            p=s.rng.uniform(-.8,.8); y+=z[:,None]*np.array([np.cos((p+1)*np.pi/4),np.sin((p+1)*np.pi/4)])
        br=filt(s.rng.standard_normal((n,2)),'band',[900,3800])*.05*np.abs(y).max(); y=y/(np.abs(y).max()+1e-9)+br/(np.abs(y).max()+1e-9); e=np.minimum(1,t/atk)**1.4*np.minimum(1,(sec-t)/rel)**1.4; y=filt((y*e[:,None]).astype('float32'),'low',lp); s.put(y,beat*60/s.bpm,v*v,pan,send,dry)
    def drum(s,beat,v=.7,f=52,pan=0.,send=.35,dec=.55,slap=.3,hum=.006):
        n=int(1.6*SR); t=np.arange(n)/SR; ph=2*np.pi*np.cumsum(f*(1+1.6*np.exp(-t*38)))/SR; y=np.sin(ph)*np.exp(-t/dec*1.6)+.35*np.sin(ph*1.59)*np.exp(-t/dec*4); z=s.rng.standard_normal(n)*np.exp(-t*55); z=filt(z,'band',[180,2600]); y=np.tanh((y+slap*z*2.2)*1.3)*.8; s.put(np.repeat(y[:,None],2,1).astype('float32'),beat*60/s.bpm+s.rng.normal(0,hum),v*v,pan,send)
    def shake(s,beat,v=.3,pan=.3,lo=5200,dec=.05,send=.15):
        n=int(.25*SR); t=np.arange(n)/SR; y=filt(s.rng.standard_normal((n,2)),'band',[lo,min(lo*2.4,19000)])*(np.minimum(1,t/.012)*np.exp(-t/dec))[:,None]; s.put(y.astype('float32'),beat*60/s.bpm+s.rng.normal(0,.004),v*v,pan,send)
    def raw(s,ins,i,beat,v=.5,r=1.,pan=0.,send=.4,rev=False,lp=None,dur=None,fade=1.):
        y=rs(s.b.raw(ins,i),r).copy(); y=y[:int(dur*SR)] if dur else y; f=min(len(y),int(fade*SR)); y[-f:]*=np.linspace(1,0,f)[:,None]
        if lp: y=filt(y,'low',lp)
        t=beat*60/s.bpm
        if rev: y=y[::-1]; t-=len(y)/SR
        s.put(y,t,v*v,pan,send)
    def air(s,lo,hi,v=.1,per=3,seed=0):
        """breathing noise bed, circular"""
        n=s.n; F=np.fft.rfft(s.rng.standard_normal((n,2)),axis=0); f=np.fft.rfftfreq(n,1/SR); F*=(1/(1+(lo/np.maximum(f,1))**4)/(1+(f/hi)**4))[:,None]; y=np.fft.irfft(F,n,axis=0); y/=np.abs(y).max(); t=np.arange(n)/n; e=.55+.45*np.sin(2*np.pi*per*t)*np.sin(2*np.pi*(per*2+1)*t+1); s.dry+=(y*e[:,None]*v).astype('float32')
    def out(s,sec=4.,dark=.5,wet=1.,hp=32,lp=None,rms=-22.,drive=1.,width=1.15):
        h=ir(sec,s.rng,dark); n=s.n
        if s.loop: 
            m=len(h); w=s.wet
            if m>n: h=h[:n]
            W=np.fft.irfft(np.fft.rfft(w,axis=0)*np.fft.rfft(np.vstack([h,np.zeros((n-len(h),2),'float32')]),axis=0),n,axis=0)
        else: W=np.stack([fftconvolve(s.wet[:,c],h[:,c])[:n] for c in (0,1)],1)
        y=(s.dry+W.astype('float32')*wet).astype('float64')
        if s.loop: y=np.vstack([y[-SR*2:],y,y[:SR]])
        y=sosfilt(butter(2,hp,'high',fs=SR,output='sos'),y,axis=0)
        if lp: y=sosfilt(butter(2,lp,'low',fs=SR,output='sos'),y,axis=0)
        if s.loop: y=y[SR*2:-SR]
        m=y.mean(1,keepdims=True); d=(y-m)*width; y=m+d
        q=y.reshape(-1,2); w=SR; e=np.sqrt(np.array([ (q[i:i+w]**2).mean() for i in range(0,len(q)-w+1,w)])); g=e[e>e.max()*.12]; y*=10**(rms/20)/np.sqrt((g**2).mean()); y=np.tanh(y*drive)/drive; pk=np.abs(y).max(); return (y*min(1,.89/pk)).astype('float32')
def save(y,p,q=5):
    os.makedirs(os.path.dirname(p),exist_ok=True); y=np.ascontiguousarray(y,'<f4'); ch=1 if y.ndim==1 else y.shape[1]
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac',str(ch),'-i','-','-c:a','libvorbis','-q:a',str(q),p],input=y.tobytes(),check=True)
