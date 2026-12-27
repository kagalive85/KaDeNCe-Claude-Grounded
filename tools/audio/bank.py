"""Cut the raw instrument recordings into single notes with detected pitch. Usage: bank.py <sample dir> <out.npz>
Sources: University of Iowa Electronic Music Studios (free use), FreePats glass / kalimba / upright piano (CC0 / CC-BY)."""
import sys,glob,re,os,subprocess,numpy as np
from concurrent.futures import ProcessPoolExecutor
import soundfile as sf
from scipy.signal import resample_poly
SR=44100; NN={'C':0,'Db':1,'D':2,'Eb':3,'E':4,'F':5,'Gb':6,'G':7,'Ab':8,'A':9,'Bb':10,'B':11,'C#':1,'D#':3,'F#':6,'G#':8,'A#':10}
def midi(n): m=re.match(r'([A-G][b#]?)(\d)',n); return NN[m[1]]+12*(int(m[2])+1)
def load(p):
    x,r=sf.read(p,dtype='float32',always_2d=True)
    if x.shape[1]==1: x=np.repeat(x,2,1)
    if r!=SR:
        from math import gcd; g=gcd(r,SR); x=resample_poly(x,SR//g,r//g,axis=0).astype('float32')
    return x[:,:2]
def pitch(x,lo,hi):
    """fundamental in midi, searched between lo and hi, by normalised autocorrelation"""
    m=x.mean(1); n=min(len(m),SR); s=min(int(.25*SR),max(0,len(m)-n)); m=m[s:s+n]; m=m-m.mean()
    F=np.fft.rfft(m,2*len(m)); a=np.fft.irfft(np.abs(F)**2)[:len(m)]; a/=a[0]+1e-9
    a*=len(m)/(len(m)-np.arange(len(m)))
    f=lambda k:440*2**((k-69)/12); l0=int(SR/f(hi+.6)); l1=int(SR/f(lo-.6))+2; l0=max(l0,2); k=l0+int(np.argmax(a[l0:l1]))
    if 1<k<len(a)-1: d=(a[k-1]-a[k+1])/(2*(a[k-1]-2*a[k]+a[k+1])+1e-12); k=k+np.clip(d,-1,1)
    return 69+12*np.log2(SR/k/440)
def split(x,rel,floor,mn=.4):
    e=np.abs(x).max(1); w=441; n=len(e)//w; r=np.sqrt((e[:n*w].reshape(n,w)**2).mean(1)); r=np.convolve(r,np.ones(5)/5,'same'); th=max(r.max()*rel,np.percentile(r,6)*floor)
    on=r>th; out=[]; i=0
    while i<n:
        if on[i]:
            j=i; gap=0
            while j<n and gap<14: gap=0 if on[j] else gap+1; j+=1
            if (j-i-gap)*w>mn*SR: out.append((max(0,i-4)*w,min(len(x),j*w)))
            i=j
        else: i+=1
    return out
def job(a):
    ins,p,rng,mx=a; x=load(p); best=None
    from scipy.signal import butter,sosfilt
    x=sosfilt(butter(2,(30 if ins in('bass','bassf') else 45) if rng else 25,'high',fs=SR,output='sos'),x,axis=0).astype('float32')
    if not rng:
        q=split(x,.03,3.) or [(0,len(x))]; s,e=max(q,key=lambda t:t[1]-t[0]); best=(1,[(s,e,0.)])
    else:
        lo,hi=rng
        for rel in (.01,.03,.06,.12,.25):
            for fl in (2.,4.,9.):
                got={}
                for s,e in split(x,rel,fl):
                    k=pitch(x[s:e],lo,hi); r=round(k)
                    if lo<=r<=hi and abs(k-r)<.45 and (r not in got or e-s>got[r][1]-got[r][0]): got[r]=(s,e,k)
                sc=len(got)+min(1.,sum(min(v[1]-v[0],3*SR) for v in got.values())/(3*SR*max(1,len(got))))
                if best is None or sc>best[0]: best=(sc,list(got.values()))
    out=[]
    for s,e,k in best[1]:
        y=x[s:min(e,s+int(mx*SR))].copy(); f=min(len(y),4410); y[-f:]*=np.linspace(1,0,f)[:,None]; y/=np.abs(y).max()+1e-9; out.append((ins,float(k),y.astype('float32')))
    return out
if __name__=='__main__':
    D,O=sys.argv[1:3]; J=[]
    def add(ins,rx,mx,mode='r'):
        for p in sorted(glob.glob(D+'/iowa/*')):
            b=os.path.basename(p)
            if re.search(rx,b) and '.mono.' not in b:
                m=re.search(r'\.([A-G]b?\d)([A-G]b?\d)?\.(stereo\.)?aiff?$',b); rng=(midi(m[1]),midi(m[2] or m[1])) if m else None; J.append((ins,p,rng,mx))
    add('cello',r'^Cello\.arco\.pp',7); add('cellof',r'^Cello\.arco\.mf',7); add('viola',r'^Viola',7); add('bass',r'^Bass\.arco.*pp',7); add('bassf',r'^Bass\.arco.*mf',7)
    add('aflute',r'^AltoFlute\.pp',6); add('aflutef',r'^AltoFlute\.mf',6); add('bflute',r'^BassFlute\.pp',6); add('horn',r'^Horn\.pp',7); add('hornf',r'^Horn\.mf',7)
    add('vibes',r'^Vibraphone\.sustain\.mf',8); add('vibesp',r'^Vibraphone\.sustain\.pp',8); add('vbow',r'^Vibraphone\.bow',8); add('marimba',r'^Marimba',4); add('crotale',r'^crotale',8)
    add('tamtam',r'tamtam|windgong',14); add('cymbow',r'\.bow\.aif',10); add('cymroll',r'mallet\.roll',10)
    for p in sorted(glob.glob(D+'/x/Upright*/samples/*.wav')):
        m=re.match(r'([A-G]#?)(\d)v(\w+)',os.path.basename(p)); k=midi(m[1]+m[2]); J.append(('pianof' if m[3][0]=='H' or m[3]=='127' else 'piano',p,(k,k),9))
    for p in sorted(glob.glob(D+'/x/Glass*/samples/*_0[12].wav')): b=os.path.basename(p).split('_')[0].split('-')[0]; k=midi(b); J.append(('glass',p,(k,k),7))
    for p in sorted(glob.glob(D+'/x/Kalimba*/samples/*_0[123].wav')): J.append(('kalimba',p,(50,90),5))
    with ProcessPoolExecutor(4) as ex: R=[r for l in ex.map(job,J,chunksize=2) for r in l]
    names=sorted({r[0] for r in R}); d={}
    for n in names:
        q=sorted([r for r in R if r[0]==n],key=lambda r:r[1]);
        if q[-1][1]>0:
            by={}
            for r in q: by.setdefault(round(r[1]),[]).append(r)
            q=[r for k in sorted(by) for r in sorted(by[k],key=lambda r:-len(r[2]))[:2]]
        d[n+'_k']=np.array([r[1] for r in q]); print(n,len(q),' '.join('%.2f'%r[1] for r in q)[:260],'| %.1fs'%np.mean([len(r[2])/SR for r in q]))
        for i,r in enumerate(q): d['%s_%d'%(n,i)]=(r[2]*32767).astype('int16')
    np.savez(O,**d)
