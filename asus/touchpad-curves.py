#!/usr/bin/env python3
"""ASUS touchpad curves so that it feels like the MacBook (tracking speed 2.0, scroll speed 0.3125).
Pointer: Apple's parametric curve (IOHIDFamily), checked on the Mac 2026-12-27 (within 10 %, 0.8 at 20 mm/s),
         scaled by the screen widths so one swipe crosses the same share of the screen.
Scroll:  measured on the Mac (28 strokes, raw fingers vs scroll events); Apple's published curve is ~40 % too fast there.
Usage: touchpad-curves.py          table
       touchpad-curves.py points   the two libinput strings for M.default in hypr/custom/touchpad.lua
POINTER and SCROLL below are plain speed factors: lower = slower."""
import math,sys
POINTER=302/344            # screen width ASUS / Mac
SCROLL=0.95                # text on the ASUS is 5 % smaller: same number of lines per swipe
SHIFT=1.7                  # pointer only: the user wants the Mac's speed-up at 1.7x the finger speed
UNITS=31.15                # ELAN units per mm
PX=302/1600                # ASUS mm per logical px at scale 1.6
F=65536; HZ=123.4; MACPX=344/1728
def par(x,l,p,c,tl,tr):
    g=lambda x:l*x+(p*x)**2+(c*x)**3
    if x<=tl:return g(x)
    s=l+2*p*p*tl+3*c**3*tl*tl; y=g(tl)+s*(x-tl)
    if x<=tr:return y
    y0=g(tl)+s*(tr-tl); return math.sqrt(2*y0*s*(x-tr)+y0*y0)
PTR=[k/F for k in (56361,95027,15729,458752,917504)]
def ptr(v):                # cursor mm per finger mm at finger speed v mm/s
    v/=SHIFT; x=v/25.4*67/HZ; return POINTER*par(x,*PTR)*96/67*HZ/v*MACPX
SCR=[(10,2.60),(20,1.78),(40,1.28),(80,1.20),(140,1.43),(220,1.87),(320,2.48),(450,3.19)]
def scr(v):                # content mm per finger mm
    v=max(SCR[0][0],min(SCR[-1][0],v))
    for (a,ga),(b,gb) in zip(SCR,SCR[1:]):
        if v<=b: return SCROLL*(ga+math.log(v/a)/math.log(b/a)*(gb-ga))
N,STEP=64,0.1646
def points(g,k=1):
    out=[0.0]
    for i in range(1,N):
        s=i*STEP*k; out.append(s*g(s*1000/UNITS)/PX/UNITS)
    return "%.4f "%(STEP*k)+" ".join("%.6f"%o for o in out)
if __name__=="__main__":
    if sys.argv[1:]==["points"]: print("ptr",points(ptr,SHIFT)); print("scr",points(scr))
    else:
        print("mm/s  pointer  scroll")
        for v in (5,10,20,40,80,120,180,250,330): print("%4d %7.2f %7.2f"%(v,ptr(v),scr(v)))
