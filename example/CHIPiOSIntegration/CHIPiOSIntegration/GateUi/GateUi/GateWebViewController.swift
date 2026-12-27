import UIKit
import WebKit

class GateWebViewController: UIViewController, WKNavigationDelegate {
    
    var webView: WKWebView?
    var url: String?
    var card: GateSdkCard?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.title = GateUi.config.texts.checkout
        
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        let configuration = WKWebViewConfiguration()
        configuration.preferences = preferences
        self.view.backgroundColor = GateUi.config.backgroundColor
        self.webView = WKWebView(frame: CGRect.zero, configuration: configuration);
        self.webView?.backgroundColor = GateUi.config.backgroundColor
        self.view.addSubview(self.webView!);
        self.webView?.navigationDelegate = self;

        guard let urlString = self.url,
              let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" else {
            return
        }

        if let card = card {
            self.webView?.loadHTMLString(self.getCardHtml(card, url: urlString), baseURL: nil)
        } else {
            self.webView?.load(URLRequest(url: url));
        }
        // Do any additional setup after loading the view.
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        self.webView?.frame = CGRect(x: 0, y: 0, width: self.view.frame.width, height: self.view.frame.height);
    }
    
    func getCardHtml(_ card: GateSdkCard, url: String) -> String {
        let cardNumber = GateWebViewController.escapeHtml(card.cardNumber)
        let expires = GateWebViewController.escapeHtml(card.expire)
        let cvc = GateWebViewController.escapeHtml(card.cvc)
        let cardHolder = GateWebViewController.escapeHtml(card.cardHolder)
        let action = GateWebViewController.escapeHtml(url)
        return """
        <html><body onload=" ">
        <form method="POST" action="\(action)" name="card_form">
        <input type="hidden" name="card_number" value="\(cardNumber)" />
        <input type="hidden" name="expires" value="\(expires)" />
        <input type="hidden" name="cvc" value="\(cvc)" />
        <input type="hidden" name="cardholder_name" value="\(cardHolder)" />
        </form>
        <script>
        window.onload = function(){ document.forms.card_form.submit();}
        </script>
        </body></html>
        """
    }

    private static func escapeHtml(_ value: String) -> String {
        return value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
    
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow);
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""
        if scheme != "http" && scheme != "https" && scheme != "about" {
            decisionHandler(.cancel)
            return
        }

        if GateWebViewController.matchesRedirect(url, configured: GateUi.config.successUrl) {
            let vc = GateFinishViewController()
            vc.success = true
            self.navigationController?.pushViewController(vc, animated: true)
            decisionHandler(.cancel)
            return
        }
        if GateWebViewController.matchesRedirect(url, configured: GateUi.config.failUrl) {
            let vc = GateFinishViewController()
            vc.success = false
            self.navigationController?.pushViewController(vc, animated: true)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow);
    }

    static func matchesRedirect(_ url: URL, configured: String) -> Bool {
        guard let configuredURL = URL(string: configured),
              let target = URLComponents(url: configuredURL, resolvingAgainstBaseURL: false),
              let candidate = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let targetScheme = target.scheme?.lowercased(),
              let candidateScheme = candidate.scheme?.lowercased(),
              targetScheme == candidateScheme,
              let targetHost = target.host?.lowercased(),
              let candidateHost = candidate.host?.lowercased(),
              targetHost == candidateHost,
              effectivePort(target) == effectivePort(candidate) else {
            return false
        }

        guard normalizedPath(target) == normalizedPath(candidate) else {
            return false
        }

        let targetItems = target.queryItems ?? []
        let candidateItems = candidate.queryItems ?? []
        for item in targetItems {
            if !candidateItems.contains(where: { $0.name == item.name && $0.value == item.value }) {
                return false
            }
        }
        return true
    }

    private static func effectivePort(_ components: URLComponents) -> Int? {
        if let port = components.port {
            return port
        }
        switch components.scheme?.lowercased() {
        case "https":
            return 443
        case "http":
            return 80
        default:
            return nil
        }
    }

    private static func normalizedPath(_ components: URLComponents) -> String {
        var path = components.path
        if path.isEmpty {
            return "/"
        }
        if path.count > 1 && path.hasSuffix("/") {
            path.removeLast()
        }
        return path
    }
    

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}
