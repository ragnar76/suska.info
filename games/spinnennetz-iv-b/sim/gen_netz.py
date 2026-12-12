# Erzeugt die Tabellen der Netzformen (QX_ROM, QY_ROM, SH_*, TDEP) fuer
# rtl/spinnennetz_iv_b.vhd als tables.vhd; Ausgabe: Ausdehnung je Form.
import math
shapes=[]  # (name, closed, cx, cy, points P0..P16)
def circ(r,cx,cy,rf=lambda k:1.0):
    return [(cx+r*rf(k)*math.cos(math.pi/2+2*math.pi*(k-0.5)/16), cy+r*rf(k)*math.sin(math.pi/2+2*math.pi*(k-0.5)/16)) for k in range(17)]
def perim(corners, counts, start):
    # corners: polygon list in clockwise screen order starting at start point; counts: lanes per edge
    pts=[]
    for (a,b),n in zip(zip(corners,corners[1:]+corners[:1]),counts):
        for j in range(n): pts.append((a[0]+(b[0]-a[0])*j/n, a[1]+(b[1]-a[1])*j/n))
    pts.append(pts[0]); return pts
CX,CY=320,248
# 0 Kreis
shapes.append(("Kreis",1,CX,CY-24,circ(196,CX,CY)))
# 1 Quadrat: start unten Mitte, im Uhrzeigersinn (auf dem Bild: erst nach links)
s=188
shapes.append(("Quadrat",1,CX,CY-24,perim([(CX,CY+s),(CX-s,CY+s),(CX-s,CY-s),(CX+s,CY-s),(CX+s,CY+s)],[2,4,4,4,2],0)))
# 2 Rinne (offen, U)
shapes.append(("Rinne",0,320,96,[(320-280*math.cos(math.pi*k/16), 236+176*math.sin(math.pi*k/16)) for k in range(17)]))
# 3 Stern
shapes.append(("Stern",1,CX,CY-20,[(CX+(200 if k%2==0 else 112)*math.cos(math.pi/2+2*math.pi*k/16), CY+(200 if k%2==0 else 112)*math.sin(math.pi/2+2*math.pi*k/16)) for k in range(17)]))
# 4 Dreieck (Spitze oben)
shapes.append(("Dreieck",1,CX,CY+10,perim([(CX,CY+190),(CX-232,CY+190),(CX,CY-205),(CX+232,CY+190)],[3,5,5,3],0)))
# 5 Ebene (offen, flach)
shapes.append(("Ebene",0,320,90,[(40+35*k,410) for k in range(17)]))
# 6 Blume
shapes.append(("Blume",1,CX,CY-24,circ(196,CX,CY,lambda k:0.80+0.20*math.cos(4*2*math.pi*(k-0.5)/16+math.pi*0))))
# 7 Zacken (offen, Zickzack)
shapes.append(("Zacken",0,320,90,[(40+35*k, 410-16*abs((k%8)-4)) for k in range(17)]))

def T(d): return round(43+213*(d/63)**1.6)
TD=[T(d) for d in range(72)]
out=[]
qx=[];qy=[];info=[]
for name,cl,cx,cy,P in shapes:
    if cl: P[16]=P[0]
    for q in range(65):
        k,j=divmod(q,4)
        if k==16: x,y=P[16]
        else:
            x=P[k][0]+(P[k+1][0]-P[k][0])*j/4; y=P[k][1]+(P[k+1][1]-P[k][1])*j/4
        qx.append(round(x-cx)); qy.append(round(y-cy))
    mids=[((P[l][1]+P[l+1][1])/2) for l in range(16)]
    start=max(range(16),key=lambda l:(round(mids[l]),-abs(l-7.5)))
    # extent check with scale 1.13
    xs=[cx+(p[0]-cx)*TD[69]/256 for p in P]; ys=[cy+(p[1]-cy)*TD[69]/256 for p in P]
    info.append((name,cl,cx,cy,start,min(xs),max(xs),min(ys),max(ys), min(p[1] for p in P),max(p[1] for p in P)))
for i in info: print(i)
def arr(name,vals,typ,per=16):
    s=f"    constant {name} : {typ} := (\n"
    rows=[", ".join(str(v) for v in vals[i:i+per]) for i in range(0,len(vals),per)]
    return s+",\n".join("        "+r for r in rows)+");\n"
txt="-- erzeugt von gen.py: Netzformen, Viertelpunkte relativ zum Fluchtpunkt\n"
txt+=arr("QX_ROM",qx,"qrom_t")+arr("QY_ROM",qy,"qrom_t")
txt+=f"    constant SH_CX : sh_int_t := ({', '.join(str(i[2]) for i in info)});\n"
txt+=f"    constant SH_CY : sh_int_t := ({', '.join(str(i[3]) for i in info)});\n"
txt+=f"    constant SH_START : sh_int_t := ({', '.join(str(i[4]) for i in info)});\n"
txt+=f"    constant SH_CLOSED : std_logic_vector(0 to 7) := \"{''.join(str(i[1]) for i in info)}\";\n"
txt+=arr("TDEP",TD,"tdep_t",18)
open("tables.vhd","w").write(txt)
print(TD)
