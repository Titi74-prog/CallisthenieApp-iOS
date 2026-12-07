import UIKit
import WebKit
import WidgetKit

/// Coque iOS : affiche les pages HTML de l'appli et fournit le même pont « App »
/// que MainActivity.java (version, getPref/setPref, copyText, pasteText, shareText, updateWidget).
final class WebViewController: UIViewController, WKUIDelegate, WKNavigationDelegate {

    private var webView: WKWebView!

    private var assetsDir: URL {
        Bundle.main.resourceURL!.appendingPathComponent("assets", isDirectory: true)
    }

    // MARK: - Pont JavaScript
    // Les méthodes Android sont synchrones (App.getPref renvoie directement la valeur).
    // Sur iOS, on obtient le même comportement en passant par prompt(), intercepté côté natif.
    private static let bridgePrefix = "__app__:"
    private static let bridgeJS = """
    (function () {
      if (window.App) return;
      var P = '\(bridgePrefix)';
      function call(m) {
        var a = Array.prototype.slice.call(arguments, 1);
        return window.prompt(P + JSON.stringify({ m: m, a: a }));
      }
      window.App = {
        version:      function ()     { return call('version') || ''; },
        getPref:      function (k)    { return call('getPref', String(k)); },
        setPref:      function (k, v) { call('setPref', String(k), v == null ? null : String(v)); },
        copyText:     function (t)    { call('copyText', String(t)); },
        pasteText:    function ()     { return call('pasteText') || ''; },
        shareText:    function (t)    { call('shareText', String(t)); },
        updateWidget: function ()     { call('updateWidget'); }
      };
    })();
    """

    // MARK: - Cycle de vie

    override func viewDidLoad() {
        super.viewDidLoad()

        // Même fond que la version Android (jour / nuit automatique)
        view.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0x0f / 255, green: 0x0f / 255, blue: 0x13 / 255, alpha: 1)
                : UIColor(red: 0xf2 / 255, green: 0xf2 / 255, blue: 0xf6 / 255, alpha: 1)
        }

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.addUserScript(
            WKUserScript(source: Self.bridgeJS, injectionTime: .atDocumentStart, forMainFrameOnly: true)
        )

        webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.uiDelegate = self
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = true   // balayage = bouton retour Android
        if #available(iOS 16.4, *) { webView.isInspectable = true }

        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: g.topAnchor),
            webView.bottomAnchor.constraint(equalTo: g.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        UIApplication.shared.isIdleTimerDisabled = true   // écran toujours allumé pendant la séance
        load("programme.html")
    }

    private func load(_ page: String) {
        webView.loadFileURL(assetsDir.appendingPathComponent(page), allowingReadAccessTo: assetsDir)
    }

    // MARK: - Pont : traitement des appels

    private func handleBridge(_ json: String) -> String? {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let method = obj["m"] as? String else { return nil }
        let args = obj["a"] as? [Any] ?? []
        func arg(_ i: Int) -> String? { i < args.count ? args[i] as? String : nil }

        switch method {
        case "version":
            return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        case "getPref":
            guard let key = arg(0) else { return nil }
            return SharedPrefs.get(key)
        case "setPref":
            guard let key = arg(0) else { return nil }
            SharedPrefs.set(key, arg(1))
            return nil
        case "copyText":
            UIPasteboard.general.string = arg(0) ?? ""
            toast("Réglages copiés")
            return nil
        case "pasteText":
            return UIPasteboard.general.string ?? ""
        case "shareText":
            share(arg(0) ?? "")
            return nil
        case "updateWidget":
            WidgetCenter.shared.reloadAllTimelines()
            return nil
        default:
            return nil
        }
    }

    // MARK: - WKUIDelegate (alert / confirm / prompt des pages)

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        if prompt.hasPrefix(Self.bridgePrefix) {
            completionHandler(handleBridge(String(prompt.dropFirst(Self.bridgePrefix.count))))
            return
        }
        guard presentedViewController == nil else { completionHandler(nil); return }
        let ac = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        ac.addTextField { $0.text = defaultText }
        ac.addAction(UIAlertAction(title: "Annuler", style: .cancel) { _ in completionHandler(nil) })
        ac.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(ac.textFields?.first?.text ?? "")
        })
        present(ac, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        guard presentedViewController == nil else { completionHandler(); return }
        let ac = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        ac.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(ac, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        guard presentedViewController == nil else { completionHandler(false); return }
        let ac = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        ac.addAction(UIAlertAction(title: "Annuler", style: .cancel) { _ in completionHandler(false) })
        ac.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(ac, animated: true)
    }

    /// window.open / target="_blank" : on ouvre dans Safari
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url { UIApplication.shared.open(url) }
        return nil
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.allow); return }
        switch url.scheme?.lowercased() {
        case "file", "about", "data", "blob":
            decisionHandler(.allow)
        case "http", "https":
            // Liens externes cliqués → Safari ; ressources chargées par la page → autorisées
            if navigationAction.navigationType == .linkActivated {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        default:
            // mailto:, tel:, sms:…
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    // MARK: - Utilitaires

    private func share(_ text: String) {
        let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        vc.popoverPresentationController?.sourceView = view
        (presentedViewController ?? self).present(vc, animated: true)
    }

    private func toast(_ message: String) {
        let label = UILabel()
        label.text = "  \(message)  "
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = .white
        label.backgroundColor = UIColor.black.withAlphaComponent(0.8)
        label.textAlignment = .center
        label.layer.cornerRadius = 16
        label.clipsToBounds = true
        label.alpha = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40),
            label.heightAnchor.constraint(equalToConstant: 34),
        ])
        UIView.animate(withDuration: 0.2, animations: { label.alpha = 1 }) { _ in
            UIView.animate(withDuration: 0.3, delay: 1.5, options: [], animations: { label.alpha = 0 }) { _ in
                label.removeFromSuperview()
            }
        }
    }
}
