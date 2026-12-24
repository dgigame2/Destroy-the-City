"""Mochi, a moon moth with paired stained-glass wings. Run in a fresh Blender background process."""
import sys
from pathlib import Path
from math import sin,cos,tau,exp
sys.path.insert(0,str(Path(__file__).resolve().parent))
from petkit import start,control,mass,plate,taper,material,pose,finish

args=start('Mochi')
plum=material('Night','352047')
ink=material('Ink','170F2C',rough=.23)
silk=material('Vanilla','FFF3CA')
rose=material('Peach','FF7286')
berry=material('Raspberry','AE2158')
sea=material('Opal','25D7C9',.20)
pool=material('Ocean','08558A')
sun=material('Honey','FFB137',.12,.32)
light=material('Moon','FFF6A6',1.4)
snow=material('Glint','FFFFFF',2)
body=control('Float',(0,0,1.13))
head=control('Head',(0,-.23,1.35),body)
mass(body,'Belly',plum,(0,.06,1.07),(.57,.52,.68),.39)
mass(body,'Bib',silk,(0,-.28,1),(.42,.27,.51))
for i,z in enumerate((.86,1.124)):
    mass(body,'Band'+str(i),sun if i else rose,(0,.074,z),(.584,.53,.060),.055)
mass(head,'Head',silk,(0,-.34,1.98),(1.01,.73,.73),.46)
def star(parent,name,c,x,y,z,r):
    plate(parent,name,c,[(x+sin(i*tau/8)*r*(.35 if i%2 else 1),
                         z+cos(i*tau/8)*r*(.35 if i%2 else 1)) for i in range(8)],y,.026)

wings=[]
for s,label in [(-1,'R'),(1,'L')]:
    eye=control('Blink_'+label,(s*.435,-1.07,1.93),head)
    for name,c,dx,y,z,w,d,h in [
        ('Kohl',ink,0,-1.061,1.93,.247,.084,.311),
        ('Iris',pool,0,-1.104,1.918,.212,.074,.273),
        ('Water',sea,0,-1.131,1.85,.187,.063,.195),
        ('Pupil',ink,0,-1.171,1.982,.171,.053,.19),
        ('Catch',snow,.083,-1.209,1.872,.034,.029,.034)]:
        mass(eye,label+name,c,(s*.435+dx,y,z),(w,d,h),n=18)
    star(eye,label+'Spark',snow,s*.435-.056,-1.220,2.054,.092)
    mass(head,label+'Closed',ink,(s*.435,-1.067,1.94),(.178,.019,.028))
    mass(head,label+'Blush',rose,(s*.657,-1.027,1.712),(.153,.05,.06))
    taper(head,label+'Smile',plum,[(0,-1.08,1.827,.02),(s*.055,-1.084,1.774,.023),
          (s*.106,-1.083,1.78,.021),(s*.153,-1.079,1.824,.013)])
    feel=control('Feeler_'+label,(s*.38,-.28,2.59),head)
    taper(feel,label+'Antenna',plum,[(s*.38,-.28,2.59,.06),(s*.48,-.24,2.91,.051),
          (s*.67,-.22,3.115,.045),(s*.91,-.22,3.16,.035)])
    mass(feel,label+'Tip',sun,(s*.91,-.22,3.16),(.147,.116,.147))
    star(feel,label+'Dew',light,s*.91,-.334,3.16,.092)
    hand=control('Hand_'+label,(s*.436,-.17,1.22),body)
    mass(hand,label+'Mitten',silk,(s*.574,-.298,1.004),(.18,.195,.309),.15)
    mass(body,label+'Foot',rose,(s*.30,-.054,.48),(.214,.287,.20),.14)
    for j in range(3):
        mass(body,label+'Ruff'+str(j),rose,(s*(.115+.172*j),-.517+.074*j,1.20+.04*j),(.213,.173,.186))
    wing=control('Wing_'+label,(s*.36,.36,1.38),body)
    upper=[(.32,1.42),(.77,2.15),(1.27,2.77),(2.10,3.18),(2.31,3.11),
           (2.25,2.47),(2.04,2.04),(1.72,1.97),(1.61,1.73),(.77,1.33)]
    lower=[(.37,1.4),(1.60,1.84),(2.01,1.39),(1.86,.99),(1.51,1.02),
           (1.39,.68),(1.02,.53),(.64,.85)]
    for panel,path,center,color in [('Fore',upper,(1.54,2.3),sea),('Hind',lower,(1.21,1.29),rose)]:
        for k,(scale,mat) in enumerate([(1,plum),(.91,sun),(.84,pool if panel=='Fore' else berry),(.68,color)]):
            outline=[(s*(center[0]+(x-center[0])*scale),center[1]+(z-center[1])*scale) for x,z in path]
            plate(wing,label+panel+str(k),mat,outline,.409,.13+.042*k)
    for side in (-1,1):
        for index,(x,z,r) in enumerate([(1.76,2.55,.225),(1.29,1.22,.143)]):
            y=.409+.16*side
            mass(wing,label+'Spot',plum,(s*x,y,z),(r,.037,r))
            star(wing,label+'Star',light,s*x,y+.039*side,z,r*.82)
        for i in range(3):
            mass(wing,label+'Pearl',silk,(s*(1.37+i*.16),.409+.134*side,2.13-.035*i),(.051,.032,.051),n=10)
    wings.append((s,wing,eye,feel,hand))

mass(body,'Clasp',sun,(0,-.69,1.11),(.189,.088,.189))
mass(body,'Jewel',sea,(0,-.762,1.11),(.128,.057,.128))
star(body,'Glint',snow,-.024,-.812,1.145,.057)
for i in range(3):
    mass(head,'Fringe'+str(i),rose,((i-1)*.16,-.615,2.61+.08*(i==1)),(.153,.18,.205))
star(head,'Moon',sun,0,-1.04,2.36,.165)
star(head,'Moonlight',light,0,-1.06,2.36,.101)

# Include the repeated pose for interpolation. Output frames stop one frame earlier.
for frame in range(1,146):
    k=(frame-1)%144
    t=tau*k/144
    dip=exp(-((k-65)/6)**2)
    rise=exp(-((k-84)/10)**2)
    flap=cos(6*t)
    pose(body,frame,(.052*sin(3*t)+.095*dip,.047*sin(2*t),.10*sin(t)),(.063*sin(t),0,.126+.067*sin(6*t)-.13*dip+.32*rise))
    pose(head,frame,(.06*sin(3*t-.6),.17*sin(2*t-.31),.14*cos(t+.2)))
    for s,wing,eye,feel,hand in wings:
        pose(wing,frame,(0,-s*(.048*sin(6*t)+.14*rise),s*(.47+.37*flap+.21*dip-.18*rise)))
        pose(eye,frame,offset=(0,.30 if min(abs(k-b) for b in (27,65,120))<=1 else 0,0))
        pose(feel,frame,(.13*sin(6*t-.93),s*(.14*cos(3*t-.9)+.15*dip),0))
        pose(hand,frame,(-.16+.15*sin(6*t-.72),-s*(.16+.90*rise),0))
# Use a separate material on broad surfaces. The eyes, gold, feet and trim stay smooth.
import bpy, studs
studded=[o for o in bpy.context.scene.objects if o.type=='MESH' and
         o.name[3:] in {'Head','Belly','LFore3','RFore3','LHind3','RHind3'}]
assert len(studded)==6
studs.finish(studded,args.out,pitch=.225,strength=.74)
finish(args,85)
