"""Render the deck (deck.json, deck.css, slides/*.html) to slides.html for printing,
and write speaker-notes.md.  python3 build_pdf.py <source folder> <output folder>"""
import json, re, sys, os, math, html
L, O = sys.argv[1], sys.argv[2]          # live project folder, output folder
d = json.load(open(L + "/deck.json")); css = open(L + "/deck.css").read()
blob = {"b6d371a75f763a22bf899f3270f6e19f": "img/fig5.png", "d11f572120c0cf953786a1bc5e5c5219": "img/chart_cost.png"}
C = "#3B4044"
def arrow(x1, y1, x2, y2, head=True):
    s = '<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="%s" stroke-width="2"/>' % (x1, y1, x2, y2, C)
    if head:
        a = math.atan2(y2 - y1, x2 - x1); k = 14
        p = [(x2, y2), (x2 - k*math.cos(a-0.4), y2 - k*math.sin(a-0.4)), (x2 - k*math.cos(a+0.4), y2 - k*math.sin(a+0.4))]
        s += '<polygon points="%s" fill="%s"/>' % (" ".join("%.1f,%.1f" % q for q in p), C)
    return s
def conn(m):
    t = m.group(0); g = lambda k: re.search(k + r'="([\d.]+)"', t)
    if g("x1"):
        x1, y1, x2, y2 = (float(g(k).group(1)) for k in ("x1", "y1", "x2", "y2"))
        return '<svg style="position:absolute;left:0;top:0;overflow:visible" width="1" height="1">%s</svg>' % arrow(x1, y1, x2, y2, 'head="none"' not in t)
    w = float(re.search(r'width:(\d+)px', t).group(1))
    return '<svg width="%d" height="20" style="flex-shrink:0;align-self:center">%s</svg>' % (w, arrow(0, 10, w - 1, 10))
base = """@page { size: 1920px 1080px; margin: 0 } * { margin: 0 } body { margin: 0 }
body > section { width: 1920px !important; height: 1080px !important; overflow: hidden; box-sizing: border-box; position: relative; page-break-after: always }
aside { display: none !important } h1{font-size:96px;font-weight:600} h2{font-size:64px;font-weight:600} h3{font-size:44px;font-weight:600}
table { width: 100%; border-collapse: separate; border-spacing: 0; border: solid #0003; border-width: 2px 0 0 2px }
th, td { padding: .35em .6em; text-align: left; border: solid #0003; border-width: 0 2px 2px 0 }
.pg { position:absolute; right:64px; bottom:40px; font-size:22px; color:#8A9196; font-family:'DM Sans',sans-serif }"""
fonts = "".join('<link rel="stylesheet" href="%s">' % f["href"] for f in d["faces"].values())
body, notes = [], ["# Speaker notes\n"]
for i, sid in enumerate(d["order"], 1):
    h = open(L + "/slides/%s.html" % sid).read()
    h = re.sub(r'/_blob/([0-9a-f]{32})', lambda m: blob[m.group(1)], h)
    h = re.sub(r'<x-connector[^>]*>\s*</x-connector>', conn, h)
    n = re.search(r'<aside>(.*?)</aside>', h, re.S)
    title = re.sub(r'<[^>]+>', '', re.search(r'<h[12][^>]*>(.*?)</h[12]>', h, re.S).group(1))
    notes.append("## %d. %s\n\n%s\n" % (i, html.unescape(title), html.unescape(n.group(1)).strip() if n else ""))
    body.append(h)
open(O + "/slides.html", "w").write('<!doctype html><html><head><meta charset="utf-8">%s<style>%s\n%s</style></head><body>%s</body></html>' % (fonts, base, css, "\n".join(body)))
open(O + "/speaker-notes.md", "w").write("\n".join(notes))
