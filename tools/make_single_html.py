"""Packs the Godot web export into one HTML file that opens with a double-click.

1. Export first:  godot --headless --export-release Web
2. Then run:      python3 tools/make_single_html.py
Result: build/MonsterGarden.html

Browsers don't let a page on your disk load other files next to it. So the engine
and the game data are put inside the page, compressed.
"""
import base64, gzip, pathlib, sys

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
engine = (WEB / "index.js").read_text(encoding="utf-8").replace("</script", "<\\/script")
page = page.replace(TAG, "\n".join(packed) + "\n" + loader + "<script>" + engine + "</script>")
OUT.write_text(page, encoding="utf-8")
print(f"{OUT} ({OUT.stat().st_size / 1e6:.1f} MB)")
