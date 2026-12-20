import numpy as np
from PIL import Image, ImageDraw
S=2; N=1024*S
lime=(0xD2,0xF2,0x5A)
# background radial glow
y,x=np.mgrid[0:N,0:N].astype(np.float32)
cx,cy=N*0.5,N*0.42
d=np.sqrt((x-cx)**2+(y-cy)**2)/(N*0.75)
t=np.clip(1-d,0,1)**1.6
c0=np.array([0x07,0x0A,0x09],np.float32); c1=np.array([0x16,0x3D,0x2C],np.float32)
bg=(c0[None,None,:]*(1-t[...,None])+c1[None,None,:]*t[...,None]).astype(np.uint8)
img=Image.fromarray(bg,'RGB')
dr=ImageDraw.Draw(img)
C=N//2; OY=0; R=350*S; W=64*S
box=[C-R,C+OY-R,C+R,C+OY+R]
# open ring: gap at the bottom
dr.ellipse(box,outline=(0x1F,0x2B,0x26),width=W)
a0,a1=-90,200   # progress ring: starts at 12 o'clock, runs clockwise
dr.arc(box,a0,a1,fill=lime,width=W)
import math
for a in (a0,a1):
    r=R-W/2
    px=C+r*math.cos(math.radians(a)); py=C+OY+r*math.sin(math.radians(a))
    dr.ellipse([px-W/2,py-W/2,px+W/2,py+W/2],fill=lime)
# dumbbell
K=1.75
def rr(x0,y0,x1,y1,rad): dr.rounded_rectangle([C+x0*K*S,C+OY+y0*K*S,C+x1*K*S,C+OY+y1*K*S],radius=rad*K*S,fill=lime)
rr(-90,-14,90,14,10)          # bar
rr(-96,-72,-52,72,18); rr(52,-72,96,72,18)       # inner plates
rr(-128,-48,-102,48,13); rr(102,-48,128,48,13)   # outer plates
img=img.resize((1024,1024),Image.LANCZOS)
img.save('icon1024.png')  # run: python3 docs/make_icon.py (needs pillow, numpy)
