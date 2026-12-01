"""Hand-fitted field tack for Bramble. All dimensions are in metres at bind pose."""

from bisect import bisect_right
from math import cos, exp, pi, radians, sin, sqrt

import numpy as np


TORSO = [
    (-.82, 1.04, .16, .19), (-.65, 1.02, .345, .34),
    (-.45, 1.02, .375, .355), (-.16, 1.005, .393, .34),
    (.10, 1.015, .375, .345), (.32, 1.065, .345, .335),
    (.50, 1.095, .291, .30), (.64, 1.105, .21, .24),
]
FACE = [(z, (bottom + top) / 2, width, (top - bottom) / 2)
        for z, bottom, top, width in [
            (.84, 1.48, 1.86, .14), (.94, 1.465, 1.885, .196),
            (1.02, 1.49, 1.857, .202), (1.10, 1.47, 1.79, .175),
            (1.18, 1.414, 1.70, .147), (1.25, 1.36, 1.62, .126),
            (1.33, 1.31, 1.535, .146), (1.405, 1.31, 1.49, .147),
            (1.47, 1.33, 1.45, .107),
        ]]

MATERIALS = [
    ("Petrol twill", "#246069", .94, .0),
    ("Quilting yarn", "#31696d", .97, .0),
    ("Woven binding", "#173e47", .91, .0),
    ("Sage wool", "#739c93", .94, .0),
    ("Old gold thread", "#c4a36d", .81, .07),
    ("Oatmeal silk", "#e4cfa2", .74, .02),
    ("Saddle lining", "#513529", .87, .0),
    ("Havana hide", "#895339", .67, .0),
    ("Oxblood leather", "#593530", .66, .0),
    ("Oiled edges", "#362729", .61, .0),
    ("Waxed linen", "#be9977", .88, .0),
    ("Cast brass", "#ba995c", .34, .68),
]

BODY = "Body"
HEAD = "Head"
CONTACT = {}


def _sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def _add(a, b, factor=1.0):
    return tuple(x + factor * y for x, y in zip(a, b))


def _dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def _cross(a, b):
    x, y, z = a
    i, j, k = b
    return (y*k - z*j, z*i - x*k, x*j - y*i)


def _unit(v):
    size = sqrt(_dot(v, v))
    return tuple(x / max(size, 1e-12) for x in v)


def _mix(a, b, t):
    return _add(a, _sub(b, a), t)


def _section(table, z):
    i = max(0, min(len(table) - 2, bisect_right([row[0] for row in table], z) - 1))
    left, right = table[i], table[i + 1]
    t = max(0, min(1, (z - left[0]) / (right[0] - left[0])))
    return _mix(left[1:], right[1:], t)


def _skin(table, z, a, lift=0):
    center, width, height = _section(table, z)
    if id(table) in CONTACT:
        zs, angles, offsets = CONTACT[id(table)]
        z_index = max(0.,min(len(zs)-1.000001,(z-zs[0])/(zs[1]-zs[0])))
        angle = abs((a+pi)%(2*pi)-pi)
        a_index = min(len(angles)-1.000001,angle/(angles[1]-angles[0]))
        row, col = int(z_index), int(a_index)
        dr, dc = z_index-row, a_index-col
        lift += ((1-dr)*((1-dc)*offsets[row,col]+dc*offsets[row,col+1])
                 + dr*((1-dc)*offsets[row+1,col]+dc*offsets[row+1,col+1]))
    return ((width + lift) * sin(a), center + (height + lift) * cos(a), z)


def _fit_to_coat():
    from sculpt import field
    # Refit the wool and halter after sculpt changes. The unsigned angles work
    # on both flanks; the jaw, shoulder and withers all enter the distance field.
    for table,span in ((TORSO,(-.61,.425)),(FACE,(.821,1.325))):
        zs = np.linspace(*span,116)
        angles = np.linspace(0,pi,102)
        z, a = np.meshgrid(zs,angles,indexing="ij")
        cy,w,h = np.asarray([_section(table,depth) for depth in zs]).T
        lo, hi = np.full_like(z,-.075), np.full_like(z,.31)
        for _ in range(12):
            offset = (lo+hi)*.5
            d = field((w[:,None]+offset)*np.sin(a),
                      cy[:,None]+(h[:,None]+offset)*np.cos(a), z)
            lo, hi = np.where(d<0,offset,lo),np.where(d<0,hi,offset)
        CONTACT[id(table)] = (zs,angles,(lo+hi)*.5)


def _skin_normal(table, z, a):
    fore = _sub(_skin(table, z+.0005, a), _skin(table, z-.0005, a))
    across = _sub(_skin(table, z, a+.002), _skin(table, z, a-.002))
    return _unit(_cross(fore, across))


def _grid(p, name, material, point, nu, nv, bone=BODY, flip=False, uv_repeat=None):
    samples = [(i/nu,j/nv) for i in range(nu+1) for j in range(nv+1)]
    vertices = [point(u,v) for u,v in samples]
    faces = []
    for i in range(nu):
        for j in range(nv):
            a = i*(nv+1) + j
            b, c, d = a+nv+1, a+nv+2, a+1
            faces.extend(((a, c, b), (a, d, c)) if flip else ((a, b, c), (a, c, d)))
    uv = [(u*uv_repeat[0],v*uv_repeat[1]) for u,v in samples] if uv_repeat else None
    p.part(name, material, vertices, faces, bone=bone, uv=uv)


def _line(p, name, material, curve, n, radius, bone=BODY, sides=6):
    points = [curve(i/n) for i in range(n+1)]
    p.tube(name, material, points, radius, bone=bone, sides=sides)


def _segment(p, name, material, a, b, radius, bone=BODY, sides=5):
    p.tube(name, material, [a, b], radius, bone=bone, sides=sides)


def _dashes(p, name, material, curve, count, radius, bone=BODY, fraction=.42):
    for i in range(count):
        left = (i + .5 - fraction/2) / count
        right = (i + .5 + fraction/2) / count
        _segment(p, f"{name} {i+1}", material, curve(left), curve(right), radius, bone)


def _pad(u, v, lift=0):
    # The flanks have clipped, round corners and the binding follows the hem.
    def corner(at):
        x = max(0, 1-at/.14)
        return x*x*(3-2*x)
    fall = 1.98 - .45*corner(u) - .58*corner(1-u)
    angle = v*fall
    z = -.55 + .924*u + (.054*(1-u)**3 - .051*u**3)*sin(angle)**2
    z -= .13*u**3*exp(-(v/.44)**2)
    sewn = sin(pi*(u*8.7 + v*4.6))**2 * sin(pi*(u*8.7 - v*4.6))**2
    return _skin(TORSO, z, angle, .021 + .0028*sewn + lift)


def _blanket(p):
    _grid(p, "Tailored saddlecloth", "Petrol twill",
          lambda u,v: _pad(u, 2*v-1), 44, 56, uv_repeat=(5,7))
    # A narrow woven panel, piping and a line of running stitches frame each side.
    for side in (-1, 1):
        _quilt(p,side)
        _grid(p, "Folded hem", "Woven binding",
              lambda u,v: _pad(u, side*(.886+.114*v), .0035),
              44, 3, flip=side < 0)
        _line(p, "Overlocked edge", "Woven binding",
              lambda u: _pad(u, side, .002), 38, .008, sides=8)
        _grid(p, "Wool lining at hem", "Woven binding",
              lambda u,h: _pad(u,side,-.021*h), 38, 2, flip=side<0)
        _line(p, "Corded gold stripe", "Old gold thread",
              lambda u: _pad(u, side*.913, .006), 42, .0040)
        _line(p, "Sage pinstripe", "Sage wool",
              lambda u: _pad(u, side*.875, .0047), 40, .0024)
        _dashes(p, "Hem stitch", "Sage wool",
                lambda u: _pad(u, side*.972, .0064), 36, .0016, fraction=.52)
    for end in (0, 1):
        _grid(p,"Wool lining at end","Woven binding",
              lambda v,h: _pad(end,2*v-1,-.022*h), 48, 2, flip=end==1)
        _line(p, "Turned front or rear hem", "Woven binding",
              lambda v: _pad(end, 2*v-1, .001), 54, .008, sides=8)
        _line(p, "Tailored end piping", "Old gold thread",
              lambda v: _pad(.012 if end == 0 else .988, 2*v-1, .005),
              50, .003)
    for side in (-1, 1):
        _crest(p, side)


def _quilt(p,side):
    for sense in (-1,1):
        for row in range(-7,12):
            offset = .19*row
            a = (.18-offset)/(sense*1.53)
            b = (.84-offset)/(sense*1.53)
            start = max(.029,min(a,b))
            stop = min(.971,max(a,b))
            if stop-start < .025:
                continue
            def seam(t):
                u = start+(stop-start)*t
                return _pad(u,side*(offset+sense*1.53*u),.0018)
            _line(p,"Diamond quilting","Quilting yarn",seam,
                  max(4,int(34*(stop-start))),.00135,sides=5)


def _crest(p, side):
    # A four-point lantern star flanked by two bramble leaves. The thread lies
    # tangent to the falling cloth, including where the back corners turn up.
    def point(x, y, relief=.0055):
        return _pad(.201 + .12*x, side*(.665-.245*y), relief)
    diamond = [(0,.74), (.49,0), (0,-.74), (-.49,0), (0,.74)]
    for i,(a,b) in enumerate(zip(diamond, diamond[1:])):
        _line(p, f"Lantern lozenge {i}", "Old gold thread",
              lambda u: point(*_mix(a,b,u)), 8, .0032)
    star = [(0,.44),(.113,.105),(.345,0),(.095,-.084),(0,-.44),
            (-.10,-.09),(-.345,0),(-.118,.10)]
    vertices = [point(0,0,.0085)] + [point(*v,.007) for v in star]
    faces = [(0,1+i,1+(i+1)%len(star)) for i in range(len(star))]
    if side < 0:
        faces = [(a,c,b) for a,b,c in faces]
    p.part("Eight facets of the compass", "Oatmeal silk", vertices, faces, bone=BODY)
    for direction in (-1, 1):
        def vine(t):
            return (direction*(.45+.27*t), -.31 + .58*t - .09*sin(t*pi))
        _line(p, "Bramble stem", "Sage wool",
              lambda t: point(*vine(t), .0075), 7, .0026)
        for index in (0, 1):
            t = .25 + index*.44
            sx, sy = vine(t)
            ox = direction*(.14+.025*index)
            oy = .1
            for sign in (-1, 1):
                def leaf(t2):
                    return point(sx+ox*t2,
                                 sy+oy*t2+sign*.052*sin(t2*pi), .008)
                _line(p, "Split leaf stitch", "Old gold thread", leaf, 5, .0023)
        p.ellipsoid("French knot", "Oatmeal silk", point(*vine(1), .008),
                    (.005, .005, .005), bone=BODY, segments=8, rings=4)


def _saddle(p):
    def seat(u, v, lift=0):
        z = -.359+.616*u
        size = sin(pi*max(0., min(1., u)))**.56
        half = .082 + .138*size*(1-.49*u)
        x = v*half
        rim = .067*(1-u)**3 + .073*u**4
        y = _skin(TORSO,z,0)[1]+.072+rim-(.048+.029*(1-u))*v*v
        # Pull the ends in at their corners to round the cantle and pommel.
        return (x, y+lift, z+.045*v*v*((1-u)**4-u**4))

    _grid(p, "Waxed leather seat", "Havana hide",
          lambda u,v: seat(u, 2*v-1), 28, 18)
    for side in (-1,1):
        def panel(u,v):
            z = -.37 + .63*u
            center, width, height = _section(TORSO, z)
            middle = side*(.110+.018*sin(pi*u))
            soft = .24+.76*sin(pi*u)**.58
            top = seat(u,side*.62,-.008)[1]
            foot = center + height*sqrt(max(0,1-(middle/width)**2)) + .008
            return (middle + .081*soft*sin(2*pi*v),
                    (top+foot)*.5 + (top-foot)*.55*soft*cos(2*pi*v), z)
        _grid(p,"Stuffed saddle panel","Saddle lining",panel,28,18)
        _grid(p, "Seat board edge", "Oxblood leather",
              lambda u,v: seat(u,side,-.051*v), 26, 2, flip=side < 0)
        _line(p, "Rolled seat welt", "Oiled edges",
              lambda u: seat(u,side,.001), 25, .007)
        _dashes(p, "Saddle seat stitching", "Waxed linen",
                lambda u: seat(.035+.93*u,.92*side,.003), 26, .0019)
    for end in (0,1):
        _grid(p, "Raised saddle end", "Oxblood leather",
              lambda v,h: seat(end,2*v-1,-h*.051), 15, 2, flip=end == 1)
        _line(p, "Rolled cantle or pommel", "Oxblood leather",
              lambda v: seat(end, 2*v-1, -.002), 16, .011, sides=9)
    for side in (-1,1):
        _flap(p, side)
    # The girth passes underneath the barrel, with billet straps on the flanks.
    _grid(p, "Leather girth under the barrel", "Oxblood leather",
          lambda z, a: _skin(TORSO, .151+.075*z,
                              radians(102+156*a), .012),
          5, 33)
    for z in (.156, .22):
        _line(p, "Girth edge", "Oiled edges",
              lambda t: _skin(TORSO, z, radians(102+156*t), .015),
              28, .004)
    for side in (-1,1):
        for z in (.16,.212):
            def billet(zline, tilt, offset=0):
                return _skin(TORSO, zline + .018*tilt, side*radians(66+44*tilt),
                             .032 + offset)
            _grid(p, "Billet strap", "Oxblood leather",
                  lambda u,v: billet(z+.021*(u-.5),v), 2, 10, flip=side < 0)
            for hole in (0,1,2):
                hole_pos = billet(z,.66+hole*.08,.0025)
                p.ellipsoid("Punched billet hole", "Oiled edges", hole_pos,
                            (.0022,.0030,.0028), bone=BODY, segments=7, rings=4)
        def buckle(a,b):
            return _skin(TORSO, .199+.048*a,
                         side*radians(88+13*b), .038)
        _rect_buckle(p, "Girth buckle", buckle, BODY, .0046)


def _flap(p, side):
    def fit(t):
        # A waisted profile leaves the embroidered quarter visible behind it.
        return (-.025 + .214*cos(t) + .034*sin(2*t) + .042*sin(t),
                1.125 + .39*sin(t) + .068*sin(t)*cos(t))
    cz, ca = -.015, .985

    def leather(u,v, relief=0):
        z, a = fit(2*pi*u)
        z = cz + (z-cz)*v
        a = ca + (a-ca)*v
        return _skin(TORSO,z,side*a,.038+.013*(1-v*v)+relief)

    n = 40
    vertices = [leather(0,0)] + [leather(i/n,v) for v in (.40,.75,1) for i in range(n)]
    # Ring winding for X > 0 uses the opposite order to X < 0.
    faces = [(0,1+i,1+(i+1)%n) for i in range(n)]
    for k in range(2):
        start, end = 1+k*n,1+(k+1)*n
        for i in range(n):
            j = (i+1)%n
            faces.extend(((start+i,end+i,end+j),(start+i,end+j,start+j)))
    if side < 0:
        faces = [(a,c,b) for a,b,c in faces]
    p.part("Sculpted saddle flap", "Oxblood leather", vertices, faces, bone=BODY)
    _line(p, "Bound flap edge", "Oiled edges",
          lambda t: leather(t,1,.001), n, .0075)
    _dashes(p, "Flap stitching", "Waxed linen",
            lambda t: leather(t,.95,.003), 37, .0018)
    # A shorter, lighter skirt articulates the join with the seat.
    def skirt(u,v):
        z = -.28+.5*u + .038*(1-2*u)*v*v
        a = .255 + (.30+.40*sin(pi*u)**.62)*v
        return _skin(TORSO,z,side*a,.050+.008*sin(pi*v))
    _grid(p,"Skirt leather","Havana hide",skirt,20,6,flip=side < 0)
    _line(p,"Skirt piping","Oiled edges",lambda t:skirt(t,1),20,.0065)
    for z in (-.17,.108):
        at = _skin(TORSO, z, side*.68, .06)
        p.ellipsoid("Hammered saddle pin", "Cast brass", at, (.015,.010,.014),
                    bone=BODY, segments=12,rings=7)


def _dispatch_pouch(p):
    # The offside carries a folded dispatch pouch. The near side stays open
    # for the light the player actually collects.
    def case(u,v,extra=0):
        z = -.47+.274*u + .017*(1-2*u)*v*v
        angle = -(1.00+.60*v-.065*v*(2*u-1)**4)
        swell = .029*sin(pi*u)*sin(pi*v)
        return _skin(TORSO,z,angle,.061+swell+extra)

    _grid(p, "Dispatch pouch front", "Oxblood leather", case, 18,12,flip=True)
    for side in (0,1):
        _grid(p,"Bellows of the pouch","Oiled edges",
              lambda v,t: case(side,v,-.031*t), 12,2,flip=side==1)
        _line(p,"Pouch edge welt","Oiled edges",
              lambda v:case(side,v),12,.005)
    for v in (0,1):
        _grid(p,"Pouch underside or top","Oiled edges",
              lambda u,t:case(u,v,-.031*t),18,2,flip=v==1)
        _line(p,"Pouch hem","Oiled edges",lambda u:case(u,v),18,.006)
    def cover(u,v):
        drop = .53+.22*(1-(2*u-1)**2)
        return case(u,v*drop,.007+.006*sin(pi*v))
    _grid(p,"Scalloped pouch lid","Havana hide",cover,18,8,flip=True)
    _line(p,"Lid welt","Oiled edges",lambda u:cover(u,1),19,.005)
    _dashes(p,"Pouch lid stitching","Waxed linen",
            lambda u: cover(.04+.92*u,.93),17,.0016)
    at=case(.5,.68,.017)
    p.ellipsoid("Brass turn lock","Cast brass",at,(.012,.009,.016),
                bone=BODY,segments=12,rings=7)


def _rect_buckle(p, name, project, bone, radius):
    corners = [(-.47,-.56),(.47,-.56),(.58,-.43),(.58,.43),
               (.47,.56),(-.47,.56),(-.58,.43),(-.58,-.43),(-.47,-.56)]
    p.tube(name, "Cast brass", [project(x,y) for x,y in corners], radius,
           bone=bone, sides=8)
    _segment(p, name+" pin", "Cast brass", project(0,-.54), project(0,.46),
             radius*.70, bone=bone, sides=6)


def _head_point(z, angle, lift):
    # Lift along the full sloping face normal, including its longitudinal part.
    return _add(_skin(FACE,z,angle), _skin_normal(FACE,z,angle), lift-.003)


def _halter_strip(p, name, pairs, width, lining=True):
    points = []
    normals = []
    for i, ((z0,a0),(z1,a1)) in enumerate(zip(pairs,pairs[1:])):
        n = max(3, int(abs(a1-a0)/5 + abs(z1-z0)/.014))
        for k in range(n+1):
            if i and k==0:
                continue
            z = z0+(z1-z0)*k/n
            a = radians(a0+(a1-a0)*k/n)
            normals.append(_skin_normal(FACE,z,a))
            points.append(_head_point(z,a,.0095))
    vertices, indices, lacing = [], [], []
    for i, (at,normal) in enumerate(zip(points,normals)):
        travel = _unit(_sub(points[min(len(points)-1,i+1)], points[max(0,i-1)]))
        across = _unit(_cross(normal,travel))
        for offset, crown in ((-.5,.0000),(-.36,.0023),(.36,.0023),(.5,.0000)):
            vertices.append(_add(_add(at,across,offset*width),normal,crown))
        lacing.append(_add(_add(at,across,width*.30),normal,.0038))
        if i:
            for j in range(3):
                a=(i-1)*4+j
                indices.extend(((a,a+4,a+5),(a,a+5,a+1)))
    p.part(name, "Oxblood leather", vertices, indices, bone=HEAD)
    if lining:
        for j in (0,3):
            p.tube(name+" rolled edge", "Oiled edges", vertices[j::4],.0025,bone=HEAD,sides=6)
        # Each stitch bridges a short span along the leather, with a little space.
        for i in range(1,len(lacing)-1,3):
            _segment(p,name+" tack stitch", "Waxed linen", lacing[i],
                     _mix(lacing[i],lacing[i+1],.75),.00125,bone=HEAD)


def _eyelet(p, name, z, degrees, major, minor):
    a = radians(degrees)
    center = _head_point(z,a,.0195)
    n = _skin_normal(FACE,z,a)
    along = _unit(_sub(_skin(FACE,z+.001,a),_skin(FACE,z-.001,a)))
    across = _unit(_cross(n,along))
    def ring(t):
        return _add(_add(center,along,major*cos(2*pi*t)),across,minor*sin(2*pi*t))
    _line(p,name,"Cast brass",ring,22,.0046,bone=HEAD,sides=8)


def _bridle(p):
    # Tapered padded noseband wraps the bridge ahead of the cheek bones.
    def nose(u,v):
        angle = 2*pi*v
        z = 1.256+.018*cos(angle) + (.042+.007*cos(angle))*(u-.5)
        return _head_point(z,angle,.011+.002*sin(pi*u))
    _grid(p, "Padded noseband", "Oxblood leather", nose, 4, 70, bone=HEAD)
    for u in (0,1):
        _line(p, "Noseband corded edge", "Oiled edges",lambda t:nose(u,t),
              65,.0045,bone=HEAD)
    for side in (-1,1):
        _dashes(p, "Noseband stitching", "Waxed linen",
                lambda t: _add(nose(.19,(t*.46+.015)*side),
                               _skin_normal(FACE,1.26,(t*.46+.015)*2*pi*side), .0025),
                19,.00145,bone=HEAD,fraction=.46)

        # A shaped single cheekpiece sits below the eye and joins two cast rings.
        _halter_strip(p, "Cheek stay", [
            (1.252,93*side),(1.212,97*side),(1.13,105*side),
            (1.056,110*side),(.976,113*side)], .0235)
        _halter_strip(p, "Crown and cheek strap", [
            (.85,0),(.851,30*side),(.861,53*side),(.88,73*side),
            (.905,88*side),(.938,102*side),(.974,112*side)], .029)
        _halter_strip(p, "Under-jaw strap", [
            (.971,114*side),(.968,135*side),(.964,158*side),(.961,180*side)],
            .0185,lining=False)
        _eyelet(p, "Cheek junction", .976,113*side,.028,.021)
        _eyelet(p, "Noseband ring", 1.257,93*side,.018,.017)
        # Crown buckle sits behind the cheekbone; the eye stays completely open.
        def buckle(u,v):
            return _head_point(.913+.026*u+.015*v,radians(side*(88+9*v-3*u)),.019)
        _rect_buckle(p,"Halter buckle",buckle,HEAD,.003)
    # Brow band arcs above the eyes. Its small boss is visible beneath the forelock.
    def brow_z(a):
        return .866+.182*max(0,cos(pi*a/(2*67)))**1.22
    arch = [(brow_z(a),a) for a in range(-65,66,5)]
    _halter_strip(p,"Browband",arch,.020,lining=False)
    for degree in (-38,-20,0,20,38):
        a = radians(degree)
        z = brow_z(degree)
        at = _head_point(z,a,.014)
        p.ellipsoid("Browband brass stud","Cast brass",at,
                    (.006,.004,.006),bone=HEAD,segments=9,rings=5)


def build(p):
    """Add Bramble's bound wool pad, shaped working saddle and bitless halter."""
    _fit_to_coat()
    for name, color, roughness, metal in MATERIALS:
        p.material(name,color,roughness=roughness,metallic=metal)
    # This tiny repeat is real twill. The warp passes over two weft threads and
    # under the third; neighboring rows offset the crossing by one thread.
    x,y = np.meshgrid(np.arange(192),np.arange(192))
    over = ((x//4-y//4)%3) < 2
    yarn = np.where(over,1+np.cos(2*pi*(x+.5)/4),1+np.cos(2*pi*(y+.5)/4))*.5
    sheen = 219+26*yarn+5*np.sin(2*pi*(x+2*y)/96)
    rgb = np.stack([sheen*.989,sheen,sheen*.994],axis=-1).clip(0,255).astype("u1")
    p.texture("Petrol twill","Saddlecloth twill",rgb)
    height = .21*yarn
    dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*.5
    dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*.5
    normals = np.stack([-dx,dy,np.ones_like(dx)],axis=-1)
    normals /= np.linalg.norm(normals,axis=-1,keepdims=True)
    p.texture("Petrol twill","Saddlecloth thread normals",((normals+1)*127.5).astype("u1"),normal=True)
    _blanket(p)
    _saddle(p)
    _dispatch_pouch(p)
    _bridle(p)
