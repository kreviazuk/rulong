"""Build the new walkable rooms. Compact interiors stay in place for missions."""
from pathlib import Path
import json
import mesh
from houses import NAMES

ROOT=Path(__file__).resolve().parents[1]

def build(room):
    if room==4:
        import visit_bakery
        return visit_bakery.build()
    if room==10:
        import visit_florist
        return visit_florist.build()
    if room==11:
        import visit_diner
        return visit_diner.build()
    import visit_town
    return visit_town.build(room)

def check(name,stops):
    assert 1<=sum('stand' in s for s in stops)<=8
    for i,row in enumerate(stops):
        if 'stand' not in row:
            assert all('stand' not in other for other in stops[i:]), name
        else:
            assert all(row.get(k) for k in ('zh','en','line','cn')), row
        assert len(row['box'])==5 and min(row['box'][2:])>0, row
    for x,z in [[0,4.6],[0,6.86]]+[s['stand'] for s in stops if 'stand' in s]:
        assert -8.1<=x<8.1 and 0<=z<7.45,(name,x,z)
        for s in stops:
            cx,cz,w,d,_=s['box']
            assert abs(cx-x)>w/2+.4 or abs(cz-z)>d/2+.4,(name,x,z,s)

def generate(ids):
    plans={}
    for i in ids:
        key=NAMES[i]
        model,stops=build(i)
        check(key,stops)
        mesh.out=ROOT/'assets'/'venues'/key/'interior'
        mesh.out.mkdir(parents=True,exist_ok=True)
        triangles=model.save('visit')
        plans[key]=stops
        print(key,triangles,'triangles',sum('stand' in s for s in stops),'stops')
    lines=[json.dumps(key)+':['+',\n'.join(json.dumps(row,ensure_ascii=False,separators=(',',':')) for row in rows)+']' for key,rows in plans.items()]
    (ROOT/'data'/'visits.json').write_text('{\n'+',\n'.join(lines)+'\n}\n',encoding='utf-8')

if __name__=='__main__':
    generate([i for i in range(1,len(NAMES)) if i!=2])
