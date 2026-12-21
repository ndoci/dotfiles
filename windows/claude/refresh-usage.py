import os, re, subprocess, time
D = os.path.expanduser("~/.claude")
CACHE, LOCK = D + "/usage-cache", D + "/usage-refresh.lock"
try:
    try:  # O_EXCL = atomic lock; steal if stale (>60s)
        if time.time() - os.path.getmtime(LOCK) > 60:
            os.remove(LOCK)
    except OSError:
        pass
    os.close(os.open(LOCK, os.O_CREAT | os.O_EXCL | os.O_WRONLY))
    try:
        out = subprocess.run(["claude", "-p", "/usage"], capture_output=True, text=True, encoding="utf-8", errors="replace",
                             stdin=subprocess.DEVNULL, timeout=45,
                             creationflags=0x08000000, shell=False).stdout
        f = re.search(r"Current session:\s*(\d+)%", out)
        s = re.search(r"Current week \(all models\):\s*(\d+)%", out)
        # use the reset time exactly as /usage prints it (e.g. "11:10am")
        m = re.search(r"Current session:[^\n]*?resets\s+[^\n]*?(\d{1,2}(?::\d\d)?\s*[ap]m)", out, re.I)
        reset = m.group(1).replace(" ", "").lower() if m else ""
        if f and s:
            tmp = CACHE + ".tmp%d" % os.getpid()
            with open(tmp, "w") as fh:
                fh.write("5h: %s%% | 7d: %s%%|%d|%s" % (f.group(1), s.group(1), time.time(), reset))
            os.replace(tmp, CACHE)
    finally:
        os.remove(LOCK)
except Exception:
    pass
