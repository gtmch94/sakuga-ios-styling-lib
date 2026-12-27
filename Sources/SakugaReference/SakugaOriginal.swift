import SwiftUI
// Preserve the gallery's existing single import for controls and web references.
@_exported import SakugaNative

public enum SakugaComponent: String, CaseIterable, Identifiable, Sendable {
  case button, toggle, checkbox, radio, slider, input, tabs, progress, rating, toast, tooltip
  case accordion, command, composer, copy, dial, dialog, dropzone, otp, popover, segmented, select,
    sortable, stepper
  case agentStatus = "agent-status"
  case holdButton = "hold-button"
  case notifyStack = "notify-stack"
  case pullRefresh = "pull-refresh"
  case starRating = "star-rating"
  case swipeDeck = "swipe-deck"
  public var id: String { rawValue }
  public var title: String {
    self == .otp ? "OTP" : rawValue.replacingOccurrences(of: "-", with: " ").capitalized
  }
}

#if os(iOS)
  import WebKit

  /// Runs the bundled upstream element. Give it enough space for particles and expanded menus.
  public struct SakugaOriginal: UIViewRepresentable {
    /// Assign a fresh invocation each time a method should run.
    public struct Invocation: Identifiable {
      public enum Method: String, Sendable {
        case show, hide, done, incoming, clearAll, open, close, reset, simulatePull, runTurn, flick
      }
      public let id = UUID()
      let method: Method
      let text: String?
      public init(_ method: Method, text: String? = nil) {
        self.method = method
        self.text = text
      }
    }
    let invocation: Invocation?
    let component: SakugaComponent
    var attributes: [String: String]
    let label: String
    let options: [String]
    let demo: Bool
    let event: (String, [String: Any]) -> Void

    public init(
      _ component: SakugaComponent, attributes: [String: String] = [:], label: String = "",
      options: [String] = [], demo: Bool = false, invocation: Invocation? = nil,
      onEvent: @escaping (String, [String: Any]) -> Void = { _, _ in }
    ) {
      self.invocation = invocation
      self.component = component
      self.attributes = attributes
      self.label = label
      self.options = options
      self.demo = demo
      self.event = onEvent
    }
    public final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
      var current: SakugaOriginal
      var ready = false
      init(_ value: SakugaOriginal) { current = value }
      public func userContentController(
        _ controller: WKUserContentController, didReceive message: WKScriptMessage
      ) {
        guard let data = message.body as? [String: Any], let name = data["event"] as? String else {
          return
        }
        current.event(name, data)
      }
      public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        if !current.demo { apply(webView) }
      }
      private var installed = false
      private var lastID: UUID?
      func reset() {
        installed = false
        lastID = nil
        ready = false
      }
      func apply(_ view: WKWebView) {
        var script = ""
        if !installed {
          guard
            let file = Bundle.module.url(
              forResource: current.component.id, withExtension: "js",
              subdirectory: "Original/" + current.component.id),
            let source = try? String(contentsOf: file, encoding: .utf8)
          else { return }
          script = source
          installed = true
        }
        let command = current.invocation
        let method = lastID == command?.id ? "" : command?.method.rawValue ?? ""
        lastID = command?.id
        view.callAsyncJavaScript(
          """
          const el=document.getElementById('control');
          if(!el) return;
          for(const key of el._previous || []) if(!(key in attrs)) el.removeAttribute(key);
          for(const [key,value] of Object.entries(attrs)){
          if(/^[a-z][a-z0-9-]*$/i.test(key) && !/^on/i.test(key) && el.getAttribute(key)!==value) el.setAttribute(key,value);
          }
          el._previous=Object.keys(attrs);
          if(!el.isConnected || el.parentElement.tagName==='TEMPLATE') return;
          if(!customElements.get(el.localName)){
          el.textContent=label;
          for(const title of choices) el.append(new Option(title,title));
          const script=document.createElement('script');
          script.textContent=source;
          document.head.append(script);
          if(el.localName==='sakuga-swipe-deck' && el.hasAttribute('data-paired')){
            el.shadowRoot.querySelector('.btns').style.display='none';
            window.webkit.messageHandlers.sakuga.postMessage({event:'ready'});
          }
          if(el.localName==='sakuga-agent-status' && el.hasAttribute('data-paired')){
            window.webkit.messageHandlers.sakuga.postMessage({event:'ready'});
          }
          if(el.localName==='sakuga-pull-refresh' && el.hasAttribute('data-paired')){
            el.shadowRoot.querySelector('.demo-btn').style.display='none';
            window.webkit.messageHandlers.sakuga.postMessage({event:'ready'});
          }
          }
          if(method==='flick' && el.localName==='sakuga-swipe-deck') el.flick(Number(params[0])<0 ? -1 : 1);
          else if(method && typeof el[method]==='function') el[method](...params);
          """,
          arguments: [
            "attrs": current.attributes, "label": current.label, "choices": current.options,
            "source": script, "method": method, "params": command?.text.map { [$0] } ?? [],
          ], in: nil, in: .page, completionHandler: nil)
      }
    }
    public func makeCoordinator() -> Coordinator { Coordinator(self) }
    public func makeUIView(context: Context) -> WKWebView {
      let view = WKWebView()
      view.navigationDelegate = context.coordinator
      view.configuration.userContentController.add(context.coordinator, name: "sakuga")
      view.isOpaque = false
      view.backgroundColor = .clear
      return view
    }
    public static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
      view.configuration.userContentController.removeScriptMessageHandler(forName: "sakuga")
    }
    public func updateUIView(_ view: WKWebView, context: Context) {
      let c = context.coordinator
      let old = c.current
      c.current = self
      if view.url != nil && old.component == component && old.demo == demo && old.label == label
        && old.options == options
      {
        if c.ready && !demo
          && (old.attributes != attributes || old.invocation?.id != invocation?.id)
        {
          c.apply(view)
        }
        return
      }
      c.reset()
      view.scrollView.isScrollEnabled = demo
      guard
        let url = Bundle.module.url(
          forResource: "index", withExtension: "html", subdirectory: "Original/" + component.id)
      else { return }
      if demo {
        view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        return
      }
      let tag = "sakuga-" + component.id
      view.loadHTMLString(
        """
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        body{margin:0;display:grid;place-items:center;height:100vh;overflow:hidden}
        /* Reserve the expanded footprint. Centering a changing height moves the
           header out from under the original's screen-space effects. */
        sakuga-accordion#control{height:min(170px,100vh)}
        sakuga-pull-refresh#control[data-paired]{height:196px}
        sakuga-agent-status[data-paired]::part(controls){display:none}
        </style>
        <\(tag) id="control"></\(tag)>
        <script>
        const target=document.getElementById('control');
        if(target.localName==='sakuga-input'){
          for(const event of ['focusin','focusout']){
            target.addEventListener(event,()=>window.webkit.messageHandlers.sakuga.postMessage({event}));
          }
        }
        for(const event of 'click input change complete confirm copy execute action clear close open refresh reorder send statechange swipe toggle sakuga:done'.split(' ')){
        target.addEventListener(event,e=>window.webkit.messageHandlers.sakuga.postMessage({
        event,detail:e.detail??null,value:target.value??null,checked:target.checked??null,selected:target.selected??null
        }));
        }
        </script>
        """, baseURL: url.deletingLastPathComponent())
    }
  }
#endif
