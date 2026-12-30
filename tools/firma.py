# firma.py Clase met1 met2…  (nombre simple o ruta)
import struct,zipfile,sys
z=zipfile.ZipFile('/mnt/steam/SteamLibrary/steamapps/common/ProjectZomboid/projectzomboid.jar'); N=set(z.namelist())
def clase(c):
    d=z.read(c+'.class'); p=8
    def u(n):
        nonlocal p
        v=int.from_bytes(d[p:p+n],'big'); p+=n; return v
    n=u(2); cp=[None]*n; i=1
    while i<n:
        t=u(1)
        if t==1:
            l=u(2); cp[i]=d[p:p+l].decode('utf8','replace'); p+=l
        elif t in(3,4,9,10,11,12,17,18): p+=4
        elif t in(5,6): p+=8; i+=1
        elif t==7: cp[i]=('c',u(2))
        elif t in(8,16,19,20): p+=2
        elif t==15: p+=3
        i+=1
    u(4); s=u(2); sup=cp[cp[s][1]] if s else None
    ifs=[cp[cp[u(2)][1]] for _ in range(u(2))]; out=[]
    for k in range(2):
        for _ in range(u(2)):
            a,nm,ds=u(2),cp[u(2)],cp[u(2)]
            for _ in range(u(2)):
                u(2); l=u(4); p+=l
            if k and a&1: out.append((nm,ds))
    return out,[sup]+ifs
def ruta(c):
    if c+'.class' in N: return c
    r=[x[:-6] for x in N if x.endswith('/'+c+'.class') or x.endswith('$'+c+'.class')]
    return r[0] if r else None
r=ruta(sys.argv[1]); 
if not r: sys.exit('no existe la clase '+sys.argv[1])
pend,falta=[r],set(sys.argv[2:])
while pend:
    c=pend.pop(0)
    if not c or c+'.class' not in N: continue
    m,s=clase(c); pend+=s
    for a,b in m:
        if a in sys.argv[2:]: print(c.split('/')[-1],a,b); falta.discard(a)
for x in falta: print('FALTA',sys.argv[1],x)
