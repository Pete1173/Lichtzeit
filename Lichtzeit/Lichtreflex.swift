import SwiftUI
import WebKit

struct LichtreflexAnsicht: View {
    var aktiv: Bool
    var body: some View {
        ZStack {
            Color(red: 7.0 / 255.0, green: 4.0 / 255.0, blue: 15.0 / 255.0).ignoresSafeArea()
            LichtreflexWeb(aktiv: aktiv)
        }
    }
}

private struct LichtreflexWeb: UIViewRepresentable {
    var aktiv: Bool

    func makeCoordinator() -> Koordinator { Koordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let content = WKUserContentController()
        let bridge = WKUserScript(
            source: """
            window.Reflex = {
              postMessage: function(msg) {
                try { window.webkit.messageHandlers.reflex.postMessage(msg); } catch (e) {}
              }
            };
            document.addEventListener('DOMContentLoaded', function() {
              document.body.classList.add('embed');
              var st = document.createElement('style');
              st.textContent = 'body.embed #btnEmbed{display:none!important} #gate{padding:14px 14px 28px} .gate-card{width:100%;max-width:520px;min-width:0} .gate-title{font-size:clamp(26px,7.2vw,56px)} .gate-kicker{letter-spacing:.22em} @media (max-width:480px){#topbar{gap:6px;padding:0 10px}.tb-left{flex:0 1 auto;overflow:hidden}.wordmark{font-size:10.5px;letter-spacing:.04em}.tb-center{flex:1;justify-content:flex-start}.tb-right{gap:4px}.ibtn{width:33px;height:33px}#btnStop{height:33px;padding:0 9px}.pill{padding:4px 8px;gap:5px;font-size:11px}}';
              document.head.appendChild(st);
            });
            """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        content.addUserScript(bridge)
        content.add(context.coordinator, name: "reflex")

        let cfg = WKWebViewConfiguration()
        cfg.userContentController = content
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []

        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        let bg = UIColor(red: 7.0 / 255.0, green: 4.0 / 255.0, blue: 15.0 / 255.0, alpha: 1)
        web.backgroundColor = bg
        web.scrollView.backgroundColor = bg
        web.scrollView.isScrollEnabled = false
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never

        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-LichtreflexStart") {
            let demo = WKUserScript(
                source: """
                window.addEventListener('load', function() {
                  setTimeout(function() {
                    var ack = document.getElementById('ack');
                    var btn = document.getElementById('btnStartSoft');
                    if (ack && btn) {
                      ack.checked = true;
                      ack.dispatchEvent(new Event('change'));
                      btn.click();
                    }
                  }, 450);
                });
                """,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            )
            content.addUserScript(demo)
        }
        #endif
        if let url = Bundle.main.url(forResource: "lichtreflex", withExtension: "html") {
            web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        context.coordinator.web = web
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        if context.coordinator.warAktiv && !aktiv {
            web.evaluateJavaScript("window.LichtReflex && window.LichtReflex.pause();", completionHandler: nil)
            context.coordinator.wachHalten(false)
        }
        context.coordinator.warAktiv = aktiv
    }

    static func dismantleUIView(_ web: WKWebView, coordinator: Koordinator) {
        web.evaluateJavaScript("window.LichtReflex && window.LichtReflex.stop();", completionHandler: nil)
        web.configuration.userContentController.removeScriptMessageHandler(forName: "reflex")
        coordinator.wachHalten(false)
    }

    final class Koordinator: NSObject, WKScriptMessageHandler {
        weak var web: WKWebView?
        var warAktiv = false
        private var vorherWach: Bool?

        func wachHalten(_ ein: Bool) {
            if ein {
                if vorherWach == nil {
                    vorherWach = UIApplication.shared.isIdleTimerDisabled
                    UIApplication.shared.isIdleTimerDisabled = true
                }
            } else if let alt = vorherWach {
                UIApplication.shared.isIdleTimerDisabled = alt
                vorherWach = nil
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let text = message.body as? String,
                  let data = text.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let type = obj["type"] as? String else { return }
            switch type {
            case "reflex:started":
                if warAktiv && UIApplication.shared.applicationState == .active { wachHalten(true) }
            case "reflex:ended":
                wachHalten(false)
            case "reflex:state":
                if let d = obj["data"] as? [String: Any], let playing = d["playing"] as? Bool {
                    wachHalten(playing && warAktiv && UIApplication.shared.applicationState == .active)
                }
            default:
                break
            }
        }

        deinit {
            if let alt = vorherWach {
                DispatchQueue.main.async { UIApplication.shared.isIdleTimerDisabled = alt }
            }
        }
    }
}
