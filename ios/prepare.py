"""Builds the iPad app's copy of GlowReel from the website's index.html.

The website file is never changed. Every edit must match exactly once, so if the site
changes in a way this script doesn't expect, the build stops instead of shipping something half-converted.
"""
import pathlib, re, shutil

here = pathlib.Path(__file__).resolve().parent
site = here.parent
s = (site / "index.html").read_text(encoding="utf-8")


def sub(pattern, new, flags=re.S):
    global s
    s, n = re.subn(pattern, lambda m: new, s, flags=flags)
    assert n == 1, f"expected one match, found {n}: {pattern[:70]}"


# website-only tags and links
s = re.sub(r'<meta (?:property="og:|name="twitter:|name="claude:)[^>]*>', "", s)
sub(r'<link rel="manifest"[^>]*>', "")
sub(r'<link rel="apple-touch-icon"[^>]*>', "")
sub(r'<a id="backHub".*?</a>', "")
sub(r'<p><b>Install</b>.*?</p>', "")
sub(r'<button[^>]*id="updBtn".*?</button>', "")
sub(r'\n  makeIcon\(\);', "")

# unlock panel: Apple purchase instead of a license key
sub(r'title="Unlock GlowReel with your license key"', 'title="Unlock GlowReel"')
sub(r'<div id="licDemo">.*?<p class="note" id="licMsg"', '''<div id="licDemo">
      <p class="note" style="font-size:13px;margin:0 0 10px">Draw, use Bloom and record for free. Saved pictures and videos carry a small GlowReel mark. Unlock once to remove it for good.</p>
      <div class="acts"><button class="pill main" id="licGo">Unlock</button><button class="pill" id="licRestore">Restore purchase</button></div>
    </div>
    <div id="licPro" hidden>
      <p class="note" style="font-size:14px;margin:0;text-align:center">GlowReel is unlocked. Your pictures and videos have no mark. Thank you!</p>
    </div>
    <p class="note" id="licMsg"''')
sub(r"Demo export: includes", "Includes")

# Apple requires the privacy policy to be reachable inside the app
sub(r'<button class="linkbtn" id="penCheck">Pen check</button></p>', '<button class="linkbtn" id="penCheck">Pen check</button> \u00b7 <a class="linkbtn" href="https://glowreel.app/privacy.html">Privacy policy</a> \u00b7 <a class="linkbtn" href="https://glowreel.app/support.html">Support</a></p>')

# no promise of a weekly schedule in the app
sub(r"<b>New</b> in the gallery has fresh drawings every week\.", "<b>New</b> in the gallery has new drawings from time to time.")
sub(r"GR\.toast\('New this week: ' \+", "GR.toast('New drawings: ' +")

sub(r"New drawings arrive every week\.", "New drawings arrive from time to time.")
sub(r"data\.title \|\| 'New this week'", "data.title || 'New drawings'")
assert "every week" not in s

# export buttons
sub(r">Share / Save to Photos<", ">Save to Photos<")
sub(r'id="exDownload">Download<', 'id="exDownload">Share<')
sub(r"\$\('exDownload'\)\.textContent = kind === 'video' \? 'Download Video' : 'Download PNG';", "")
sub(r" \+ \(kind === 'png' \? ' \\u00b7 long-press the image to Save to Photos' : ''\)", "")

# the license-key script and the website install script
sub(r"<script>\n'use strict';\n/\* License gate\..*?</script>", "<script>\n" + (here / "native.js").read_text(encoding="utf-8") + "</script>")
sub(r"<script>\n'use strict';\n/\* Offline install:.*?</script>", "")

s = s.replace("in this browser", "on this iPad").replace("This browser has", "This iPad has")
for bad in ("gumroad", "license key", "thisaijourney", "Add to Home Screen"):
    assert bad.lower() not in s.lower(), f"still mentions {bad}"

web = here / "Web"
web.mkdir(exist_ok=True)
(web / "index.html").write_text(s, encoding="utf-8")
shutil.copy(site / "drops.json", web / "drops.json")
print("ready:", len(s), "characters")
