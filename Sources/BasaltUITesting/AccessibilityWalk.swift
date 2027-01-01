#if os(macOS)
  import AppKit

  /// An element a user can act on that a screen reader cannot name, or that is too small to hit.
  public struct AccessibilityFinding: Sendable, Equatable, CustomStringConvertible {
    public enum Problem: Sendable, Equatable {
      case unnamed, tooSmall
    }

    public let problem: Problem
    public let role: String
    public let name: String
    public let size: CGSize

    public var description: String {
      let what = problem == .unnamed ? "no name" : "too small"
      let named = name.isEmpty ? "" : " \"\(name)\""
      return "\(what): \(role)\(named), \(Int(size.width))x\(Int(size.height)) pt"
    }
  }

  /// Walks the accessibility tree of a hosted view and lists the actionable elements that are unnamed or smaller than
  /// `minimumSide` (24 pt is the Mac's hit target). The window's own title bar buttons are not the view's and stay out.
  @MainActor
  public func accessibilityFindings(in hosted: HostedView, minimumSide: CGFloat = 24) throws -> [AccessibilityFinding] {
    var findings: [AccessibilityFinding] = []
    var actionable = 0
    func walk(_ element: NSObject) {
      let role = (element.value(forKeyIfResponding: "accessibilityRole") as? String).map(NSAccessibility.Role.init)
      if let role, actionableRoles.contains(role) {
        actionable += 1
        let name = name(of: element)
        let size = (element.value(forKeyIfResponding: "accessibilityFrame") as? NSValue)?.rectValue.size ?? .zero
        func found(_ problem: AccessibilityFinding.Problem) {
          findings.append(AccessibilityFinding(problem: problem, role: role.rawValue, name: name, size: size))
        }
        if name.isEmpty { found(.unnamed) }
        if size.width < minimumSide || size.height < minimumSide { found(.tooSmall) }
        return
      }
      // A scroll bar's arrows, pages and thumb are the system's, and shown only with "always show scroll bars".
      if role == .scrollBar { return }
      for child in children(of: element) { walk(child) }
    }
    if let content = hosted.window.contentView { walk(content) }
    // A walk that reaches no control says nothing, so it must not pass as clean.
    guard actionable > 0 else { throw HelperFailure("the walk reached no actionable element") }
    return findings
  }

  private let actionableRoles: Set<NSAccessibility.Role> = [
    .button, .link, .checkBox, .radioButton, .popUpButton, .menuButton, .slider, .textField, .textArea, .comboBox,
    .incrementor, .disclosureTriangle,
  ]

  @MainActor
  private func children(of element: NSObject) -> [NSObject] {
    element.value(forKeyIfResponding: "accessibilityChildren") as? [NSObject] ?? []
  }

  /// Its own label or title, else its title element's, a field's placeholder, or the text inside it.
  @MainActor
  private func name(of element: NSObject) -> String {
    for key in ["accessibilityLabel", "accessibilityTitle", "accessibilityPlaceholderValue"] {
      if let text = element.value(forKeyIfResponding: key) as? String, !text.isEmpty { return text }
    }
    if let title = element.value(forKeyIfResponding: "accessibilityTitleUIElement") as? NSObject {
      let text = title.value(forKeyIfResponding: "accessibilityValue") as? String ?? ""
      if !text.isEmpty { return text }
    }
    return children(of: element).compactMap { child in
      let text = child.value(forKeyIfResponding: "accessibilityValue") as? String
      return text?.isEmpty == false ? text : name(of: child)
    }
    .filter { !$0.isEmpty }.joined(separator: " ")
  }

  extension NSObject {
    /// SwiftUI's accessibility elements answer the selectors without declaring the protocol.
    fileprivate func value(forKeyIfResponding key: String) -> Any? {
      responds(to: Selector(key)) ? value(forKey: key) : nil
    }
  }
#endif
