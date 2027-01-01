import Foundation
import os

/// The data of one chart, version 1 of what the bundled page draws; `web/src/payload.ts` is its other side.
public struct ChartPayload: Codable, Equatable, Sendable {
  public enum Kind: String, Codable, Sendable {
    case line, bar
  }

  public struct Series: Codable, Equatable, Sendable {
    public var name: String
    public var points: [Point]

    public init(name: String, points: [Point]) {
      self.name = name
      self.points = points
    }
  }

  public struct Point: Codable, Equatable, Sendable {
    public var x: String
    /// `nil` is a gap.
    public var y: Double?

    public init(x: String, y: Double?) {
      self.x = x
      self.y = y
    }

    /// The page wants the key also for a gap, and JSON has no number that is not finite.
    public func encode(to encoder: any Encoder) throws {
      var container = encoder.container(keyedBy: CodingKeys.self)
      try container.encode(x, forKey: .x)
      if let y, y.isFinite {
        try container.encode(y, forKey: .y)
      } else {
        try container.encodeNil(forKey: .y)
      }
    }
  }

  public var version: Int
  public var kind: Kind
  public var title: String
  public var unit: String
  public var series: [Series]

  public init(kind: Kind, title: String, unit: String = "", series: [Series]) {
    version = 1
    self.kind = kind
    self.title = title
    self.unit = unit
    self.series = series
  }

  /// What the page gets. A payload that cannot be encoded is logged and sent as `null`, which the page shows as its notice.
  var json: String {
    do {
      // The encoder writes UTF-8, so the text is never nil.
      return String(bytes: try JSONEncoder().encode(self), encoding: .utf8) ?? "null"
    } catch {
      Logger(subsystem: "basalt", category: "chart").error("payload not encoded: \(error, privacy: .public)")
      return "null"
    }
  }
}
