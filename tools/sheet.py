import sys
from PIL import Image
o=sys.argv[1]; f=sys.argv[2:]; a=[Image.open(x).convert('RGB') for x in f]; w,h=a[0].size; c=2 if len(a)<5 else 3; r=-(-len(a)//c); s=Image.new('RGB',(w*c,h*r))
for i,im in enumerate(a): s.paste(im,((i%c)*w,(i//c)*h))
s.save(o,quality=88)
