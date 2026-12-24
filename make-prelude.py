import sys
def comp(f,i):
    n=f"{f}Part{i}"
    return f'''component {n}(title, count = {i%7}, tint = "accent", selected = false, items = [1, 2, 3]) {{
    VStack(spacing: {4+i%5}, alignment: .leading) {{
        if selected {{
            Text("\\(title) is selected, \\(count) of {i}").font(size: {12+i%6}).weight(.bold).color(tint)
        }} else {{
            Text("\\(title): \\(count + {i})").font(size: {12+i%6}).color(.secondary)
        }}
        for item in items {{
            HStack(spacing: 6) {{
                Text("Row \\(item) of \\(title)").fillWidth()
                Text("\\(item * {i+1})").color(tint)
            }}.padding({2+i%4})
        }}
        Spacer()
    }}.padding({8+i%9}).background("surface")
}}
'''
def part(f,size):
    out=[f"let {f}Gap = {len(f)}\n"]; n=0; i=0
    while n<size:
        c=comp(f,i); out.append(c); n+=len(c); i+=1
    return "".join(out)
total=1_200_000
fam=40
each=total//(fam+4)
s=part("Core",each*4)
for k in range(fam): s+=f"\n//@family fam{k:02d}\n"+part(f"Fam{k:02d}",each)
open(sys.argv[1],"w").write(s); print(len(s))
