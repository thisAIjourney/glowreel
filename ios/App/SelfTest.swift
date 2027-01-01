#if DEBUG
import WebKit

/// Used only by the automatic test build: draws, exports and records, then writes what worked to a file.
enum SelfTest {
    static func run(_ web: WKWebView) {
        Task { @MainActor in
            var out = "{\"error\":\"never became ready\"}"
            for _ in 0..<60 {
                try? await Task.sleep(for: .seconds(1))
                if (try? await web.evaluateJavaScript("window.__GR_READY===true")) as? Bool == true { break }
            }
            try? await Task.sleep(for: .seconds(4))
            do {
                let r = try await web.callAsyncJavaScript(script, arguments: [:], contentWorld: .page)
                out = r as? String ?? "{\"error\":\"no result\"}"
            } catch { out = "{\"error\":\"\(String(describing: error).replacingOccurrences(of: "\"", with: "'").replacingOccurrences(of: "\n", with: " "))\"}" }
            let u = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("selftest.json")
            try? out.write(to: u, atomically: true, encoding: .utf8)
        }
    }

    private static let script = """
    const o = { secure: isSecureContext, webcodecs: !!window.VideoEncoder, steady: GR.exp.wcReady(), mic: !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia),
      idb: !!window.indexedDB, size: innerWidth + 'x' + innerHeight, unlocked: GR.lic.unlocked, gumroad: document.documentElement.outerHTML.toLowerCase().includes('gumroad'), drops: GR.drops.items.length };
    const wait = ms => new Promise(r => setTimeout(r, ms));
    try { if (GR.tour && GR.tour.on) GR.tour.end(); } catch (e) {}
    try { const p = GR.store.PRESETS[0]; const ops = p.build(); ops.forEach(x => GR.H.commit(x)); GR.R.dirty(); o.ops = GR.H.ops.length; } catch (e) { o.drawErr = String(e); }
    try { const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d'); x.fillStyle = '#f0f'; x.fillRect(0, 0, 64, 64);
      const b = await new Promise(r => c.toBlob(r, 'image/png')); o.photo = await GR.exp.toPhotos('GlowReel-test.png', b); } catch (e) { o.photoErr = String(e); }
    try { GR.exp.png(); await wait(2500); o.pngPreview = !!document.querySelector('#exportMediaWrap img'); GR.exp.closePreview(); } catch (e) { o.pngErr = String(e); }
    return JSON.stringify(o);
    """
}
#endif
