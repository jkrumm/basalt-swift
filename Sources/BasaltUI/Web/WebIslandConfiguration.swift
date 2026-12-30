import Foundation
import SwiftUI

/// What an app tells its islands: who it is, where its pages come from and where their links may go.
public struct WebIslandConfiguration: Sendable {
  public static let defaultScheme = "basalt-island"
  public static let defaultBridgeName = "basalt"

  /// The custom URL scheme the pages are served under. Not one the web view handles itself, such as `https`.
  public var scheme: String
  /// The name of the message handler (in the isolated world `<name>-bridge`) and of the page's own renderer object,
  /// `window.<name>.render(payload)`.
  public var bridgeName: String
  /// Answers every request of the page. Nothing else is loaded.
  public var source: any WebIslandPageSource
  /// Schemes a tapped link may leave for, besides http, https, mailto and tel.
  public var linkSchemes: Set<String>
  public var loggerSubsystem: String

  /// Serves the flat files of `bundle`, or of its folder `folder`, under the default Content-Security-Policy.
  /// A target whose resources are `.process`ed has them at the root of its bundle: pass no folder then.
  public init(
    bundle: Bundle, folder: String? = nil, scheme: String = defaultScheme, bridgeName: String = defaultBridgeName,
    linkSchemes: Set<String> = [], loggerSubsystem: String = "basalt"
  ) {
    self.init(
      source: WebIslandBundleSource(bundle: bundle, folder: folder, scheme: scheme), scheme: scheme,
      bridgeName: bridgeName, linkSchemes: linkSchemes, loggerSubsystem: loggerSubsystem)
  }

  /// Serves what `source` answers, each page with the policy the source gives it.
  public init(
    source: any WebIslandPageSource, scheme: String = defaultScheme, bridgeName: String = defaultBridgeName,
    linkSchemes: Set<String> = [], loggerSubsystem: String = "basalt"
  ) {
    self.source = source
    self.scheme = scheme
    self.bridgeName = bridgeName
    self.linkSchemes = linkSchemes
    self.loggerSubsystem = loggerSubsystem
  }
}

/// The look the host sets on the page's root element: `data-theme` (`light` or `dark`), `data-contrast="more"` with
/// increased contrast, and the CSS `color-scheme`. The page brings the CSS that reads them.
public struct WebIslandAppearance: Sendable, Equatable {
  public var colorScheme: ColorScheme
  public var contrast: ColorSchemeContrast

  public init(colorScheme: ColorScheme = .light, contrast: ColorSchemeContrast = .standard) {
    self.colorScheme = colorScheme
    self.contrast = contrast
  }
}

/// CSS variables and attributes an app sets on the page's root element, besides the appearance.
public struct WebIslandRoot: Sendable, Equatable {
  public var variables: [String: String]
  public var attributes: [String: String]

  public init(variables: [String: String] = [:], attributes: [String: String] = [:]) {
    self.variables = variables
    self.attributes = attributes
  }

  /// What the page's root gets: the app's values with the appearance on top.
  func applying(_ appearance: WebIslandAppearance) -> WebIslandRoot {
    var root = self
    let theme = appearance.colorScheme == .dark ? "dark" : "light"
    root.variables["color-scheme"] = theme
    root.attributes["data-theme"] = theme
    root.attributes["data-contrast"] = appearance.contrast == .increased ? "more" : nil
    return root
  }
}
