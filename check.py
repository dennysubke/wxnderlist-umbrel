"""Run against the loopback-only, throwaway container in GitHub Actions."""
import os
import subprocess
from playwright.sync_api import sync_playwright, expect

def docker(*args):
    subprocess.run(["docker", *args], check=True)

def ready():
    subprocess.run(["curl", "-fsS", "--retry-connrefused", "--retry", "24", "--retry-delay", "3",
                    "--retry-all-errors", "http://127.0.0.1:4000/_health"], check=True)

def login(page, email, password, new=False):
    response = page.goto("/")
    assert response.status == 200, response.status
    if new:
        page.locator("input[name=name]").fill("Alex Parker")
    else:
        expect(page.locator("input[name=name]")).to_have_count(0)
    page.locator("input[name=email]").fill(email)
    page.locator("input[name=password]").fill(password)
    page.locator("form button").click()

def check():
    password = os.environ["UMBREL_APP_PASSWORD"]
    email = "alex@example.com"
    ready()
    expect.set_options(timeout=20000)
    with sync_playwright() as pw:
        browser = pw.chromium.launch()
        for first in [True, False]:
            ctx = browser.new_context(base_url="http://localhost:4000")
            page = ctx.new_page()
            page.set_default_timeout(20000)
            res = ctx.request.get("/api/sign_in/options")
            assert res.ok and not res.json()["new_accounts"] and not res.json()["try_without_account"]
            assert not ctx.request.post("/umbrel", form={"email": email, "name": "Alex Parker"}).ok
            if first:
                login(page, email, "invalid", True)
                expect(page.locator('[role="alert"]')).to_be_visible()
            else:
                login(page, "other@example.com", password)
                expect(page.locator('[role="alert"]')).to_be_visible()
            login(page, email, password, first)
            if "/app" not in page.url:
                print("Owner form returned a validation error:", page.locator('[role="alert"]').count())
            page.wait_for_url("**/app**")
            page.locator(".phx-connected #wx-app").wait_for()
            if first:
                page.locator("#new-menu summary").click()
                page.locator("#new-list-form input").fill("Weekend walks")
                page.locator("#new-list-form input").press("Enter")
                expect(page.locator("h1[id$=list-title]").first).to_have_text("Weekend walks")
                field = page.locator('input[id$="add-title"]').first
                field.fill("Pack a picnic")
                field.press("Enter")
            else:
                page.locator("#sidebar").get_by_text("Weekend walks", exact=True).first.click()
            expect(page.locator(".wx-task-title").filter(has_text="Pack a picnic").first).to_be_visible()
            page.goto("/app/settings/people")
            page.locator(".phx-connected #wx-app").wait_for()
            assert page.url.endswith("/app/settings/people")
            print("Checked owner login, live connection, list, task and admin access", flush=True)
            ctx.close()
            if first:
                docker("stop", "-t", "60", "wx")
                docker("start", "wx")
                ready()
        browser.close()

if __name__ == "__main__":
    check()
