"""Generate real UI captures on a disposable container with fictional data."""
import os
import subprocess
from pathlib import Path
from playwright.sync_api import sync_playwright, expect
from check import ready, docker

ready()
Path("screens").mkdir(exist_ok=True)
with sync_playwright() as pw:
    browser = pw.chromium.launch()
    ctx = browser.new_context(base_url="http://localhost:4000", locale="en-US", timezone_id="UTC",
        viewport={"width": 1220, "height": 580}, device_scale_factor=2, reduced_motion="reduce")
    page = ctx.new_page()
    page.set_default_timeout(16000)
    page.goto("/")
    page.locator("input[name=name]").fill("Alex")
    page.locator("input[name=email]").fill("alex@example.com")
    page.locator("input[name=password]").fill(os.environ["UMBREL_APP_PASSWORD"])
    page.locator("form button").click()
    page.locator(".phx-connected #wx-app").wait_for()
    docker("cp", "gallery/fixtures.exs", "wx:/tmp/examples.exs")
    subprocess.run(["docker", "exec", "wx", "/app/bin/wxnderlist", "rpc",
        'Code.eval_file("/tmp/examples.exs"); :ok'], check=True)
    page.reload()
    page.locator(".phx-connected #wx-app").wait_for()
    ids = {}
    for key in ["Home", "Pizza night", "Garden", "Coast ride"]:
        link = page.locator('#sidebar a[href*="/app/lists/"]').filter(has_text=key).first
        ids[key] = link.get_attribute("href").split("/")[-1]
    home, pizza, garden, trip = ids.values()
    def shoot(name, path, width, count=1, detail=False, dark=False):
        page.set_viewport_size({"width":width, "height":round(width*0.475)})
        page.emulate_media(color_scheme="dark" if dark else "light", reduced_motion="reduce")
        page.goto(path)
        page.locator(".phx-connected #wx-app").wait_for()
        page.locator(".wx-task-title").nth(count-1).wait_for()
        if detail:
            page.locator("#detail-title").wait_for()
        page.evaluate("document.fonts.ready")
        page.mouse.move(1,1)
        page.wait_for_timeout(950)
        page.screenshot(path="screens/"+name+".png", animations="disabled")
    for w in [1330, 1390, 1440]:
        shoot("three-"+str(w), f"/app/lists/{home}?beside={pizza},{garden}", w, 15)
    shoot("two", f"/app/lists/{pizza}?beside={garden}", 1050, 10)
    shoot("ride", f"/app/lists/{trip}", 1090, 6)
    task = page.locator("li.wx-task").filter(has_text="Pack the picnic").first.get_attribute("data-id")
    for w in [1140, 1200, 1320]:
        shoot("detail-"+str(w), f"/app/lists/{trip}?task={task}", w, 5, True)
    shoot("today", "/app/smart/today", 1090, 5)
    shoot("week", "/app/smart/today?beside=starred", 1160, 8)
    shoot("today-dark", "/app/smart/today", 1040, 5, dark=True)
    browser.close()
