import sys; from PIL import Image
# tile.py out.jpg cols w img...
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); f=sys.argv[4:]; h=w*9//16; I=Image.new('RGB',(c*w,h*((len(f)+c-1)//c)))
for i,p in enumerate(f): I.paste(Image.open(p).convert('RGB').resize((w,h)),((i%c)*w,(i//c)*h))
I.save(o,quality=88)
