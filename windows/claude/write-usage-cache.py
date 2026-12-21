import datetime, json, os, sys, time
CACHE = os.path.expanduser("~/.claude/usage-cache")
try:
    rl = json.load(sys.stdin).get("rate_limits") or {}
    f = (rl.get("five_hour") or {}).get("used_percentage")
    s = (rl.get("seven_day") or {}).get("used_percentage")
    ra = (rl.get("five_hour") or {}).get("resets_at")  # epoch; payload has no text form
    reset = datetime.datetime.fromtimestamp(ra).strftime("%I:%M%p").lower().lstrip("0") if ra else ""
    if f is not None and s is not None:
        tmp = CACHE + ".tmp%d" % os.getpid()
        with open(tmp, "w") as fh:
            fh.write("5h: %d%% | 7d: %d%%|%d|%s" % (round(f), round(s), time.time(), reset))
        os.replace(tmp, CACHE)
except Exception:
    pass
