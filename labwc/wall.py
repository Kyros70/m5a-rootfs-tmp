import random
W,H=1612,720
random.seed(5)
s=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"><defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a14b8"/><stop offset="1" stop-color="#4a22d0"/></linearGradient><radialGradient id="g"><stop offset="0" stop-color="#e0a0ff" stop-opacity=".8"/><stop offset="1" stop-color="#e0a0ff" stop-opacity="0"/></radialGradient></defs><rect width="100%" height="100%" fill="url(#s)"/><ellipse cx="840" cy="390" rx="520" ry="260" fill="url(#g)"/>'
waves=[([(0,60),(300,150),(620,300),(850,470),(1150,590),(1612,520)],'#6a1f78','#3a1270'),
([(0,190),(350,290),(640,400),(900,600),(1250,640),(1612,560)],'#4c1480','#2c0c66'),
([(0,340),(330,430),(640,520),(980,680),(1612,640)],'#2e0c66','#1c0848'),
([(0,500),(360,560),(700,690),(1000,760),(1612,740)],'#1c0744','#12042e'),
([(0,640),(400,700),(720,800),(1612,800)],'#10032a','#0a021c')]
for i,(p,a,b) in enumerate(waves):
    d=f'M{p[0][0]} {p[0][1]}'
    for (x0,y0),(x1,y1) in zip(p,p[1:]):
        m=(x0+x1)//2
        d+=f' C{m} {y0+random.randint(-20,20)} {m} {y1} {x1} {y1}'
    s+=f'<linearGradient id="w{i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset=".6" stop-color="{b}"/></linearGradient><path d="{d} L{W} {H} L0 {H}Z" fill="url(#w{i})"/>'
print(s+'</svg>')
