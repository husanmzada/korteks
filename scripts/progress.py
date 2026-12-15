import json, re, sys, time, os
R = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "target/neyron")
DEC = json.JSONDecoder()

def envelopes(text):
    for key in ("pickle", "testCase", "testCaseStarted", "testStepFinished", "testCaseFinished"):
        for m in re.finditer(r'\{"' + key + r'":', text):
            try:
                obj, _ = DEC.raw_decode(text, m.start())
                yield key, obj[key]
            except Exception:
                pass

seen, started_at = set(), time.time()
print("watching " + R, flush=True)
while True:
    try:
        text = open(R + "/report.html", encoding="utf-8", errors="ignore").read()
    except FileNotFoundError:
        text = ""
    names, cases, starts, worst, done = {}, {}, {}, {}, []
    rank = {"PASSED": 0, "SKIPPED": 1, "UNDEFINED": 2, "PENDING": 2, "AMBIGUOUS": 3, "FAILED": 4}
    for key, o in envelopes(text):
        if key == "pickle": names[o["id"]] = o["name"]
        elif key == "testCase": cases[o["id"]] = o["pickleId"]
        elif key == "testCaseStarted": starts[o["id"]] = o["testCaseId"]
        elif key == "testStepFinished":
            st = o["testStepResult"]["status"]; sid = o["testCaseStartedId"]
            if rank.get(st, 0) > rank.get(worst.get(sid, "PASSED"), 0): worst[sid] = st
        elif key == "testCaseFinished": done.append(o["testCaseStartedId"])
    for sid in done:
        if sid in seen: continue
        seen.add(sid)
        name = names.get(cases.get(starts.get(sid)), "?")
        mark = "✅" if worst.get(sid, "PASSED") == "PASSED" else "❌"
        print(f"{mark} {name}  ({len(seen)}/{len(names) or '?'}, {int(time.time()-started_at)//60} min)", flush=True)
    finished = os.path.exists(R + "/report.json") and os.path.getsize(R + "/report.json") > 0
    if finished:
        print("run finished", flush=True); break
    time.sleep(20)
