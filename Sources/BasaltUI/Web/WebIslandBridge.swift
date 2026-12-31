import Foundation
import WebKit

/// A message an app's bridge script posted with `window.__islandPost({ type, … })`.
public struct WebIslandMessage: Sendable, Equatable {
  public let type: String
  /// The whole message as a JSON object, `type` included.
  public let json: String

  init?(body: Any) {
    guard let object = body as? [String: Any], let type = object["type"] as? String,
      JSONSerialization.isValidJSONObject(object),
      let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
      let text = String(bytes: data, encoding: .utf8)
    else { return nil }
    self.type = type
    json = text
  }
}

/// The script-message handler the user content controller retains. It holds its receiver weakly, so the controller (which
/// the page's configuration keeps alive) never keeps the island alive.
@MainActor
final class WebIslandBridgeHandler: NSObject, WKScriptMessageHandler {
  var receive: (@MainActor (Any) -> Void)?

  func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
    receive?(message.body)
  }
}

/// Runs in the isolated bridge world at document start; page scripts see none of it. Everything it sets is inline style
/// through the CSSOM, which a CSP does not block.
enum WebIslandBridgeScript {
  static func source(bridgeName: String, scrollable: Bool) -> String {
    let name = literal(bridgeName)
    return """
      (() => {
        const root = document.documentElement;
        const id = String(Math.random());
        window.__islandDocument = id;
        const post = (message) => window.webkit.messageHandlers[\(name)].postMessage(message);
        window.__islandPost = post;
        let own = { variables: {}, attributes: {} };
        window.__islandApply = (next) => {
          for (const key in own.variables) if (!(key in next.variables)) root.style.removeProperty(key);
          for (const key in own.attributes) if (!(key in next.attributes)) root.removeAttribute(key);
          for (const key in next.variables) root.style.setProperty(key, next.variables[key]);
          for (const key in next.attributes) root.setAttribute(key, next.attributes[key]);
          own = next;
        };
        const measure = () =>
          document.readyState === "loading" ? null : Math.ceil(root.getBoundingClientRect().height);
        window.__islandMeasure = measure;
        let last = -1;
        let queued = false;
        const report = () => {
          queued = false;
          const value = measure();
          if (value === null || Math.abs(value - last) < 1) return;
          const first = last < 0;
          last = value;
          post({ type: "height", value });
          if (first) post({ type: "ready", document: id });
        };
        // An occluded Mac window gets no rendering updates, so neither animation frames nor ResizeObserver callbacks fire
        // there: a timer reports too (measuring forces layout), whichever comes first.
        const schedule = () => {
          if (queued) return;
          queued = true;
          requestAnimationFrame(report);
          setTimeout(report, 120);
        };
        document.addEventListener("DOMContentLoaded", () => {
          root.style.setProperty("height", "auto");
          root.style.setProperty("overflow", "\(scrollable ? "auto" : "hidden")");
          document.body.style.setProperty("height", "auto");
          document.body.style.setProperty("overflow", "\(scrollable ? "visible" : "hidden")");
          const observer = new ResizeObserver(schedule);
          observer.observe(root);
          observer.observe(document.body);
          schedule();
        });
      })();
      """
  }

  private static func literal(_ text: String) -> String {
    let data = try? JSONSerialization.data(withJSONObject: text, options: [.fragmentsAllowed])
    return data.flatMap { String(bytes: $0, encoding: .utf8) } ?? "\"\""
  }
}
