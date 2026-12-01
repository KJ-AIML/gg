"""Bramble's seamless coat, brow, chest, limbs and muzzle, sculpted in metre space."""
import math
import numpy as np
from mesh import color, unit


def smooth(lo, hi, x):
    t = np.clip((x-lo)/(hi-lo), 0, 1)
    return t*t*(3-2*t)


def blend(a, b, radius):
    t = np.maximum(radius - np.abs(a-b), 0)/radius
    return np.minimum(a,b)-t*t*(radius*.25)


def profile(query, rows):
    rows = np.asarray(rows, dtype=np.float32)
    ab = rows[:,0]
    values = rows[:,1:]
    q = np.clip(query, ab[0], ab[-1])
    index = np.clip(np.searchsorted(ab,q,side="right")-1,0,len(ab)-2)
    span = ab[index+1]-ab[index]
    u = (q-ab[index])/span
    slopes = np.diff(values,axis=0)/np.diff(ab)[:,None]
    mid = 2*slopes[:-1]*slopes[1:] / np.where(abs(slopes[:-1]+slopes[1:])>1e-7,slopes[:-1]+slopes[1:],1)
    mids = np.where(slopes[:-1]*slopes[1:]>0,mid,0)
    deriv = np.vstack((slopes[:1],mids,slopes[-1:]))
    return [((2*u-3)*u*u+1)*values[index,c] + ((u-2)*u+1)*u*span*deriv[index,c]
            + (-2*u+3)*u*u*values[index+1,c] + (u-1)*u*u*span*deriv[index+1,c]
            for c in range(values.shape[1])]


def ringfield(axis, side, up, rows):
    offset, elevation, width, height = profile(axis,rows)
    width = np.maximum(width,.004)
    height = np.maximum(height,.004)
    dx,dy = (side-offset)/width,(up-elevation)/height
    k = np.sqrt(dx*dx+dy*dy)
    radial = k*(k-1)/np.maximum(.01,np.sqrt((dx/width)**2+(dy/height)**2))
    radial = np.where(k < .001,-np.minimum(width,height),radial)
    axial = np.maximum(rows[0][0]-axis, axis-rows[-1][0])
    return np.minimum(np.maximum(axial,radial),0)+np.hypot(np.maximum(axial,0),np.maximum(radial,0))


def ell(x,y,z,center,radii):
    a,b,c = ((value-ctr)/r for value,ctr,r in zip((x,y,z),center,radii))
    d = np.sqrt(a*a+b*b+c*c)
    return d*(d-1)/np.maximum(.001,np.sqrt((a/radii[0])**2+(b/radii[1])**2+(c/radii[2])**2))


TORSO = [(z,0,cy,w,h) for z,cy,w,h in [
    (-.917,1.057,.012,.033),(-.886,1.055,.105,.150),(-.82,1.04,.214,.236),
    (-.65,1.02,.345,.34),(-.45,1.02,.375,.355),(-.16,1.005,.393,.34),
    (.10,1.015,.375,.345),(.32,1.065,.345,.335),(.50,1.095,.291,.30),
    (.64,1.105,.21,.24),(.73,1.095,.111,.167),(.763,1.09,.012,.027)]]
NECK = [(y,0,cz,w,d) for y,cz,w,d in [
    (.815,.456,.045,.055),(.93,.435,.215,.232),(1.08,.461,.255,.303),
    (1.22,.493,.263,.306),(1.33,.515,.249,.318),(1.43,.566,.224,.291),
    (1.53,.642,.199,.242),(1.63,.712,.159,.210),(1.73,.787,.138,.168),
    (1.82,.855,.118,.113),(1.885,.886,.060,.060),(1.906,.889,.009,.012)]]
HEAD_OUTLINE = [(.768,1.60,1.78,.041),(.806,1.53,1.83,.104),(.84,1.48,1.86,.14),
    (.94,1.465,1.885,.196),(1.02,1.49,1.857,.202),(1.10,1.47,1.79,.175),
    (1.18,1.414,1.70,.147),(1.25,1.36,1.62,.126),(1.33,1.31,1.535,.146),
    (1.405,1.31,1.49,.147),(1.47,1.33,1.45,.107),(1.495,1.365,1.421,.043),(1.501,1.38,1.40,.014)]
HEAD = [(z,0,(lo+hi)*.5,w,(hi-lo)*.5) for z,lo,hi,w in HEAD_OUTLINE]
FRONT = [(y,x,z,w,d) for y,x,z,w,d in [
    (.103,.247,.545,.065,.075),(.145,.245,.531,.065,.069),(.195,.246,.510,.079,.083),
    (.229,.245,.504,.075,.078),(.295,.244,.508,.053,.056),(.39,.244,.514,.051,.055),
    (.487,.244,.512,.059,.060),(.557,.244,.509,.071,.075),(.601,.244,.504,.070,.075),
    (.657,.24,.488,.068,.083),(.722,.235,.473,.082,.110),(.819,.227,.453,.096,.126),
    (.91,.22,.449,.105,.147),(1.035,.206,.462,.122,.172),(1.155,.177,.452,.137,.196),
    (1.24,.145,.444,.103,.127),(1.27,.144,.444,.044,.053)]]
HIND = [(y,x,z,w,d) for y,x,z,w,d in [
    (.102,.253,-.598,.063,.074),(.15,.251,-.62,.066,.069),(.195,.249,-.648,.078,.087),
    (.238,.250,-.65,.065,.069),(.30,.25,-.677,.054,.056),(.41,.25,-.714,.059,.061),
    (.495,.248,-.727,.077,.089),(.55,.246,-.687,.076,.110),(.637,.244,-.596,.091,.127),
    (.732,.237,-.499,.108,.152),(.796,.231,-.45,.124,.17),(.91,.227,-.482,.142,.203),
    (1.06,.201,-.535,.162,.216),(1.18,.182,-.53,.15,.212),
    (1.26,.163,-.535,.128,.167),(1.32,.155,-.56,.060,.077)]]


def coat_fields(x,y,z):
    body = ringfield(z,x,y,TORSO)
    # Scapular planes, haunches and the thin flank groove are continuous with the coat.
    near_side = smooth(.10,.30,abs(x))
    shoulder = np.exp(-((z-.38+(y-1.08)*.55)/.13)**2-((y-1.06)/.285)**2)
    glute = np.exp(-((z+.60-(y-1.00)*.27)/.20)**2-((y-.99)/.25)**2)
    flank = np.exp(-((z+.30+(y-.93)*.53)/.084)**2-((y-.91)/.14)**2)
    body += near_side*(-.031*shoulder-.025*glute+.018*flank)
    neck = ringfield(y,x,z,NECK)
    crest_muscle = np.exp(-((z-.61-(y-1.46)*.76)/.071)**2-((y-1.48)/.24)**2)
    neck -= .013*near_side*crest_muscle
    head = ringfield(z,x,y,HEAD)
    head -= .016*np.exp(-((z-.992)/.09)**2-((y-1.59)/.068)**2)*smooth(.08,.17,abs(x))
    # Bony orbital arch; the lower muzzle has two actual recessed nostrils.
    brow = ell(abs(x),y,z,(.162,1.723,1.032),(.040,.046,.081))
    head = blend(head,brow,.017)
    nostril = ell(abs(x),y,z,(.137,1.428,1.431),(.032,.028,.045))
    head = np.maximum(head,-nostril)
    front = ringfield(y,abs(x),z,FRONT)
    hind = ringfield(y,abs(x),z,HIND)
    return body,neck,head,front,hind


def field(x,y,z):
    body,neck,head,fore,hind = coat_fields(x,y,z)
    torso = blend(blend(body,fore,.088),hind,.109)
    return blend(blend(torso,neck,.121),head,.064)


def surface_net():
    # Surface nets store one vertex per intersected cell. Shared vertices remain
    # watertight through each joint and through the throatlatch.
    h = .0135
    origin = np.array([-.513,-.010,-.975])
    axes = [np.arange(a,b,h,dtype=np.float32) for a,b in zip(origin,(.518,1.967,1.55))]
    sdf = field(axes[0][:,None,None],axes[1][None,:,None],axes[2][None,None,:]).astype("<f4")
    shape = np.array(sdf.shape)-1
    corners = np.array([(i,j,k) for i in (0,1) for j in (0,1) for k in (0,1)],int)
    cells = [sdf[c[0]:c[0]+shape[0],c[1]:c[1]+shape[1],c[2]:c[2]+shape[2]] for c in corners]
    active = (np.minimum.reduce(cells)<0)&(np.maximum.reduce(cells)>=0)
    loc = np.array(np.nonzero(active)).T
    vals = np.stack([c[active] for c in cells],axis=1)
    accum = np.zeros_like(loc,dtype=float)
    count = np.zeros((len(loc),1))
    for a,ca in enumerate(corners):
        for axis in range(3):
            if ca[axis]: continue
            cb = ca.copy(); cb[axis] = 1
            b = int(cb.dot([4,2,1]))
            use = (vals[:,a]<0)!=(vals[:,b]<0)
            frac = vals[use,a]/(vals[use,a]-vals[use,b])
            accum[use] += ca + frac[:,None]*(cb-ca)
            count[use] += 1
    p = origin + (loc+accum/count)*h
    lookup = np.full(shape,-1,int)
    lookup[active] = np.arange(len(p))
    triangles = []
    for axis in range(3):
        e = np.eye(3,dtype=int)[axis]
        base = np.array([1,1,1])
        sl = tuple(slice(int(t),int(s)) for t,s in zip(base,shape))
        sl2 = tuple(slice(int(t),int(s)) for t,s in zip(base+e,shape+e))
        a,b = sdf[sl],sdf[sl2]
        crossed = (a<0)!=(b<0)
        ijk = np.array(np.nonzero(crossed)).T+base
        e1,e2 = np.eye(3,dtype=int)[(axis+1)%3],np.eye(3,dtype=int)[(axis+2)%3]
        ids = np.stack([lookup[tuple((ijk+off).T)] for off in (-e1-e2,-e2,np.zeros(3,int),-e1)],axis=1)
        assert ids.min()>=0
        reverse = a[crossed]>0
        ids[reverse] = ids[reverse][:,::-1]
        triangles.extend((ids[:,[0,1,2]],ids[:,[0,2,3]]))
    normals = []
    for axis in range(3):
        delta = np.eye(3)[axis]*(h*.45)
        normals.append(field(*(p+delta).T)-field(*(p-delta).T))
    return p, np.concatenate(triangles),unit(np.column_stack(normals))


def skin(p, pony):
    x,y,z = p.T
    text = np.stack(coat_fields(x,y,z),axis=1)
    a = np.exp(-(text-text.min(1)[:,None])/.048)
    a /= a.sum(1)[:,None]
    weights = np.zeros((len(p),len(pony.bones)))
    def add(j,val):
        weights[:,pony.joint_ids[j]] += val
    add("Body",a[:,0]); add("Neck",a[:,1]); add("Head",a[:,2])
    for side,mask in (("L",x>=0),("R",x<0)):
        low = 1-smooth(.155,.247,y)
        front_knee = 1-smooth(.511,.624,y)
        hind_hock = 1-smooth(.415,.559,y)
        stifle = 1-smooth(.67,.859,y)
        front_base = a[:,3]*mask
        hind_base = a[:,4]*mask
        shoulder = smooth(.946,1.28,y)*.7
        hip = smooth(.98,1.31,y)*.72
        for prefix,source,top,knee,st in ((side+"F",front_base,shoulder,front_knee,None),
                                           (side+"H",hind_base,hip,hind_hock,stifle)):
            add("Body",source*top)
            if st is None:
                add(prefix+"Upper",source*(1-top)*(1-knee))
            else:
                add(prefix+"Upper",source*(1-top)*(1-st))
                add(prefix+"Stifle",source*(1-top)*st*(1-knee))
            add(prefix+"Lower",source*(1-top)*knee*(1-low))
            add(prefix+"Pastern",source*(1-top)*knee*low)
    indices = np.argsort(-weights,axis=1)[:,:4]
    values = np.take_along_axis(weights,indices,axis=1)
    return indices.astype("u1"),(values/values.sum(1)[:,None]).astype("<f4")


def lerp_color(a,b,factor):
    return a+(b-a)*np.clip(factor,0,1)[:,None]


def coat_colors(p,n):
    x,y,z = p.T
    flank = np.abs(x)
    # Warm chestnut planes with a darker topline, soft flax ticking and a
    # cooler abdominal shadow. These are pigments; the stage supplies the light.
    base = np.tile(color("AB623D"),(len(x),1))
    top = smooth(.83,1.35,y)*smooth(.24,.85,n[:,1])
    sun = .22*smooth(.72,1.19,y)*smooth(.11,.37,flank) + .11*(1+np.sin(z*5+y*4))*.5
    base = lerp_color(base,color("C78650"),sun)
    base = lerp_color(base,color("875036"),top*.49)
    belly = (1-smooth(.67,.91,y))*(1-smooth(.25,.39,flank))
    base = lerp_color(base,color("7C4A3A"),belly*.52)
    legs = (1-smooth(.48,.87,y))
    base = lerp_color(base,color("643F31"),legs*.86)
    face = smooth(.75,.93,z)
    base = lerp_color(base,color("B97648"),face*.39)
    muzzle = smooth(1.242,1.418,z)
    base = lerp_color(base,color("635354"),muzzle*.94)
    cheeklight = np.exp(-((z-.99)/.11)**2-((y-1.58)/.095)**2)*smooth(.13,.20,flank)
    base = lerp_color(base,color("D48C57"),cheeklight*.36)
    eye_shadow = np.exp(-((z-1.026)/.077)**2-((y-1.703)/.050)**2)*smooth(.13,.18,flank)
    base = lerp_color(base,color("66402E"),eye_shadow*.83)
    ripple = np.sin(32*z+7*y+np.sin(17*y))*np.sin(40*y-4*x)
    base *= (1+.011*ripple)[:,None]
    rng = np.random.default_rng(2721)
    for _ in range(43):
        sz = rng.uniform(-.78,-.28); sy = rng.uniform(.86,1.26)
        r = rng.uniform(.021,.052)
        d = ((z-sz)/r)**2+((y-sy)/(r*.86))**2
        dap = np.exp(-d*1.55)*smooth(.22,.33,flank)
        base = lerp_color(base,color("D39662"),dap*rng.uniform(.13,.27))
    # A broken, asymmetrical blaze. It tapers at the bridge, then reopens on the lip.
    _,cy,w,h = profile(z,HEAD)
    dorsal = smooth(.10,.50,(y-cy)/h)
    center = -.008 + .013*np.sin((z-.93)*10.1) - .0046*np.sin(49*z)
    width = .020+.048*np.exp(-((z-1.026)/.070)**2)+.026*np.exp(-((z-1.366)/.051)**2)
    irregular = .0032*np.sin(127*z)+.003*np.sin(75*z+np.sign(x))
    blaze = (1-smooth(width-.007,width+.006,abs(x-center)-irregular))*dorsal*smooth(.93,.989,z)
    base = lerp_color(base,color("E5D8BF"),blaze*.98)
    for side,fore,height in ((1,True,.32),(-1,True,.158),(1,False,.195),(-1,False,.389)):
        sock = (x*side>0) & ((z>0) if fore else (z<0))
        edge = height+.038*np.sin(19*z+9*x)+.019*np.sin(32*x-12*z)+.010*np.sin(63*z)
        mark = (1-smooth(edge-.012,edge+.012,y))*sock
        base = lerp_color(base,color("DDC6A3"),mark*.98)
    return np.clip(base*np.array([.953,1.030,1.040])+[0,.009,.013],0,1)


def coat_texture(p):
    from PIL import Image, ImageDraw, ImageFilter
    size = 512
    rng = np.random.default_rng(73)
    noise = rng.normal(0,1.7,(size,size))
    canvas = Image.new("L",(size,size),128)
    pen = ImageDraw.Draw(canvas)
    for _ in range(48000):
        x,y = rng.integers(0,size,2)
        length = rng.uniform(2.2,8.5)
        curl = math.sin(y/size*2*math.pi)*.48 + math.cos(x/size*2*math.pi)*.18
        dy = length*(.16+curl+rng.normal(0,.16))
        tone = int(np.clip(rng.normal(128,19),65,191))
        for ox in ((0,-size) if x>size-12 else (0,)):
            oy = size if y+dy<0 else -size if y+dy>=size else 0
            pen.line((x+ox,y,x+ox+length,y+dy),fill=tone,width=1)
            if oy:
                pen.line((x+ox,y+oy,x+ox+length,y+dy+oy),fill=tone,width=1)
    grain = np.asarray(canvas).astype(float)-128 + noise
    diffuse = np.clip(245+grain*.31,220,255)
    rgb = np.repeat(diffuse[:,:,None],3,axis=2)
    dx = np.roll(grain,1,axis=1)-np.roll(grain,-1,axis=1)
    dy = np.roll(grain,1,axis=0)-np.roll(grain,-1,axis=0)
    normal = unit(np.dstack((dx*.012,dy*.012,np.ones_like(dx))))
    p.texture("Chestnut coat","Chestnut short hair",rgb)
    p.texture("Chestnut coat","Hair lay tangent normal",(normal*.5+.5)*255,True)


def build(p):
    p.material("Chestnut coat","FFFFFF",.80)
    v,t,n = surface_net()
    p.part("Bramble continuous coat","Chestnut coat",v,t,skin(v,p),coat_colors(v,n),normals=n)
    coat_texture(p)
