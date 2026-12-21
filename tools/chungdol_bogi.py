# 테스트플라이트 충돌 기록 읽기 (1.0판, 261221 대클, 이사장님 승인 「그래 읽어야지」)
# 앱스토어 커넥트 열쇠로 길눈(kr.or.ada.app) 테스트플라이트 충돌 제출과 충돌 기록을 읽어 파일로 남깁니다.
# 읽기만 합니다. 아무것도 바꾸거나 지우지 않습니다.
import os, time, json, urllib.request, urllib.parse
import jwt

kid = os.environ["ASC_KEY_ID"]; iss = os.environ["ASC_ISSUER_ID"]
key = open(os.path.expanduser("~/private_keys/AuthKey_%s.p8" % kid)).read()
now = int(time.time())
tok = jwt.encode({"iss": iss, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
                 key, algorithm="ES256", headers={"kid": kid, "typ": "JWT"})
API = "https://api.appstoreconnect.apple.com/v1/"
BUNDLE = os.environ.get("DAE_BUNDLE") or "kr.or.ada.app"


def bureugi(gil, q=None):
    url = API + gil + (("?" + urllib.parse.urlencode(q)) if q else "")
    r = urllib.request.Request(url, headers={"Authorization": "Bearer " + tok})
    with urllib.request.urlopen(r, timeout=60) as f:
        return json.loads(f.read())


os.makedirs("chungdol", exist_ok=True)
ap = bureugi("apps", {"filter[bundleId]": BUNDLE})["data"][0]
d = bureugi("apps/%s/betaFeedbackCrashSubmissions" % ap["id"], {"limit": "8", "sort": "-createdDate"})
mok = []
for i, s in enumerate(d.get("data", [])):
    a = s["attributes"]
    mok.append({k: a.get(k) for k in ("createdDate", "comment", "deviceModel", "osVersion", "appPlatform", "buildBundleId")})
    try:
        lg = bureugi("betaFeedbackCrashSubmissions/%s/crashLog" % s["id"])
        txt = lg["data"]["attributes"].get("logText") or ""
    except Exception as e:
        txt = "충돌 기록을 받지 못함: %s" % e
    open("chungdol/%02d.txt" % i, "w").write(txt)
    print("::notice::%s %s %s 기록 %d자" % (a.get("createdDate"), a.get("deviceModel"), a.get("osVersion"), len(txt)))
json.dump(mok, open("chungdol/mok.json", "w"), ensure_ascii=False, indent=1)
print("모두", len(mok))
