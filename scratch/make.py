# Made-up card, drawn; never a real one.
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import random, sys
F='/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'
f=lambda s,b=True: ImageFont.truetype(F%('-Bold' if b else ''),s)
S=1600,1009
def base():
    im=Image.new('RGB',S,(250,248,240)); return im,ImageDraw.Draw(im)
def bars(d,x,y,w,h,seed=4):
    random.seed(seed); c=x
    while c<x+w:
        a=random.choice([4,4,8,12]); d.rectangle((c,y,c+a-1,y+h),fill='black'); c+=a+random.choice([4,4,8,12])
im,d=base()
d.rectangle((0,0,1600,230),fill=(20,70,60)); d.ellipse((60,45,200,185),fill=(230,190,80))
d.text((240,60),'SPRINGFIELD UNIVERSITY',font=f(70),fill='white'); d.text((240,145),'Student card · sample',font=f(46,False),fill=(220,235,230))
d.rounded_rectangle((70,300,470,800),24,fill=(205,215,210)); d.ellipse((180,380,360,560),fill=(120,140,135)); d.pieslice((110,590,430,1000),180,360,fill=(120,140,135)); d.rectangle((60,800,480,1009),fill=(250,248,240))
for i,(a,b) in enumerate([('Name','Tariro Moyo'),('Student number','88123456'),('Valid through','05/2027')]):
    d.text((540,300+i*170),a,font=f(40,False),fill=(90,90,90)); d.text((540,345+i*170),b,font=f(76),fill=(25,25,25))
d.rectangle((0,900,1600,1009),fill=(230,190,80)); d.text((70,925),'SAMPLE, NOT A REAL CARD',font=f(44),fill=(60,45,10))
front=im
im,d=base()
d.rectangle((0,90,1600,300),fill=(30,30,30)); 
import zxingcpp
bc=zxingcpp.write_barcode(zxingcpp.BarcodeFormat.Code128,'SPU88123456',width=1100,height=260,quiet_zone=0) if len(sys.argv)<9 else None
import numpy as np
b=Image.fromarray(np.array(bc)).convert('RGB'); b=b.resize((1100,220),Image.NEAREST)
d.rectangle((210,380,1390,690),fill='white'); im.paste(b,(250,400)); d.text((640,630),'SPU88123456',font=f(44,False),fill='black')
d.text((210,740),'If found, please return to the front desk,',font=f(44,False),fill=(40,40,40)); d.text((210,800),'Springfield University (made-up sample).',font=f(44,False),fill=(40,40,40))
back=im
def table(card,angle,out,bg):
    m=Image.new('L',S,0); ImageDraw.Draw(m).rounded_rectangle((0,0,1599,1008),59,fill=255)
    t=Image.new('RGB',(2400,3000),bg); random.seed(1); d=ImageDraw.Draw(t)
    for y in range(0,3000,14): d.line((0,y,2400,y+random.randint(-20,20)),fill=tuple(c+random.randint(-7,7) for c in bg),width=9)
    t=t.filter(ImageFilter.GaussianBlur(3))
    c=card.copy(); c.putalpha(m); c=c.rotate(angle,expand=True,resample=Image.BICUBIC)
    # a little perspective
    w,h=c.size; c=c.transform((w,h),Image.QUAD,(0,0,-60,h,w+60,h,w,0),Image.BICUBIC)
    p=((2400-w)//2,(3000-h)//2); t.paste((60,45,35),(p[0]+18,p[1]+24),c.getchannel('A').filter(ImageFilter.GaussianBlur(14)).point(lambda v:v//2)); t.paste(c,p,c); t.save(out,quality=88)
front.save('scratch/front.png'); back.save('scratch/back.png')
table(front,6,'scratch/table-front.jpg',(150,110,80)); table(back,-4,'scratch/table-back.jpg',(150,110,80))
