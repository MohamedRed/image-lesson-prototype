"""Create a self-contained offline review of the eight original captures and reference crops."""
from base64 import b64encode
from html import escape
from io import BytesIO
from pathlib import Path

from PIL import Image


TITLES = {
    "01": "Destination",
    "02": "Pool options",
    "03": "Matching",
    "04": "Enroute · compact",
    "05": "Enroute · expanded",
    "06": "Payment",
    "07": "Receipt",
    "08": "SOS confirmation",
}
PLATFORMS = {"compose": "Android · Compose", "ios": "iPhone Simulator"}


def data_uri(data):
    return "data:image/png;base64," + b64encode(data).decode("ascii")


def write_report(directory: Path, platform: str, refs: Path, frames: dict):
    source = PLATFORMS[platform]
    sections = []
    nav = []
    for name, (left, top) in frames.items():
        index = name[:2]
        title = escape(TITLES[index])
        with Image.open(refs / f"{name}.jpg") as jpg:
            crop = jpg.crop((left, top, left + 447, top + 972))
            buffer = BytesIO()
            crop.save(buffer, format="PNG")
        # Embed the original native PNG bytes, including its platform chrome.
        native = (directory / f"{name}.png").read_bytes()
        nav.append(f'<a href="#screen-{index}">{index} {title}</a>')
        sections.append(f"""
<section id="screen-{index}">
  <h2>{index} &nbsp; {title}</h2>
  <div class="labels"><span>Reference</span><span>{source}</span></div>
  <div class="pair">
    <img alt="{title} reference" src="{data_uri(buffer.getvalue())}">
    <img alt="{title} on {source}" src="{data_uri(native)}">
  </div>
  <label class="divider">Reveal reference
    <input type="range" min="0" max="100" value="50" aria-label="Reveal {title} reference">
  </label>
</section>""")
    page = TEMPLATE.replace("@PLATFORM@", source).replace("@NAV@", "".join(nav))
    (directory / "comparison.html").write_text(page.replace("@PAIRS@", "".join(sections)), encoding="utf-8")


TEMPLATE = """<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Liive Ride · @PLATFORM@</title>
<style>
* {box-sizing:border-box}
body {margin:0 auto;padding:24px 14px 80px;max-width:884px;background:#07121a;color:#eaf4f4;
      font:16px/1.45 system-ui,sans-serif;color-scheme:dark;accent-color:#54e0c6}
h1 {font-size:26px;letter-spacing:-.5px;margin:0}
p {color:#b3c5cf;max-width:72ch}
nav {display:flex;flex-wrap:wrap;gap:8px 18px;margin-bottom:22px}
a {color:#54e0c6;font-size:14px;text-underline-offset:4px}
header {position:sticky;top:0;z-index:2;background:#07121a;padding:12px 0;border-bottom:1px solid #284052}
select {padding:6px;font:inherit;border:1px solid #426173;border-radius:6px;background:#15293a}
section {scroll-margin-top:72px;padding-top:6px;margin-bottom:40px}
h2 {font-size:20px;font-weight:600}
.labels {display:flex;justify-content:space-between;color:#b3c5cf;font-size:14px;margin-bottom:6px}
.pair {display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;position:relative}
img {display:block;width:100%;height:auto;aspect-ratio:402/874;object-fit:fill}
.divider {display:none}
body:not([data-view="pair"]) section {max-width:402px;margin-inline:auto}
body:not([data-view="pair"]) .pair {display:block;isolation:isolate}
body:not([data-view="pair"]) img+img {position:absolute;inset:0}
[data-view="wipe"] img+img {clip-path:inset(0 0 0 var(--split,50%))}
[data-view="wipe"] .pair::after {content:"";position:absolute;inset:0 auto 0 var(--split,50%);
                                  width:1px;background:#fff;pointer-events:none}
[data-view="wipe"] .divider {display:flex;gap:10px;margin-top:10px;flex-wrap:wrap}
input {flex:1;min-width:120px}
[data-view="diff"] img+img {mix-blend-mode:difference}
</style>
<body data-view="pair">
<h1>Liive Ride · @PLATFORM@</h1>
<p>Offline Pool journey at 402 × 874. The reference excludes the outer bezel.
Native status bars, Union Square and platform payment labels are intentional differences.
The car moves during the simulator ride.</p>
<nav aria-label="Screens">@NAV@</nav>
<header><label>Compare &nbsp;
<select id="mode">
<option value="pair">Side by side</option>
<option value="wipe">Slider</option>
<option value="diff">Pixel difference</option>
</select></label></header>
<main>@PAIRS@</main>
<script>
const mode = document.getElementById("mode");
function changeMode() { document.body.dataset.view = mode.value; }
mode.addEventListener("change", changeMode);
changeMode();
for (const slider of document.querySelectorAll("input")) {
  const update = () => slider.closest("section").style.setProperty("--split", slider.value + "%");
  slider.addEventListener("input", update);
  update();
}
</script>
</body>
</html>"""
