#!/usr/bin/env python3
"""macOS trackpad curves (this Mac's settings) -> libinput custom points for the ASUS pad.
Source: Apple IOHIDFamily (parametric curves) + HIDAccelCurves / HIDScrollAccelCurves from ioreg.
Usage: curves.py          table
       curves.py points   the two libinput strings"""
import math,sys
F=65536; HZ=123.4          # Mac trackpad report rate
UNITS=31.15                # ELAN units per mm
PX=302/1600                # ASUS mm per logical px at scale 1.6
MACPX=344/1728             # Mac mm per point
def par(x,l,p,c,tl,tr):
    g=lambda x:l*x+(p*x)**2+(c*x)**3
    if x<=tl:return g(x)
    s=l+2*p*p*tl+3*c**3*tl*tl; y=g(tl)+s*(x-tl)
    if x<=tr:return y
    y0=g(tl)+s*(tr-tl); return math.sqrt(2*y0*s*(x-tr)+y0*y0)
PTR=[k/F for k in (56361,95027,15729,458752,917504)]                 # speed 2.0
SCR=[k/F for k in ((62259+58982)/2,(39322+58982)/2,0,(406323+419430)/2,786432)] # 0.3125 = midway 0.125..0.5
def ptr(v):  # cursor mm / finger mm
    x=v/25.4*67/HZ; return par(x,*PTR)*96/67*HZ/v*MACPX
def scr(v):  # content mm / finger mm (IOHIDScrollAccelerator, 1 line = 10 pt)
    dt=1000/HZ; k=2/F*dt*dt-0x3bb/F*dt+0x18041/F
    x=v/25.4*67/HZ*k; return par(x,*SCR)*96/67*HZ/k/v*MACPX
N,STEP=64,0.1646
def points(g):
    out=[0.0]
    for i in range(1,N):
        s=i*STEP; out.append(s*g(s*1000/UNITS)/PX/UNITS)
    return "%.4f "%STEP+" ".join("%.6f"%o for o in out)
if sys.argv[1:]==["points"]: print("ptr",points(ptr)); print("scr",points(scr))
else:
    print("mm/s  pointer  scroll | ASUS now ptr, scroll(1:1 app)")
    for v in (5,10,20,40,80,120,180,250,350): print("%4d %7.2f %7.2f | %5.2f %5.2f"%(v,ptr(v),scr(v),(0.26+.0026*v)*UNITS*PX,.339243*1.5*UNITS*PX))
