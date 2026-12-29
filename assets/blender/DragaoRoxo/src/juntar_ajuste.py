import json,os
c=json.load(open('cameras.json'));p=json.load(open('poses.json'))
for v in 'FSQ':
    if os.path.exists(f'aj_{v}.json'):
        a=json.load(open(f'aj_{v}.json')); c[v]=a['cam']; p[v]=a['rot']; os.remove(f'aj_{v}.json')
        if v=='S': c['D']=[-c['S'][0]]+c['S'][1:4]+[-c['S'][4],c['S'][5]]; p['D']={(k[:-1]+('R' if k[-1]=='L' else 'L') if k[-2:] in('.L','.R') else k):[x[0],-x[1],-x[2]] for k,x in p['S'].items()}
json.dump(c,open('cameras.json','w'),indent=1);json.dump(p,open('poses.json','w'),indent=1)
