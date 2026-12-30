#!/usr/bin/env python3
"""API 접속 진단 (수동 실행 전용). 키는 출력하지 않는다."""
import datetime, http.client, json, os, socket, sys, time, urllib.parse, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fetch as F

KST = datetime.timezone(datetime.timedelta(hours=9))
day = (datetime.datetime.now(KST).date() - datetime.timedelta(days=1)).isoformat()
key = F.KEY if "%" in F.KEY else urllib.parse.quote(F.KEY, safe="")
u = urllib.parse.urlsplit(F.BASE)

def path(page, n):
    q = {"cond[whsl_mrkt_cd::EQ]": "110001", "cond[trd_clcln_ymd::EQ]": day, "pageNo": page, "numOfRows": n, "returnType": "json"}
    return u.path + "?serviceKey=" + key + "&" + urllib.parse.urlencode(q)

def show(tag, t0, raw=None, err=None, extra=""):
    dt = time.time() - t0
    if err is not None:
        print("%s  %5.1fs  오류: %s" % (tag, dt, F.mask(str(err))[:120]), flush=True); return
    try:
        b = json.loads(raw)["response"]["body"]; rows = len(F.rows_of(b))
        print("%s  %5.1fs  행 %d / 전체 %s  %dKB %s" % (tag, dt, rows, b.get("totalCount"), len(raw) // 1024, extra), flush=True)
    except Exception as e:
        print("%s  %5.1fs  해석 실패: %s | %s" % (tag, dt, e, F.mask(raw[:150])), flush=True)

print("대상 날짜", day, "| 호스트", u.netloc, socket.gethostbyname_ex(u.hostname)[2], flush=True)
try:
    print("러너 위치:", urllib.request.urlopen("https://ipinfo.io/json", timeout=10).read().decode()[:300].replace("\n", " "), flush=True)
except Exception as e:
    print("러너 위치 확인 실패", e)

print("\n[1] 새 연결로 연속 12회 (지금 방식)")
for i in range(12):
    t0 = time.time()
    try:
        req = urllib.request.Request("https://" + u.netloc + path(i + 1, 1000), headers={"User-Agent": "marketprices/1.0"})
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read().decode("utf-8", "replace"); hd = dict(r.headers) if i == 0 else None
        show(" %2d" % (i + 1), t0, raw)
        if hd: print("     헤더:", {k: v for k, v in hd.items() if k.lower() not in ("set-cookie",)}, flush=True)
    except Exception as e:
        show(" %2d" % (i + 1), t0, err=e)

print("\n[2] 연결 하나를 계속 쓰기 (keep-alive) 12회")
conn = None
for i in range(12):
    t0 = time.time()
    try:
        if conn is None:
            conn = http.client.HTTPSConnection(u.hostname, timeout=60)
        conn.request("GET", path(i + 1, 1000), headers={"User-Agent": "marketprices/1.0", "Connection": "keep-alive"})
        r = conn.getresponse(); raw = r.read().decode("utf-8", "replace")
        show(" %2d" % (i + 1), t0, raw, extra="(연결 유지: %s)" % (r.getheader("Connection") or "-"))
    except Exception as e:
        show(" %2d" % (i + 1), t0, err=e)
        try: conn.close()
        except Exception: pass
        conn = None

print("\n[3] 새 연결 + 호출 사이 1.5초 쉬기 12회")
for i in range(12):
    time.sleep(1.5); t0 = time.time()
    try:
        c = http.client.HTTPSConnection(u.hostname, timeout=60)
        c.request("GET", path(i + 1, 1000), headers={"User-Agent": "marketprices/1.0"})
        raw = c.getresponse().read().decode("utf-8", "replace"); c.close()
        show(" %2d" % (i + 1), t0, raw)
    except Exception as e:
        show(" %2d" % (i + 1), t0, err=e)

print("\n[4] 한 번에 더 많이 받기")
for n in (3000, 5000, 10000, 30000):
    time.sleep(1.5); t0 = time.time()
    try:
        c = http.client.HTTPSConnection(u.hostname, timeout=120)
        c.request("GET", path(1, n), headers={"User-Agent": "marketprices/1.0"})
        raw = c.getresponse().read().decode("utf-8", "replace"); c.close()
        show(" numOfRows=%d" % n, t0, raw)
    except Exception as e:
        show(" numOfRows=%d" % n, t0, err=e)
