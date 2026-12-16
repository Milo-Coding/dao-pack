/// An Item's Element tag (GDD section 3).
public enum Element: String, Codable, CaseIterable, Sendable {
    case fire, water, wood, metal, earth, lightning

    /// The counter wheel: Wood > Earth > Water > Fire > Metal > Wood. Lightning is neutral.
    /// Returns true when `self` counters `other`.
    public func counters(_ other: Element) -> Bool {
        switch (self, other) {
        case (.wood, .earth), (.earth, .water), (.water, .fire), (.fire, .metal), (.metal, .wood):
            return true
        default:
            return false
        }
    }
}

/// An Item's Type tag (GDD section 3).
public enum ItemType: String, Codable, CaseIterable, Sendable {
    case weapon, charm, pill, beast, flag, scroll
}

/// A tag that a synergy references: either an Element or a Type.
/// Encoded in JSON as the bare tag name, for example `"metal"` or `"weapon"`.
public enum Tag: Hashable, Codable, Sendable, CustomStringConvertible {
    case element(Element)
    case type(ItemType)

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        if let element = Element(rawValue: raw) {
            self = .element(element)
        } else if let type = ItemType(rawValue: raw) {
            self = .type(type)
        } else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "Unknown tag '\(raw)'"))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    public var description: String {
        switch self {
        case .element(let e): return e.rawValue
        case .type(let t): return t.rawValue
        }
    }

    public var displayName: String { description.capitalizedWords }
}
