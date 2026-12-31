#!/usr/bin/env python3
"""Draws the elk that stands in the sky: an outline by hand, soft as a cloud. Needs Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
K=2
def smooth(p,n=14,closed=True):
    out=[]; m=len(p)
    for i in range(m if closed else m-1):
        a,b,c,d=p[(i-1)%m],p[i],p[(i+1)%m],p[(i+2)%m]
        for j in range(n):
            t=j/n; q=[]
            for k in (0,1):
                q.append(0.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(3*b[k]-a[k]-3*c[k]+d[k])*t**3))
            out.append((q[0]*K,q[1]*K))
    return out
im=Image.new('L',(1000*K,1000*K),0); d=ImageDraw.Draw(im)
body=[(918,382),(906,408),(872,412),(828,392),(786,392),(776,412),(764,462),(752,416),(722,440),(700,520),(682,590),(640,628),(560,632),(470,618),(392,600),(330,612),(250,600),(205,560),(184,500),(190,446),(222,408),(290,392),(380,390),(468,372),(545,326),(604,310),(660,322),(716,316),(752,288),(790,264),(828,276),(868,316),(900,346)]
d.polygon(smooth(body),fill=255)
legs=[[(612,560),(618,660),(630,745),(633,850),(626,905),(668,905),(660,850),(664,745),(676,660),(690,560)],
      [(664,540),(690,650),(700,740),(716,845),(716,890),(756,888),(738,842),(726,735),(720,640),(705,540)],
      [(196,500),(204,620),(236,690),(228,745),(250,850),(248,905),(294,905),(278,850),(266,748),(290,690),(330,620),(360,560)],
      [(270,540),(300,640),(332,700),(322,748),(338,848),(336,893),(376,893),(362,846),(354,745),(372,690),(388,590)]]
for l in legs: d.polygon(smooth(l),fill=255)
d.polygon(smooth([(772,268),(742,232),(756,222),(796,250)]),fill=255)                                   # ear
near=[(806,268),(776,226),(712,204),(622,168),(676,168),(630,118),(698,140),(668,70),(730,118),(722,44),(764,104),(782,40),(800,112),(836,78),(822,160),(826,214),(818,262)]
far=[(812,264),(836,220),(884,204),(966,182),(922,170),(984,130),(918,140),(956,76),(894,122),(902,52),(864,116),(846,160),(832,214)]
for a in (near,far): d.polygon([(x*K,y*K) for x,y in a],fill=255)
for a in (near,far): d.line([(x*K,y*K) for x,y in a+a[:1]],fill=255,width=9*K,joint='curve')
im=im.resize((512,512),Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.6))
im.resize((256,256),Image.LANCZOS).save(Path(__file__).resolve().parent.parent / 'assets' / 'elk.png')
im.save('/tmp/claude-0/s/895390803767/scratchpad/elk2.png')
