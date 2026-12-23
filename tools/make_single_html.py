"""Packs the Godot web export into one HTML file that opens with a double-click.

1. Export first:  godot --headless --export-release Web
2. Then run:      python3 tools/make_single_html.py
Result: build/MonsterGarden.html
        build/site/ has the same game as separate files, for a web page. It loads faster.

Browsers don't let a page on your disk load other files next to it. So the engine
and the game data are put inside the page, compressed.
"""
import base64, gzip, pathlib, shutil, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
WEB = ROOT / "build" / "web"
OUT = ROOT / "build" / "MonsterGarden.html"

page = (WEB / "index.html").read_text(encoding="utf-8")
TAG = '<script src="index.js"></script>'
if page.count(TAG) != 1:
    sys.exit("index.html looks different than expected. Did the Godot version change?")

packed = []
for file in sorted(WEB.iterdir()):
    if file.name.endswith((".wasm", ".pck", ".worklet.js")):
        data = base64.b64encode(gzip.compress(file.read_bytes(), 9)).decode()
        packed.append(f'<script type="text/plain" data-file="{file.name}">{data}</script>')
if len(packed) < 3:
    sys.exit("Some export files are missing in build/web.")

icon = base64.b64encode((WEB / "index.icon.png").read_bytes()).decode()
for name in ("index.icon.png", "index.apple-touch-icon.png"):
    page = page.replace(f'href="{name}"', f'href="data:image/png;base64,{icon}"')

splash = base64.b64encode((WEB / "index.png").read_bytes()).decode()
page = page.replace('src="index.png"', f'src="data:image/png;base64,{splash}"')

loader = """<script>
(function () {
	const types = {wasm: 'application/wasm', js: 'text/javascript'};
	function unpack(url) {
		const name = String(url && url.url || url).split(/[?#]/)[0].split('/').pop();
		const node = document.querySelector('script[data-file="' + name + '"]');
		if (!node) return null;
		const text = atob(node.textContent);
		const bytes = new Uint8Array(text.length);
		for (let i = 0; i < text.length; i++) bytes[i] = text.charCodeAt(i);
		const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
		const type = types[name.split('.').pop()] || 'application/octet-stream';
		return new Response(stream, {headers: {'Content-Type': type}});
	}
	const realFetch = window.fetch.bind(window);
	window.fetch = (url, options) => {
		const answer = unpack(url);
		return answer ? Promise.resolve(answer) : realFetch(url, options);
	};
	// Opened from disk there are no service workers, and asking for one is an error.
	if (location.protocol === 'file:' && navigator.serviceWorker) {
		navigator.serviceWorker.getRegistration = () => Promise.resolve(undefined);
	}
	if (window.AudioWorklet) {
		const realAdd = AudioWorklet.prototype.addModule;
		AudioWorklet.prototype.addModule = async function (url, options) {
			const answer = unpack(url);
			if (!answer) return realAdd.call(this, url, options);
			// A data address also works when the page is opened from disk.
			return realAdd.call(this, 'data:text/javascript,' + encodeURIComponent(await answer.text()), options);
		};
	}
})();
</script>
"""
# While loading: the name of the game and three shaking eggs, like the intro after it.
waiting = """<style>
#status { flex-direction: column; background: linear-gradient(#6cc4f0, #dff5f2); }
#status-progress { position: static; width: min(320px, 60vw); height: 14px; margin-top: 28px; accent-color: #ffb52e; }
#wait-title { font: 700 clamp(34px, 7vw, 76px) Fredoka, "Baloo 2", "Arial Rounded MT Bold", "Trebuchet MS", sans-serif; color: #fff8e8; text-shadow: 0 3px 0 #3a1d52, 0 -2px 0 #3a1d52, 3px 0 0 #3a1d52, -3px 0 0 #3a1d52, 0 7px 0 #3a1d52; margin-bottom: 26px; }
#wait-eggs { display: flex; gap: 26px; }
#wait-eggs i { width: 62px; height: 82px; border: 4px solid #3a1d52; border-radius: 50% 50% 50% 50% / 60% 60% 40% 40%; transform-origin: 50% 90%; animation: wait-shake 1.6s infinite; will-change: transform; }
#wait-eggs i:nth-child(1) { background: radial-gradient(circle at 35% 40%, #e0a010 0 7px, transparent 8px), radial-gradient(circle at 68% 65%, #e0a010 0 8px, transparent 9px), #ffe58a; }
#wait-eggs i:nth-child(2) { background: radial-gradient(circle at 62% 35%, #2f7fd0 0 7px, transparent 8px), radial-gradient(circle at 32% 65%, #2f7fd0 0 8px, transparent 9px), #9ed4ff; animation-delay: -.5s; }
#wait-eggs i:nth-child(3) { background: radial-gradient(circle at 38% 35%, #d8488a 0 7px, transparent 8px), radial-gradient(circle at 65% 62%, #d8488a 0 8px, transparent 9px), #ffb3d6; animation-delay: -1.1s; }
@keyframes wait-shake { 0%, 55%, 100% { transform: rotate(0); } 62%, 78% { transform: rotate(11deg); } 70%, 86% { transform: rotate(-11deg); } 93% { transform: rotate(5deg); } }
</style>
<div id="wait-title">Monster Garden</div><div id="wait-eggs"><i></i><i></i><i></i></div>
"""
BAR = '<progress id="status-progress">'
if page.count(BAR) != 1:
    sys.exit("The loading bar was not found in index.html.")
page = page.replace(BAR, waiting + BAR)

SITE = ROOT / "build" / "site"
shutil.rmtree(SITE, ignore_errors=True)
SITE.mkdir()
for file in WEB.iterdir():
    if file.name.endswith((".wasm", ".js")):
        shutil.copy(file, SITE)
# Some hosts don't serve .pck files, so the game data is sent as text.
(SITE / "index.pck.txt").write_bytes(base64.b64encode((WEB / "index.pck").read_bytes()))
site_loader = """<script>
(function () {
	const realFetch = window.fetch.bind(window);
	window.fetch = async (url, options) => {
		if (!/index\\.pck$/.test(String(url && url.url || url))) return realFetch(url, options);
		const answer = await realFetch('index.pck.txt', options);
		if (!answer.ok) return answer;
		const text = atob(await answer.text());
		const bytes = new Uint8Array(text.length);
		for (let i = 0; i < text.length; i++) bytes[i] = text.charCodeAt(i);
		return new Response(bytes);
	};
})();
</script>
"""
(SITE / "index.html").write_text(page.replace(TAG, site_loader + TAG), encoding="utf-8")

engine = (WEB / "index.js").read_text(encoding="utf-8").replace("</script", "<\\/script")
page = page.replace(TAG, "\n".join(packed) + "\n" + loader + "<script>" + engine + "</script>")
OUT.write_text(page, encoding="utf-8")
print(f"{OUT} ({OUT.stat().st_size / 1e6:.1f} MB)")
