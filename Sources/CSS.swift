// swiftlint:disable:next blanket_disable_command
// swiftlint:disable identifier_name
// swiftlint:disable type_name

@resultBuilder
public enum CSSBuilder {
	public static func buildBlock(
		_ content: any CSSRule...
	) -> any CSSRule {
		return content
	}

	public static func buildBlock(
		_ content: any CSSRule
	) -> any CSSRule {
		return content
	}

	public static func buildIf(
		_ content: any CSSRule
	) -> any CSSRule {
		return content
	}
	public static func buildOptional(
		_ content: (any CSSRule)?
	) -> [any CSSRule] {
		return if let content { [content] } else { [] }
	}
	public static func buildEither(
		first content: any CSSRule
	) -> any CSSRule {
		return content
	}
	public static func buildEither(
		second content: any CSSRule
	) -> any CSSRule {
		return content
	}
	public static func buildArray(
		_ components: [any CSSRule]
	) -> any CSSRule {
		return components
	}
	public static func buildBlock() -> any CSSRule {
		[]
	}
}

@resultBuilder
public enum CSSRuleBuilder {
	public static func buildBlock(
		_ content: any CSSProperty...
	) -> any CSSProperty {
		return content
	}

	public static func buildBlock(
		_ content: any CSSProperty
	) -> any CSSProperty {
		return content
	}

	public static func buildIf(
		_ content: any CSSProperty
	) -> any CSSProperty {
		return content
	}
	public static func buildOptional(
		_ content: (any CSSProperty)?
	) -> [any CSSProperty] {
		return if let content { [content] } else { [] }
	}
	public static func buildEither(
		first content: any CSSProperty
	) -> any CSSProperty {
		return content
	}
	public static func buildEither(
		second content: any CSSProperty
	) -> any CSSProperty {
		return content
	}
	public static func buildArray(
		_ components: [any CSSProperty]
	) -> any CSSProperty {
		return components
	}
	public static func buildBlock() -> any CSSProperty {
		[]
	}
}

public struct CSS {
	let rules: any CSSRule
	public init(@CSSBuilder builder: () -> any CSSRule) {
		rules = builder()
	}

	public func render() -> String {
		self.rules.render()
	}
}

public protocol CSSRule {
	// associatedtype NestedRule: CSSRule
	func render() -> String

	// func nested(
	// 	_ selector: String,
	// 	@CSSRuleBuilder build: () -> any CSSProperty
	// ) -> NestedRule
	// TODO: add nested rules support
}

extension [any CSSRule]: CSSRule {
	public func render() -> String {
		if self.isEmpty {
			return ""
		} else {
			return self.compactMap { property in
				let s = property.render()
				if s.isEmpty {
					return nil
				} else {
					return s
				}
			}.joined(separator: "\n")
		}
	}
}

public struct CSSRuleImpl: CSSRule {
	public let selector: String
	public let properties: any CSSProperty

	public init(
		selector: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) {
		self.selector = selector
		self.properties = build()
	}

	public func render() -> String {
		return self.selector + " {\n"
			+ self.properties.render()
			+ " \n}"
	}
}

public struct CSSPartialRule {
	let partialSelector: String
	public func Class(_ name: String) -> CSSPartialRule {
		.init(partialSelector: "\(partialSelector).\(name)")
	}
	public func Class(
		_ name: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(partialSelector).\(name)",
			build: build
		)
	}
	public func Id(
		_ name: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(partialSelector)#\(name)",
			build: build
		)
	}
	public func pseudoClass(
		_ name: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(partialSelector):\(name)",
			build: build
		)
	}
	public func pseudoElement(
		_ name: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(partialSelector)::\(name)",
			build: build
		)
	}
	public subscript(
		attribute: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(partialSelector)[\(attribute)]",
			build: build
		)
	}

	// TODO: the above functions should return actual rules and not partial ones
}

public func Class(
	_ name: String,
) -> CSSPartialRule {
	.init(partialSelector: ".\(name)")
}
public func Class(
	_ name: String,
	@CSSRuleBuilder build: () -> any CSSProperty
) -> some CSSRule {
	CSSRuleImpl(selector: ".\(name)", build: build)
}
public func Universal(
	@CSSRuleBuilder build: () -> any CSSProperty
) -> some CSSRule {
	CSSRuleImpl(selector: "*", build: build)
}
public func Id(
	_ name: String,
	@CSSRuleBuilder build: () -> any CSSProperty
) -> some CSSRule {
	CSSRuleImpl(selector: "#\(name)", build: build)
}

// TODO: continue on Id, elements, states, and attributes,

extension Tag {
	public static func rule(
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		CSSRuleImpl(selector: "\(self.tag)", build: build)
	}

	public static func Id(
		_ name: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(self.tag)#\(name)",
			build: build
		)
	}
	public static func pseudoClass(
		_ name: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(self.tag):\(name)",
			build: build
		)
	}
	public static func pseudoElement(
		_ name: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(self.tag)::\(name)",
			build: build
		)
	}
	public static subscript(
		attribute: String,
		@CSSRuleBuilder build: () -> any CSSProperty
	) -> some CSSRule {
		return CSSRuleImpl(
			selector: "\(self.tag)[\(attribute)]",
			build: build
		)
	}
}

public protocol CSSProperty {
	func render() -> String
}

extension [any CSSProperty]: CSSProperty {
	public func render() -> String {
		if self.isEmpty {
			return ""
		} else {
			return self.compactMap { property in
				let s = property.render()
				if s.isEmpty {
					return nil
				} else {
					return s
				}
			}.joined(separator: "\n")
		}
	}
}

public enum CSSValue {
	case px(Int)
	case rem(Double)
	case em(Double)
	case percent(Int)
	case vh(Int)
	case vw(Int)
	case int(Int)
	case auto
	case initial
	case inherit
	case unset
	case custom(String)

	public func render() -> String {
		switch self {
		case .int(let v): return "\(v)"
		case .px(let v): return "\(v)px"
		case .rem(let v): return "\(v)rem"
		case .em(let v): return "\(v)em"
		case .percent(let v): return "\(v)%"
		case .vh(let v): return "\(v)vh"
		case .vw(let v): return "\(v)vw"
		case .auto: return "auto"
		case .initial: return "initial"
		case .inherit: return "inherit"
		case .unset: return "unset"
		case .custom(let s): return s
		}
	}
}

public enum CSSColor {
	case hex(String)
	case rgb(Int, Int, Int)
	case rgba(Int, Int, Int, Double)
	case hsl(Int, Int, Int)
	case hsla(Int, Int, Int, Double)
	case named(String)
	case red
	case green
	case blue
	// TODO: more colors
	case currentColor
	case transparent

	public func render() -> String {
		switch self {
		case .hex(let h): return h
		case .rgb(let r, let g, let b): return "rgb(\(r), \(g), \(b))"
		case .rgba(let r, let g, let b, let a):
			return "rgba(\(r), \(g), \(b), \(a))"
		case .hsl(let h, let s, let l): return "hsl(\(h), \(s)%, \(l)%)"
		case .hsla(let h, let s, let l, let a):
			return "hsla(\(h), \(s)%, \(l)%, \(a))"
		case .red: return "red"
		case .green: return "green"
		case .blue: return "blue"
		case .named(let n): return n
		case .currentColor: return "currentColor"
		case .transparent: return "transparent"
		}
	}
}

extension Int {
	public var px: CSSValue { .px(self) }
	public var percent: CSSValue { .percent(self) }
	public var vh: CSSValue { .vh(self) }
	public var vw: CSSValue { .vw(self) }
	public var value: CSSValue { .int(self) }
}

extension Double {
	public var rem: CSSValue { .rem(self) }
	public var em: CSSValue { .em(self) }
}

public enum Display: String, CSSProperty {
	case block
	case inline
	case inlineBlock = "inline-block"
	case flex
	case inlineFlex = "inline-flex"
	case grid
	case inlineGrid = "inline-grid"
	case none
	case contents
	case table
	case tableRow = "table-row"
	case tableCell = "table-cell"

	public func render() -> String { "display: \(rawValue);" }
}

// MARK: - Position

public enum Position: String, CSSProperty {
	case `static`
	case relative
	case absolute
	case fixed
	case sticky

	public func render() -> String { "position: \(rawValue);" }
}

public struct Top: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "top: \(value.render());" }
}

public struct Right: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "right: \(value.render());" }
}

public struct Bottom: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "bottom: \(value.render());" }
}

public struct Left: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "left: \(value.render());" }
}

public struct ZIndex: CSSProperty {
	let value: Int
	public init(_ value: Int) { self.value = value }
	public func render() -> String { "z-index: \(value);" }
}

// MARK: - Overflow

public enum Overflow: String, CSSProperty {
	case visible
	case hidden
	case scroll
	case auto

	public func render() -> String { "overflow: \(rawValue);" }
}

public enum OverflowX: String, CSSProperty {
	case visible
	case hidden
	case scroll
	case auto

	public func render() -> String { "overflow-x: \(rawValue);" }
}

public enum OverflowY: String, CSSProperty {
	case visible
	case hidden
	case scroll
	case auto

	public func render() -> String { "overflow-y: \(rawValue);" }
}

public struct Width: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "width: \(value.render());" }
}

public struct Height: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "height: \(value.render());" }
}

public struct MinWidth: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "min-width: \(value.render());" }
}

public struct MaxWidth: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "max-width: \(value.render());" }
}

public struct MinHeight: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "min-height: \(value.render());" }
}

public struct MaxHeight: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "max-height: \(value.render());" }
}

// MARK: - Margin

public struct Margin: CSSProperty {
	let value: String

	public init(_ value: CSSValue) {
		self.value = value.render()
	}

	public init(
		_ top: CSSValue,
		_ right: CSSValue? = nil,
		_ bottom: CSSValue? = nil,
		_ left: CSSValue? = nil
	) {
		self.value = [top, right, bottom, left]
			.compactMap { $0?.render() }
			.joined(separator: " ")
	}

	public func render() -> String { "margin: \(value);" }
}

public struct MarginTop: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "margin-top: \(value.render());" }
}

public struct MarginRight: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "margin-right: \(value.render());" }
}

public struct MarginBottom: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "margin-bottom: \(value.render());" }
}

public struct MarginLeft: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "margin-left: \(value.render());" }
}

// MARK: - Padding

public struct Padding: CSSProperty {
	let value: String

	public init(_ value: CSSValue) {
		self.value = value.render()
	}

	public init(
		_ top: CSSValue,
		_ right: CSSValue? = nil,
		_ bottom: CSSValue? = nil,
		_ left: CSSValue? = nil
	) {
		self.value = [top, right, bottom, left]
			.compactMap { $0?.render() }
			.joined(separator: " ")
	}

	public func render() -> String { "padding: \(value);" }
}

public struct PaddingTop: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "padding-top: \(value.render());" }
}

public struct PaddingRight: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "padding-right: \(value.render());" }
}

public struct PaddingBottom: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "padding-bottom: \(value.render());" }
}

public struct PaddingLeft: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "padding-left: \(value.render());" }
}

// MARK: - Border

public struct Border: CSSProperty {
	let value: String

	public init(width: CSSValue, style: BorderStyle, color: CSSColor) {
		self.value = "\(width.render()) \(style.rawValue) \(color.render())"
	}

	public init(_ value: String) {
		self.value = value
	}

	public func render() -> String { "border: \(value);" }
}

public enum BorderStyle: String, CSSProperty {
	case none, solid, dashed, dotted, double, groove, ridge, inset, outset,
		hidden
	public func render() -> String { "border-style: \(self.rawValue);" }
}

public struct BorderWidth: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "border-width: \(value.render());" }
}

public struct BorderColor: CSSProperty {
	let value: CSSColor
	public init(_ value: CSSColor) { self.value = value }
	public func render() -> String { "border-color: \(value.render());" }
}

public struct BorderRadius: CSSProperty {
	let value: CSSValue

	public init(_ value: CSSValue) {
		self.value = value
	}

	public func render() -> String { "border-radius: \(value.render());" }
}

public struct BorderTop: CSSProperty {
	let value: String
	public init(width: CSSValue, style: BorderStyle, color: CSSColor) {
		self.value = "\(width.render()) \(style.rawValue) \(color.render())"
	}
	public func render() -> String { "border-top: \(value);" }
}

public struct BorderRight: CSSProperty {
	let value: String
	public init(width: CSSValue, style: BorderStyle, color: CSSColor) {
		self.value = "\(width.render()) \(style.rawValue) \(color.render())"
	}
	public func render() -> String { "border-right: \(value);" }
}

public struct BorderBottom: CSSProperty {
	let value: String
	public init(width: CSSValue, style: BorderStyle, color: CSSColor) {
		self.value = "\(width.render()) \(style.rawValue) \(color.render())"
	}
	public func render() -> String { "border-bottom: \(value);" }
}

public struct BorderLeft: CSSProperty {
	let value: String
	public init(width: CSSValue, style: BorderStyle, color: CSSColor) {
		self.value = "\(width.render()) \(style.rawValue) \(color.render())"
	}
	public func render() -> String { "border-left: \(value);" }
}

// MARK: - Typography

public struct Color: CSSProperty {
	let value: CSSColor
	public init(_ value: CSSColor) { self.value = value }
	public func render() -> String { "color: \(value.render());" }
}

public struct FontSize: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "font-size: \(value.render());" }
}

public struct FontWeight: CSSProperty {
	let value: String

	public init(_ value: Int) {
		self.value = "\(value)"
	}

	public init(_ value: Weight) {
		self.value = value.rawValue
	}

	public enum Weight: String {
		case normal, bold, bolder, lighter
		case w100 = "100"
		case w200 = "200"
		case w300 = "300"
		case w400 = "400"
		case w500 = "500"
		case w600 = "600"
		case w700 = "700"
		case w800 = "800"
		case w900 = "900"
	}

	public func render() -> String { "font-weight: \(value);" }
}

public struct FontFamily: CSSProperty {
	public enum Generic: String {
		case serif = "serif"
		case sansSerif = "sans-serif"
		case monospace = "monospace"
		case cursive = "cursive"
		case fantasy = "fantasy"
		case systemUi = "system-ui"
		case uiSerif = "ui-serif"
		case uiSansSerif = "ui-sans-serif"
		case uiMonospace = "ui-monospace"
		case uiRounded = "ui-rounded"
		case math = "math"
		case fangsong = "fangsong"
	}

	let value: String

	public init(_ family: String? = nil, _ generic: Generic? = nil) {
		self.value = [family.map { "\"\($0)\"" }, generic?.rawValue]
			.compactMap { $0 }
			.joined(separator: ", ")
	}

	public func render() -> String { "font-family: \(value);" }
}

public enum FontStyle: String, CSSProperty {
	case normal, italic, oblique

	public func render() -> String { "font-style: \(rawValue);" }
}

public struct LineHeight: CSSProperty {
	let value: String

	public init(_ value: CSSValue) {
		self.value = value.render()
	}

	public init(_ value: Double) {
		self.value = "\(value)"
	}

	public func render() -> String { "line-height: \(value);" }
}

public enum TextAlign: String, CSSProperty {
	case left, right, center, justify, start, end

	public func render() -> String { "text-align: \(rawValue);" }
}

public enum TextDecoration: String, CSSProperty {
	case none, underline, overline
	case lineThrough = "line-through"

	public func render() -> String { "text-decoration: \(rawValue);" }
}

public enum TextTransform: String, CSSProperty {
	case none, uppercase, lowercase, capitalize

	public func render() -> String { "text-transform: \(rawValue);" }
}

public struct LetterSpacing: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "letter-spacing: \(value.render());" }
}

public struct WordSpacing: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "word-spacing: \(value.render());" }
}

public enum WhiteSpace: String, CSSProperty {
	case normal, nowrap, pre
	case preWrap = "pre-wrap"
	case preLine = "pre-line"

	public func render() -> String { "white-space: \(rawValue);" }
}

// MARK: - Background

public struct BackgroundColor: CSSProperty {
	let value: CSSColor
	public init(_ value: CSSColor) { self.value = value }
	public func render() -> String { "background-color: \(value.render());" }
}

public struct BackgroundImage: CSSProperty {
	let value: String

	public init(url: String) {
		self.value = "url('\(url)')"
	}

	public init(gradient: String) {
		self.value = gradient
	}

	public func render() -> String { "background-image: \(value);" }
}

public enum BackgroundRepeat: String, CSSProperty {
	case `repeat`
	case repeatX = "repeat-x"
	case repeatY = "repeat-y"
	case noRepeat = "no-repeat"

	public func render() -> String { "background-repeat: \(rawValue);" }
}

public enum BackgroundSize: String, CSSProperty {
	case auto, cover, contain

	public func render() -> String { "background-size: \(rawValue);" }
}

public struct BackgroundPosition: CSSProperty {
	let value: String

	public init(_ value: String) {
		self.value = value
	}

	public init(x: CSSValue, y: CSSValue) {
		self.value = "\(x.render()) \(y.render())"
	}

	public func render() -> String { "background-position: \(value);" }
}

public enum BackgroundAttachment: String, CSSProperty {
	case scroll, fixed, local

	public func render() -> String { "background-attachment: \(rawValue);" }
}

// MARK: - Flexbox

public enum FlexDirection: String, CSSProperty {
	case row
	case rowReverse = "row-reverse"
	case column
	case columnReverse = "column-reverse"

	public func render() -> String { "flex-direction: \(rawValue);" }
}

public enum FlexWrap: String, CSSProperty {
	case nowrap, wrap
	case wrapReverse = "wrap-reverse"

	public func render() -> String { "flex-wrap: \(rawValue);" }
}

public enum JustifyContent: String, CSSProperty {
	case flexStart = "flex-start"
	case flexEnd = "flex-end"
	case center
	case spaceBetween = "space-between"
	case spaceAround = "space-around"
	case spaceEvenly = "space-evenly"

	public func render() -> String { "justify-content: \(rawValue);" }
}

public enum AlignItems: String, CSSProperty {
	case flexStart = "flex-start"
	case flexEnd = "flex-end"
	case center
	case baseline
	case stretch

	public func render() -> String { "align-items: \(rawValue);" }
}

public enum AlignContent: String, CSSProperty {
	case flexStart = "flex-start"
	case flexEnd = "flex-end"
	case center
	case spaceBetween = "space-between"
	case spaceAround = "space-around"
	case stretch

	public func render() -> String { "align-content: \(rawValue);" }
}

public enum AlignSelf: String, CSSProperty {
	case auto
	case flexStart = "flex-start"
	case flexEnd = "flex-end"
	case center, baseline, stretch

	public func render() -> String { "align-self: \(rawValue);" }
}

public struct Flex: CSSProperty {
	let value: String

	public init(grow: Int = 0, shrink: Int = 1, basis: CSSValue = .auto) {
		self.value = "\(grow) \(shrink) \(basis.render())"
	}

	public init(_ value: String) {
		self.value = value
	}

	public func render() -> String { "flex: \(value);" }
}

public struct FlexGrow: CSSProperty {
	let value: Int
	public init(_ value: Int) { self.value = value }
	public func render() -> String { "flex-grow: \(value);" }
}

public struct FlexShrink: CSSProperty {
	let value: Int
	public init(_ value: Int) { self.value = value }
	public func render() -> String { "flex-shrink: \(value);" }
}

public struct FlexBasis: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "flex-basis: \(value.render());" }
}

public struct Gap: CSSProperty {
	let value: String

	public init(_ value: CSSValue) {
		self.value = value.render()
	}

	public init(row: CSSValue, column: CSSValue) {
		self.value = "\(row.render()) \(column.render())"
	}

	public func render() -> String { "gap: \(value);" }
}

public struct RowGap: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "row-gap: \(value.render());" }
}

public struct ColumnGap: CSSProperty {
	let value: CSSValue
	public init(_ value: CSSValue) { self.value = value }
	public func render() -> String { "column-gap: \(value.render());" }
}

// MARK: - Grid

public struct GridTemplateColumns: CSSProperty {
	let value: String

	public init(_ value: String) {
		self.value = value
	}

	public init(repeat count: Int, size: CSSValue) {
		self.value = "repeat(\(count), \(size.render()))"
	}

	public func render() -> String { "grid-template-columns: \(value);" }
}

public struct GridTemplateRows: CSSProperty {
	let value: String

	public init(_ value: String) {
		self.value = value
	}

	public init(repeat count: Int, size: CSSValue) {
		self.value = "repeat(\(count), \(size.render()))"
	}

	public func render() -> String { "grid-template-rows: \(value);" }
}

public struct GridColumn: CSSProperty {
	let value: String

	public init(_ value: String) {
		self.value = value
	}

	public init(start: Int, end: Int) {
		self.value = "\(start) / \(end)"
	}

	public init(span: Int) {
		self.value = "span \(span)"
	}

	public func render() -> String { "grid-column: \(value);" }
}

public struct GridRow: CSSProperty {
	let value: String

	public init(_ value: String) {
		self.value = value
	}

	public init(start: Int, end: Int) {
		self.value = "\(start) / \(end)"
	}

	public init(span: Int) {
		self.value = "span \(span)"
	}

	public func render() -> String { "grid-row: \(value);" }
}

public struct GridArea: CSSProperty {
	let value: String
	public init(_ value: String) { self.value = value }
	public func render() -> String { "grid-area: \(value);" }
}

public struct GridTemplateAreas: CSSProperty {
	let value: String

	public init(_ areas: [String]) {
		self.value = areas.map { "\"\($0)\"" }.joined(separator: " ")
	}

	public func render() -> String { "grid-template-areas: \(value);" }
}

// MARK: - Transform

public struct Transform: CSSProperty {
	let value: String

	public init(_ value: String) {
		self.value = value
	}

	public static func translate(x: CSSValue, y: CSSValue) -> Transform {
		Transform("translate(\(x.render()), \(y.render()))")
	}

	public static func translateX(_ value: CSSValue) -> Transform {
		Transform("translateX(\(value.render()))")
	}

	public static func translateY(_ value: CSSValue) -> Transform {
		Transform("translateY(\(value.render()))")
	}

	public static func scale(_ value: Double) -> Transform {
		Transform("scale(\(value))")
	}

	public static func rotate(_ degrees: Int) -> Transform {
		Transform("rotate(\(degrees)deg)")
	}

	public func render() -> String { "transform: \(value);" }
}

public struct TransformOrigin: CSSProperty {
	let value: String

	public init(_ value: String) {
		self.value = value
	}

	public init(x: CSSValue, y: CSSValue) {
		self.value = "\(x.render()) \(y.render())"
	}

	public func render() -> String { "transform-origin: \(value);" }
}

// MARK: - Transition

public struct Transition: CSSProperty {
	let value: String

	public init(
		property: String, duration: Double, timing: String = "ease",
		delay: Double = 0
	) {
		self.value = "\(property) \(duration)s \(timing) \(delay)s"
	}

	public init(_ value: String) {
		self.value = value
	}

	public func render() -> String { "transition: \(value);" }
}

public struct TransitionProperty: CSSProperty {
	let value: String
	public init(_ value: String) { self.value = value }
	public func render() -> String { "transition-property: \(value);" }
}

public struct TransitionDuration: CSSProperty {
	let value: Double
	public init(_ seconds: Double) { self.value = seconds }
	public func render() -> String { "transition-duration: \(value)s;" }
}

public struct TransitionTimingFunction: CSSProperty {
	let value: String
	public init(_ value: String) { self.value = value }
	public func render() -> String { "transition-timing-function: \(value);" }
}

public struct TransitionDelay: CSSProperty {
	let value: Double
	public init(_ seconds: Double) { self.value = seconds }
	public func render() -> String { "transition-delay: \(value)s;" }
}

// MARK: - Opacity & Visibility

public struct Opacity: CSSProperty {
	let value: Double
	public init(_ value: Double) { self.value = value }
	public func render() -> String { "opacity: \(value);" }
}

public enum Visibility: String, CSSProperty {
	case visible, hidden, collapse

	public func render() -> String { "visibility: \(rawValue);" }
}

// MARK: - Cursor

public enum Cursor: String, CSSProperty {
	case auto, `default`, pointer, text, move
	case notAllowed = "not-allowed"
	case help, wait, crosshair, grab, grabbing

	public func render() -> String { "cursor: \(rawValue);" }
}

// MARK: - Box Shadow

public struct BoxShadow: CSSProperty {
	let value: String

	public init(
		x: CSSValue, y: CSSValue, blur: CSSValue = .px(0),
		spread: CSSValue = .px(0), color: CSSColor
	) {
		self.value =
			"\(x.render()) \(y.render()) \(blur.render()) \(spread.render()) \(color.render())"
	}

	public init(_ value: String) {
		self.value = value
	}

	public func render() -> String { "box-shadow: \(value);" }
}

// MARK: - Text Shadow

public struct TextShadow: CSSProperty {
	let value: String

	public init(
		x: CSSValue, y: CSSValue, blur: CSSValue = .px(0), color: CSSColor
	) {
		self.value =
			"\(x.render()) \(y.render()) \(blur.render()) \(color.render())"
	}

	public func render() -> String { "text-shadow: \(value);" }
}

// MARK: - Box Sizing

public enum BoxSizing: String, CSSProperty {
	case contentBox = "content-box"
	case borderBox = "border-box"

	public func render() -> String { "box-sizing: \(rawValue);" }
}

// MARK: - Pointer Events

public enum PointerEvents: String, CSSProperty {
	case auto, none

	public func render() -> String { "pointer-events: \(rawValue);" }
}

// MARK: - User Select

public enum UserSelect: String, CSSProperty {
	case auto, none, text, all

	public func render() -> String { "user-select: \(rawValue);" }
}

// MARK: - Object Fit

public enum ObjectFit: String, CSSProperty {
	case fill, contain, cover, none
	case scaleDown = "scale-down"

	public func render() -> String { "object-fit: \(rawValue);" }
}

// MARK: - List Style

public enum ListStyleType: String, CSSProperty {
	case none, disc, circle, square, decimal

	public func render() -> String { "list-style-type: \(rawValue);" }
}

public enum ListStylePosition: String, CSSProperty {
	case inside, outside

	public func render() -> String { "list-style-position: \(rawValue);" }
}
