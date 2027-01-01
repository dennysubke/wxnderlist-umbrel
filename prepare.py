"""Apply the Umbrel integration on top of a verified Wxnderlist checkout."""
from pathlib import Path
import shutil
import subprocess

root = Path("upstream")
sha = Path("UPSTREAM").read_text().strip()
assert subprocess.check_output(["git", "-C", root, "rev-parse", "HEAD"], text=True).strip() == sha
overlay = root / "umbrel"
web = overlay / "lib/wx_web"
migrations = overlay / "priv/repo/migrations"
fonts = overlay / "priv/static/fonts"
for folder in [web, migrations, fonts]:
    folder.mkdir(parents=True, exist_ok=True)

def replace(source, target, old, new):
    contents = source.read_text()
    if contents.count(old) != 1:
        raise ValueError(f"Check integration point in {source}")
    target.write_text(contents.replace(old, new))

shutil.copy("umbrel_controller.ex", web)
shutil.copy("20270101000001_umbrel_owner.exs", migrations)
shutil.copy(root / "site/public/fonts/google-sans-flex.woff2", fonts / "wx-rounded.woff2")
shutil.copy(root / "site/public/fonts/OFL.txt", fonts / "wx-rounded-license.txt")
source = root / "server/lib/wx_web"
replace(source / "router.ex", web / "router.ex",
        '    get "/", PageController, :home',
        '''    get "/", UmbrelController, :index
    get "/umbrel", UmbrelController, :index
    post "/umbrel", UmbrelController, :create''')
marker = '        <p :if={@step == :email} class="wx-tagline">'
replace(source / "auth.ex", web / "auth.ex", marker,
        '''        <p :if={@step == :email}><a href="/umbrel">Sign in with the Umbrel app password</a></p>
''' + marker)
with (root / ".dockerignore").open("a") as out:
    out.write("\n!umbrel\n")
# Keep the expensive Rust and Elixir compilation layers unchanged between packaging updates.
dockerfile = root / "Dockerfile"
replace(dockerfile, dockerfile, "# The runtime is the same base", """COPY umbrel/ ./
RUN mix compile && mix release --overwrite

# The runtime is the same base""")
with (root / "all-in-one/Dockerfile").open("a") as out:
    out.write("""
COPY LICENSE /usr/share/doc/wxnderlist/LICENSE
LABEL org.opencontainers.image.source="https://github.com/dennysubke/wxnderlist-umbrel"
LABEL org.opencontainers.image.licenses="MIT"
""")
shutil.copy(root / "LICENSE", root / "all-in-one")
