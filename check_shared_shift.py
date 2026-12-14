"""Exercise the installed SCO state service through three isolated browser sessions."""
from playwright.sync_api import expect
from uuid import uuid4
from pathlib import Path
import base64
import os
import ssl
from tempfile import TemporaryDirectory
from urllib.request import Request, urlopen
import subprocess
import time
from playwright.sync_api import Error


def wait_state(page, predicate, arg=None):
    deadline=time.monotonic()+16
    while time.monotonic()<deadline:
        if page.evaluate(predicate,arg): return
        page.wait_for_timeout(200)
    raise AssertionError("Warehouse did not converge: "+predicate)


def restore_fixture(page, state):
    # Only used against the disposable, loopback acceptance installation.
    assert page.url.startswith("http://127.0.0.1:52774/")
    rev=page.request.get(page.url.rsplit("/",1)[0]+"/state").json()["revision"]
    response=page.request.post(page.url.rsplit("/",1)[0]+"/state",data={"operation":uuid4().hex,"base":rev,"state":state,"report":page.evaluate("(s)=>window.warehouseReporting(s)",state)})
    assert response.ok, response.text()


def verify_private_gateway(password, revision):
    """Verify the private ingress, its certificate and the same saved revision."""
    compose = ["docker", "compose", "-f", "compose.yaml", "-f", "compose.lan.yaml"]
    env = {**os.environ, "WAREHOUSE_LAN_IP": "127.0.0.1", "WAREHOUSE_HOST": "localhost"}
    subprocess.run(compose + ["up", "-d", "--no-deps", "warehouse-tls"], env=env, check=True)
    try:
        with TemporaryDirectory() as folder:
            root = Path(folder) / "root.crt"
            token = base64.b64encode(("SuperUser:" + password).encode()).decode()
            request = Request("https://localhost:8443/csp/holiday-shift/state",
                              headers={"Authorization": "Basic " + token})
            for attempt in range(30):
                try:
                    subprocess.run(compose + ["cp", "warehouse-tls:/data/caddy/pki/authorities/local/root.crt",
                                              str(root)], env=env, check=True, capture_output=True)
                    with urlopen(request, context=ssl.create_default_context(cafile=str(root)), timeout=4) as result:
                        import json
                        assert json.load(result)["revision"] == revision
                    print("Private HTTPS gateway returned the shared warehouse revision using its trusted certificate.", flush=True)
                    return
                except (OSError, subprocess.CalledProcessError):
                    if attempt == 29:
                        raise
                    time.sleep(1)
    finally:
        subprocess.run(compose + ["rm", "-sf", "warehouse-tls"], env=env, check=True)


def check_shared_shift(browser, origin, password):
    contexts=[]
    try:
        devices=[]
        for width,height in [(1440,900),(820,1180),(390,844)]:
            ctx=browser.new_context(viewport={"width":width,"height":height},http_credentials={
                "origin":origin,"username":"SuperUser","password":password})
            contexts.append(ctx)
            ctx.route("https://api.weather.gov/**",lambda route:route.abort())
            page=ctx.new_page()
            page.goto(origin+"/csp/holiday-shift/decisions")
            expect(page.locator("#warehouse-sync")).to_have_text("Warehouse connected")
            devices.append(page)
        desktop,tablet,phone=devices
        original=tablet.evaluate("warehouseQualityState()")
        endpoint=origin+"/csp/holiday-shift/state"
        base=tablet.request.get(endpoint).json()["revision"]
        before=tablet.locator("#tile-inventory strong").inner_text()
        saved_before = int(tablet.locator("#waste-kpi").inner_text().split()[0].replace(",", ""))
        expected_saved = f"{saved_before + 6:,} units"
        lot=tablet.evaluate("lots.find(l=>l.qty>=8).id")
        code=tablet.evaluate("(id)=>warehouseLotId(id)",lot)
        tablet.locator("#tile-inventory").click()
        panel=tablet.locator("#bp-detail")
        panel.get_by_role("button",name=code,exact=True).click()
        panel.get_by_text("Record disposal risk",exact=True).first.click()
        panel.get_by_label("Total units at disposal risk").fill("8")
        panel.get_by_label("Reason or inspection reference").fill("Damage found at goods inwards")
        panel.get_by_role("button",name="Record disposal risk",exact=True).click()
        expect(panel.get_by_role("status")).to_contain_text("Risk recorded")
        panel.get_by_text("Confirm recovery",exact=True).first.click()
        panel.get_by_label("Units recovered").fill("6")
        panel.get_by_label("Packing or dispatch reference").fill("SHIFT-RECOVER-6")
        with tablet.expect_request(lambda r:r.url==endpoint and r.method=="POST") as post:
            panel.get_by_role("button",name="Confirm recovery",exact=True).click()
        expect(panel.get_by_role("status").filter(has_text="6 recovered")).to_be_visible()
        retry=phone.request.post(endpoint,data=post.value.post_data_json)
        assert retry.ok and retry.json()["revision"]==base+2
        stale=desktop.request.post(endpoint,data={"base":base,"operation":uuid4().hex,"state":original,"report":post.value.post_data_json["report"]})
        assert stale.status==409
        for page in devices:
            wait_state(page,"(id)=>totalRecovered(id)===6",lot)
            expect(page.locator("#waste-kpi")).to_have_text(expected_saved)
            expected=int(before.split()[0].replace(",",""))-6
            expect(page.locator("#tile-inventory strong")).to_have_text(f"{expected:,} units")
            assert page.evaluate("warehouseQualityState().outcomes.filter(o=>o.ref==='SHIFT-RECOVER-6').length")==1
        phone.reload()
        wait_state(phone,"(id)=>totalRecovered(id)===6",lot)
        expect(phone.locator("#waste-kpi")).to_have_text(expected_saved)
        assert phone.request.get(endpoint).json()["revision"]==base+2
        subprocess.run(["docker","compose","up","-d","--force-recreate","--no-deps","sco","gateway"],check=True,timeout=180)
        until=time.monotonic()+180
        while time.monotonic()<until:
            try:
                result=phone.request.get(endpoint,timeout=4000)
                if result.ok and result.json()["revision"]==base+2: break
            except Error: pass
            time.sleep(2)
        else: raise AssertionError("Shared recovery did not survive SCO container replacement")
        assert sum(r["qty"] for r in result.json()["state"]["outcomes"] if r["ref"]=="SHIFT-RECOVER-6")==6
        verify_private_gateway(password,base+2)
        tablet.locator(".bp-close").click()
        tablet.locator("#tile-weather").click()
        tablet.get_by_role("tab",name="Weather settings").click()
        sensor=Path(__file__).parent/"weather/logger-example.edn"
        tablet.locator("#csv-file").set_input_files(str(sensor))
        expect(tablet.locator("#input-result")).to_contain_text("1 new reading(s) logged")
        wait_state(desktop,"()=>warehouseQualityState().samples.some(r=>r.source==='Logger EDN'&&r.rh===83)")
        # Assess the measured room condition against a known lot using the dashboard's inspection action.
        desktop.evaluate("""async(id)=>{await write('inspect-message',()=>{
          const row=warehouseQualityState().samples.find(s=>s.source==='Logger EDN');
          const part=lotById.get(id).product;
          return assess(row,[id],part,profile(part));});}""",lot)
        wait_state(phone,"(id)=>warehouseQualityState().checks.some(c=>c.lot===id&&c.problems.length)",lot)
        bad=phone.request.post(origin+"/csp/holiday-shift/logger/edn",data="[]",headers={"Content-Type":"application/edn"})
        assert bad.status==422
        restore_fixture(tablet,original)
        print("Desktop, tablet and phone share one six-unit recovery; duplicate retry, stale write and reload verified.")
    finally:
        for ctx in contexts: ctx.close()
