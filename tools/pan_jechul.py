# 길눈 새 판을 애플 심사에 내기 1.0 (빌드 261217-PJ1, 대클 — 이사장님 지시 2026-12-17 「오후 2시에 깃허브 올리는것으로하고 스토어에도 올리자」)
# BOGI=1 이면 살피기만 하고 아무것도 바꾸지 않음. 이미 심사 중인 판이 있거나 빌드가 처리되지 않았으면 내지 않고 멈춤.
import os, time, json, sys, urllib.request, urllib.parse, urllib.error, jwt
kid, iss = os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"]
key = open(os.path.expanduser("~/private_keys/AuthKey_%s.p8" % kid)).read()
PAN, BILD, BOGI = os.environ["PAN"], os.environ.get("BILD", ""), os.environ.get("BOGI", "1") != "0"
SAE = os.environ.get("SAEROUN", "").replace("\\n", "\n")
def mal(bang, gil, q=None, mom=None):
    t = jwt.encode({"iss": iss, "iat": int(time.time()), "exp": int(time.time()) + 600, "aud": "appstoreconnect-v1"}, key, algorithm="ES256", headers={"kid": kid, "typ": "JWT"})
    u = "https://api.appstoreconnect.apple.com/v1/" + gil + (("?" + urllib.parse.urlencode(q)) if q else "")
    r = urllib.request.Request(u, data=json.dumps(mom).encode() if mom is not None else None, method=bang, headers={"Authorization": "Bearer " + t, "Content-Type": "application/json"})
    try:
        b = urllib.request.urlopen(r, timeout=120).read(); return json.loads(b) if b else {}
    except urllib.error.HTTPError as e:
        print("애플이 거절함", bang, gil, e.read().decode()[:1500]); sys.exit(1)
ap = mal("GET", "apps", {"filter[bundleId]": os.environ["BUNDLE"]})["data"][0]; A = ap["id"]
print("앱", ap["attributes"]["name"])
vs = mal("GET", "apps/%s/appStoreVersions" % A, {"limit": "10", "filter[platform]": "IOS"})["data"]
for v in vs: print("판", v["attributes"]["versionString"], v["attributes"]["appStoreState"], "출시 방식", v["attributes"].get("releaseType"))
bs = mal("GET", "builds", {"filter[app]": A, "filter[preReleaseVersion.version]": PAN, "sort": "-uploadedDate", "limit": "5"})["data"]
for b in bs: print("빌드", b["attributes"]["version"], b["attributes"]["processingState"], b["attributes"]["uploadedDate"])
MAK = {"WAITING_FOR_REVIEW", "IN_REVIEW", "PENDING_DEVELOPER_RELEASE", "PENDING_APPLE_RELEASE", "PROCESSING_FOR_APP_STORE"}
mak = [v for v in vs if v["attributes"]["appStoreState"] in MAK]
if mak: print("이미 심사·출시를 기다리는 판이 있음:", mak[0]["attributes"]["versionString"])
if os.environ.get("BOGI") == "chulsi":   # 이미 심사에 낸 판의 출시 방식만 바꿈(이사장님 12-18 9시 4분 「통과되면 바로 공개」)
    v = next(x for x in vs if x["attributes"]["versionString"] == PAN)
    mal("PATCH", "appStoreVersions/" + v["id"], mom={"data": {"type": "appStoreVersions", "id": v["id"], "attributes": {"releaseType": os.environ["CHULSI"]}}})
    v = mal("GET", "appStoreVersions/" + v["id"])["data"]["attributes"]
    print("출시 방식 바꿈", PAN, v["appStoreState"], v["releaseType"]); sys.exit(0)
if BOGI: print("살피기만 하고 마침"); sys.exit(0)
if mak: sys.exit(1)
b = [x for x in bs if x["attributes"]["version"] == BILD and x["attributes"]["processingState"] == "VALID"]
if not b: print("낼 빌드가 없거나 아직 처리 중 — 내지 않음"); sys.exit(1)
if not SAE: print("새로운 기능 글이 없음 — 내지 않음"); sys.exit(1)
GO = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
v = next((x for x in vs if x["attributes"]["appStoreState"] in GO), None)
CHULSI = os.environ.get("CHULSI") or "AFTER_APPROVAL"   # 통과하면 바로 출시 — 이사장님 결정 12-01, 12-18 다시 정하심
if CHULSI not in ("MANUAL", "AFTER_APPROVAL"): print("출시 방식이 틀림"); sys.exit(1)
at = {"versionString": PAN, "releaseType": CHULSI}
print("출시 방식", CHULSI)
if v: mal("PATCH", "appStoreVersions/" + v["id"], mom={"data": {"type": "appStoreVersions", "id": v["id"], "attributes": at}})
else: v = mal("POST", "appStoreVersions", mom={"data": {"type": "appStoreVersions", "attributes": dict(at, platform="IOS"), "relationships": {"app": {"data": {"type": "apps", "id": A}}}}})["data"]
mal("PATCH", "appStoreVersions/%s/relationships/build" % v["id"], mom={"data": {"type": "builds", "id": b[0]["id"]}})
n = 0
for lo in mal("GET", "appStoreVersions/%s/appStoreVersionLocalizations" % v["id"])["data"]:
    mal("PATCH", "appStoreVersionLocalizations/" + lo["id"], mom={"data": {"type": "appStoreVersionLocalizations", "id": lo["id"], "attributes": {"whatsNew": SAE}}})
    for s in mal("GET", "appStoreVersionLocalizations/%s/appScreenshotSets" % lo["id"])["data"]: n += len(mal("GET", "appScreenshotSets/%s/appScreenshots" % s["id"])["data"])
print("사진", n, "장")
if n == 0: print("사진이 없어 내지 않음"); sys.exit(1)
o = mal("GET", "reviewSubmissions", {"filter[app]": A, "filter[state]": "READY_FOR_REVIEW"}).get("data", [])
s = o[0] if o else mal("POST", "reviewSubmissions", mom={"data": {"type": "reviewSubmissions", "attributes": {"platform": "IOS"}, "relationships": {"app": {"data": {"type": "apps", "id": A}}}}})["data"]
its = mal("GET", "reviewSubmissions/%s/items" % s["id"], {"include": "appStoreVersion"})
if not any(x["type"] == "appStoreVersions" and x["id"] == v["id"] for x in its.get("included", [])):
    mal("POST", "reviewSubmissionItems", mom={"data": {"type": "reviewSubmissionItems", "relationships": {"reviewSubmission": {"data": {"type": "reviewSubmissions", "id": s["id"]}}, "appStoreVersion": {"data": {"type": "appStoreVersions", "id": v["id"]}}}}})
r = mal("PATCH", "reviewSubmissions/" + s["id"], mom={"data": {"type": "reviewSubmissions", "id": s["id"], "attributes": {"submitted": True}}})
print("심사에 냄. 상태:", r["data"]["attributes"].get("state")); time.sleep(20)
print("판 상태:", mal("GET", "appStoreVersions/" + v["id"])["data"]["attributes"].get("appStoreState"))
