"""Layered flaxen locks with lengthwise ridges, root shadow and two-joint tail weighting."""
import numpy as np
from mesh import color,unit
from sculpt import TORSO,NECK,HEAD,profile,smooth


def catmull_knots(data,t):
    data=np.asarray(data,float)
    return np.column_stack(profile(t,[(i/(len(data)-1),*row) for i,row in enumerate(data)]))


def coat_side(y,z):
    candidates=[]
    for q,c,rows in ((z,y,TORSO),(y,z,NECK),(z,y,HEAD)):
        _,height,w,d=profile(q,rows)
        candidates.append(np.where((q>rows[0][0])&(q<rows[-1][0]),
             w*np.sqrt(np.maximum(0,1-((c-height)/d)**2)),0))
    return np.maximum.reduce(candidates)


def neck_weights(points):
    result=[]
    for _,y,z in points:
        base=.68*(1-smooth(1.20,1.49,y))*(1-smooth(.36,.67,z))
        head=.78*smooth(1.64,1.88,y)*smooth(.70,.95,z)
        result.append({"Body":base,"Head":head,"Neck":max(0,1-base-head)})
    return result


def lock(p,name,path,width,height,side_axis,shade,rng,weights="Neck",sides=16):
    path=np.asarray(path)
    count=len(path)
    t=np.linspace(0,1,count)
    tangent=unit(np.gradient(path,axis=0))
    axes=np.array(side_axis,ndmin=2,dtype=float)
    axes=np.broadcast_to(axes,path.shape)
    a=unit(axes - np.sum(axes*tangent,axis=1)[:,None]*tangent)
    b=unit(np.cross(tangent,a))
    j=np.linspace(0,2*np.pi,sides,endpoint=False)
    phase=rng.uniform(0,2*np.pi)
    phi=j[None,:]+.25*np.sin(t[:,None]*4.7+phase)
    grooves = 1+.040*np.cos(5*phi+t[:,None]*1.3)+.017*np.sin(9*phi-t[:,None]*1.8)
    width=np.asarray(width).reshape(-1,1)
    height=np.asarray(height).reshape(-1,1)
    verts=path[:,None,:] + width[:,:,None]*(np.cos(j)*grooves)[:,:,None]*a[:,None,:] + height[:,:,None]*(np.sin(j)*grooves)[:,:,None]*b[:,None,:]
    rad = width[:,:,None]*np.cos(j)[None,:,None]*a[:,None,:]+height[:,:,None]*np.sin(j)[None,:,None]*b[:,None,:]
    # Continuous taper and fine colour banding create broad locks with soft edges.
    base=color(shade)
    dark=base*np.array([.75,.73,.70])
    light=np.minimum(base*.97+[.061,.064,.061],1)
    tint=np.clip(.26+.46*(1-np.exp(-t/.20))+.066*np.sin(t*9+phase),0,1)[:,None]
    highlight = .09*np.sin(5*phi+.6*t[:,None])+.083*np.sin(9*phi-t[:,None])+ .07*np.cos(j+phase)
    fac=np.clip(tint+highlight,0,1)
    cols=dark+(light-dark)*fac[:,:,None]
    i,k=np.meshgrid(np.arange(count-1),np.arange(sides),indexing="ij")
    lo=i*sides+k; nx=i*sides+(k+1)%sides; hi=lo+sides
    tri=np.concatenate((np.stack((lo,nx,nx+sides),axis=-1).reshape(-1,3),
                        np.stack((lo,nx+sides,hi),axis=-1).reshape(-1,3)))
    # Normals include shallow furrow slopes and keep each pointed tip smoothly lit.
    normals=unit(np.cross(np.roll(verts,-1,axis=1)-np.roll(verts,1,axis=1),np.gradient(verts,axis=0)))
    if isinstance(weights,str):
        bones=weights
    else:
        bones=[mapping for mapping in weights for _ in range(sides)]
    uv=np.stack(np.broadcast_arrays(t[:,None]*2.4,j[None,:]/(2*np.pi)),axis=-1)
    p.part(name,"Flaxen hair",verts.reshape(-1,3),tri,bones,cols.reshape(-1,3),uv.reshape(-1,2),normals.reshape(-1,3))


class NeckSurface:
    """A dense cross-section table keeps every strand lying against the real sculpt."""
    def __init__(self):
        from sculpt import field
        self.zz = np.linspace(-.40,1.23,340)
        self.yy = np.linspace(.91,1.965,235)
        z,y = np.meshgrid(self.zz,self.yy)
        inside = field(0,y,z)<0
        lo,hi = np.zeros_like(y), np.full_like(y,.48)
        for _ in range(12):
            x = (lo+hi)*.5
            within = field(x,y,z)<0
            lo,hi = np.where(within,x,lo),np.where(within,hi,x)
        self.data = np.where(inside,(lo+hi)*.5,0)
        y0,y1 = np.full_like(self.zz,1.29),np.full_like(self.zz,1.95)
        for _ in range(17):
            ym=(y0+y1)*.5
            within=field(0,ym,self.zz)<0
            y0,y1=np.where(within,ym,y0),np.where(within,y1,ym)
        self.crest=(y0+y1)*.5

    def points(self,u,t,side,length,sweep,offset,phase):
        z=.14+.74*u-sweep*(t**1.35)+.010*np.sin(t*5+phase)*np.sin(np.pi*t)
        top=np.interp(z,self.zz,self.crest)
        # A cosine arc crosses the crest nearly horizontally, then falls vertically.
        drop=length*(1-np.cos(t*np.pi*.53))
        y=top-drop
        fy=np.clip((y-self.yy[0])/(self.yy[1]-self.yy[0]),0,len(self.yy)-1.001)
        fz=np.clip((z-self.zz[0])/(self.zz[1]-self.zz[0]),0,len(self.zz)-1.001)
        iy,iz=fy.astype(int),fz.astype(int)
        ay,az=fy-iy,fz-iz
        width=(1-ay)*((1-az)*self.data[iy,iz]+az*self.data[iy,iz+1])+ay*((1-az)*self.data[iy+1,iz]+az*self.data[iy+1,iz+1])
        depth=smooth(0,.33,t)
        x=side*(width + (offset+.008*np.sin(6*t+phase))*depth)
        y+=(offset+.007)*(1-depth)
        return np.column_stack((x,y,z))


def mane(p,rng):
    surface=NeckSurface()
    t=np.linspace(0,1,33)
    colors=["D7C8A8","DCCEB1","E5D8BD","E0CFAC","CEC0A0","D5C5A6"]
    for side,side_length,count in ((-1,.37,28),(1,.28,22)):
        # A continuous hair fall gives the crest a dense silhouette. The ridged
        # overlocks follow its flow and separate into fine tips at the bottom.
        us=np.linspace(-.035,1.002,112)
        widths=.76+.24*np.sin(np.clip(us,0,1)*np.pi)
        mesh,cols,weights,tris=[],[],[],[]
        for i,u in enumerate(us):
            end=(side_length*.86)*widths[i]*(1+.074*np.sin(34*u)+.032*np.sin(79*u))
            end *= .48+.52*smooth(-.045,.072,u)
            points=surface.points(u,t,side,end,.048+.036*np.sin(u*np.pi),.010,2.2*u)
            mesh.extend(points); weights.extend(neck_weights(points))
            shade=.50+.16*np.sin(106*u+1.7*t)+.12*np.sin(225*u-2.3*t)+.19*t
            cols.extend(color("AA977A")+(color("D8C9A9")-color("AA977A"))*shade[:,None])
            if i:
                for j in range(1,len(t)):
                    ix=i*len(t)+j
                    quad=((ix-len(t)-1,ix,ix-1),(ix-len(t)-1,ix-len(t),ix))
                    tris.extend(quad)
        mesh=np.asarray(mesh)
        tri=np.asarray(tris)
        check=np.cross(mesh[tri[:,1]]-mesh[tri[:,0]],mesh[tri[:,2]]-mesh[tri[:,0]])
        if np.median(check[:,0])*side<0: tri=tri[:,::-1]
        p.part("Mane undercoat","Flaxen hair",mesh,tri,weights,cols)
        for layer,nlocks in ((0,count),(1,15 if side<0 else 12)):
            for u in np.linspace(-.022,.992,nlocks):
                u+=rng.uniform(-.007,.007)
                extent=side_length*(.80+.22*np.sin(np.pi*u))
                extent*=rng.uniform(.91,1.18) if not layer else rng.uniform(.76,.99)
                extent*=.58+.42*smooth(-.035,.09,u)
                sweep=rng.uniform(.049,.105)
                pts=surface.points(u,t,side,extent,sweep,.014+.009*layer,rng.uniform(-1.,2.))
                envelope=(.16+.84*smooth(0,.19,t))*(1-t**2.4)**.83+.009
                w=rng.uniform(.031,.050)*envelope
                h=(rng.uniform(.009,.015)+.002*layer)*envelope
                shade=rng.choice(colors)
                lock(p,"Laid flax lock",pts,w,h,[0,.40,1],shade,rng,neck_weights(pts),14)
        for _ in range(12):
            u=rng.uniform(.04,.96)
            pts=surface.points(u,t,side,side_length*rng.uniform(.93,1.27),rng.uniform(.075,.13),.028,rng.uniform(-2,2))
            lock(p,"Outer mane strand",pts,.0036*(1-.97*t),.0018*(1-.96*t),[0,.4,1],
                 "C6B496",rng,neck_weights(pts),6)


def forelock(p,rng):
    t=np.linspace(0,1,29)
    for i in range(18):
        u=i/17
        rootx=-.055+.113*u
        z=.908 + (.225+.045*np.sin(u*np.pi)+rng.uniform(-.015,.030))*t + .010*np.sin(np.pi*t)
        x=rootx - .055*t**1.2 + .050*(u-.5)*t +.010*np.sin(5.3*t+u*5)*np.sin(np.pi*t)
        _,cy,w,h=profile(z,HEAD)
        y=cy+h*np.sqrt(np.clip(1-(x/w)**2,0,1)) + .006 + .013*np.sin(np.pi*t)
        y+=.009*(1-t)
        pts=np.column_stack((x,y,z))
        env=(.28+.72*smooth(0,.27,t))*(1-t**1.4)**.72+.013
        shade=rng.choice(["D6C8AD","E0D3B5","D3C19D","DBCAA8","E2D6BB"])
        lock(p,"Forelock",pts,rng.uniform(.023,.031)*env,.010*env,[1,0,0],shade,rng,"Head",14)
    # One narrower lock sweeps sideways above the near eye.
    pts=catmull_knots([(.026,1.907,.946),(.116,1.872,.971),(.161,1.822,1.009),(.179,1.776,.999)],t)
    lock(p,"Temple wisp",pts,.024*(1-t**1.4)+.0004,.010*(1-t)+.0004,[0,0,1],"E7C997",rng,"Head")


def tail(p,rng):
    t=np.linspace(0,1,34)
    control=np.array([(0,1.238,-.783),(.026,1.255,-1.136),
                      (.076,.62,-1.043),(.119,.295,-1.257)])
    v=t[:,None]
    path=(1-v)**3*control[0]+3*(1-v)**2*v*control[1]+3*(1-v)*v**2*control[2]+v**3*control[3]
    tang=unit(np.gradient(path,axis=0))
    ax=unit(np.array([1.,0,0])-tang*tang[:,0,None]); bz=unit(np.cross(tang,ax))
    breadth=np.interp(t,[0,.19,.34,.59,.79,1],[.055,.102,.135,.151,.119,.007])
    def weights(tt):
        w=smooth(.24,.76,tt)
        return [{"Tail":1-v,"TailTip":v} for v in w]
    lock(p,"Full flax tail",path, breadth,breadth*.69,ax,"B99A69",rng,weights(t),24)
    shades=["D4C6A8","DCCDAD","C5B394","E2D3B1","CFBB9A","E3D6BC","C5B69B"]
    for i in range(45):
        a=i*2.399963 + .12*rng.random()
        layer=.62 if i<15 else 1.0
        spread=rng.uniform(.73,1.13)*layer
        ap=a+.32*np.sin(t*4.4+a)+.33*t
        dst=path+(ax*np.cos(ap)[:,None]+.77*bz*np.sin(ap)[:,None])*(breadth*spread)[:,None]
        dst[:,0]+=.035*(np.sin(t*8+a)-np.sin(a))*(t**1.15)
        dst[:,2]+=.055*np.sin(t*5+a)*t**2
        dst[:,1]+=(rng.uniform(-.102,.121)+(i%4)*.006)*t**2
        dst[:,2]-=rng.uniform(.014,.098)*t**3
        env=(.33+.67*smooth(0,.25,t))*(1-t**2.7)**.78+.016
        cross=ax*np.cos(ap+np.pi*.5)[:,None]+bz*np.sin(ap+np.pi*.5)[:,None]
        lock(p,"Tail fall",dst,rng.uniform(.036,.057)*env,.022*env,cross,
             rng.choice(shades),rng,weights(t),12)
    for i in range(13):
        a=rng.uniform(0,np.pi*2)
        rad=breadth*(1.09+rng.uniform(0,.18))
        ap=a+.29*np.sin(5*t+i)
        path2=path+rad[:,None]*(np.cos(ap)[:,None]*ax+.79*np.sin(ap)[:,None]*bz)
        path2[:,1]-=.065*t**2; path2[:,2]-=.12*t**2
        lock(p,"Tail filament",path2,.0055*(1-.98*t),.003*(1-.99*t),ax,
             rng.choice(shades),rng,weights(t),7)


def fiber_texture(p):
    rnd=np.random.default_rng(97)
    y,x=np.mgrid[0:384,0:512]
    wave=x/512*(2*np.pi)
    warp=1.8*np.sin(wave + y/384*2*np.pi)+.48*np.sin(3*wave-y/384*4*np.pi)
    noise=rnd.normal(0,1,(384,512))
    for harmonic in (3,8,17,34,73,131):
        noise+=np.sin((y+warp)/384*(2*np.pi*harmonic)+rnd.uniform(-np.pi,np.pi))*1.65
    fiber=np.clip(245+noise*.79,225,255)
    p.texture("Flaxen hair","Fine flax fibers",np.repeat(fiber[:,:,None],3,axis=2))


def build(p):
    p.material("Flaxen hair","FFFFFF",.71)
    fiber_texture(p)
    rng=np.random.default_rng(12883)
    mane(p,rng); forelock(p,rng); tail(p,rng)
