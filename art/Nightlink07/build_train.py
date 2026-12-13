"""Nightlink 07. Model in metres, +Y cab end in Blender, Z up. Run from Blender in background."""
import bpy, math, os, bmesh
from mathutils import Vector
from math import cos, sin, pi

base=os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
scene.name='N07 | Tern - coastal magnetic shuttle'
def material(name, hexcolor, metal=.12, rough=.38, emission=0.0):
    m=bpy.data.materials.new(name)
    h=hexcolor.strip('#')
    col=[(int(h[n:n+2],16)/255.)**2.2 for n in (0,2,4)]+[1.]
    m.diffuse_color=col
    m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    for key,val in [('Base Color',col),('Metallic',metal),('Roughness',rough)]:
        p.inputs[key].default_value=val
    if emission:
        p.inputs['Emission Color'].default_value=col
        p.inputs['Emission Strength'].default_value=emission
    return m
ivory=material('01 Porcelain','EDE9DC',.207,.354)
tide=material('02 Marine enamel','16696D',.34,.29)
skirt=material('03 Deep Atlantic','103245',.32,.25)
band=material('04 Signal orange','F47734',.267,.337)
glass=material('05 Prismatic windscreen','1A3241',.49,.158)
rim=material('06 Aluminium rail','ABC2BF',.66,.374)
steel=material('07 Tempered graphite','273847',.53,.39)
coil=material('08 Wound copper','E88045',.64,.4)
black=material('09 Vulcanised','0F1C2A',.12,.45)
led=material('10 Flux','6EFFF7',.08,.23,2.18)
red=material('11 Rear pilot','FF3235',.01,.25,4.6)
white=material('12 Courtesy','FFE4A5',.05,.4,2.25)
honey=material('13 Amber','FFB146',.08,.36,2.6)
interior=material('14 Cabin','C69869',.08,.68)
chair=material('15 Seat fabric','A54A37',.03,.66)
glint=material('16 Glaze','245874',.36,.16)
seat=material('17 Piping','FFB269')
shadow=material('18 Seals','345061',.35)
sideglass=material('19 Smoked','366876',.14,.16)
mark=material('20 Lettering','193443',.24,.38)
hatch=material('21 Steel white','BCC6C2',.39,.41)
warm=material('22 Cabin lamp','FFEACA',.12,.37,1.35)
rubber=material('23 Seal','0C171F',.13,.54)
groups={}
def start(name,p=(0,0,0)):
    global current,origin
    current=name
    origin=Vector(p)
    groups[name]=[origin,[]]
def mesh(name,verts,faces,mat,bv=0):
    m=bpy.data.meshes.new(name)
    m.from_pydata([Vector(v)-origin for v in verts],[],faces)
    m.update()
    bm=bmesh.new()
    bm.from_mesh(m)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bv:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bv,segments=3,profile=.5,affect='EDGES',clamp_overlap=True)
    bm.to_mesh(m)
    bm.free()
    o=bpy.data.objects.new(name,m)
    scene.collection.objects.link(o)
    o.location=origin
    o.data.materials.append(mat)
    groups[current][1].append(o)
    return o
def box(p,d,mat,bv=0):
    x,y,z=p
    w,l,h=[a/2 for a in d]
    vs=[(x+w*i,y+l*j,z+h*k) for k in (-1,1) for j in (-1,1) for i in (-1,1)]
    return mesh("Rebate",vs,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(1,5,7,3),(3,7,6,2),(2,6,4,0)],mat,bv)
def tube(a,b,r,mat,n=12):
    a,b=Vector(a),Vector(b)
    v=(b-a).normalized()
    ref=Vector((0,0,1)) if abs(v.z)<.95 else Vector((0,1,0))
    x=v.cross(ref).normalized()
    y=x.cross(v)
    vs=[p+r*x*cos(i*2*pi/n)+r*y*sin(i*2*pi/n) for p in (a,b) for i in range(n)]
    fs=[list(range(n)),list(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh("Axial",vs,fs,mat)
def inscription(label,at,size,mat,side=None):
    shape=bpy.data.curves.new('Transfer','FONT')
    shape.body=label
    shape.size=size
    shape.align_x='CENTER'
    shape.align_y='CENTER'
    shape.space_character=1.042
    shape.resolution_u=4
    shape.extrude=.0007
    o=bpy.data.objects.new('Livery',shape)
    scene.collection.objects.link(o)
    o.location=at
    o.rotation_euler=(pi/2,0,side*pi/2 if side else 0.)
    o.data.materials.append(mat)
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active=o
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.select_set(False)
    groups[current][1].append(o)

def pane(x,y,z,width,height,side):
    corners=[]
    for k in range(4):
        r=.079
        for j in range(5):
            ang=pi/2*(k+j/4)
            a=(width*.5-r)*(1 if k in (0,3) else -1)+r*cos(ang)
            b=(height*.5-r)*(1 if k in (0,1) else -1)+r*sin(ang)
            corners.append((x,y+side*a,z+b))
    mesh("Pane",corners,[list(range(20))],sideglass)

def loft(profiles,mat,cap=0):
    # Each section has individually sized fillets, allowing the curved cab to rake.
    rings=[]
    for z,w,l,r in profiles:
        ring=[]
        for corner in range(4):
            x=(w-r)*(1 if corner in (3,0) else -1)
            y=(l-r)*(1 if corner in (0,1) else -1)
            for i in range(9):
                ang=pi/2*(corner+i/8)
                ring.append((x+r*cos(ang),y+r*sin(ang),z))
        if cap:
            ring=ring[0:18]
            ring.extend([(-w,5.18,z),(w,5.18,z)])
            ring=[(a,b*cap,c) for a,b,c in ring]
        rings.append(ring)
    n=len(rings[0])
    fs=[list(range(n)),list(range(n*(len(rings)-1),n*len(rings)))]
    for k in range(0,n*(len(rings)-1),n):
        for j in range(n):
            a,b=k+j,k+(j+1)%n
            fs.append((a,b,b+n,a+n))
    mesh("Cast",sum(rings,[]),fs,mat)

start("Shell")
loft([(.455,1.18,6.21,.72),(.60,1.43,6.62,.85),(.8,1.55,6.8,.87),(1,1.59,6.85,.89)],skirt)
loft([(.70,1.57,6.78,.86),(.74,1.59,6.80,.86),(.82,1.60,6.83,.88)],tide)
# The cabin is hollow between the two solid cabs. There is no panel across the thresholds.
box((0,0,1.006),(3.14,10.38,.024),interior)
box((0,0,2.985),(3.16,10.56,.09),interior)
for sign in [-1,1]:
    loft([(.86,1.59,6.84,.89),(1.34,1.63,6.91,.96),(1.80,1.63,6.915,.94)],ivory,sign)
    loft([(1.035,1.617,6.885,.91),(1.16,1.626,6.92,.94)],band,sign)
    loft([(1.74,1.645,6.94,.96),(2.00,1.65,6.95,.96),(2.71,1.617,6.79,.94),(3.014,1.57,6.65,.97)],glass,sign)
    loft([(1.836,1.652,6.953,.96),(1.882,1.655,6.959,.96)],glint,sign)
    loft([(2.94,1.587,6.698,.96),(3.054,1.563,6.66,.98)],black,sign)
    box((0,sign*6.932,1.47),(2.69,.18,.33),skirt,.09)
    box((0,sign*6.927,1.47),(1,.20,.054),led,.02)
    for x in [-1,1]:
        box((x*.963,sign*7.034,1.478),(.60,.058,.119),white if sign>0 else red,.028)
        box((x*1.222,sign*7.023,1.49),(.065,.065,.189),white if sign>0 else red,.023)
        box((x*1.637,sign*5.65,1.46),(.052,.7,.087),honey,.019)
        box((x*.93,sign*6.91,.835),(.62,.16,.076),led,.03)
        box((x*1.22,sign*6.557,.615),(.17,.16,.185),steel,.037)
        box((x*1.078,sign*6.765,2.26),(.12,.046,.57),glint,.017)
    box((0,sign*6.802,.69),(.75,.37,.28),black,.05)
    box((0,sign*7.023,.69),(.55,.14,.146),rim,.03)
    box((0,sign*6.782,2.652),(1.2,.16,.47),black,.07)
    # Route digits on a recessed black enamel display.
    for x,segments in [(-.182,'abcdef'),(.182,'abc')]:
        for seg,dx,dz,h in [('a',0,.157,True),('b',.116,.078,False),('c',.116,-.078,False),('d',0,-.157,True),('e',-.116,-.078,False),('f',-.116,.078,False)]:
            if seg in segments:
                box((x+dx,sign*6.89,2.67+dz),(.22 if h else .04,.052,.04 if h else .14),honey,.01)
    for x in [-.46,.46]:
        for z in [2.61,2.68,2.75]:
            box((x,sign*6.884,z),(.042,.065,.034),honey,.009)
    box((0,sign*6.95,1.94),(1.57,.048,.034),rim,.012)
    tube((-.62,sign*6.966,1.96),(.39,sign*6.90,2.177),.019,black)
    tube((.11,sign*6.91,2.115),(.67,sign*6.88,2.241),.026,steel)
    box((0,sign*5.17,1.95),(1,.06,1.88),skirt,.03)
    box((0,sign*5.127,2.18),(.72,.043,.94),glint,.018)

# Curved roof, warm strip lights and two turbine packs.
loft([(2.985,1.602,6.697,.93),(3.128,1.591,6.615,.96),(3.35,1.403,6.332,.91),(3.446,1.18,6.024,.8)],ivory)
loft([(3.004,1.613,6.70,.93),(3.075,1.611,6.661,.945)],tide)
loft([(3.418,1.165,5.88,.73),(3.48,1.075,5.795,.7)],tide)
box((0,0,3.485),(1.90,6.42,.046),skirt,.023)
for i in range(-10,11):
    box((0,i*.287,3.517),(1.48,.157,.053),shadow,.019)
for x in [-1,1]:
    box((x*.98,0,3.496),(.058,10.38,.046),led,.019)
    box((x*.81,0,2.915),(.12,10.23,.052),white,.015)
    for end in [-1,1]:
        box((x*1.499,end*4.4,3.24),(.083,1.778,.072),band,.034)
        for j in range(3):
            box((x*1.526,end*(5.17-j*.196),3.213),(.058,.091,.06),white,.016)
for end in [-1,1]:
    y=end*4.22
    box((0,y,3.528),(1.752,2.32,.17),rim,.074)
    box((0,y,3.611),(1.607,2.228,.099),ivory,.046)
    box((0,y,3.667),(1.416,1.94,.084),steel,.04)
    for x in [-.358,.358]:
        for yy in [y-.432,y+.432]:
            tube((x,yy,3.69),(x,yy,3.721),.334,black,24)
            tube((x,yy,3.707),(x,yy,3.727),.27,shadow,24)
            for i in range(8):
                a=pi*i/4
                tube((x,yy,3.735),(x+.286*cos(a),yy+.286*sin(a),3.735),.021,steel,6)
            tube((x,yy,3.725),(x,yy,3.762),.093,coil,12)
    box((0,end*5.628,3.456),(.757,.278,.11),skirt,.049)
    box((0,end*5.71,3.496),(.481,.093,.092),honey,.021)
for side in [-1,1]:
    x=side*1.596
    for y,l in [(0,4.596),(-4.655,1.115),(4.655,1.115)]:
        box((x,y,1.394),(.109,l,.806),ivory,.039)
        box((x*1.035,y,1.156),(.018,l,.254),tide)
        box((x*1.035,y,1.32),(.02,l,.074),band)
        box((x,y,2.895),(.11,l,.20),ivory,.036)
        for z in (1.791,2.797):
            box((x,y,z),(.139,l,.111),rubber,.019)
        count=4 if l>2 else 1
        for i in range(count):
            wy=y-l/2+l*(i+.5)/count
            for k in [-1,1]:
                box((x*1.009,wy+k*(l/count/2-.033),2.29),(.117,.072,1.011),rubber,.019)
                box((x*1.046,wy+k*(l/count/2-.055),2.29),(.031,.043,1.),rim,.01)
            pane(side*1.663,wy,2.293,l/count-.044,1.034,side)
            box((x*1.047,wy,2.652),(.021,l/count-.115,.045),rubber,.007)
            box((x*1.054,wy,2.664),(.012,l/count-.156,.012),rim,.004)
            box((x*1.045,wy,1.8),(.031,l/count-.084,.024),rim,.007)
            box((side*1.655,wy,1.662),(.019,.061,.049),warm,.006)
    for y in [-4.109,-2.29,2.29,4.109]:
        box((x,y,2),(.13,.104,1.967),skirt,.026)
    for y in [-4.4,-1.65,0,1.65,4.4]:
        tube((1.17*side,y,1.02),(1.17*side,y,2.956),.027,seat)
    tube((side*.9,-5,2.74),(side*.9,5,2.74),.025,coil)
    for i in range(-5,6):
        box((side*.9,i*.78,2.621),(.034,.022,.238),rim,.01)
        tube((side*.9,i*.78-.093,2.51),(side*.9,i*.78+.093,2.51),.023,seat)
    for j in range(-2,3):
        box((side*1.212,j*.69,1.36),(.52,.63,.2),chair,.058)
        box((side*1.433,j*.69,1.607),(.139,.63,.62),chair,.063)
    # Twin arcs and racing stripes on the flanks.
    for j in [-1,0,1]:
        tube((1.657*side,side*(-1.947+j*.104),1.415),(1.657*side,side*(-1.864+j*.104),1.636),.03,tide if j else band)
    inscription('N I G H T L I N K',(1.665*side,-.876*side,1.538),.188,mark,side)
    inscription('COAST   /   07',(1.665*side,1.488*side,1.531),.131,tide,side)
    for k in range(-3,4):
        y=k*.571
        box((1.655*side,y,1.395),(.019,.012,.079),shadow)
        for z in (1.703,1.081): tube((1.65*side,y,z),(1.663*side,y,z),.012,rim,8)
    for y in (-4.62,0.,4.62):
        box((1.664*side,y,2.986),(.022,.743,.044),black)
        for k in range(12):
            box((1.68*side,y+k*.056-.32,2.986),(.015,.009,.041),hatch)
    for y in [-5.354,5.354]:
        for z in [1.294,2.282]:
            box((side*(1.636 if z<2 else 1.653),y,z),(.011,.014,.787),black)
        inscription('07',(1.649*side,y,1.467),.187,mark,side)
    for y in [-5.606,5.606]:
        box((side*1.644,y,2.668),(.016,.34,.146),rim,.007)
    for yy in [-1.72,-.591,.591,1.72]:
        box((1.586*side,yy,.667),(.09,1.076,.41),steel,.028)
        box((1.642*side,yy,.676),(.035,.935,.283),black,.016)
        for j in range(10):
            box((1.66*side,yy+.091*j-.41,.674),(.023,.039,.217),shadow,.006)
        for k in [-1,1]:
            box((1.689*side,yy+.499*k,.665),(.031,.029,.206),rim)
        box((1.686*side,yy,.447),(.044,.82,.032),rim)
    for z in [1.42,1.466]:
        box((1.664*side,0.,z-.38),(.008,4.58,.016),rim)
    for y in [-5.28,-2.661,0,2.661,5.28]:
        box((1.334*side,y,3.376),(.376,.018,.026),shadow,.004)
    for y in [-2.62,2.62]:
        box((.918*side,y,3.566),(.15,.269,.137),rim,.028)
        for k in [-1,1]:
            tube((.917*side,y,.259+3.29),(.917*side,y+.069*k,3.62),.021,steel,7)
    for pos in (-4.69,4.69):
        for j in range(4):
            box((1.653*side,pos+j*.10-.15,1.533),(.03,.054,.204),skirt,.009)
    box((1.48*side,0,.621),(.086,11.851,.088),led,.023)


# Inspection covers, high-voltage lines, optics, conduits and service markings.
for sgn in [-1,1]:
    # Headlight housings and inset lamps
    for k in [-1,1]:
        box((k*1.022,sgn*7.045,1.479),(.695,.034,.211),rubber,.014)
        box((k*.997,sgn*7.07,1.465),(.579,.039,.091),white if sgn>0 else red,.012)
        for j in range(7):
            box((k*(.756+j*.081),sgn*7.089,1.514),(.016,.018,.091),black,.007)
        box((k*.998,sgn*7.082,1.546),(.532,.021,.023),white if sgn>0 else red,.006)
        box((k*.991,sgn*6.853,1.037),(.375,.075,.088),black,.024)
        box((k*.991,sgn*6.896,1.042),(.289,.016,.034),honey,.004)
        box((k*.647,sgn*6.736,.643),(.156,.138,.148),steel,.031)
        tube((k*.647,sgn*6.8,.643),(k*.647,sgn*6.863,.643),.041,rim)
        tube((k*.647,sgn*6.863,.643),(k*.647,sgn*6.882,.643),.029,black)
        box((k*1.213,sgn*6.723,2.715),(.079,.064,.213),steel,.03)
        box((k*.739,sgn*6.628,3.036),(.411,.072,.068),steel,.014)
        box((k*.739,sgn*6.682,3.036),(.285,.054,.037),white if sgn>0 else red,.013)
        for v in range(4):
            box((k*(.63+v*.12),sgn*6.99,1.735),(.057,.017,.014),rim)
        # Windscreen black silk surround
        tube((k*.922,sgn*6.95,1.901),(k*.905,sgn*6.714,2.924),.025,rubber)
        tube((k*.945,sgn*6.943,1.903),(k*.925,sgn*6.71,2.911),.01,rim)
    box((0,sgn*6.994,1.64),(1.385,.055,.147),skirt,.018)
    box((0,sgn*6.883,.916),(1.139,.066,.186),black,.025)
    for x in range(-8,9):
        box((x*.061,sgn*6.929,.916),(.022,.031,.134),rim,.008)
    box((0,sgn*6.966,2.021),(1.327,.032,.041),rubber,.008)
    for j in [-1,1]:
        for v in range(11):
            box((j*(.67+v*.035),sgn*(6.934-v*.0025),2.042),(.015,.013,.012),ivory)
    # Cooling fan grilles and roof service bridge
    for x in [-.358,.358]:
        for yy in [sgn*4.22-.432,sgn*4.22+.432]:
            for h in [-.21,-.14,-.07,0,.07,.14,.21]:
                ln=(.275**2-h**2)**.5
                tube((x+h,yy-ln,3.764),(x+h,yy+ln,3.764),.006,rim,5)
    for k in [-1,1]:
        for j in range(3):
            tube((k*(.773+j*.074),sgn*3.115,3.548),(k*(.773+j*.074),.0,3.548),.032,rubber if j!=1 else coil)
        for y in [.33,1.224,2.181,2.96]:
            box((k*.84,sgn*y,3.589),(.26,.086,.049),rim,.008)
        for y in [3.461,4.061,4.808,5.096]:
            tube((k*.749,sgn*y,3.651),(k*.749,sgn*y,3.692),.026,steel,6)
        box((k*1.247,sgn*1.111,3.421),(.118,1.837,.033),ivory,.009)
        for i in range(12):
            box((k*1.247,sgn*(.361+i*.14),3.443),(.109,.021,.024),steel,.008)
    box((0,sgn*2.396,3.593),(.985,.811,.131),rim,.039)
    box((0,sgn*2.396,3.662),(.855,.665,.033),hatch,.012)
    box((0,sgn*2.391,3.688),(.283,.183,.018),band,.009)
    box((0,sgn*2.391,3.702),(.21,.057,.012),black)
    for j in [-1,1]:
        for i in [-1,1]:
            tube((j*.444,sgn*2.396+i*.324,3.633),(j*.444,sgn*2.396+i*.324,3.688),.021,steel,6)
    for y in [-2.308,2.308]:
        box((sgn*1.678,y,1.987),(.062,.032,1.913),rim,.012)
        box((sgn*1.722,y,1.629),(.022,.094,.156),black,.009)
        tube((sgn*1.731,y,1.639),(sgn*1.747,y,1.639),.024,led)
    box((sgn*.43,0,2.909),(.113,9.96,.061),warm,.023)
    box((sgn*1.433,0,2.731),(.255,10.17,.135),interior,.024)
inscription("N I G H T L I N K",(0,-7.029,1.643),.123,ivory)
inscription("07    /    NL  248",(0,-6.992,2.216),.083,rim)
for sign,tag in [(1,'F'),(-1,'R')]:
    p=sign*4.276
    start('Bogie_'+tag,(0,p,.432))
    box((0,p,.371),(2.39,2.427,.375),steel,.084)
    tube((0,p,.24),(0,p,.586),.88,black,24)
    for i in [-1,1]:
        x=1.36*i
        box((x,p,.338),(.573,2.734,.478),steel,.096)
        box((x*1.19,p,.339),(.089,2.393,.245),black,.044)
        box((x*1.18,p,.133),(.12,2.55,.117),led,.035)
        for k in range(9):
            box((x*1.231,p-1.012+k*.253,.354),(.086,.108,.176),coil,.027)
        for k in [-1,1]:
            tube((0,p+k*.88,.25),(x,p+k*.88,.25),.122,rim)
            box((x,p+k*1.237,.38),(.684,.236,.383),tide,.054)
            box((x*1.233,p+k*1.237,.375),(.069,.151,.21),led,.026)
    for side,t in [(1,'R'),(-1,'L')]:
        for slide,l in [(-1,'A'),(1,'B')]:
            x=side*1.624
            y=sign*3.2+.44*slide
            start('Door_'+t+'_'+tag+'_'+l,(x,y,1.015))
            box((x,y,1.407),(.123,.872,.808),band,.024)
            box((x,y,2.848),(.123,.872,.236),band,.024)
            for k in [-1,1]:
                box((x,y+.367*k,2.273),(.123,.138,.983),band,.021)
                box((x*1.035,y+.304*k,2.273),(.047,.058,1.032),rubber,.018)
                box((x*1.035,y,2.273+k*.46),(.047,.63,.058),rubber,.018)
            pane(side*1.69,y,2.278,.62,.936,side)
            box((side*1.703,y,2.587),(.018,.572,.027),rim)
            box((side*1.699,y,1.318),(.018,.793,.03),ivory)
            box((side*1.699,y,1.067),(.019,.812,.066),steel)
            for j in range(6):
                box((side*1.71,y+.133*j-.326,1.068),(.014,.076,.044),honey)
            box((side*1.699,y+slide*.09,1.655),(.014,.393,.14),skirt,.005)
            inscription('MIND GAP',(side*1.711,y+slide*.09,1.654),.064,ivory,side)
            box((x*1.041,y-.397*slide,1.971),(.033,.039,1.932),black,.012)
            box((x*1.043,y-.247*slide,1.483),(.029,.052,.245),ivory,.014)
            box((x*1.043,y,1.127),(.023,.781,.056),ivory,.011)
            box((x*1.04,y,2.852),(.055,.456,.072),honey,.02)
# Merge connected design groups. Object origins stay at suspension pins and door sills.
bpy.ops.object.select_all(action='DESELECT')
root=bpy.data.objects.new('Tern_07',None)
scene.collection.objects.link(root)
root.empty_display_type='CUBE'
root.empty_display_size=.22
for key,(pivot,members) in groups.items():
    for m in members: m.select_set(True)
    bpy.context.view_layer.objects.active=members[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    obj.name=key
    obj.data.name=key+' | fabrication'
    obj.parent=root
    obj['pivot_metres']=list(pivot)
    if key.startswith('Door'):
        obj['slide_direction']=1 if key.endswith('B') else -1
        obj['travel_metres']=.86
    if key.startswith('Bogie'):
        obj['pin']='Y-up in engine / tangent articulated'
    obj.select_set(False)
    print(key,tuple(obj.location),len(obj.data.polygons))
bpy.context.view_layer.objects.active=bpy.data.objects["Shell"]
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active
            sp.region_3d.view_distance=17
            sp.region_3d.view_rotation=Vector((-8,15,-5)).to_track_quat('-Z','Y')
            sp.region_3d.view_location=(0,0,1.7)
            sp.shading.color_type='MATERIAL'
            sp.shading.show_cavity=True
            sp.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(base,'Tern07.blend'),compress=True)
out=os.path.abspath(os.path.join(base,'../../game/assets/Nightlink07/Tern07.glb'))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_yup=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)
print('Export',os.path.getsize(out))

