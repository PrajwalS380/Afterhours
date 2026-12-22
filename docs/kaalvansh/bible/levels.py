"""720 levels = 720 minutes on the dial. Level n gives the clock minute 3:17 + n."""
import pathlib, sys
H = pathlib.Path(__file__).parent; sys.path.insert(0, str(H.parent))
import content
OLD = {n: [x.split("|") for x in m.strip().split("\n")] for n, _, _, _, m in content.LANDS}
def load():
    lands = [dict(name="Kalapur", start=1, hour="III", line="The city of rain where the clock stopped.", m=[list(x) for x in OLD["Kalapur"]])]
    for f in "abc":
        for line in (H / f"levels_{f}.txt").read_text().splitlines():
            if not line.strip(): continue
            if line[0] == "@":
                n, s, h, t = line[1:].split("|"); lands.append(dict(name=n, start=int(s), hour=h, line=t, m=[]))
            elif line[0] == "*":
                k = line[1:]
                if k.startswith("12:"):
                    a, b = map(int, k[3:].split("-")); lands[-1]["m"] += [list(x) for x in OLD["The Twelfth Hour"][a:b]]
                else: lands[-1]["m"] += [list(x) for x in OLD[{"Himavat": "The Himavat crossing"}.get(k, k)]]
            else: lands[-1]["m"].append(line.split("|"))
    for l in lands: l['m'].sort(key=lambda m: m[0].startswith('The keeper of') and l['hour'] in 'IV V VI VII VIII IX X XI I II'.split())
    return lands
def clock(n):
    t = (3 * 60 + 17 + n) % 720; return f"{t//60 or 12}:{t%60:02d}"
if __name__ == "__main__":
    L = load(); at = 1; seen = {}
    for l in L:
        print(f"{l['name']:22} says {l['start']:3} is {at:3}  count {len(l['m'])}  reaches {clock(at+len(l['m'])-1)}", "" if at == l["start"] else "<<<<")
        for m in l["m"]:
            assert len(m) == 2, m
            if m[0] in seen: print("  DOUBLE", m[0])
            seen[m[0]] = 1
        at += len(l["m"])
    print("total", at - 1)
