"""Original coastal trio. Run with Blender in a fresh background process."""
import sys, bpy, math
from pathlib import Path
from math import sin, cos, tau, exp
D=Path(__file__).resolve().parent
sys.path.insert(0,str(D))
from petkit import start,control,mass,plate,taper,material,pose,finish,mesh,rest
import studs
species=sys.argv[sys.argv.index('--species')+1]
i=sys.argv.index('--species')
del sys.argv[i:i+2]
args=start(species)
broad=[]
eyes=[]
motion=[]
ink=material('Ink','24162D',rough=.24)
pupil=material('Pupil','100F1A',rough=.115)
glint=material('Glint','FFFFFF',.45,rough=.14)
milk=material('Cream','FFF1D5')
root=control('Root',(0,0,0))
def m(p,n,c,pos,r,b=0,stud=False,seg=14):
    o=mass(p,n,c,pos,r,b,seg)
    if b:
        o.modifiers['Edge'].segments=2
    if stud: broad.append(o)
    return o
def eye(p,s,x,y,z,k,iris):
    label='R' if s<0 else 'L'
    a=control('Eye'+label,(x,y,z),p)
    a.rotation_euler.z=s*.23
    for n,c,dx,dy,dz,w,d,h in [
       ('Socket',ink,0,0,0,.203,.083,.239),
       ('Iris',iris,0,-.046,-.009,.179,.058,.206),
       ('Pupil',pupil,.008,-.081,.027,.153,.047,.173),
       ('Glint',glint,-.044,-.122,.103,.054,.016,.061),
       ('Dot',glint,.079,-.126,-.030,.023,.014,.025)]:
        m(a,label+n,c,(x+k*dx,y+k*dy,z+k*dz),(w*k,d*k,h*k),seg=16)
    eyes.append((a,s))
def ename(n): return material(*n)
def pill(p,n,c,pos,r,tilt=0,stud=False):
    o=m(p,n,c,pos,r,0,stud)
    o.rotation_euler.y=tilt
    return o
def bent(p,n,c,points,N=8,smooth=False):
    o=taper(p,n,c,points,N)
    if smooth:
        for poly in o.data.polygons: poly.use_smooth=True
    return o
def fin(p,n,c,points,normal,depth=.11,stud=False):
    v=[tuple(x+q*dx for x,dx in zip(pt,normal)) for q in (-depth/2,depth/2) for pt in points]
    L=len(points)
    f=[tuple(range(L)),tuple(range(L,L*2))]+[(j,(j+1)%L,(j+1)%L+L,j+L) for j in range(L)]
    o=mesh(p,n,c,v,f)
    bv=o.modifiers.new('Soft edges','BEVEL');bv.width=min(.04,depth*.26);bv.segments=2
    if stud: broad.append(o)
    return o
def inset(p,n,c,A,normal,k=.75):
    C=[sum(v[j] for v in A)/len(A) for j in range(3)]
    return fin(p,n,c,[tuple(C[j]+k*(v[j]-C[j]) for j in range(3)) for v in A],normal,.145,True)
def limb(p,n,c,A,B,r0,r1):
    return bent(p,n,c,[(*A,r0),(*B,r1)],8,True)
def exact(k,c,w):
    d=min(abs(k-c),144-abs(k-c))
    return exp(-(d/w)**2)
peak=85
def flank_patch(p,name,c,side,outline):
    # Conform a thin, solid marking to the beveled body rather than mounting a block.
    center=(sum(y for y,z in outline)/len(outline),sum(z for y,z in outline)/len(outline))
    yz=[center]+[(center[0]+.56*(y-center[0]),center[1]+.56*(z-center[1])) for y,z in outline]+outline
    def surface(y,z):
        # The source bevel has two segments (a secant at 45 degrees).
        a=max(0,abs(y-.23)-.56); b=max(0,abs(z-.94)-.13)
        d=(a*a+b*b)**.5
        return .27+(.38-.414*d if d<.269 else max(0,.269-2.414*(d-.269)))
    L=len(outline); total=len(yz)
    vertices=[(side*(surface(y,z)+q),y,z) for q in (.045,-.044) for y,z in yz]
    faces=[]
    for off in (0,total):
        for j in range(L):
            u=1+j; v=1+(j+1)%L
            faces.extend([(off,off+u,off+v),(off+u,off+u+L,off+v+L,off+v)])
    for j in range(L):
        a=1+L+j; b=1+L+(j+1)%L
        faces.append((a,b,b+total,a+total))
    o=mesh(p,name,c,vertices,faces)
    edge=o.modifiers.new('Marking edge','BEVEL'); edge.width=.014;edge.segments=2
    broad.append(o)
    return o
if species=='Cow':
    oat=material('VanillaCoat','FFF2D5')
    cocoa=material('BlackberryPatches','47364D')
    rose=material('GuavaMuzzle','F48998')
    shell=material('InnerEar','E9A0A0')
    horn=material('BiscuitHorn','EBC188')
    iris=material('AmberIris','B86D45',rough=.21)
    torso=control('Body',(0,0,.84),root)
    m(torso,'LowStockyTorso',oat,(0,.23,.94),(.65,.94,.51),.38,True)
    flank_patch(torso,'MapleFlankMarking',cocoa,1,[(-.17,.80),(-.16,.96),(-.03,1.076),(.16,1.091),(.24,1.231),(.46,1.263),(.67,1.197),(.73,1.040),(.63,.874),(.45,.822),(.32,.712),(.11,.714)])
    flank_patch(torso,'BackLegMarking',cocoa,-1,[(.13,.81),(.14,1.015),(.32,1.15),(.51,1.141),(.68,1.23),(.83,1.193),(.895,1.092),(.861,.935),(.703,.801),(.53,.828),(.392,.72),(.23,.729)])
    pill(torso,'SmallSaddleMarking',cocoa,(-.20,.47,1.438),(.25,.29,.034),0,True)
    m(torso,'Udder',rose,(0,.56,.499),(.27,.27,.13))
    for s in (-1,1):
        for row,y in enumerate((-.34,.79)):
            L=control(f'Leg{s}_{row}',(s*.45,y,.73),root)
            m(L,f'StockyLeg{s}_{row}',oat,(s*.45,y,.425),(.198,.225,.386),.142)
            m(L,f'ClovenHoof{s}_{row}',cocoa,(s*.45,y-.036,.151),(.218,.258,.151),.07)
            m(L,f'HoofNotch{s}_{row}',ink,(s*.45,y-.288,.152),(.026,.016,.085),.01)
    head=control('Head',(0,-.53,1.21),torso)
    m(head,'BigSoftHead',oat,(0,-.68,1.39),(.71,.53,.57),.31,True)
    pill(head,'EyePatch',cocoa,(-.335,-1.139,1.46),(.314,.126,.342),-.27,True)
    pill(head,'Forelock',cocoa,(.16,-.809,1.886),(.32,.307,.129),.20,True)
    m(head,'PinkMuzzle',rose,(0,-1.19,1.091),(.538,.274,.252),.164)
    for s in (-1,1):
        eye(head,s,s*.315,-1.24,1.495,.89,iris)
        m(head,f'Nostril{s}',cocoa,(s*.233,-1.448,1.145),(.065,.026,.038))
        E=control(f'Ear{s}',(s*.554,-.629,1.58),head)
        pill(E,f'LopEar{s}',cocoa,(s*.758,-.614,1.62),(.393,.182,.173),s*.32)
        pill(E,f'EarLining{s}',shell,(s*.815,-.772,1.614),(.22,.042,.088),s*.32)
        motion.append((E,lambda t,k,s=s:((.10*sin(2*t+s),s*(.13*sin(t+s)+.46*exact(k,78+s*7,10)),s*.12*sin(3*t)),(0,0,0))))
        bent(head,f'Horn{s}',horn,[(s*.43,-.615,1.80,.137),(s*.535,-.587,2.004,.095),(s*.49,-.558,2.13,.024)],8,True)
    bent(head,'LittleSmile',cocoa,[(-.16,-1.446,1.008,.019),(0,-1.467,.979,.020),(.17,-1.442,1.012,.016)],8,True)
    tail=control('TailSwish',(0,1.071,.99),torso)
    bent(tail,'Tail',oat,[(0,1.07,.99,.078),(.025,1.34,.825,.06),(.111,1.411,.53,.052),(.175,1.43,.38,.049)],9)
    pill(tail,'PaintbrushTuft',cocoa,(.177,1.427,.365),(.119,.11,.177),-.24)
    motion.extend([(torso,lambda t,k:((.006*sin(2*t),.014*sin(t),0),(0,0,.02*sin(2*t)))),
                   (head,lambda t,k:((-.04*sin(t)+.13*exact(k,86,14),.075*sin(t+.5),.12*sin(t)),(0,0,0))),
                   (tail,lambda t,k:((.05*sin(2*t),.45*sin(3*t)+.18*exact(k,88,10),.27*sin(3*t+.6)),(0,0,0)))])
elif species=='Shark':
    blue=material('LagoonBlue','26ADD6')
    back=material('OceanBlue','147DAF')
    ice=material('SeafoamBelly','DCF9EF')
    iris=material('AquaIris','22B6B4',rough=.20)
    grey=material('GillSlits','21668A')
    coral=material('CoralSmile','E37478')
    floaty=control('Swim',(0,0,1.00),root)
    # Ring loft; broad nose, broad shoulders, compressed caudal peduncle.
    def loft(p,n,c,rings,stud=False):
        N=16
        pts=[(rx*sin(tau*j/N),y,z+rz*cos(tau*j/N)) for y,z,rx,rz in rings for j in range(N)]
        K=len(pts)
        fs=[tuple(range(N)),tuple(range(K-N,K))]
        for a in range(0,K-N,N):
            fs.extend((a+j,a+(j+1)%N,a+N+(j+1)%N,a+N+j) for j in range(N))
        o=mesh(p,n,c,pts,fs)
        for pol in o.data.polygons: pol.use_smooth=True
        if stud: broad.append(o)
        return o
    loft(floaty,'RoundedWedgeBody',blue,[(-1.25,1.055,.30,.26),(-1.14,1.07,.56,.41),(-.85,1.10,.70,.51),(-.41,1.10,.74,.54),(.03,1.06,.65,.48),(.48,1.00,.45,.33),(.83,.97,.27,.22),(1.14,.92,.153,.142),(1.29,.92,.13,.124)],True)
    loft(floaty,'SweepingCreamBelly',ice,[(-1.302,.916,.27,.153),(-1.177,.857,.50,.282),(-.90,.810,.595,.335),(-.45,.787,.622,.328),(0,.769,.543,.285),(.43,.77,.39,.21),(.77,.82,.23,.147),(1.12,.866,.09,.085)])
    fin(floaty,'TallSweptDorsal',back,[(0,-.44,1.41),(0,-.17,1.94),(0,.20,2.35),(0,.36,2.37),(0,.37,2.04),(0,.51,1.70),(0,.65,1.19)],(1,0,0),.26,True)
    tail=control('TailSwing',(0,1.006,.925),floaty)
    bent(tail,'TailRoot',blue,[(0,1.03,.924,.157),(0,1.28,.94,.136),(0,1.54,.99,.100)],10,True)
    fork=control('TailFork',(0,1.45,.97),tail)
    fin(fork,'TallForkedTail',back,[(0,1.35,.94),(0,1.48,1.39),(0,1.84,1.88),(0,2.10,1.997),(0,2.035,1.57),(0,1.91,1.216),(0,1.73,.99),(0,1.99,.72),(0,2.075,.35),(0,1.899,.40),(0,1.64,.69)],(1,0,0),.15,True)
    for s in (-1,1):
        eye(floaty,s,s*.365,-1.178,1.245,.90,iris)
        F=control(f'Paddle{s}',(s*.53,-.15,.839),floaty)
        fin(F,f'BanksideFlipper{s}',back,[(s*.48,-.40,.858),(s*.88,-.22,.812),(s*1.30,.15,.725),(s*1.46,.48,.645),(s*1.28,.55,.63),(s*.98,.46,.67),(s*.56,.20,.78)],(0,0,1),.15,True)
        motion.append((F,lambda t,k,s=s:((.10*sin(2*t),s*(.16*sin(2*t+.6)+.28*exact(k,84+s*5,13)),0),(0,0,0))))
        for j in range(3):
            y=-.46+j*.114
            x=.712-j*j*.014
            bent(floaty,f'Gill{s}_{j}',grey,[(s*(x-.013),y,1.037,.017),(s*x,y+.038,.963,.020),(s*(x-.018),y+.031,.896,.016)],7,True)
    bent(floaty,'FriendlyGrin',ink,[(-.40,-1.213,.900,.022),(-.284,-1.286,.827,.025),(-.135,-1.309,.813,.032),(0,-1.317,.810,.032),(.135,-1.309,.813,.032),(.284,-1.286,.827,.025),(.40,-1.213,.90,.022)],12,True)
    for j,x in enumerate((-.205,.205)):
        y=-1.305
        fin(floaty,f'Tooth{j}',milk,[(x-.03,y,.830),(x+.03,y,.830),(x+.004,y-.010,.792)],(0,1,0),.037)
    pill(floaty,'SmileAccent',coral,(.022,-1.332,.798),(.065,.013,.013))
    motion.extend([(floaty,lambda t,k:((.08*sin(t),.11*sin(t)+.19*exact(k,80,12),.18*sin(t)),(.077*sin(t),0,.125*sin(2*t)+.35*exact(k,85,17)))),
       (tail,lambda t,k:((0,0,.34*sin(3*t)+.17*exact(k,84,18)*sin(6*t)),(0,0,0))),
       (fork,lambda t,k:((.10*sin(3*t-1),0,.41*sin(3*t-.85)),(0,0,0)))])
else:
    purple=material('GrapeScales','9256D6')
    plum=material('MulberryEdges','563293')
    lilac=material('LilacBelly','CCA1F3')
    pink=material('BerryWing','ED90CE')
    horn=material('PearlescentHorn','F9D792')
    iris=material('HoneyIris','EDAD50',rough=.17)
    torso=control('DragonBody',(0,.01,.71),root)
    m(torso,'CrouchingPearBody',purple,(0,.13,.70),(.51,.55,.62),.29,True)
    m(torso,'LilacBib',lilac,(0,-.357,.736),(.392,.228,.437),.167,True)
    head=control('BigHead',(0,-.30,1.12),torso)
    m(head,'WideBabyHead',purple,(0,-.481,1.365),(.638,.495,.491),.276,True)
    m(head,'BroadLilacMuzzle',lilac,(0,-.923,1.162),(.451,.242,.220),.156)
    for s in (-1,1):
        eye(head,s,s*.283,-1.002,1.466,.88,iris)
        m(head,f'LilacCheek{s}',pink,(s*.464,-.855,1.253),(.121,.073,.064))
        m(head,f'DragonNostril{s}',plum,(s*.162,-1.145,1.233),(.048,.022,.027))
        bent(head,f'IvoryHorn{s}',horn,[(s*.416,-.229,1.627,.143),(s*.494,-.15,1.861,.119),(s*.488,-.071,2.032,.075),(s*.406,-.007,2.148,.018)],10,True)
        f=control(f'Hock{s}',(s*.35,.22,.46),torso)
        m(f,f'Haunch{s}',purple,(s*.409,.239,.385),(.263,.325,.296),.182,True)
        m(f,f'Foot{s}',plum,(s*.416,.015,.167),(.245,.308,.163),.12)
        for j in range(3): m(f,f'Toe{s}_{j}',horn,(s*.416+(j-1)*.101,-.241,.148),(.057,.095,.056))
        a=control(f'Arms{s}',(s*.33,-.31,.92),torso)
        pill(a,f'Mitten{s}',purple,(s*.413,-.479,.692),(.17,.182,.255),s*.36)
        W=control(f'Wing{s}',(s*.445,.24,1.018),torso)
        wing=[(s*.408,.24,1.04),(s*.619,.24,1.48),(s*.961,.23,1.782),(s*1.32,.24,1.99),(s*1.408,.246,1.918),(s*1.35,.25,1.58),(s*1.255,.27,1.29),(s*1.105,.272,1.36),(s*.939,.275,1.126),(s*.793,.277,1.216),(s*.620,.278,.986)]
        fin(W,f'WingOutline{s}',plum,wing,(0,1,0),.112)
        inset(W,f'PinkWingMembrane{s}',pink,wing,(0,1,0),.80)
        for idx,pt in enumerate((wing[4],wing[6],wing[8])):
            x,y,z=pt
            bent(W,f'WingSpar{s}_{idx}',plum,[(s*.5,.164,1.085,.041),(s*(abs(x)*.7+.12),.164,(1.1+z)*.5,.030),(x*.966,.171,z*.974,.014)],8,True)
        motion.extend([(W,lambda t,k,s=s:((.055*sin(3*t),s*(.14*sin(4*t)+.29*exact(k,81,12)*sin(8*t)),s*(.29+.27*sin(4*t+.9)-.25*exact(k,84,15))),(0,0,0))),
                       (f,lambda t,k,s=s:((-.20*exact(k,83,12),0,0),(0,0,.022*exact(k,84,14)))),
                       (a,lambda t,k,s=s:((-.17*sin(2*t+.3),s*.2*exact(k,83,13),0),(0,0,0)))])
    bent(head,'SleepySmile',plum,[(-.158,-1.125,1.106,.018),(-.073,-1.159,1.073,.018),(.053,-1.165,1.063,.019),(.162,-1.132,1.112,.018)],9,True)
    tail=control('TailBase',(0,.51,.55),torso)
    bent(tail,'TailTrunk',purple,[(0,.51,.55,.216),(.03,.75,.441,.19),(.15,1.012,.411,.151),(.34,1.221,.49,.119)],10,True)
    tip=control('TailTip',(.338,1.212,.49),tail)
    bent(tip,'CurlTailTip',purple,[(.32,1.19,.48,.123),(.58,1.30,.58,.10),(.80,1.306,.765,.07),(.892,1.207,.91,.028)],10,True)
    fin(tip,'TailFin',pink,[(.73,1.287,.69),(.82,1.30,.965),(.94,1.213,1.082),(.997,1.127,.94),(.922,1.112,.805)],(0,1,0),.069)
    for idx,(y,z) in enumerate(((.28,1.29),(.43,1.20),(.593,1.055))):
        fin(torso,f'DorsalSpine{idx}',pink,[(0,y-.11,z-.09),(0,y+.035,z+.17),(0,y+.155,z-.09)],(1,0,0),.118)
    motion.extend([(torso,lambda t,k:((.036*sin(2*t)-.16*exact(k,84,10),.044*sin(t),.075*sin(t)),(0,0,.31*exact(k,84,15)))),
                   (head,lambda t,k:((.046*cos(2*t)+.14*exact(k,81,16),.10*sin(t),.10*sin(t+.6)),(0,0,0))),
                   (tail,lambda t,k:((-.10*sin(2*t),0,.22*sin(2*t-.35)),(0,0,0))),
                   (tip,lambda t,k:((-.153*sin(2*t-.9),.04*sin(t),.29*sin(2*t-.8)),(0,0,0)))])
for frame in range(1,146):
    k=(frame-1)%144; t=tau*k/144
    for ctrl, fn in motion:
        r,delta=fn(t,k); pose(ctrl,frame,r,delta)
    for ctrl,s in eyes:
        pose(ctrl,frame,(0,0,s*.23))
        bl=min(abs(k-32),abs(k-112))
        ctrl.scale=(1,1,max(.10,1-.90*exp(-(bl/1.7)**2)))
        ctrl.keyframe_insert('scale',frame=frame)
studs.finish(broad,args.out,pitch=.15,strength=.56)
finish(args,peak)

