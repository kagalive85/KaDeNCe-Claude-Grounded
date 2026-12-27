"""Relax ':=' to '=' where Godot cannot infer a type. Repeats until nothing changes."""
import re,subprocess,sys
for k in range(6):
    subprocess.run(['tools/check.sh','.','0'],capture_output=True); n=0
    E=open('/tmp/kdn_err.txt').read().split('\n')
    if any('ui_kit' in e or 'pane.gd' in e for e in E) and k==0: E=[e for e in E if 'ui_kit' in e or 'pane.gd' in e or 'ui_word' in e or 'ui_text' in e] 
    for e in E:
        m=re.match(r'Cannot infer the type of "(\w+)" (?:variable|constant|parameter).*@ (\w+\.gd):(\d+)',e)
        if not m: continue
        v,f,l=m.groups(); p='game/scripts/'+f; L=open(p).read().split('\n'); i=int(l)-1; t=re.sub(r'\bvar %s :='%v,'var %s ='%v,L[i],count=1) if L[i].count('var %s :='%v)==1 else re.sub(r'\bvar %s :='%v,'var %s ='%v,L[i])
        if t!=L[i]: L[i]=t; open(p,'w').write('\n'.join(L)); n+=1
    print('pass',k,'changed',n); 
    if n==0 and k>0: break
