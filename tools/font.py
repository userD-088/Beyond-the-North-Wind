#!/usr/bin/env python3
# usage: font.py metamorphous.woff2 nordwind-titel.woff2   (needs fonttools and brotli)
# Metamorphous has a "u" that reads like a "v" ("Fever" for "Feuer"). This turns its "n" round and uses that instead.
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
src,dst=sys.argv[1:3]
f=TTFont(src); gs=f.getGlyphSet(); cm=f.getBestCmap()
n,u=cm[ord('n')],cm[ord('u')]
glyf=f['glyf']; adv,lsb=f['hmtx'][n]
g=glyf[n]; print('n box',g.xMin,g.yMin,g.xMax,g.yMax,'u box',glyf[u].xMin,glyf[u].yMin,glyf[u].xMax,glyf[u].yMax,'adv',adv,f['hmtx'][u], 'x-height', getattr(f['OS/2'],'sxHeight',None))
rec=DecomposingRecordingPen(gs); gs[n].draw(rec)
pen=TTGlyphPen(None); rec.replay(TransformPen(pen,(-1,0,0,-1,g.xMin+g.xMax,f['OS/2'].sxHeight)))     # the feet of the n become the top of the u
new=pen.glyph(); glyf[u]=new; new.recalcBounds(glyf); f['hmtx'][u]=(adv,new.xMin)
# the same for the umlaut: new body, old dots
ue=cm[0xfc]; old=glyf[ue]; coords,ends,_=old.getCoordinates(glyf); parts=[]; a=0
for e in ends: parts.append((a,e)); a=e+1
rec2=DecomposingRecordingPen(gs); rec2=[]
from fontTools.pens.recordingPen import RecordingPen
r=RecordingPen(); gs[ue].draw(r); contours=[]; cur=[]
for op in r.value:
    cur.append(op)
    if op[0] in ('closePath','endPath'): contours.append(cur); cur=[]
dots=[c for c in contours if min(p[1] for o in c for p in o[1] if p)>1250]
assert len(dots)==2, len(dots)
xs=[p[0] for c in dots for o in c for p in o[1]]; shift=(new.xMin+new.xMax)/2-(min(xs)+max(xs))/2
pen=TTGlyphPen(None); rec.replay(TransformPen(pen,(-1,0,0,-1,g.xMin+g.xMax,f['OS/2'].sxHeight)))
t=TransformPen(pen,(1,0,0,1,shift,0))
for c in dots:
    for op,args in c: getattr(t,op)(*args)
glyf[ue]=pen.glyph(); glyf[ue].recalcBounds(glyf); f['hmtx'][ue]=(adv,glyf[ue].xMin)
for c in glyf.keys():
    if glyf[c].isComposite() and glyf[c].components[0].glyphName==u: f['hmtx'][c]=(adv,f['hmtx'][c][1]); glyf[c].recalcBounds(glyf)
for r in f['name'].names:
    if r.nameID in (1,3,4,6,16,18): r.string='NordwindTitel' if r.nameID==6 else 'Nordwind Titel'
f.flavor='woff2'; f.save(dst)
