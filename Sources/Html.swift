// swiftlint:disable:next blanket_disable_command
// swiftlint:disable type_name
// swiftlint:disable file_length

/// A type that represents an Html element or a view component.
///
/// All primitive Html tags implements this protocol, and you can
/// create your own custom components by conforming to the `Tag` protocol.
///
/// Implement the required ``Tag/body`` computed property
/// to provide the content of your custom html component.
///
///     struct Component: Tag {
///         var body: some Tag {
///             P { "Hello, World!" }
///         }
///     }
///
/// Assemble the component's body by combining one or more
/// of the built-in html tags. Similarly to SwiftUI's views.
///
/// The render function can be implemented instead of the body,
/// to generate the representing Html string of the component.
/// In case the render function is implemented, the body type
/// should be ``Never`` and it should return a ``fatalError()``
public protocol View {
	associatedtype ContentModel: View
	var attributes: [Attribute] { get set }
	var body: ContentModel { get }
	var isEmpty: Bool { get }
	func render() -> String
}

/// HTML attribute representation supporting valued and boolean attributes.
///
/// Use this enum to represent HTML attributes in their two forms:
/// - Valued attributes like `class="container"` or `href="/path"`
/// - Boolean attributes like `disabled` or `checked`
public enum Attribute {
	/// An attribute with a key-value pair, e.g., `class="header"`
	case valued(String, String)
	/// A boolean attribute with just a key, e.g., `disabled`
	case boolean(String)
}

extension View {
	public var attributes: [Attribute] {
		get { [] }
		set { fatalError("can't set attributes \(newValue)") }
	}
	public func render() -> String { body.render() }
	public var isEmpty: Bool { false }
}

/// A protocol representing HTML tags with a specific tag name.
///
/// Conforming types represent concrete HTML elements like `div`, `p`, `span`, etc.
/// The `tag` property specifies the HTML tag name that will be rendered.
///
/// Most HTML elements conform to this protocol and automatically gain rendering
/// capabilities through the default implementation.
public protocol Tag: View {
	/// The HTML tag name (e.g., "div", "p", "span")
	static var tag: String { get }
}

extension Tag {
	public func builtinRender() -> String {
		let attributeString =
			self.attributes.map { attribute in
				switch attribute {
				case .valued(let key, let value):
					" \(key)=\"\(value)\""
				case .boolean(let key):
					" \(key)"
				}
			}.joined()

		if isEmpty {
			return "<\(Self.tag)\(attributeString)/>"
		} else {
			return "<\(Self.tag)\(attributeString)>\(body.render())</\(Self.tag)>"
		}
	}

	public func render() -> String {
		builtinRender()
	}
}

/// Never implements Tag to represent html elements that have no body
extension Never: View {
	public var body: Never { fatalError() }
}

extension String: View {
	public var body: Never { fatalError() }
	public func render() -> String { self }
}

/// Result builder for constructing HTML content with a DSL syntax.
///
/// `TagBuilder` enables a declarative, SwiftUI-like syntax for building HTML structures.
/// It automatically handles multiple children, conditional rendering, and iteration.
///
/// This builder supports:
/// - Multiple child elements
/// - Optional elements with `if` statements
/// - Conditional elements with `if-else` statements
/// - Empty content
///
/// ```swift
/// Div {
///     H1 { "Welcome" }
///     if showDetails {
///         P { "Details here" }
///     }
///     Ul {
///         Li { "Item 1" }
///         Li { "Item 2" }
///     }
/// }
/// ```
@resultBuilder
public enum TagBuilder {
	public static func buildBlock<each Content: View>(
		_ content: repeat each Content
	) -> TupleView<repeat each Content> {
		return TupleView(repeat each content)
	}
	public static func buildBlock<Content>(
		_ content: Content
	) -> Content where Content: View {
		return content
	}
	public static func buildBlock() -> EmptyView { EmptyView() }
	public static func buildIf<Content: View>(
		_ content: Content
	) -> Content {
		return content
	}
	public static func buildOptional<Content: View>(
		_ content: Content?
	) -> ConditionalView<Content, EmptyView> {
		if let content {
			return .first(content)
		} else {
			return .second(.init())
		}
	}

	public static func buildEither<TrueContent: View, FalseContent: View>(
		first: TrueContent
	) -> ConditionalView<TrueContent, FalseContent> {
		return .first(first)
	}
	public static func buildEither<TrueContent: View, FalseContent: View>(
		second: FalseContent
	) -> ConditionalView<TrueContent, FalseContent> {
		return .second(second)
	}
}

/// A view that renders nothing.
///
/// Use `EmptyView` as a placeholder when a view is required but you don't want to render any content.
/// This is commonly used in conditional rendering scenarios.
public struct EmptyView: View {
	public var body: Never { fatalError() }
	public func render() -> String { "" }
}

/// A view that renders multiple child views in sequence.
///
/// `TupleView` is automatically created by result builders when you have multiple views
/// in a tag's content. You typically don't create this type directly.
///
/// The rendered output is the concatenation of all child views in order.
public struct TupleView<each Content: View>: View {
	// Store the actual tag instances
	let content: (repeat each Content)

	public init(_ content: repeat each Content) {
		self.content = (repeat each content)
	}

	public var body: Never { fatalError() }

	public func render() -> String {
		var contents: [String] = []
		for element in repeat each content {
			contents.append(element.render())
		}
		return contents.joined()
	}
}

/// A view that conditionally renders one of two possible views.
///
/// `ConditionalView` is automatically created by result builders when using
/// if-else statements in view content. You typically don't create this type directly.
///
/// The view renders either the first or second content based on the condition evaluated
/// at the time of view creation.
public enum ConditionalView<TrueContent: View, FalseContent: View>: View {
	/// The view to render when the condition is true
	case first(TrueContent)
	/// The view to render when the condition is false
	case second(FalseContent)

	public var body: Never { fatalError() }

	public func render() -> String {
		switch self {
		case .first(let trueContent):
			return trueContent.render()
		case .second(let falseContent):
			return falseContent.render()
		}
	}
}

/// A view that renders content for each element in a collection.
///
/// Use `Foreach` to iterate over a collection and generate views dynamically.
/// Similar to SwiftUI's `ForEach`, it requires either identifiable elements or
/// an explicit key path for identification.
///
/// ```swift
/// Ul {
///     Foreach(items) { item in
///         Li { item.name }
///     }
/// }
/// ```
public struct Foreach<Data, ID, Content>: View
where Data: RandomAccessCollection, ID: Hashable, Content: View {
	public var data: Data
	public var content: (Data.Element) -> Content
	private var id: KeyPath<Data.Element, ID>
	public var body: Never { fatalError() }

	/// Creates a Foreach view for identifiable elements.
	/// - Parameters:
	///   - data: The collection of data to iterate over
	///   - content: A closure that creates a view for each element
	public init(
		_ data: Data,
		@TagBuilder content: @escaping (Data.Element) -> Content
	) where Data.Element: Identifiable, ID == Data.Element.ID {
		self.data = data
		self.id = \.id
		self.content = content
	}

	/// Creates a Foreach view with an explicit identity key path.
	/// - Parameters:
	///   - data: The collection of data to iterate over
	///   - id: A key path to a unique identifier for each element
	///   - content: A closure that creates a view for each element
	public init(
		_ data: Data,
		id: KeyPath<Data.Element, ID>,
		@TagBuilder content: @escaping (Data.Element) -> Content
	) {
		self.data = data
		self.id = id
		self.content = content
	}

	public func render() -> String {
		return self.data.map { content($0).render() }.joined()
	}
}

/// Result builder for constructing HTML document structure.
///
/// This specialized builder enforces that HTML documents contain exactly one `Head`
/// followed by one `Body` element, matching the HTML5 specification.
///
/// ```swift
/// Html {
///     Head {
///         Title { "My Page" }
///     }
///     Body {
///         P { "Hello, World!" }
///     }
/// }
/// ```
@resultBuilder
public enum HtmlTagBuilder {

	/// The HtmlTagBuilder only accepts a ``Head`` and a ``Body``
	public static func buildBlock<T, U>(
		_ head: Head<T>,
		_ body: Body<U>
	) -> TupleView<Head<T>, Body<U>> {
		return TupleView(head, body)
	}

	/// This method forces the ``HtmlTagBuilder`` to contain exactly the proper content
	/// and shows a meaningful error message
	@available(
		*, unavailable,
		message:
			"The Html content should be a Head element followed by a Body element"
	)
	public static func buildBlock<each Content>(
		_ content: repeat each Content
	) -> Never {
		fatalError()
	}
}
// MARK: - Document Structure

/// HTML document root element.
///
/// The `Html` element represents the root of an HTML document and automatically
/// includes the DOCTYPE declaration when rendered.
///
/// ```swift
/// Html {
///     Head {
///         Title { "My Website" }
///     }
///     Body {
///         H1 { "Welcome" }
///     }
/// }
/// ```
public struct Html<Content: View>: Tag {
	public static var tag: String { "html" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@HtmlTagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public func render() -> String {
		"<!DOCTYPE html>\(builtinRender())"
	}
}

extension Tag {
	public consuming func id(_ content: String) -> Self {
		self.attributes.append(.valued("id", content))
		return self
	}
	public consuming func `class`(_ content: String) -> Self {
		self.attributes.append(.valued("class", content))
		return self
	}
	public consuming func slot(_ content: String) -> Self {
		self.attributes.append(.valued("slot", content))
		return self
	}
	public consuming func accesskey(_ content: String) -> Self {
		self.attributes.append(.valued("accesskey", content))
		return self
	}
	public consuming func autocapitalize(_ content: String) -> Self {
		self.attributes.append(.valued("autocapitalize", content))
		return self
	}
	public consuming func autofocus(_ content: String) -> Self {
		self.attributes.append(.valued("autofocus", content))
		return self
	}
	public consuming func contenteditable(_ content: String) -> Self {
		self.attributes.append(.valued("contenteditable", content))
		return self
	}
	public consuming func dir(_ content: String) -> Self {
		self.attributes.append(.valued("dir", content))
		return self
	}
	public consuming func draggable(_ content: String) -> Self {
		self.attributes.append(.valued("draggable", content))
		return self
	}
	public consuming func enterkeyhint(_ content: String) -> Self {
		self.attributes.append(.valued("enterkeyhint", content))
		return self
	}
	public consuming func hidden(_ content: String) -> Self {
		self.attributes.append(.valued("hidden", content))
		return self
	}
	public consuming func inert(_ content: String) -> Self {
		self.attributes.append(.valued("inert", content))
		return self
	}
	public consuming func inputmode(_ content: String) -> Self {
		self.attributes.append(.valued("inputmode", content))
		return self
	}
	public consuming func `is`(_ content: String) -> Self {
		self.attributes.append(.valued("is", content))
		return self
	}
	public consuming func itemid(_ content: String) -> Self {
		self.attributes.append(.valued("itemid", content))
		return self
	}
	public consuming func itemprop(_ content: String) -> Self {
		self.attributes.append(.valued("itemprop", content))
		return self
	}
	public consuming func itemref(_ content: String) -> Self {
		self.attributes.append(.valued("itemref", content))
		return self
	}
	public consuming func itemscope(_ content: String) -> Self {
		self.attributes.append(.valued("itemscope", content))
		return self
	}
	public consuming func itemtype(_ content: String) -> Self {
		self.attributes.append(.valued("itemtype", content))
		return self
	}
	public consuming func lang(_ content: String) -> Self {
		self.attributes.append(.valued("lang", content))
		return self
	}
	public consuming func nonce(_ content: String) -> Self {
		self.attributes.append(.valued("nonce", content))
		return self
	}
	public consuming func popover(_ content: String) -> Self {
		self.attributes.append(.valued("popover", content))
		return self
	}
	public consuming func spellcheck(_ content: String) -> Self {
		self.attributes.append(.valued("spellcheck", content))
		return self
	}
	public consuming func style(_ content: String) -> Self {
		self.attributes.append(.valued("style", content))
		return self
	}
	public consuming func tabindex(_ content: String) -> Self {
		self.attributes.append(.valued("tabindex", content))
		return self
	}
	public consuming func title(_ content: String) -> Self {
		self.attributes.append(.valued("title", content))
		return self
	}
	public consuming func translate(_ content: String) -> Self {
		self.attributes.append(.valued("translate", content))
		return self
	}
	public consuming func writingsuggestions(_ content: String) -> Self {
		self.attributes.append(.valued("writingsuggestions", content))
		return self
	}
	public consuming func onauxclick(_ content: String) -> Self {
		self.attributes.append(.valued("onauxclick", content))
		return self
	}
	public consuming func onbeforeinput(_ content: String) -> Self {
		self.attributes.append(.valued("onbeforeinput", content))
		return self
	}
	public consuming func onbeforematch(_ content: String) -> Self {
		self.attributes.append(.valued("onbeforematch", content))
		return self
	}
	public consuming func onbeforetoggle(_ content: String) -> Self {
		self.attributes.append(.valued("onbeforetoggle", content))
		return self
	}
	public consuming func onblur(_ content: String) -> Self {
		self.attributes.append(.valued("onblur", content))
		return self
	}
	public consuming func oncancel(_ content: String) -> Self {
		self.attributes.append(.valued("oncancel", content))
		return self
	}
	public consuming func oncanplay(_ content: String) -> Self {
		self.attributes.append(.valued("oncanplay", content))
		return self
	}
	public consuming func oncanplaythrough(_ content: String) -> Self {
		self.attributes.append(.valued("oncanplaythrough", content))
		return self
	}
	public consuming func onchange(_ content: String) -> Self {
		self.attributes.append(.valued("onchange", content))
		return self
	}
	public consuming func onclick(_ content: String) -> Self {
		self.attributes.append(.valued("onclick", content))
		return self
	}
	public consuming func onclose(_ content: String) -> Self {
		self.attributes.append(.valued("onclose", content))
		return self
	}
	public consuming func oncontextlost(_ content: String) -> Self {
		self.attributes.append(.valued("oncontextlost", content))
		return self
	}
	public consuming func oncontextmenu(_ content: String) -> Self {
		self.attributes.append(.valued("oncontextmenu", content))
		return self
	}
	public consuming func oncontextrestored(_ content: String) -> Self {
		self.attributes.append(.valued("oncontextrestored", content))
		return self
	}
	public consuming func oncopy(_ content: String) -> Self {
		self.attributes.append(.valued("oncopy", content))
		return self
	}
	public consuming func oncuechange(_ content: String) -> Self {
		self.attributes.append(.valued("oncuechange", content))
		return self
	}
	public consuming func oncut(_ content: String) -> Self {
		self.attributes.append(.valued("oncut", content))
		return self
	}
	public consuming func ondblclick(_ content: String) -> Self {
		self.attributes.append(.valued("ondblclick", content))
		return self
	}
	public consuming func ondrag(_ content: String) -> Self {
		self.attributes.append(.valued("ondrag", content))
		return self
	}
	public consuming func ondragend(_ content: String) -> Self {
		self.attributes.append(.valued("ondragend", content))
		return self
	}
	public consuming func ondragenter(_ content: String) -> Self {
		self.attributes.append(.valued("ondragenter", content))
		return self
	}
	public consuming func ondragleave(_ content: String) -> Self {
		self.attributes.append(.valued("ondragleave", content))
		return self
	}
	public consuming func ondragover(_ content: String) -> Self {
		self.attributes.append(.valued("ondragover", content))
		return self
	}
	public consuming func ondragstart(_ content: String) -> Self {
		self.attributes.append(.valued("ondragstart", content))
		return self
	}
	public consuming func ondrop(_ content: String) -> Self {
		self.attributes.append(.valued("ondrop", content))
		return self
	}
	public consuming func ondurationchange(_ content: String) -> Self {
		self.attributes.append(.valued("ondurationchange", content))
		return self
	}
	public consuming func onemptied(_ content: String) -> Self {
		self.attributes.append(.valued("onemptied", content))
		return self
	}
	public consuming func onended(_ content: String) -> Self {
		self.attributes.append(.valued("onended", content))
		return self
	}
	public consuming func onerror(_ content: String) -> Self {
		self.attributes.append(.valued("onerror", content))
		return self
	}
	public consuming func onfocus(_ content: String) -> Self {
		self.attributes.append(.valued("onfocus", content))
		return self
	}
	public consuming func onformdata(_ content: String) -> Self {
		self.attributes.append(.valued("onformdata", content))
		return self
	}
	public consuming func oninput(_ content: String) -> Self {
		self.attributes.append(.valued("oninput", content))
		return self
	}
	public consuming func oninvalid(_ content: String) -> Self {
		self.attributes.append(.valued("oninvalid", content))
		return self
	}
	public consuming func onkeydown(_ content: String) -> Self {
		self.attributes.append(.valued("onkeydown", content))
		return self
	}
	public consuming func onkeypress(_ content: String) -> Self {
		self.attributes.append(.valued("onkeypress", content))
		return self
	}
	public consuming func onkeyup(_ content: String) -> Self {
		self.attributes.append(.valued("onkeyup", content))
		return self
	}
	public consuming func onload(_ content: String) -> Self {
		self.attributes.append(.valued("onload", content))
		return self
	}
	public consuming func onloadeddata(_ content: String) -> Self {
		self.attributes.append(.valued("onloadeddata", content))
		return self
	}
	public consuming func onloadedmetadata(_ content: String) -> Self {
		self.attributes.append(.valued("onloadedmetadata", content))
		return self
	}
	public consuming func onloadstart(_ content: String) -> Self {
		self.attributes.append(.valued("onloadstart", content))
		return self
	}
	public consuming func onmousedown(_ content: String) -> Self {
		self.attributes.append(.valued("onmousedown", content))
		return self
	}
	public consuming func onmouseenter(_ content: String) -> Self {
		self.attributes.append(.valued("onmouseenter", content))
		return self
	}
	public consuming func onmouseleave(_ content: String) -> Self {
		self.attributes.append(.valued("onmouseleave", content))
		return self
	}
	public consuming func onmousemove(_ content: String) -> Self {
		self.attributes.append(.valued("onmousemove", content))
		return self
	}
	public consuming func onmouseout(_ content: String) -> Self {
		self.attributes.append(.valued("onmouseout", content))
		return self
	}
	public consuming func onmouseover(_ content: String) -> Self {
		self.attributes.append(.valued("onmouseover", content))
		return self
	}
	public consuming func onmouseup(_ content: String) -> Self {
		self.attributes.append(.valued("onmouseup", content))
		return self
	}
	public consuming func onpaste(_ content: String) -> Self {
		self.attributes.append(.valued("onpaste", content))
		return self
	}
	public consuming func onpause(_ content: String) -> Self {
		self.attributes.append(.valued("onpause", content))
		return self
	}
	public consuming func onplay(_ content: String) -> Self {
		self.attributes.append(.valued("onplay", content))
		return self
	}
	public consuming func onplaying(_ content: String) -> Self {
		self.attributes.append(.valued("onplaying", content))
		return self
	}
	public consuming func onprogress(_ content: String) -> Self {
		self.attributes.append(.valued("onprogress", content))
		return self
	}
	public consuming func onratechange(_ content: String) -> Self {
		self.attributes.append(.valued("onratechange", content))
		return self
	}
	public consuming func onreset(_ content: String) -> Self {
		self.attributes.append(.valued("onreset", content))
		return self
	}
	public consuming func onresize(_ content: String) -> Self {
		self.attributes.append(.valued("onresize", content))
		return self
	}
	public consuming func onscroll(_ content: String) -> Self {
		self.attributes.append(.valued("onscroll", content))
		return self
	}
	public consuming func onscrollend(_ content: String) -> Self {
		self.attributes.append(.valued("onscrollend", content))
		return self
	}
	public consuming func onsecuritypolicyviolation(_ content: String) -> Self {
		self.attributes.append(.valued("onsecuritypolicyviolation", content))
		return self
	}
	public consuming func onseeked(_ content: String) -> Self {
		self.attributes.append(.valued("onseeked", content))
		return self
	}
	public consuming func onseeking(_ content: String) -> Self {
		self.attributes.append(.valued("onseeking", content))
		return self
	}
	public consuming func onselect(_ content: String) -> Self {
		self.attributes.append(.valued("onselect", content))
		return self
	}
	public consuming func onslotchange(_ content: String) -> Self {
		self.attributes.append(.valued("onslotchange", content))
		return self
	}
	public consuming func onstalled(_ content: String) -> Self {
		self.attributes.append(.valued("onstalled", content))
		return self
	}
	public consuming func onsubmit(_ content: String) -> Self {
		self.attributes.append(.valued("onsubmit", content))
		return self
	}
	public consuming func onsuspend(_ content: String) -> Self {
		self.attributes.append(.valued("onsuspend", content))
		return self
	}
	public consuming func ontimeupdate(_ content: String) -> Self {
		self.attributes.append(.valued("ontimeupdate", content))
		return self
	}
	public consuming func ontoggle(_ content: String) -> Self {
		self.attributes.append(.valued("ontoggle", content))
		return self
	}
	public consuming func onvolumechange(_ content: String) -> Self {
		self.attributes.append(.valued("onvolumechange", content))
		return self
	}
	public consuming func onwaiting(_ content: String) -> Self {
		self.attributes.append(.valued("onwaiting", content))
		return self
	}
	public consuming func onwheel(_ content: String) -> Self {
		self.attributes.append(.valued("onwheel", content))
		return self
	}

	public consuming func custom(attr: String, _ value: String? = nil) -> Self {
		if let value {
			self.attributes.append(.valued(attr, value))
		} else {
			self.attributes.append(.boolean(attr))
		}
		return self
	}
}

/// Result builder for constructing HTML head content.
///
/// This builder restricts content to valid head elements only: `Title`, `Base`,
/// `Link`, `Style`, `Meta`, `Script`, `Noscript`, and `Template`.
///
/// ```swift
/// Head {
///     Meta(charset: "utf-8")
///     Title { "My Page" }
///     Link(rel: "stylesheet", href: "/styles.css")
/// }
/// ```
@resultBuilder
public enum HeadTagBuilder {
	public static func buildBlock<each Content: HeadElement>(
		_ content: repeat each Content
	) -> TupleView<repeat each Content> {
		return TupleView(repeat each content)
	}
	public static func buildBlock<Content>(
		_ content: Content
	) -> Content where Content: HeadElement {
		return content
	}

	@available(
		*, unavailable,
		message: """
			The Head can only contains one or more of these elements:
			- Title
			- Base
			- Link
			- Style
			- Meta
			- Script
			- Noscript
			- Template
			"""
	)
	public static func buildBlock<each Content>(
		_ content: repeat each Content
	) -> Never {
		fatalError()
	}
}

/// Head element - contains metadata about the HTML document.
///
/// The head section contains document metadata such as title, character encoding,
/// stylesheets, and scripts. Content here is not displayed on the page.
///
/// ```swift
/// Head {
///     Meta(charset: "utf-8")
///     Title { "My Website" }
///     Link(rel: "stylesheet", href: "/main.css")
/// }
/// ```
public struct Head<Content: View>: Tag {
	public static var tag: String { "head" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@HeadTagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Result builder for text-only content.
///
/// This builder restricts content to plain strings only, ensuring that elements
/// like `Title` and `Style` contain only text content without nested HTML elements.
@resultBuilder
public enum TextBuilder {
	public static func buildBlock(_ content: String) -> String {
		return content
	}

	/// This method forces the ``TextBuilder`` to contain exactly the proper content
	/// and shows a meaningful error message
	@available(
		*, unavailable, message: "The content of the tag should be a String"
	)
	public static func buildBlock<each Content>(
		_ content: repeat each Content
	) -> Never {
		fatalError()
	}

}

/// Protocol for elements that are valid within the HTML head section.
///
/// Elements conforming to this protocol can appear inside `Head` tags, such as
/// `Title`, `Meta`, `Link`, `Style`, and `Script`.
public protocol HeadElement: Tag {}

/// Title element - defines the document's title shown in browser tabs.
///
/// The title element specifies the document title that appears in the browser's
/// title bar or tab. Each document should have exactly one title.
///
/// ```swift
/// Title { "My Website - Home" }
/// ```
public struct Title<Content: View>: HeadElement {
	public static var tag: String { "title" }
	public var attributes: [Attribute]
	public var body: Content

	public init(
		@TextBuilder content: () -> Content
	) {
		self.attributes = []
		self.body = content()
	}
}

/// Meta element - represents document metadata.
///
/// Meta elements provide information about the HTML document including character
/// encoding, viewport settings, descriptions, and other metadata.
///
/// ```swift
/// Meta(charset: "utf-8")
/// Meta(name: "viewport", content: "width=device-width, initial-scale=1")
/// Meta(name: "description", content: "A sample website")
/// ```
public struct Meta: HeadElement {
	public static var tag: String { "meta" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	/// Creates a meta element with specified attributes.
	/// - Parameters:
	///   - name: The metadata name
	///   - content: The metadata value
	///   - httpEquiv: HTTP header equivalent name
	///   - charset: Character encoding declaration
	///   - media: Media query for the metadata
	public init(
		name: String? = nil,
		content: String? = nil,
		httpEquiv: String? = nil,
		charset: String? = nil,
		media: String? = nil
	) {
		var attrs: [Attribute] = []
		if let name { attrs.append(.valued("name", name)) }
		if let content { attrs.append(.valued("content", content)) }
		if let httpEquiv { attrs.append(.valued("httpEquiv", httpEquiv)) }
		if let charset { attrs.append(.valued("charset", charset)) }
		if let media { attrs.append(.valued("media", media)) }
		self.attributes = attrs
	}
}

/// Link element - defines relationships between the current document and external resources.
///
/// Commonly used to link stylesheets, fonts, favicons, and other external resources.
/// The `rel` attribute specifies the relationship type.
///
/// ```swift
/// Link(rel: "stylesheet", href: "/styles.css")
/// Link(rel: "icon", href: "/favicon.ico")
/// ```
public struct Link: HeadElement {
	public static var tag: String { "link" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	/// Creates a link element.
	/// - Parameters:
	///   - rel: The relationship type (e.g., "stylesheet", "icon")
	///   - href: The URL of the linked resource
	public init(
		rel: String,
		href: String,
	) {
		self.attributes = [.valued("rel", rel), .valued("href", href)]
	}

	public consuming func crossorigin(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("crossorigin", content))
		} else {
			self.attributes.append(.boolean("crossorigin"))
		}
		return self
	}
	public consuming func type(_ content: String) -> Self {
		self.attributes.append(.valued("type", content))
		return self
	}
	public consuming func media(_ content: String) -> Self {
		self.attributes.append(.valued("media", content))
		return self
	}
	public consuming func integrety(_ content: String) -> Self {
		self.attributes.append(.valued("integrety", content))
		return self
	}
	public consuming func hreflang(_ content: String) -> Self {
		self.attributes.append(.valued("hreflang", content))
		return self
	}
	public consuming func referrerpolicy(_ content: String) -> Self {
		self.attributes.append(.valued("referrerpolicy", content))
		return self
	}
	public consuming func sizes(_ content: String) -> Self {
		self.attributes.append(.valued("sizes", content))
		return self
	}
	public consuming func imagesrcset(_ content: String) -> Self {
		self.attributes.append(.valued("imagesrcset", content))
		return self
	}
	public consuming func imagesizes(_ content: String) -> Self {
		self.attributes.append(.valued("imagesizes", content))
		return self
	}
	public consuming func `as`(_ content: String) -> Self {
		self.attributes.append(.valued("as", content))
		return self
	}
	public consuming func blocking(_ content: String) -> Self {
		self.attributes.append(.valued("blocking", content))
		return self
	}
	public consuming func color(_ content: String) -> Self {
		self.attributes.append(.valued("color", content))
		return self
	}
	public consuming func disabled(_ content: String) -> Self {
		self.attributes.append(.valued("disabled", content))
		return self
	}
	public consuming func fetchpriority(_ content: String) -> Self {
		self.attributes.append(.valued("fetchpriority", content))
		return self
	}
}

/// Style element - contains CSS styles for the document.
///
/// Use this element to embed CSS directly in the HTML document.
/// For external stylesheets, use `Link` instead.
///
/// ```swift
/// Style {
///     """
///     body { font-family: sans-serif; }
///     .header { color: blue; }
///     """
/// }
/// ```
public struct Style<Content: View>: HeadElement {
	public static var tag: String { "style" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TextBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func media(_ content: String) -> Self {
		self.attributes.append(.valued("media", content))
		return self
	}

	public consuming func blocking(_ content: String) -> Self {
		self.attributes.append(.valued("media", content))
		return self
	}
}

/// Script element - embeds or references executable JavaScript code.
///
/// Use this element to include JavaScript in your document, either inline or
/// by referencing an external file with the `src` parameter.
///
/// ```swift
/// Script(src: "/app.js") { "" }
/// Script { "console.log('Hello');" }
/// ```
public struct Script<Content: View>: HeadElement {
	public static var tag: String { "script" }
	public var attributes: [Attribute]
	public var body: Content

	/// Creates a script element.
	/// - Parameters:
	///   - src: Optional URL of external script file
	///   - content: Inline JavaScript code (use empty string for external scripts)
	public init(src: String? = nil, @TextBuilder content: () -> Content) {
		self.attributes = []
		if let src { self.attributes.append(.valued("src", src)) }
		self.body = content()
	}

	public consuming func type(_ content: String) -> Self {
		self.attributes.append(.valued("type", content))
		return self
	}
	public consuming func nomodule(_ content: String) -> Self {
		self.attributes.append(.valued("nomodule", content))
		return self
	}
	public consuming func async(_ content: String) -> Self {
		self.attributes.append(.valued("async", content))
		return self
	}
	public consuming func `defer`(_ content: String) -> Self {
		self.attributes.append(.valued("defer", content))
		return self
	}
	public consuming func crossorigin(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("crossorigin", content))
		} else {
			self.attributes.append(.boolean("crossorigin"))
		}
		return self
	}
	public consuming func integrity(_ content: String) -> Self {
		self.attributes.append(.valued("integrity", content))
		return self
	}
	public consuming func referrerpolicy(_ content: String) -> Self {
		self.attributes.append(.valued("referrerpolicy", content))
		return self
	}
	public consuming func blocking(_ content: String) -> Self {
		self.attributes.append(.valued("blocking", content))
		return self
	}
	public consuming func fetchpriority(_ content: String) -> Self {
		self.attributes.append(.valued("fetchpriority", content))
		return self
	}
}

/// Base element - specifies the base URL for all relative URLs in the document.
///
/// This element sets a default URL and/or target for all relative links in the document.
/// Only one base element should appear in a document.
///
/// ```swift
/// Base(href: "https://example.com/", target: "_blank")
/// ```
public struct Base: HeadElement {
	public static var tag: String { "base" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	/// Creates a base element.
	/// - Parameters:
	///   - target: Default target for all links
	///   - href: Base URL for relative URLs
	public init(target: String? = nil, href: String? = nil) {
		self.attributes = []
		if let target { self.attributes.append(.valued("target", target)) }
		if let href { self.attributes.append(.valued("href", href)) }
	}
}

// TODO: noscript
// TODO: template

/// Body element - contains the visible content of the HTML document.
///
/// The body element holds all content that is displayed to users, including text,
/// images, links, lists, and other HTML elements.
///
/// ```swift
/// Body {
///     Header {
///         H1 { "Welcome" }
///     }
///     Main {
///         P { "This is the main content." }
///     }
/// }
/// ```
public struct Body<Content: View>: Tag {
	public static var tag: String { "body" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func onafterprint(_ content: String) -> Self {
		self.attributes.append(.valued("onafterprint", content))
		return self
	}
	public consuming func onbeforeprint(_ content: String) -> Self {
		self.attributes.append(.valued("onbeforeprint", content))
		return self
	}
	public consuming func onbeforeunload(_ content: String) -> Self {
		self.attributes.append(.valued("onbeforeunload", content))
		return self
	}
	public consuming func onhashchange(_ content: String) -> Self {
		self.attributes.append(.valued("onhashchange", content))
		return self
	}
	public consuming func onlanguagechange(_ content: String) -> Self {
		self.attributes.append(.valued("onlanguagechange", content))
		return self
	}
	public consuming func onmessage(_ content: String) -> Self {
		self.attributes.append(.valued("onmessage", content))
		return self
	}
	public consuming func onmessageerror(_ content: String) -> Self {
		self.attributes.append(.valued("onmessageerror", content))
		return self
	}
	public consuming func onoffline(_ content: String) -> Self {
		self.attributes.append(.valued("onoffline", content))
		return self
	}
	public consuming func ononline(_ content: String) -> Self {
		self.attributes.append(.valued("ononline", content))
		return self
	}
	public consuming func onpageswap(_ content: String) -> Self {
		self.attributes.append(.valued("onpageswap", content))
		return self
	}
	public consuming func onpagehide(_ content: String) -> Self {
		self.attributes.append(.valued("onpagehide", content))
		return self
	}
	public consuming func onpagereveal(_ content: String) -> Self {
		self.attributes.append(.valued("onpagereveal", content))
		return self
	}
	public consuming func onpageshow(_ content: String) -> Self {
		self.attributes.append(.valued("onpageshow", content))
		return self
	}
	public consuming func onpopstate(_ content: String) -> Self {
		self.attributes.append(.valued("onpopstate", content))
		return self
	}
	public consuming func onrejectionhandled(_ content: String) -> Self {
		self.attributes.append(.valued("onrejectionhandled", content))
		return self
	}
	public consuming func onstorage(_ content: String) -> Self {
		self.attributes.append(.valued("onstorage", content))
		return self
	}
	public consuming func onunhandledrejection(_ content: String) -> Self {
		self.attributes.append(.valued("onunhandledrejection", content))
		return self
	}
	public consuming func onunloa(_ content: String) -> Self {
		self.attributes.append(.valued("onunloa", content))
		return self
	}
}

// MARK: - Inline Text Elements

/// Anchor element - creates a hyperlink.
///
/// The a element creates links to other pages, files, email addresses, locations
/// within the same page, or any other URL.
///
/// ```swift
/// A(href: "https://example.com") { "Visit Example" }
///     .target("_blank")
///     .rel("noopener")
/// ```
public struct A<Content: View>: Tag {
	public static var tag: String { "a" }
	public var attributes: [Attribute]
	public var body: Content

	public init(href: String? = nil, @TagBuilder content: () -> Content) {
		self.attributes = []
		if let href { self.attributes.append(.valued("href", href)) }
		self.body = content()
	}

	public consuming func target(_ content: String) -> Self {
		self.attributes.append(.valued("target", content))
		return self
	}
	public consuming func download(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("download", content))
		} else {
			self.attributes.append(.boolean("download"))
		}
		return self
	}
	public consuming func ping(_ content: String) -> Self {
		self.attributes.append(.valued("ping", content))
		return self
	}
	public consuming func rel(_ content: String) -> Self {
		self.attributes.append(.valued("rel", content))
		return self
	}
	public consuming func hreflang(_ content: String) -> Self {
		self.attributes.append(.valued("hreflang", content))
		return self
	}
	public consuming func type(_ content: String) -> Self {
		self.attributes.append(.valued("type", content))
		return self
	}
	public consuming func referrerpolicy(_ content: String) -> Self {
		self.attributes.append(.valued("referrerpolicy", content))
		return self
	}
}

/// Emphasis element - indicates stress emphasis.
///
/// Use em to emphasize text that should be stressed when read aloud.
/// Typically rendered in italic, but the semantic meaning is more important
/// than the visual presentation.
///
/// ```swift
/// P {
///     "Make sure to "
///     Em { "save your work" }
///     " frequently."
/// }
/// ```
public struct Em<Content: View>: Tag {
	public static var tag: String { "em" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Strong element - indicates strong importance.
///
/// Use strong to mark text with strong importance, seriousness, or urgency.
/// Typically rendered in bold, but the semantic meaning is more important
/// than the visual presentation.
///
/// ```swift
/// P {
///     Strong { "Warning:" }
///     " This action cannot be undone."
/// }
/// ```
public struct Strong<Content: View>: Tag {
	public static var tag: String { "strong" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Small element - represents side comments and small print
public struct Small<Content: View>: Tag {
	public static var tag: String { "small" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Strikethrough element - represents things that are no longer relevant
public struct S<Content: View>: Tag {
	public static var tag: String { "s" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Citation element - marks the title of a creative work
public struct Cite<Content: View>: Tag {
	public static var tag: String { "cite" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Quote element - indicates a short inline quotation
public struct Q<Content: View>: Tag {
	public static var tag: String { "q" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func cite(_ content: String) -> Self {
		self.attributes.append(.valued("cite", content))
		return self
	}
}

/// Definition element - marks the term being defined
public struct Dfn<Content: View>: Tag {
	public static var tag: String { "dfn" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Abbreviation element - represents an abbreviation or acronym
public struct Abbr<Content: View>: Tag {
	public static var tag: String { "abbr" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Ruby element - represents ruby annotations for East Asian typography
public struct Ruby<Content: View>: Tag {
	public static var tag: String { "ruby" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Ruby Text element - provides pronunciation/translation in ruby annotations
public struct Rt<Content: View>: Tag {
	public static var tag: String { "rt" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Ruby Parenthesis element - provides fallback parentheses for ruby annotations
public struct Rp<Content: View>: Tag {
	public static var tag: String { "rp" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Data element - links content with machine-readable translation
public struct Data<Content: View>: Tag {
	public static var tag: String { "data" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func value(_ content: String) -> Self {
		self.attributes.append(.valued("value", content))
		return self
	}
}

/// Time element - represents a specific time or date
public struct Time<Content: View>: Tag {
	public static var tag: String { "time" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func datetime(_ content: String) -> Self {
		self.attributes.append(.valued("datetime", content))
		return self
	}
}

/// Code element - represents a fragment of computer code.
///
/// Use code for inline code snippets, variable names, function names, or any
/// computer code within text. For multi-line code blocks, combine with Pre.
///
/// ```swift
/// P {
///     "Use the "
///     Code { "print()" }
///     " function to output text."
/// }
/// ```
public struct Code<Content: View>: Tag {
	public static var tag: String { "code" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Variable element - represents a variable in programming or math
public struct Var<Content: View>: Tag {
	public static var tag: String { "var" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Sample element - represents sample output from a program
public struct Samp<Content: View>: Tag {
	public static var tag: String { "samp" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Keyboard element - represents user input from a keyboard
public struct Kbd<Content: View>: Tag {
	public static var tag: String { "kbd" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Subscript element - represents subscript text
public struct Sub<Content: View>: Tag {
	public static var tag: String { "sub" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Superscript element - represents superscript text
public struct Sup<Content: View>: Tag {
	public static var tag: String { "sup" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Italic element - represents text in alternate voice or mood
public struct I<Content: View>: Tag {
	public static var tag: String { "i" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Bold element - draws attention to text without extra importance
public struct B<Content: View>: Tag {
	public static var tag: String { "b" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Underline element - represents text with non-textual annotation
public struct U<Content: View>: Tag {
	public static var tag: String { "u" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Mark element - represents marked or highlighted text
public struct Mark<Content: View>: Tag {
	public static var tag: String { "mark" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Bidirectional Isolate element - isolates text for bidirectional formatting
public struct Bdi<Content: View>: Tag {
	public static var tag: String { "bdi" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Bidirectional Override element - overrides text directionality
public struct Bdo<Content: View>: Tag {
	public static var tag: String { "bdo" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Span element - a generic inline container.
///
/// The span element is an inline container with no semantic meaning.
/// Use it to group inline content for styling or scripting purposes.
/// For semantic inline markup, prefer elements like `Em`, `Strong`, or `Code`.
///
/// ```swift
/// P {
///     "This is "
///     Span { "highlighted text" }
///         .class("highlight")
///     " in a paragraph."
/// }
/// ```
public struct Span<Content: View>: Tag {
	public static var tag: String { "span" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Line Break element - produces a line break
public struct Br: Tag {
	public static var tag: String { "br" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init() {
		self.attributes = []
	}
}

/// Word Break Opportunity element - suggests line break opportunity
public struct Wbr: Tag {
	public static var tag: String { "wbr" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init() {
		self.attributes = []
	}
}

// MARK: - Table Elements

/// Table element - represents tabular data.
///
/// Use table for displaying data in rows and columns. Tables should be used for
/// data presentation, not for layout purposes.
///
/// ```swift
/// Table {
///     Thead {
///         Tr {
///             Th { "Name" }
///             Th { "Age" }
///         }
///     }
///     Tbody {
///         Tr {
///             Td { "Alice" }
///             Td { "30" }
///         }
///     }
/// }
/// ```
public struct Table<Content: View>: Tag {
	public static var tag: String { "table" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Caption element - represents the title of a table
public struct Caption<Content: View>: Tag {
	public static var tag: String { "caption" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Column Group element - defines a group of columns in a table
public struct Colgroup<Content: View>: Tag {
	public static var tag: String { "colgroup" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func span(_ content: String) -> Self {
		self.attributes.append(.valued("span", content))
		return self
	}
}

/// Column element - defines properties for table columns
public struct Col: Tag {
	public static var tag: String { "col" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init() {
		self.attributes = []
	}

	public consuming func span(_ content: String) -> Self {
		self.attributes.append(.valued("span", content))
		return self
	}
}

/// Table Body element - groups body content in a table
public struct Tbody<Content: View>: Tag {
	public static var tag: String { "tbody" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Table Head element - groups header content in a table
public struct Thead<Content: View>: Tag {
	public static var tag: String { "thead" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Table Footer element - groups footer content in a table
public struct Tfoot<Content: View>: Tag {
	public static var tag: String { "tfoot" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Table Row element - represents a row of cells in a table
public struct Tr<Content: View>: Tag {
	public static var tag: String { "tr" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Table Header Cell element - defines a header cell in a table
public struct Th<Content: View>: Tag {
	public static var tag: String { "th" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func colspan(_ content: String) -> Self {
		self.attributes.append(.valued("colspan", content))
		return self
	}
	public consuming func rowspan(_ content: String) -> Self {
		self.attributes.append(.valued("rowspan", content))
		return self
	}
	public consuming func headers(_ content: String) -> Self {
		self.attributes.append(.valued("headers", content))
		return self
	}
	public consuming func scope(_ content: String) -> Self {
		self.attributes.append(.valued("scope", content))
		return self
	}
	public consuming func abbr(_ content: String) -> Self {
		self.attributes.append(.valued("abbr", content))
		return self
	}
}

/// Table Data Cell element - defines a data cell in a table
public struct Td<Content: View>: Tag {
	public static var tag: String { "td" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func colspan(_ content: String) -> Self {
		self.attributes.append(.valued("colspan", content))
		return self
	}
	public consuming func rowspan(_ content: String) -> Self {
		self.attributes.append(.valued("rowspan", content))
		return self
	}
	public consuming func headers(_ content: String) -> Self {
		self.attributes.append(.valued("headers", content))
		return self
	}
}

// MARK: - Sectioning Elements

/// Article element - represents a self-contained composition.
///
/// Use article for content that makes sense independently, such as blog posts,
/// news articles, forum posts, or any content that could be distributed or
/// syndicated independently.
///
/// ```swift
/// Article {
///     H2 { "Article Title" }
///     P { "Article content..." }
///     Footer {
///         "Published on January 1, 2024"
///     }
/// }
/// ```
public struct Article<Content: View>: Tag {
	public static var tag: String { "article" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Section element - represents a thematic grouping of content.
///
/// Use section to group related content that has a natural heading. It's a semantic
/// sectioning element that typically includes a heading element (h1-h6).
///
/// ```swift
/// Section {
///     H2 { "Features" }
///     P { "Our product includes..." }
/// }
/// ```
public struct Section<Content: View>: Tag {
	public static var tag: String { "section" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Nav element - represents a section with navigation links.
///
/// Use nav for major navigation blocks such as site menus, tables of contents,
/// or page navigation. Not all groups of links need to be in a nav element.
///
/// ```swift
/// Nav {
///     Ul {
///         Li { A(href: "/") { "Home" } }
///         Li { A(href: "/about") { "About" } }
///         Li { A(href: "/contact") { "Contact" } }
///     }
/// }
/// ```
public struct Nav<Content: View>: Tag {
	public static var tag: String { "nav" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Aside element - represents content tangentially related to the main content.
///
/// Use aside for sidebars, pull quotes, advertisements, or related content that
/// complements but is separate from the main content flow. The content should be
/// related to the surrounding content but could be removed without affecting the
/// main content's meaning.
///
/// ```swift
/// Aside {
///     H3 { "Related Articles" }
///     Ul {
///         Li { A(href: "/article1") { "Article 1" } }
///         Li { A(href: "/article2") { "Article 2" } }
///     }
/// }
/// .class("sidebar")
/// ```
public struct Aside<Content: View>: Tag {
	public static var tag: String { "aside" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Header element - represents introductory content.
///
/// Use header for introductory content or navigational aids. It typically contains
/// headings, logos, search forms, or navigation. A header can be used multiple times
/// in a document (e.g., for article headers).
///
/// ```swift
/// Header {
///     H1 { "Site Title" }
///     Nav {
///         // Navigation links
///     }
/// }
/// ```
public struct Header<Content: View>: Tag {
	public static var tag: String { "header" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Footer element - represents a footer for its nearest sectioning content.
///
/// Use footer for information about its containing element such as author info,
/// copyright, related links, or contact information. A footer can be used multiple
/// times in a document (e.g., for article footers).
///
/// ```swift
/// Footer {
///     P { "Copyright 2024 Company Name" }
///     Address {
///         "Contact: "
///         A(href: "mailto:info@example.com") { "info@example.com" }
///     }
/// }
/// ```
public struct Footer<Content: View>: Tag {
	public static var tag: String { "footer" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Address element - represents contact information.
///
/// Use address to provide contact information for its nearest article or body
/// ancestor. Typically used for author contact details or organization addresses.
///
/// ```swift
/// Address {
///     "Written by "
///     A(href: "mailto:author@example.com") { "John Doe" }
///     Br()
///     "123 Main St, City, State 12345"
/// }
/// ```
public struct Address<Content: View>: Tag {
	public static var tag: String { "address" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

// MARK: - Heading Elements

/// Heading Level 1 element - represents the highest section heading.
///
/// Use h1 for the main heading of the page. There should typically be only one
/// h1 per page for proper document structure and SEO.
public struct H1<Content: View>: Tag {
	public static var tag: String { "h1" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Heading Level 2 element - represents a section heading.
///
/// Use h2 for major section headings. Headings should be used in hierarchical
/// order (h1, then h2, then h3, etc.) for proper document structure.
public struct H2<Content: View>: Tag {
	public static var tag: String { "h2" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Heading Level 3 element - represents a section heading
public struct H3<Content: View>: Tag {
	public static var tag: String { "h3" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Heading Level 4 element - represents a section heading
public struct H4<Content: View>: Tag {
	public static var tag: String { "h4" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Heading Level 5 element - represents a section heading
public struct H5<Content: View>: Tag {
	public static var tag: String { "h5" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Heading Level 6 element - represents the lowest section heading
public struct H6<Content: View>: Tag {
	public static var tag: String { "h6" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Heading Group element - represents a multi-level heading
public struct Hgroup<Content: View>: Tag {
	public static var tag: String { "hgroup" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

// MARK: - Grouping Content Elements

/// Paragraph element - represents a paragraph of text.
///
/// Use the p element to mark up paragraphs of text. It's a block-level element
/// that creates vertical spacing before and after the content.
///
/// ```swift
/// P {
///     "This is a paragraph with "
///     Strong { "bold text" }
///     " and regular text."
/// }
/// ```
public struct P<Content: View>: Tag {
	public static var tag: String { "p" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Horizontal Rule element - represents a thematic break
public struct Hr: Tag {
	public static var tag: String { "hr" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init() {
		self.attributes = []
	}
}

/// Preformatted Text element - represents preformatted text.
///
/// Use pre to preserve whitespace and line breaks exactly as written in the HTML.
/// Commonly used for code blocks, ASCII art, or any content where formatting matters.
///
/// ```swift
/// Pre {
///     Code {
///         """
///         function hello() {
///             console.log("Hello!");
///         }
///         """
///     }
/// }
/// ```
public struct Pre<Content: View>: Tag {
	public static var tag: String { "pre" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Block Quote element - represents a section quoted from another source.
///
/// Use blockquote for extended quotations from external sources. Use the `cite`
/// attribute to specify the source URL.
///
/// ```swift
/// Blockquote {
///     P { "The only way to do great work is to love what you do." }
///     Footer {
///         "— Steve Jobs"
///     }
/// }
/// .cite("https://example.com/quotes")
/// ```
public struct Blockquote<Content: View>: Tag {
	public static var tag: String { "blockquote" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func cite(_ content: String) -> Self {
		self.attributes.append(.valued("cite", content))
		return self
	}
}

/// Division element - a generic container for flow content.
///
/// The div element is a block-level container with no semantic meaning.
/// Use it to group content for styling or scripting purposes. For semantic
/// grouping, prefer elements like `Article`, `Section`, or `Nav`.
///
/// ```swift
/// Div {
///     H2 { "Section Title" }
///     P { "Content goes here" }
/// }
/// .class("container")
/// ```
public struct Div<Content: View>: Tag {
	public static var tag: String { "div" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Main element - represents the dominant content of the document body.
///
/// The main element should contain content that is unique to the document,
/// excluding content that is repeated across pages (headers, footers, navigation).
/// There should be only one main element per document.
///
/// ```swift
/// Main {
///     Article {
///         H1 { "Page Title" }
///         P { "Main content..." }
///     }
/// }
/// ```
public struct Main<Content: View>: Tag {
	public static var tag: String { "main" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Search element - represents a section containing search functionality.
///
/// Use the search element to mark up a section that contains search or filtering
/// functionality for the site or application. This is a landmark role for accessibility.
///
/// ```swift
/// Search {
///     Form {
///         Label { "Search:" }
///             .for("search-input")
///         Input(type: .text)
///             .name("q")
///             .id("search-input")
///         Button(type: .submit) { "Search" }
///     }
/// }
/// ```
public struct Search<Content: View>: Tag {
	public static var tag: String { "search" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

// MARK: - List Elements

/// Ordered List element - represents an ordered list of items.
///
/// Use ol for lists where the order matters (numbered lists). The browser
/// automatically numbers the items.
///
/// ```swift
/// Ol {
///     Li { "First step" }
///     Li { "Second step" }
///     Li { "Third step" }
/// }
/// .start("5") // Start numbering from 5
/// ```
public struct Ol<Content: View>: Tag {
	public static var tag: String { "ol" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func reversed(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("reversed", content))
		} else {
			self.attributes.append(.boolean("reversed"))
		}
		return self
	}
	public consuming func start(_ content: String) -> Self {
		self.attributes.append(.valued("start", content))
		return self
	}
	public consuming func type(_ content: String) -> Self {
		self.attributes.append(.valued("type", content))
		return self
	}
}

/// Unordered List element - represents an unordered list of items.
///
/// Use ul for lists where the order doesn't matter (bulleted lists). Typically
/// used for navigation menus, lists of features, or any collection of items.
///
/// ```swift
/// Ul {
///     Li { "Red" }
///     Li { "Green" }
///     Li { "Blue" }
/// }
/// .class("color-list")
/// ```
public struct Ul<Content: View>: Tag {
	public static var tag: String { "ul" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Menu element - represents a list of commands
public struct Menu<Content: View>: Tag {
	public static var tag: String { "menu" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// List Item element - represents an item in a list
public struct Li<Content: View>: Tag {
	public static var tag: String { "li" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func value(_ content: String) -> Self {
		self.attributes.append(.valued("value", content))
		return self
	}
}

/// Description List element - represents a description list.
///
/// Use dl for name-value pairs, glossaries, metadata, or any content where
/// each item has a term and description.
///
/// ```swift
/// Dl {
///     Dt { "HTML" }
///     Dd { "HyperText Markup Language" }
///     Dt { "CSS" }
///     Dd { "Cascading Style Sheets" }
/// }
/// ```
public struct Dl<Content: View>: Tag {
	public static var tag: String { "dl" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Description Term element - represents a term in a description list
public struct Dt<Content: View>: Tag {
	public static var tag: String { "dt" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Description Details element - represents the description of a term
public struct Dd<Content: View>: Tag {
	public static var tag: String { "dd" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

// MARK: - Figure Elements

/// Figure element - represents self-contained content with optional caption
public struct Figure<Content: View>: Tag {
	public static var tag: String { "figure" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Figure Caption element - represents a caption for a figure
public struct Figcaption<Content: View>: Tag {
	public static var tag: String { "figcaption" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

// MARK: - Form Elements

/// Form element - represents a document section containing interactive controls.
///
/// Forms are used to collect user input and submit it to a server. The form can contain
/// various input elements like text fields, checkboxes, radio buttons, and submit buttons.
///
/// ```swift
/// Form(method: .post) {
///     Label { "Name:" }
///         .for("name")
///     Input(type: .text)
///         .name("name")
///         .required()
///     Button(type: .submit) { "Submit" }
/// }
/// .action("/submit")
/// ```
public struct Form<Content: View>: Tag {
	/// HTTP methods for form submission.
	public enum Method: String {
		/// GET method - appends form data to URL
		case get
		/// HEAD method - requests headers only
		case head
		/// POST method - sends form data in request body
		case post
		/// PUT method - replaces target resource
		case put
		/// DELETE method - deletes target resource
		case delete
		/// CONNECT method - establishes tunnel
		case connect
		/// OPTIONS method - describes communication options
		case options
		/// TRACE method - performs message loop-back test
		case trace
		/// PATCH method - applies partial modifications
		case patch
	}

	public static var tag: String { "form" }
	public var attributes: [Attribute]
	public var body: Content

	public init(method: Method? = nil, @TagBuilder content: () -> Content) {
		self.attributes = []
		if let method {
			self.attributes.append(.valued("method", method.rawValue))
		}
		self.body = content()
	}

	public consuming func action(_ content: String) -> Self {
		self.attributes.append(.valued("action", content))
		return self
	}
	public consuming func enctype(_ content: String) -> Self {
		self.attributes.append(.valued("enctype", content))
		return self
	}
	public consuming func target(_ content: String) -> Self {
		self.attributes.append(.valued("target", content))
		return self
	}
	public consuming func autocomplete(_ content: String) -> Self {
		self.attributes.append(.valued("autocomplete", content))
		return self
	}
	public consuming func novalidate(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("novalidate", content))
		} else {
			self.attributes.append(.boolean("novalidate"))
		}
		return self
	}
	public consuming func acceptCharset(_ content: String) -> Self {
		self.attributes.append(.valued("accept-charset", content))
		return self
	}
	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
	public consuming func rel(_ content: String) -> Self {
		self.attributes.append(.valued("rel", content))
		return self
	}
}

/// Label element - represents a caption for a form control
public struct Label<Content: View>: Tag {
	public static var tag: String { "label" }
	public var attributes: [Attribute]
	public var body: Content

	public init(`for`: String? = nil, @TagBuilder content: () -> Content) {
        if let `for` {
		    self.attributes = [.valued("for", `for`)]
        } else {
            self.attributes = []
        }
		self.body = content()
	}
}

/// Input element - represents a typed data field.
///
/// The input element is used to create interactive form controls. The `type` attribute
/// determines what kind of input control is rendered.
///
/// ```swift
/// Input(type: .email)
///     .name("email")
///     .placeholder("user@example.com")
///     .required()
/// ```
public struct Input: Tag {
    // TODO: 
	/// Types of input controls.
	public enum InputType: String {
		/// Button with no default behavior
		case button
		/// Checkbox for boolean values
		case checkbox
		/// Submit button for forms
		case submit
		/// Email address input with validation
		case email
		/// URL input with validation
		case url
		/// Numeric input
		case number
		/// Single-line text input
		case text
		/// Password input with hidden characters
		case password
		// TODO: complete cases
	}
	public static var tag: String { "input" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init(type: InputType? = nil) {
		self.attributes = []
		if let type { self.attributes.append(.valued("type", type.rawValue)) }
	}
	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
	public consuming func value(_ content: String) -> Self {
		self.attributes.append(.valued("value", content))
		return self
	}
	public consuming func placeholder(_ content: String) -> Self {
		self.attributes.append(.valued("placeholder", content))
		return self
	}
	public consuming func required(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("required", content))
		} else {
			self.attributes.append(.boolean("required"))
		}
		return self
	}
	public consuming func required(_ condition: Bool) -> Self {
		if condition {
			self.attributes.append(.boolean("required"))
		}
		return self
	}
	public consuming func disabled(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("disabled", content))
		} else {
			self.attributes.append(.boolean("disabled"))
		}
		return self
	}
	public consuming func readonly(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("readonly", content))
		} else {
			self.attributes.append(.boolean("readonly"))
		}
		return self
	}
	public consuming func checked(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("checked", content))
		} else {
			self.attributes.append(.boolean("checked"))
		}
		return self
	}
	public consuming func min(_ content: String) -> Self {
		self.attributes.append(.valued("min", content))
		return self
	}
	public consuming func max(_ content: String) -> Self {
		self.attributes.append(.valued("max", content))
		return self
	}
	public consuming func step(_ content: String) -> Self {
		self.attributes.append(.valued("step", content))
		return self
	}
	public consuming func pattern(_ content: String) -> Self {
		self.attributes.append(.valued("pattern", content))
		return self
	}
	public consuming func maxlength(_ content: String) -> Self {
		self.attributes.append(.valued("maxlength", content))
		return self
	}
	public consuming func minlength(_ content: String) -> Self {
		self.attributes.append(.valued("minlength", content))
		return self
	}
	public consuming func size(_ content: String) -> Self {
		self.attributes.append(.valued("size", content))
		return self
	}
	public consuming func multiple(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("multiple", content))
		} else {
			self.attributes.append(.boolean("multiple"))
		}
		return self
	}
	public consuming func accept(_ content: String) -> Self {
		self.attributes.append(.valued("accept", content))
		return self
	}
	public consuming func autocomplete(_ content: String) -> Self {
		self.attributes.append(.valued("autocomplete", content))
		return self
	}
	public consuming func list(_ content: String) -> Self {
		self.attributes.append(.valued("list", content))
		return self
	}
	public consuming func form(_ content: String) -> Self {
		self.attributes.append(.valued("form", content))
		return self
	}
}

/// Button element - represents a clickable button.
///
/// Buttons trigger actions when clicked. Unlike input buttons, button elements can
/// contain rich content like images and formatted text.
///
/// ```swift
/// Button(type: .submit) {
///     Strong { "Send Message" }
/// }
/// .disabled()
/// ```
public struct Button<Content: View>: Tag {
	/// Types of button behaviors.
	public enum ButtonType: String {
		/// Button with custom behavior (default)
		case button
		/// Submits the form
		case submit
		/// Resets form fields to default values
		case reset
	}
	public static var tag: String { "button" }
	public var attributes: [Attribute]
	public var body: Content

	public init(type: ButtonType? = nil, @TagBuilder content: () -> Content) {
		self.attributes = []
		if let type { self.attributes.append(.valued("type", type.rawValue)) }
		self.body = content()
	}

	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
	public consuming func value(_ content: String) -> Self {
		self.attributes.append(.valued("value", content))
		return self
	}
	public consuming func disabled(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("disabled", content))
		} else {
			self.attributes.append(.boolean("disabled"))
		}
		return self
	}
	public consuming func form(_ content: String) -> Self {
		self.attributes.append(.valued("form", content))
		return self
	}
	public consuming func formaction(_ content: String) -> Self {
		self.attributes.append(.valued("formaction", content))
		return self
	}
	public consuming func formenctype(_ content: String) -> Self {
		self.attributes.append(.valued("formenctype", content))
		return self
	}
	public consuming func formmethod(_ content: String) -> Self {
		self.attributes.append(.valued("formmethod", content))
		return self
	}
	public consuming func formnovalidate(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("formnovalidate", content))
		} else {
			self.attributes.append(.boolean("formnovalidate"))
		}
		return self
	}
	public consuming func formtarget(_ content: String) -> Self {
		self.attributes.append(.valued("formtarget", content))
		return self
	}
}

/// Select element - represents a control for selecting among options
public struct Select<Content: View>: Tag {
	public static var tag: String { "select" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
	public consuming func multiple(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("multiple", content))
		} else {
			self.attributes.append(.boolean("multiple"))
		}
		return self
	}
	public consuming func required(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("required", content))
		} else {
			self.attributes.append(.boolean("required"))
		}
		return self
	}
	public consuming func required(_ condition: Bool) -> Self {
		if condition {
			self.attributes.append(.boolean("required"))
		}
		return self
	}
	public consuming func disabled(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("disabled", content))
		} else {
			self.attributes.append(.boolean("disabled"))
		}
		return self
	}
	public consuming func size(_ content: String) -> Self {
		self.attributes.append(.valued("size", content))
		return self
	}
	public consuming func autocomplete(_ content: String) -> Self {
		self.attributes.append(.valued("autocomplete", content))
		return self
	}
	public consuming func form(_ content: String) -> Self {
		self.attributes.append(.valued("form", content))
		return self
	}
}

/// Datalist element - contains a set of option elements for other controls
public struct Datalist<Content: View>: Tag {
	public static var tag: String { "datalist" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Option Group element - represents a group of options in a select
public struct Optgroup<Content: View>: Tag {
	public static var tag: String { "optgroup" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func label(_ content: String) -> Self {
		self.attributes.append(.valued("label", content))
		return self
	}
	public consuming func disabled(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("disabled", content))
		} else {
			self.attributes.append(.boolean("disabled"))
		}
		return self
	}
}

/// Option element - represents an option in a select, optgroup, or datalist
public struct Option<Content: View>: Tag {
	public static var tag: String { "option" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func value(_ content: String) -> Self {
		self.attributes.append(.valued("value", content))
		return self
	}
	public consuming func selected(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("selected", content))
		} else {
			self.attributes.append(.boolean("selected"))
		}
		return self
	}
	public consuming func disabled(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("disabled", content))
		} else {
			self.attributes.append(.boolean("disabled"))
		}
		return self
	}
	public consuming func label(_ content: String) -> Self {
		self.attributes.append(.valued("label", content))
		return self
	}
}

/// Textarea element - represents a multi-line plain text editing control
public struct Textarea<Content: View>: Tag {
	public static var tag: String { "textarea" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
	public consuming func rows(_ content: String) -> Self {
		self.attributes.append(.valued("rows", content))
		return self
	}
	public consuming func cols(_ content: String) -> Self {
		self.attributes.append(.valued("cols", content))
		return self
	}
	public consuming func placeholder(_ content: String) -> Self {
		self.attributes.append(.valued("placeholder", content))
		return self
	}
	public consuming func required(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("required", content))
		} else {
			self.attributes.append(.boolean("required"))
		}
		return self
	}
	public consuming func required(_ condition: Bool) -> Self {
		if condition {
			self.attributes.append(.boolean("required"))
		}
		return self
	}
	public consuming func disabled(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("disabled", content))
		} else {
			self.attributes.append(.boolean("disabled"))
		}
		return self
	}
	public consuming func readonly(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("readonly", content))
		} else {
			self.attributes.append(.boolean("readonly"))
		}
		return self
	}
	public consuming func maxlength(_ content: String) -> Self {
		self.attributes.append(.valued("maxlength", content))
		return self
	}
	public consuming func minlength(_ content: String) -> Self {
		self.attributes.append(.valued("minlength", content))
		return self
	}
	public consuming func wrap(_ content: String) -> Self {
		self.attributes.append(.valued("wrap", content))
		return self
	}
	public consuming func autocomplete(_ content: String) -> Self {
		self.attributes.append(.valued("autocomplete", content))
		return self
	}
	public consuming func form(_ content: String) -> Self {
		self.attributes.append(.valued("form", content))
		return self
	}
}

/// Output element - represents the result of a calculation or user action
public struct Output<Content: View>: Tag {
	public static var tag: String { "output" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func `for`(_ content: String) -> Self {
		self.attributes.append(.valued("for", content))
		return self
	}
	public consuming func form(_ content: String) -> Self {
		self.attributes.append(.valued("form", content))
		return self
	}
	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
}

/// Progress element - represents completion progress of a task
public struct Progress<Content: View>: Tag {
	public static var tag: String { "progress" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func value(_ content: String) -> Self {
		self.attributes.append(.valued("value", content))
		return self
	}
	public consuming func max(_ content: String) -> Self {
		self.attributes.append(.valued("max", content))
		return self
	}
}

/// Meter element - represents a scalar measurement within a known range
public struct Meter<Content: View>: Tag {
	public static var tag: String { "meter" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func value(_ content: String) -> Self {
		self.attributes.append(.valued("value", content))
		return self
	}
	public consuming func min(_ content: String) -> Self {
		self.attributes.append(.valued("min", content))
		return self
	}
	public consuming func max(_ content: String) -> Self {
		self.attributes.append(.valued("max", content))
		return self
	}
	public consuming func low(_ content: String) -> Self {
		self.attributes.append(.valued("low", content))
		return self
	}
	public consuming func high(_ content: String) -> Self {
		self.attributes.append(.valued("high", content))
		return self
	}
	public consuming func optimum(_ content: String) -> Self {
		self.attributes.append(.valued("optimum", content))
		return self
	}
}

/// Fieldset element - represents a set of form controls grouped together
public struct Fieldset<Content: View>: Tag {
	public static var tag: String { "fieldset" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func disabled(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("disabled", content))
		} else {
			self.attributes.append(.boolean("disabled"))
		}
		return self
	}
	public consuming func form(_ content: String) -> Self {
		self.attributes.append(.valued("form", content))
		return self
	}
	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
}

/// Legend element - represents a caption for a fieldset
public struct Legend<Content: View>: Tag {
	public static var tag: String { "legend" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

// MARK: - Multimedia and Embedded Content Elements

/// Picture element - contains zero or more source elements and one img element
public struct Picture<Content: View>: Tag {
	public static var tag: String { "picture" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}
}

/// Source element - specifies multiple media resources for picture, audio, and video
public struct Source: Tag {
	public static var tag: String { "source" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init(src: String? = nil) {
		self.attributes = []
		if let src { self.attributes.append(.valued("src", src)) }
	}

	public consuming func src(_ content: String) -> Self {
		self.attributes.append(.valued("src", content))
		return self
	}
	public consuming func type(_ content: String) -> Self {
		self.attributes.append(.valued("type", content))
		return self
	}
	public consuming func srcset(_ content: String) -> Self {
		self.attributes.append(.valued("srcset", content))
		return self
	}
	public consuming func sizes(_ content: String) -> Self {
		self.attributes.append(.valued("sizes", content))
		return self
	}
	public consuming func media(_ content: String) -> Self {
		self.attributes.append(.valued("media", content))
		return self
	}
	public consuming func width(_ content: String) -> Self {
		self.attributes.append(.valued("width", content))
		return self
	}
	public consuming func height(_ content: String) -> Self {
		self.attributes.append(.valued("height", content))
		return self
	}
}

/// Image element - embeds an image into the document.
///
/// The img element is used to display images. Always include descriptive `alt`
/// text for accessibility.
///
/// ```swift
/// Img(src: "/images/logo.png", alt: "Company Logo")
///     .width("200")
///     .height("100")
///     .loading("lazy")
/// ```
public struct Img: Tag {
	public static var tag: String { "img" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init(src: String? = nil, alt: String? = nil) {
		self.attributes = []
		if let src { self.attributes.append(.valued("src", src)) }
		if let alt { self.attributes.append(.valued("alt", alt)) }
	}

	public consuming func src(_ content: String) -> Self {
		self.attributes.append(.valued("src", content))
		return self
	}
	public consuming func alt(_ content: String) -> Self {
		self.attributes.append(.valued("alt", content))
		return self
	}
	public consuming func width(_ content: String) -> Self {
		self.attributes.append(.valued("width", content))
		return self
	}
	public consuming func height(_ content: String) -> Self {
		self.attributes.append(.valued("height", content))
		return self
	}
	public consuming func loading(_ content: String) -> Self {
		self.attributes.append(.valued("loading", content))
		return self
	}
	public consuming func decoding(_ content: String) -> Self {
		self.attributes.append(.valued("decoding", content))
		return self
	}
	public consuming func srcset(_ content: String) -> Self {
		self.attributes.append(.valued("srcset", content))
		return self
	}
	public consuming func sizes(_ content: String) -> Self {
		self.attributes.append(.valued("sizes", content))
		return self
	}
	public consuming func crossorigin(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("crossorigin", content))
		} else {
			self.attributes.append(.boolean("crossorigin"))
		}
		return self
	}
	public consuming func usemap(_ content: String) -> Self {
		self.attributes.append(.valued("usemap", content))
		return self
	}
	public consuming func ismap(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("ismap", content))
		} else {
			self.attributes.append(.boolean("ismap"))
		}
		return self
	}
	public consuming func referrerpolicy(_ content: String) -> Self {
		self.attributes.append(.valued("referrerpolicy", content))
		return self
	}
	public consuming func fetchpriority(_ content: String) -> Self {
		self.attributes.append(.valued("fetchpriority", content))
		return self
	}
}

/// Inline Frame element - embeds another HTML page into the current page
public struct Iframe<Content: View>: Tag {
	public static var tag: String { "iframe" }
	public var attributes: [Attribute]
	public var body: Content

	public init(src: String? = nil, @TagBuilder content: () -> Content) {
		self.attributes = []
		if let src { self.attributes.append(.valued("src", src)) }
		self.body = content()
	}

	public consuming func src(_ content: String) -> Self {
		self.attributes.append(.valued("src", content))
		return self
	}
	public consuming func srcdoc(_ content: String) -> Self {
		self.attributes.append(.valued("srcdoc", content))
		return self
	}
	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
	public consuming func width(_ content: String) -> Self {
		self.attributes.append(.valued("width", content))
		return self
	}
	public consuming func height(_ content: String) -> Self {
		self.attributes.append(.valued("height", content))
		return self
	}
	public consuming func sandbox(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("sandbox", content))
		} else {
			self.attributes.append(.boolean("sandbox"))
		}
		return self
	}
	public consuming func allow(_ content: String) -> Self {
		self.attributes.append(.valued("allow", content))
		return self
	}
	public consuming func allowfullscreen(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("allowfullscreen", content))
		} else {
			self.attributes.append(.boolean("allowfullscreen"))
		}
		return self
	}
	public consuming func loading(_ content: String) -> Self {
		self.attributes.append(.valued("loading", content))
		return self
	}
	public consuming func referrerpolicy(_ content: String) -> Self {
		self.attributes.append(.valued("referrerpolicy", content))
		return self
	}
}

/// Embed element - embeds external content at the specified point
public struct Embed: Tag {
	public static var tag: String { "embed" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init(src: String? = nil) {
		self.attributes = []
		if let src { self.attributes.append(.valued("src", src)) }
	}

	public consuming func src(_ content: String) -> Self {
		self.attributes.append(.valued("src", content))
		return self
	}
	public consuming func type(_ content: String) -> Self {
		self.attributes.append(.valued("type", content))
		return self
	}
	public consuming func width(_ content: String) -> Self {
		self.attributes.append(.valued("width", content))
		return self
	}
	public consuming func height(_ content: String) -> Self {
		self.attributes.append(.valued("height", content))
		return self
	}
}

/// Object element - represents an external resource
public struct Object<Content: View>: Tag {
	public static var tag: String { "object" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func data(_ content: String) -> Self {
		self.attributes.append(.valued("data", content))
		return self
	}
	public consuming func type(_ content: String) -> Self {
		self.attributes.append(.valued("type", content))
		return self
	}
	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
	public consuming func usemap(_ content: String) -> Self {
		self.attributes.append(.valued("usemap", content))
		return self
	}
	public consuming func form(_ content: String) -> Self {
		self.attributes.append(.valued("form", content))
		return self
	}
	public consuming func width(_ content: String) -> Self {
		self.attributes.append(.valued("width", content))
		return self
	}
	public consuming func height(_ content: String) -> Self {
		self.attributes.append(.valued("height", content))
		return self
	}
}

/// Video element - embeds a video player.
///
/// Use video to embed video content. Provide multiple source formats for
/// better browser compatibility.
///
/// ```swift
/// Video {
///     Source(src: "movie.mp4")
///         .type("video/mp4")
///     Source(src: "movie.webm")
///         .type("video/webm")
///     "Your browser doesn't support video."
/// }
/// .controls()
/// .width("640")
/// .height("360")
/// ```
public struct Video<Content: View>: Tag {
	public static var tag: String { "video" }
	public var attributes: [Attribute]
	public var body: Content

	public init(src: String? = nil, @TagBuilder content: () -> Content) {
		self.attributes = []
		if let src { self.attributes.append(.valued("src", src)) }
		self.body = content()
	}

	public consuming func src(_ content: String) -> Self {
		self.attributes.append(.valued("src", content))
		return self
	}
	public consuming func poster(_ content: String) -> Self {
		self.attributes.append(.valued("poster", content))
		return self
	}
	public consuming func width(_ content: String) -> Self {
		self.attributes.append(.valued("width", content))
		return self
	}
	public consuming func height(_ content: String) -> Self {
		self.attributes.append(.valued("height", content))
		return self
	}
	public consuming func autoplay(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("autoplay", content))
		} else {
			self.attributes.append(.boolean("autoplay"))
		}
		return self
	}
	public consuming func controls(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("controls", content))
		} else {
			self.attributes.append(.boolean("controls"))
		}
		return self
	}
	public consuming func loop(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("loop", content))
		} else {
			self.attributes.append(.boolean("loop"))
		}
		return self
	}
	public consuming func muted(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("muted", content))
		} else {
			self.attributes.append(.boolean("muted"))
		}
		return self
	}
	public consuming func preload(_ content: String) -> Self {
		self.attributes.append(.valued("preload", content))
		return self
	}
	public consuming func playsinline(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("playsinline", content))
		} else {
			self.attributes.append(.boolean("playsinline"))
		}
		return self
	}
	public consuming func crossorigin(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("crossorigin", content))
		} else {
			self.attributes.append(.boolean("crossorigin"))
		}
		return self
	}
}

/// Audio element - embeds sound content.
///
/// Use audio to embed audio content such as music, podcasts, or sound effects.
/// Provide multiple source formats for browser compatibility.
///
/// ```swift
/// Audio {
///     Source(src: "audio.mp3")
///         .type("audio/mpeg")
///     Source(src: "audio.ogg")
///         .type("audio/ogg")
///     "Your browser doesn't support audio."
/// }
/// .controls()
/// ```
public struct Audio<Content: View>: Tag {
	public static var tag: String { "audio" }
	public var attributes: [Attribute]
	public var body: Content

	public init(src: String? = nil, @TagBuilder content: () -> Content) {
		self.attributes = []
		if let src { self.attributes.append(.valued("src", src)) }
		self.body = content()
	}

	public consuming func src(_ content: String) -> Self {
		self.attributes.append(.valued("src", content))
		return self
	}
	public consuming func autoplay(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("autoplay", content))
		} else {
			self.attributes.append(.boolean("autoplay"))
		}
		return self
	}
	public consuming func controls(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("controls", content))
		} else {
			self.attributes.append(.boolean("controls"))
		}
		return self
	}
	public consuming func loop(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("loop", content))
		} else {
			self.attributes.append(.boolean("loop"))
		}
		return self
	}
	public consuming func muted(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("muted", content))
		} else {
			self.attributes.append(.boolean("muted"))
		}
		return self
	}
	public consuming func preload(_ content: String) -> Self {
		self.attributes.append(.valued("preload", content))
		return self
	}
	public consuming func crossorigin(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("crossorigin", content))
		} else {
			self.attributes.append(.boolean("crossorigin"))
		}
		return self
	}
}

/// Map element - defines an image map with clickable areas
public struct Map<Content: View>: Tag {
	public static var tag: String { "map" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func name(_ content: String) -> Self {
		self.attributes.append(.valued("name", content))
		return self
	}
}

/// Area element - defines an area inside an image map
public struct Area: Tag {
	public static var tag: String { "area" }
	public var attributes: [Attribute]
	public var body: Never { fatalError() }
	public var isEmpty: Bool { true }

	public init() {
		self.attributes = []
	}

	public consuming func alt(_ content: String) -> Self {
		self.attributes.append(.valued("alt", content))
		return self
	}
	public consuming func coords(_ content: String) -> Self {
		self.attributes.append(.valued("coords", content))
		return self
	}
	public consuming func shape(_ content: String) -> Self {
		self.attributes.append(.valued("shape", content))
		return self
	}
	public consuming func href(_ content: String) -> Self {
		self.attributes.append(.valued("href", content))
		return self
	}
	public consuming func target(_ content: String) -> Self {
		self.attributes.append(.valued("target", content))
		return self
	}
	public consuming func download(_ content: String? = nil) -> Self {
		if let content {
			self.attributes.append(.valued("download", content))
		} else {
			self.attributes.append(.boolean("download"))
		}
		return self
	}
	public consuming func ping(_ content: String) -> Self {
		self.attributes.append(.valued("ping", content))
		return self
	}
	public consuming func rel(_ content: String) -> Self {
		self.attributes.append(.valued("rel", content))
		return self
	}
	public consuming func referrerpolicy(_ content: String) -> Self {
		self.attributes.append(.valued("referrerpolicy", content))
		return self
	}
}

/// SVG element - embeds an SVG document
public struct Svg<Content: View>: Tag {
	public static var tag: String { "svg" }
	public var attributes: [Attribute]
	public var body: Content

	public init(@TagBuilder content: () -> Content) {
		self.attributes = []
		self.body = content()
	}

	public consuming func width(_ content: String) -> Self {
		self.attributes.append(.valued("width", content))
		return self
	}
	public consuming func height(_ content: String) -> Self {
		self.attributes.append(.valued("height", content))
		return self
	}
	public consuming func viewBox(_ content: String) -> Self {
		self.attributes.append(.valued("viewBox", content))
		return self
	}
	public consuming func preserveAspectRatio(_ content: String) -> Self {
		self.attributes.append(.valued("preserveAspectRatio", content))
		return self
	}
	public consuming func xmlns(_ content: String) -> Self {
		self.attributes.append(.valued("xmlns", content))
		return self
	}
}
