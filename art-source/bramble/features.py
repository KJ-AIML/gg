"""Eyelids, iris, muzzle, ears, hoof walls and coronets for the chestnut pony."""
import numpy as np
from mesh import color, unit
from sculpt import HEAD, profile, smooth, lerp_color


def face_side(y,z):
    _,center,width,height = profile(np.asarray(z),HEAD)
    side = width*np.sqrt(np.maximum(0,1-((y-center)/height)**2))
    side += .015*np.exp(-((z-.992)/.09)**2-((y-1.59)/.068)**2)
    b = 1-((z-1.032)/.081)**2-((y-1.723)/.046)**2
    brow = np.where(b>0,.162+.040*np.sqrt(np.maximum(b,0)),0)
    return np.maximum(side,brow)+np.maximum(.017-abs(side-brow),0)**2/(4*.017)


def orient(v,t,normal):
    v = np.asarray(v)
    t = np.asarray(t,int)
    n = np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
    backwards = np.sum(n*normal,axis=1)<0
    t[backwards] = t[backwards][:,::-1]
    return t


def eye(p,s):
    cy,cz = 1.704,1.028
    suffix = "L" if s==1 else "R"
    def position(dz,dy):
        z = cz+dz
        y = cy+dy-.13*dz
        dome = np.exp(-((dz/.049)**2+(dy/.027)**2)*.88)
        return np.stack((s*(face_side(y,z)+.002+.011*dome),y,z),axis=-1)
    def disk(name,mat,func,paint=None):
        nrad,ns = 9,48
        vs,cs,tri = [],[],[]
        for i in range(nrad+1):
            r = max(.00001,i/nrad)
            for j in range(ns):
                a = 2*np.pi*j/ns
                pt = func(r,a)
                vs.append(pt)
                if paint: cs.append(paint(r,a))
                if i:
                    k = (j+1)%ns; lo=(i-1)*ns; hi=i*ns
                    tri.extend(((lo+j,lo+k,hi+k),(lo+j,hi+k,hi+j)))
        p.part(name,mat,vs,orient(vs,tri,[s,0,0]),"Head",cs if paint else None)
    def eyeball(r,a):
        return position(r*.068*np.cos(a),r*.030*np.sin(a)*(1-.32*np.cos(a)**2))
    def iris(r,a):
        v = position(.007+r*.029*np.cos(a),r*.022*np.sin(a))
        v[0] += s*.0014
        return v
    def pupil(r,a):
        v=position(.006+r*.022*np.cos(a),.0005+r*.008*np.sin(a)*(1-.24*np.cos(a)**2))
        v[0]+=s*.0026
        return v
    def pigment(r,a):
        mix = (.5+.24*np.sin(29*a+1.8*r)+.20*np.sin(45*a-r))*max(0,1-(r-.62)**2*5)
        rgb = color("663B1E") + (color("BA8751")-color("663B1E"))*mix
        return rgb*(.40+.60*(1-smooth(.78,1.,r)))
    disk("Eye globe "+suffix,"Eye glass",eyeball)
    disk("Iris "+suffix,"Iris pigment",iris,pigment)
    disk("Horizontal pupil "+suffix,"Pupil",pupil)
    for dz,dy,r in ((.013,.012,.0067),(-.021,.004,.0028)):
        v=position(dz,dy)
        v[0] += s*.0034
        p.ellipsoid("Corneal window reflection","Catchlight",v,(.0017,r*.72,r),"Head",12,6)
    for top in (True,False):
        a = np.linspace(0,np.pi,33)
        dz = .068*np.cos(a)
        dy = (.030 if top else -.026)*np.sin(a)*(1-.32*np.cos(a)**2)
        path = position(dz,dy)
        bone = "Lid"+suffix if top else "Head"
        p.tube("Lid waterline","Seal brown",path,.0015+.0026*np.sin(a),bone,sides=7)
        if top:
            pts,cols,tris=[],[],[]
            for i in range(5):
                f=i/4
                y=path[:,1]+np.sin(a)**.60*.030*f
                z=path[:,2]-.005*np.sin(a)*f
                # Outward bow sits ahead of the cornea during the blink.
                xx=(1-f)*(np.abs(path[:,0])+.0015*np.sin(a))+f*(face_side(y,z)+.0008)
                for j in range(len(a)):
                    pts.append((s*xx[j],y[j],z[j]))
                    cols.append(color("744B35")*(1-f)+color("B87851")*f)
                    if i and j:
                        u=i*len(a)+j; tris.extend(((u,u-1,u-1-len(a)),(u,u-1-len(a),u-len(a))))
            p.part("Mobile upper eyelid "+suffix,"Facial skin",pts,orient(pts,tris,[s,0,0]),bone,cols)
            for j in (6,9,13,17,20,23):
                q=path[j]
                tip=q+np.array([s*.011,.008+(j%3)*.002,-.005])
                p.tube("Soft lash","Seal brown",[q,(q+tip)*.5+[0,.002,0],tip],[.0014,.001,.00035],bone,5)
        else:
            p.tube("Lower lid rim","Seal brown",path+[s*.0001,-.002,0],.0007+.0009*np.sin(a),"Head",7)


def muzzle(p,s):
    # Pointed forward commissure and a generous rounded rear nostril wing.
    a = np.linspace(0,2*np.pi,50,endpoint=False)
    z = 1.426 + .041*np.cos(a)
    y = 1.420 + .018*np.sin(a)*(1-.28*np.cos(a))+.012*np.cos(a)
    v,t,cols=[],[],[]
    ns=len(a)
    for i,rad in enumerate((.001,.32,.68,.88,1.)):
        zz=1.426+(z-1.426)*rad; yy=1.420+(y-1.420)*rad
        xx=face_side(yy,zz)-.0065+.004*np.power(rad,2)
        for j in range(ns):
            v.append((s*xx[j],yy[j],zz[j]))
            cols.append(color("372925")*(1-rad**3)+color("715349")*(rad**3))
            if i:
                k=(j+1)%ns; lo=(i-1)*ns; hi=i*ns
                t.extend(((lo+j,lo+k,hi+k),(lo+j,hi+k,hi+j)))
    p.part("Recessed nostril","Facial skin",v,orient(v,t,[s,0,.2]),"Head",cols)
    path = np.stack((s*(face_side(y,z)+.0009),y,z),axis=1)
    ids=np.arange(4,28)
    p.tube("Nostril wing","Muzzle umber",path[ids],.00045+.0026*np.sin(np.linspace(0,np.pi,len(ids))),"Head",8)
    zz=np.linspace(1.272,1.479,24)
    yy=1.347+.021*np.exp(-((zz-1.273)/.031)**2) + .006*np.sin(np.linspace(0,np.pi,24))
    xx=face_side(yy,zz)+.0027
    path=np.stack((s*xx,yy,zz),axis=1)
    p.tube("Lip commissure","Lip seam",path,.0008+.0018*np.sin(np.linspace(0,np.pi,24)),"Head",7)
    rng=np.random.default_rng(735+(s==1))
    for i in range(13):
        zz=rng.uniform(1.324,1.46); yy=rng.uniform(1.352,1.398)
        xx=face_side(yy,zz)+.0014
        src=np.array((s*xx,yy,zz))
        p.ellipsoid("Whisker follicle","Muzzle umber",src,(.0009,.0018,.0022),"Head",7,4)
        if i < 5:
            off=np.array((s*rng.uniform(.025,.044),rng.uniform(-.040,-.012),rng.uniform(-.012,.024)))
            p.tube("Velvet muzzle whisker","Whisker",[src,src+off*.47+[0,.003,0],src+off],
                   [.00075,.0006,.0002],"Head",5)


def ears(p,s):
    suffix="L" if s==1 else "R"
    vals=[(0,.038,.039),(.13,.054,.049),(.31,.061,.057),(.49,.058,.050),
          (.65,.050,.037),(.81,.035,.025),(.93,.017,.012),(1.,.003,.003)]
    u=np.linspace(0,1,26); w,d=profile(u,vals)
    cy=1.818+.284*u
    cx=.100+.076*u + .005*np.sin(u*np.pi)
    cz=.882+.056*u + .016*np.sin(np.pi*u) + (.010*u if s==-1 else 0)
    n=36
    v,cs,t=[],[],[]
    front=unit(np.array([s*.35,0,.937]))
    across=unit(np.array([s*.937,0,-.35]))
    for i,f in enumerate(u):
        for k in range(n):
            a=2*np.pi*k/n
            # A cupped front with a warm inner face and a turned hair-lined rim.
            lateral=np.cos(a)
            depth=np.sin(a)
            if depth>0:
                cup = .032*depth**2*np.sin(np.pi*f)**.75
            else:
                cup=0
            point=np.array([s*cx[i],cy[i],cz[i]])+across*(w[i]*lateral)+front*(d[i]*depth-cup)
            v.append(point)
            c=color("A55F39")*.94+color("D28858")*.06
            if depth>0:
                inside=smooth(.25,.77,depth)*smooth(.08,.25,f)*(1-smooth(.80,1,f))
                c=c*(1-inside)+color("795145")*inside
                rim=np.exp(-((depth-.42)/.17)**2)*np.sin(np.pi*f)**.40
                c=c*(1-rim*.66)+color("DBAC79")*rim*.66
            c=c*(1-.50*smooth(.79,1.,f))+color("6B4531")*.50*smooth(.79,1.,f)
            cs.append(c)
            if i:
                j=(k+1)%n; a0=(i-1)*n; a1=i*n
                t.extend(((a0+k,a0+j,a1+j),(a0+k,a1+j,a1+k)))
    t=np.asarray(t)
    if s==1: t=t[:,::-1]
    p.part("Cupped ear "+suffix,"Facial skin",v,t,"Ear"+suffix,cs)
    for k in range(5):
        f=.17+k*.065
        i=int(f*25)
        pt=np.array((s*cx[i],cy[i],cz[i]))+front*(d[i]-.020)+across*(-.023+k*.012)
        p.tube("Ear down","Ear down",[pt,pt+front*.005+[0,.020,0],pt+front*.007+[0,.039,0]],
               [.001,.0012,.0002],"Ear"+suffix,5)


def hoof(p,s,fore):
    bone=("L" if s==1 else "R")+("F" if fore else "H")+"Pastern"
    cx=s*(.246 if fore else .251); cz=.551 if fore else -.592
    ylevels=[.007,.013,.035,.083,.119,.141,.151]
    widths=[.077,.086,.088,.083,.074,.067,.061]
    depths=[.111,.111,.110,.092,.078,.068,.062]
    center_shift=[.012,.009,.006,-.006,-.017,-.024,-.027]
    n=54
    v,cs,t=[],[],[]
    light_hoof=(s>0 and fore) or (s<0 and not fore)
    for i,y in enumerate(ylevels):
        for j in range(n):
            a=j*2*np.pi/n
            front=np.cos(a); lateral=np.sin(a)
            x=cx+widths[i]*lateral*(.95+.10*front)
            z=cz+center_shift[i]+depths[i]*front
            heel=1-smooth(-.83,-.26,front)
            h=y-.023*(y/.151)*heel
            v.append((x,h,z))
            base=color("927C61" if light_hoof else "4F4843")
            stripe=.047*np.sin(24*a+3*y)+.026*np.sin(9*a+.58)
            cs.append(np.clip(base*(.88+.13*y/.151+stripe),0,1))
            if i:
                k=(j+1)%n; lo=(i-1)*n; hi=i*n
                t.extend(((lo+j,lo+k,hi+k),(lo+j,hi+k,hi+j)))
    # This ring runs clockwise around +Y when viewed from above.
    t=np.array(t)[:,::-1]
    # Explicitly orient against the horizontal exterior.
    v=np.array(v)
    dirs=v[t].mean(1)-np.array([cx,.065,cz])
    dirs[:,1]=0
    t=orient(v,t,dirs)
    captris=[(0,j+1,j) for j in range(1,n-1)]
    captris=orient(v,captris,[0,-1,0])
    p.part("Shaped hoof wall "+bone,"Hoof horn",v,np.vstack((t,captris)),bone,cs)
    rng=np.random.default_rng(165+2*s+int(fore))
    for j in range(15):
        a=rng.uniform(.50*np.pi,1.50*np.pi)
        rear=(1-np.cos(a))*.5
        root=np.array((cx+.066*np.sin(a),.151+.017*rng.random(),cz-.025+.068*np.cos(a)))
        tip=root+np.array((.009*np.sin(a),-.009-rng.uniform(.007,.028)*rear,.012*np.cos(a)))
        p.tube("Coronet hair","Coronet hair", [root,.5*(root+tip)+[0,0,.002],tip],
               [.0016,.0012,.00018],bone,5)


def build(p):
    for name,h,r in (("Eye glass","352B22",.23),("Pupil","181916",.15),("Iris pigment","FFFFFF",.22),
                     ("Catchlight","FFF4DB",.24),("Facial skin","FFFFFF",.72),("Seal brown","442F24",.61),
                     ("Muzzle umber","624E47",.82),("Lip seam","483735",.88),("Whisker","927F70",.82),
                     ("Ear down","AF916E",.82),("Hoof horn","FFFFFF",.67),
                     ("Coronet hair","AD987D",.88)):
        p.material(name,h,r)
    for s in (-1,1):
        eye(p,s); muzzle(p,s); ears(p,s)
        hoof(p,s,True); hoof(p,s,False)
