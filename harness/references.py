"""Search Poly Haven textures or review a reference brief against two renders."""
import argparse, json, urllib.request, urllib.parse, html
from pathlib import Path

def brief(path):
    data=json.loads(Path(path).read_text(encoding="utf-8"))
    if not isinstance(data,list) or len(data)<2:
        raise ValueError("Provide at least two reference records")
    for ref in data:
        if not all(isinstance(ref.get(k),str) and ref[k].strip() for k in ("url","observation","application","check")):
            raise ValueError("Missing source, observation, application or check")
        url=urllib.parse.urlsplit(ref["url"])
        if url.scheme!="https" or not url.hostname:
            raise ValueError("Use public HTTPS sources")
    return data

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("query",nargs="+")
    args=p.parse_args()
    req=urllib.request.Request("https://api.polyhaven.com/assets?t=textures",headers={"User-Agent":"GodoFX-Studio/1.0 (github.com/woong020477/godofx-studio)"})
    with urllib.request.urlopen(req,timeout=30) as stream:
        library=json.load(stream)
    matches=[]
    for slug,asset in library.items():
        terms=" ".join([slug.replace("_"," "),asset["name"],*asset.get("tags",[]),*asset.get("categories",[])]).lower()
        if all(word.lower() in terms for word in args.query):
            matches.append({"title":asset["name"],"url":"https://polyhaven.com/a/"+slug})
    print(json.dumps(matches[:30],indent=2))


def board(dst,refs,frames):
    """Link human review criteria to captured frames without fetching third-party media."""
    esc=html.escape
    blocks=[]
    for r in refs:
        blocks.append(f'<article><a href="{esc(r["url"])}" rel="noreferrer">{esc(r["url"])}</a><p>{esc(r["observation"])}</p><p>{esc(r["application"])}</p><strong>{esc(r["check"])}</strong></article>')
    links=" ".join(f'<a href="{n:04d}.png">F{n}</a>' for n in frames)
    page='<!doctype html><meta charset="utf-8"><title>GodoFX review</title><style>body{max-width:1152px;margin:auto;background:#101526;color:#eee;font:16px system-ui}a{color:#70efda}article{padding:16px;border-bottom:1px solid #47516b}img{width:100%}</style><h1>GodoFX · Reference review</h1><a href="preview.mp4">Playback</a> '+links+'<img src="sheet.png" alt="Captured frames">'+"".join(blocks)
    (dst/"review.html").write_text(page,encoding="utf-8")
