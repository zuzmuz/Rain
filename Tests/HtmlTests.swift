import XCTest

@testable import Z3r0

final class HtmlTests: XCTestCase {

	func testExample() throws {
		let html = Html {
			Head {
				Title { "My Page" }
				Meta(
					name: "viewport",
					content: "width=device-width, initial-scale=1.0")
				Link(
					rel: "preconnect", href: "https://fonts.gstatic.com"
				).crossorigin()
			}
			Body { "Body" }
		}

		print(html.render())
	}
}
