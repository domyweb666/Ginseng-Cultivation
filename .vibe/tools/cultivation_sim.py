import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
import math
D=10; C=[0,50,150,300,500,750]; K=300
TH=[0,60,300, 700,1100,1650, 2300,3400,4700, 6300,7700,9300, 11000,12500,14000, 15500,18000,21000]
R=['築基','金丹','元嬰','化神','渡劫','飛升']; ST=['初','中','後']
def lv(t,times): return sum(1 for x in times if t>=x)
def pts(kind,t):
    if kind=='avg': days=156*t; mv=[(0.05,0.5,1.75,4.5,99)]*6; f=18.0+2.2*(1-math.exp(-t/1.5))
    elif kind=='keen': days=234*t; mv=[(0.02,0.3,1.0,2.5,5.0)]*4+[(0.02,0.3,1.0,2.5,99)]*4; f=18.5+3.3*(1-math.exp(-t/1.5))
    elif kind=='days': return D*156*t
    elif kind=='nofat': days=156*t; mv=[(0.05,0.5,1.75,4.5,99)]*6; f=17.5
    return D*days+sum(C[lv(t,m)] for m in mv)+K*max(0,f-17.5)
def fmt(t):
    if t is None: return '—'
    if t<0.08: return f'{round(t*52)}週'
    if t<1: return f'{t*12:.0f}月'
    return f'{t:.1f}年'
for kind,name in [('avg','普通'),('keen','勤'),('nofat','沒體魄分'),('days','只有天數')]:
    row=[]
    for i,th in enumerate(TH):
        t=0; hit=None
        while t<45:
            if pts(kind,t)>=th: hit=t; break
            t+=0.005
        row.append(fmt(hit))
    print(name)
    for r in range(6): print('  ',R[r],' / '.join(row[r*3:r*3+3]))
