# 앱스토어 내기 (1.2판, 빌드 261028-2 — 새 판을 낼 때 tools/appstore_sajin 의 앱스토어 사진으로 갈아 끼움(심사 거절 2.3.10). 1.1판: 공개 방식 MANUAL(10-20 결정: 통과해도 공개 날은 이사장님이), 거절된 판·해결 안 된 심사 묶음을 이어 씀. 1.0판 빌드 261025-1, 대클 — 이사장님 지시 2026-10-25 「아이폰 버전 앱스토어 올리는거 확실히 챙겨야한다」)
# 앱스토어 커넥트 열쇠로 애플에 직접 말해, 사람 손(로그인) 없이 아래 일을 합니다.
#   gonggae : 심사를 통과하고 「우리가 공개하기를 기다림」에 있는 정식 판을 앱스토어에 공개
#   saepan  : 새 정식 판(판 번호·빌드 번호)을 만들어 빌드를 붙이고, 새 기능 글을 넣어 심사에 냄
#   boda    : 아무것도 바꾸지 않고 지금 상태와 할 일만 알림(기본)
# 한 앱씩 합니다. 앱은 번들 아이디로 고릅니다(kr.or.ada.app = 길눈, kr.or.ada.jabong = 자봉).
import os, sys, time, json, urllib.request, urllib.parse, urllib.error
import jwt

kid = os.environ["ASC_KEY_ID"]
iss = os.environ["ASC_ISSUER_ID"]
key = open(os.path.expanduser("~/private_keys/AuthKey_%s.p8" % kid)).read()
API = "https://api.appstoreconnect.apple.com/v1/"
HAL = os.environ.get("HAL", "boda").strip()
BUNDLE = os.environ.get("BUNDLE", "").strip()
PAN = os.environ.get("PAN", "").strip()          # 새 정식 판 번호 예: 2.109.0
BILD = os.environ.get("BILD", "").strip()        # 붙일 빌드 번호 예: 2610251225
SAE = os.environ.get("SAE", "").strip()          # 새 기능 글(한국어)
# 1.3판(261201, 이사장님 「심사 통과하면 바로 출시하는 것으로 수정하자」) 새 판은 통과하면 저절로 공개(AFTER_APPROVAL).
#   jadong : 심사 기다리는·심사 중인 판을 「통과하면 저절로 공개」로 바꾸고, 이미 통과해 기다리는 판은 곧바로 공개
RT = "AFTER_APPROVAL"


def tok():
    now = int(time.time())
    return jwt.encode({"iss": iss, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"},
                      key, algorithm="ES256", headers={"kid": kid, "typ": "JWT"})


def allim(jul):
    print(jul)
    print("::notice::" + jul)


def mal(bang, gil, q=None, mom=None):
    url = API + gil + (("?" + urllib.parse.urlencode(q)) if q else "")
    data = json.dumps(mom).encode() if mom is not None else None
    r = urllib.request.Request(url, data=data, method=bang,
                               headers={"Authorization": "Bearer " + tok(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(r, timeout=60) as f:
            b = f.read()
            return json.loads(b) if b else {}
    except urllib.error.HTTPError as e:
        allim("애플이 거절함 %s %s: %s" % (bang, gil, e.read().decode()[:4000]))
        sys.exit(1)


def sajin_bakkugi(vid):
    """1.2 (261028, 이사장님 승인 「1」, 심사 거절 2.3.10) 앱스토어 사진을 tools/appstore_sajin/<앱> 의 새 사진으로 바꿈.
    판의 언어마다 아이폰 사진 묶음을 찾아, 묶음에 든 사진 크기와 같은 크기의 새 사진(이름 차례대로)으로 갈아 끼움. 맞는 크기가 없는 묶음은 그대로 둠"""
    import hashlib, glob, struct
    gal = "gilnun" if BUNDLE == "kr.or.ada.app" else ("jabong" if BUNDLE == "kr.or.ada.jabong" else "")
    pul = os.path.join(os.path.dirname(os.path.abspath(__file__)), "appstore_sajin", gal)
    if not gal or not os.path.isdir(pul):
        allim("바꿀 앱스토어 사진이 없어 사진은 그대로 둠")
        return
    kugi = {}
    for f in sorted(glob.glob(os.path.join(pul, "*.png"))):
        with open(f, "rb") as fh:
            h = fh.read(24)
        w, ht = struct.unpack(">II", h[16:24])
        kugi.setdefault((w, ht), []).append(f)
    for lo in mal("GET", "appStoreVersions/%s/appStoreVersionLocalizations" % vid).get("data", []):
        for st in mal("GET", "appStoreVersionLocalizations/%s/appScreenshotSets" % lo["id"]).get("data", []):
            dt = st["attributes"].get("screenshotDisplayType", "")
            if not dt.startswith("APP_IPHONE"):
                continue
            yet = mal("GET", "appScreenshotSets/%s/appScreenshots" % st["id"]).get("data", [])
            sae = []
            for y in yet:
                ia = (y["attributes"].get("imageAsset") or {})
                if (ia.get("width"), ia.get("height")) in kugi:
                    sae = kugi[(ia.get("width"), ia.get("height"))]
                    break
            if not sae:
                allim("%s 사진 묶음 %s: 맞는 크기의 새 사진이 없어 그대로 둠" % (lo["attributes"].get("locale"), dt))
                continue
            for y in yet:
                mal("DELETE", "appScreenshots/%s" % y["id"])
            for f in sae:
                b = open(f, "rb").read()
                r = mal("POST", "appScreenshots", mom={"data": {"type": "appScreenshots",
                        "attributes": {"fileName": os.path.basename(f), "fileSize": len(b)},
                        "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": st["id"]}}}}})["data"]
                for op in r["attributes"]["uploadOperations"]:
                    hd = {x["name"]: x["value"] for x in (op.get("requestHeaders") or [])}
                    rq = urllib.request.Request(op["url"], data=b[op["offset"]:op["offset"] + op["length"]], method=op["method"], headers=hd)
                    urllib.request.urlopen(rq, timeout=120).read()
                mal("PATCH", "appScreenshots/%s" % r["id"], mom={"data": {"type": "appScreenshots", "id": r["id"],
                    "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(b).hexdigest()}}})
            allim("%s 사진 묶음 %s: 옛 사진 %d장을 새 사진 %d장으로 바꿈" % (lo["attributes"].get("locale"), dt, len(yet), len(sae)))
    # 애플이 사진을 다 받아 처리할 때까지 기다림(최대 5분)
    for _ in range(30):
        mot = 0
        for lo in mal("GET", "appStoreVersions/%s/appStoreVersionLocalizations" % vid).get("data", []):
            for st in mal("GET", "appStoreVersionLocalizations/%s/appScreenshotSets" % lo["id"]).get("data", []):
                for y in mal("GET", "appScreenshotSets/%s/appScreenshots" % st["id"]).get("data", []):
                    sd = ((y["attributes"].get("assetDeliveryState") or {}).get("state"))
                    if sd not in ("COMPLETE", None):
                        mot += 1
        if mot == 0:
            allim("새 사진 처리 끝")
            return
        time.sleep(10)
    allim("사진 처리가 5분 안에 끝나지 않음 — 그대로 이어 감")


ap = mal("GET", "apps", {"filter[bundleId]": BUNDLE}).get("data", [])
if not ap:
    allim("번들 아이디 %s 앱을 찾지 못함" % BUNDLE)
    sys.exit(1)
ap = ap[0]
ireum = ap["attributes"]["name"]
vs = mal("GET", "apps/%s/appStoreVersions" % ap["id"], {"limit": "5"}).get("data", [])
for v in vs:
    a = v["attributes"]
    allim("%s 정식 판 %s / 상태 %s / 공개 방식 %s" % (ireum, a["versionString"], a.get("appVersionState") or a.get("appStoreState"), a.get("releaseType")))


def sangtae(v):
    a = v["attributes"]
    return a.get("appVersionState") or a.get("appStoreState")


if HAL == "boda":
    sys.exit(0)

if HAL == "jadong":
    for v in vs:
        st = sangtae(v)
        if st in ("WAITING_FOR_REVIEW", "IN_REVIEW", "PREPARE_FOR_SUBMISSION") and v["attributes"].get("releaseType") != RT:
            try:
                mal("PATCH", "appStoreVersions/%s" % v["id"], mom={"data": {"type": "appStoreVersions", "id": v["id"], "attributes": {"releaseType": RT}}})
                allim("%s %s판: 통과하면 저절로 공개로 바꿈" % (ireum, v["attributes"]["versionString"]))
            except SystemExit:
                allim("%s %s판: 지금 상태(%s)에서는 공개 방식을 바꿀 수 없음 — 통과하면 곧바로 gonggae 로 공개해야 함" % (ireum, v["attributes"]["versionString"], st))
    HAL = "gonggae"

if HAL == "gonggae":
    gi = [v for v in vs if sangtae(v) == "PENDING_DEVELOPER_RELEASE"]
    if not gi:
        allim("%s: 공개를 기다리는 판이 없어 공개하지 않음" % ireum)
        sys.exit(0)
    v = gi[0]
    mal("POST", "appStoreVersionReleaseRequests",
        mom={"data": {"type": "appStoreVersionReleaseRequests",
                      "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": v["id"]}}}}})
    allim("%s %s판 앱스토어 공개를 요청함" % (ireum, v["attributes"]["versionString"]))
    sys.exit(0)

if HAL == "saepan":
    if not (PAN and BILD and SAE):
        allim("새 판에는 판 번호·빌드 번호·새 기능 글이 다 있어야 함")
        sys.exit(1)
    mak = [v for v in vs if sangtae(v) in ("WAITING_FOR_REVIEW", "IN_REVIEW", "PENDING_DEVELOPER_RELEASE", "PROCESSING_FOR_DISTRIBUTION")]
    if mak:
        allim("%s: %s판이 아직 %s 이라 새 판을 낼 수 없음 — 먼저 끝나야 함" % (ireum, mak[0]["attributes"]["versionString"], sangtae(mak[0])))
        sys.exit(1)
    b = mal("GET", "builds", {"filter[app]": ap["id"], "filter[version]": BILD, "limit": "5"}).get("data", [])
    b = [x for x in b if x["attributes"].get("processingState") == "VALID"]
    if not b:
        allim("%s: 빌드 %s 가 없거나 처리가 덜 끝남" % (ireum, BILD))
        sys.exit(1)
    b = b[0]
    if b["attributes"].get("usesNonExemptEncryption") is None:
        mal("PATCH", "builds/%s" % b["id"], mom={"data": {"type": "builds", "id": b["id"], "attributes": {"usesNonExemptEncryption": False}}})
    # 이미 같은 번호로 만든 준비 중 판이 있으면 그것을 씀
    jun = [v for v in vs if v["attributes"]["versionString"] == PAN and sangtae(v) in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED")]
    if jun:
        vid = jun[0]["id"]
        mal("PATCH", "appStoreVersions/%s" % vid, mom={"data": {"type": "appStoreVersions", "id": vid, "attributes": {"releaseType": RT}}})
    else:
        jun2 = [v for v in vs if sangtae(v) in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED")]   # 1.1 거절된 판도 번호를 바꿔 다시 씀
        if jun2:   # 다른 번호의 준비 중 판은 번호만 바꿔 씀(앱마다 준비 중 판은 하나뿐)
            vid = jun2[0]["id"]
            mal("PATCH", "appStoreVersions/%s" % vid, mom={"data": {"type": "appStoreVersions", "id": vid,
                                                                     "attributes": {"versionString": PAN, "releaseType": RT}}})
        else:
            vid = mal("POST", "appStoreVersions", mom={"data": {"type": "appStoreVersions",
                      "attributes": {"platform": "IOS", "versionString": PAN, "releaseType": RT},
                      "relationships": {"app": {"data": {"type": "apps", "id": ap["id"]}}}}})["data"]["id"]
    mal("PATCH", "appStoreVersions/%s/relationships/build" % vid, mom={"data": {"type": "builds", "id": b["id"]}})
    sajin_bakkugi(vid)   # 1.2 앱스토어 사진 갈아 끼우기
    for lo in mal("GET", "appStoreVersions/%s/appStoreVersionLocalizations" % vid).get("data", []):
        try:   # 1.4 (270102 새방클) 첫 판은 애플이 새 기능 글을 받지 않음(409) — 글 없이 그대로 냄
            mal("PATCH", "appStoreVersionLocalizations/%s" % lo["id"],
                mom={"data": {"type": "appStoreVersionLocalizations", "id": lo["id"], "attributes": {"whatsNew": SAE}}})
        except SystemExit:
            allim("새 기능 글을 애플이 받지 않아(첫 판) 글 없이 냄")
    # 심사 내기 — 열려 있는(아직 안 낸) 묶음이 있으면 그것을 씀
    rs = mal("GET", "reviewSubmissions", {"filter[app]": ap["id"], "filter[state]": "READY_FOR_REVIEW,UNRESOLVED_ISSUES", "limit": "5"}).get("data", [])
    # 1.4 (270102 새방클) 거절로 「해결 안 됨」에 걸린 옛 묶음은 새 판을 받지 못하므로 거두고 새 묶음으로 냄
    for x in [x for x in rs if x["attributes"].get("state") == "UNRESOLVED_ISSUES"]:
        try:
            mal("PATCH", "reviewSubmissions/%s" % x["id"], mom={"data": {"type": "reviewSubmissions", "id": x["id"], "attributes": {"canceled": True}}})
            allim("해결 안 된 옛 심사 묶음을 거둠 — 새 묶음으로 냄")
        except SystemExit:
            allim("옛 묶음 거두기를 애플이 받지 않음")
        time.sleep(20)
    rs = [x for x in rs if x["attributes"].get("state") == "READY_FOR_REVIEW"]
    rid = rs[0]["id"] if rs else mal("POST", "reviewSubmissions", mom={"data": {"type": "reviewSubmissions",
        "attributes": {"platform": "IOS"}, "relationships": {"app": {"data": {"type": "apps", "id": ap["id"]}}}}})["data"]["id"]
    try:
        mal("POST", "reviewSubmissionItems", mom={"data": {"type": "reviewSubmissionItems", "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": rid}},
            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": vid}}}}})
    except SystemExit:
        allim("묶음에 이미 들어 있을 수 있어 그대로 냄을 시도함")
    mal("PATCH", "reviewSubmissions/%s" % rid, mom={"data": {"type": "reviewSubmissions", "id": rid, "attributes": {"submitted": True}}})
    allim("%s %s판(빌드 %s)을 심사에 냄 — 통과하면 저절로 공개" % (ireum, PAN, BILD))
    sys.exit(0)

# 2026-12-09 이사장님 지시 「7번도 해야지」 — 앱스토어 손쉬운 사용 표시(접근성 신고)
# 실제로 되는 것만 켬. 2단계(큰 글자·음성 제어)는 2.504.0을 실제 폰에서 확인한 뒤 SAE=2 로 더함.
JEOPGEUN = {
    "kr.or.ada.app": ["supportsVoiceover", "supportsDarkInterface", "supportsDifferentiateWithoutColorAlone",
                      "supportsSufficientContrast", "supportsReducedMotion"],
    "kr.or.ada.jabong": ["supportsVoiceover", "supportsDarkInterface", "supportsDifferentiateWithoutColorAlone",
                         "supportsSufficientContrast", "supportsReducedMotion"],
}
JEOPGEUN_2 = ["supportsLargerText", "supportsVoiceControl"]
MODU = ["supportsVoiceover", "supportsVoiceControl", "supportsLargerText", "supportsDarkInterface",
        "supportsDifferentiateWithoutColorAlone", "supportsSufficientContrast", "supportsReducedMotion",
        "supportsCaptions", "supportsAudioDescriptions"]

if HAL == "jeopgeun":
    kyeo = list(JEOPGEUN.get(BUNDLE, []))
    if SAE.strip() == "2":
        kyeo += JEOPGEUN_2
    if not kyeo:
        allim("이 앱은 손쉬운 사용 표시 목록이 없음")
        sys.exit(1)
    sok = {k: (k in kyeo) for k in MODU}
    it = mal("GET", "apps/%s/accessibilityDeclarations" % ap["id"], {"limit": "20"}).get("data", [])
    for d in it:
        a = d["attributes"]
        allim("있던 표시: %s / %s" % (a.get("deviceFamily"), a.get("state")))
    jip = [d for d in it if d["attributes"].get("deviceFamily") == "IPHONE" and d["attributes"].get("state") == "DRAFT"]
    if jip:
        did = jip[0]["id"]
        mal("PATCH", "accessibilityDeclarations/" + did,
            mom={"data": {"type": "accessibilityDeclarations", "id": did, "attributes": sok}})
    else:
        r = mal("POST", "accessibilityDeclarations", mom={"data": {"type": "accessibilityDeclarations",
                "attributes": dict(sok, deviceFamily="IPHONE"),
                "relationships": {"app": {"data": {"type": "apps", "id": ap["id"]}}}}})
        did = r["data"]["id"]
    mal("PATCH", "accessibilityDeclarations/" + did,
        mom={"data": {"type": "accessibilityDeclarations", "id": did, "attributes": {"publish": True}}})
    d = mal("GET", "accessibilityDeclarations/" + did)["data"]["attributes"]
    allim("%s 손쉬운 사용 표시 상태 %s — 켠 것: %s" % (ireum, d.get("state"), ", ".join(k for k in MODU if d.get(k))))
    sys.exit(0)

allim("할 일(HAL)은 boda, gonggae, saepan, jeopgeun 가운데 하나")
sys.exit(1)
