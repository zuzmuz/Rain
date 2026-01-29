import XCTest

@testable import Z3r0

final class CSSTests: XCTestCase {

	func testExample() throws {

		let css = CSS {
			Universal {
				FontFamily("Montserat", .sansSerif)
				FontStyle.normal
			}
			Class("button") {
				BorderColor(.blue)
				Padding(10.px, 20.px)
				BorderRadius(5.em)
			}
			Class("nav-item") {
				Display.inlineBlock
				Margin(0.value, 15.px)
			}
			Id("header") {
				Position.fixed
				Top(0.value)
				Width(100.percent)
				ZIndex(1000)
			}
			Id("main-content") {
			  MaxWidth(1200.px)
			  Margin(0.value, .auto)
			}
			A<Never>.pseudoClass("hover") {
			  Color(.red)
			  // TextDecoration.underline
			}
			Input.pseudoClass("focus") {
			  BorderColor(.blue)
			  // Outline(2px, .solid, .lightblue)
			}
			Li<Never>.pseudoElement("first-child") {
			  FontWeight(.bold)
			}
			A<Never>[#"href^="https"#] {
			  Color(.green) /* starts with https */
			}

			//
			// li:nth-child(odd) {
			//   background-color: #f0f0f0;
			// }
			//
			//
			// /* ATTRIBUTE SELECTOR - uses square brackets [] */
			// [type="text"] {
			//   border: 1px solid gray;
			//   padding: 5px;
			// }
			//
			// [disabled] {
			//   background-color: #e0e0e0;
			// }
			//
			//
			// a[href$=".pdf"] {
			//   color: red; /* ends with .pdf */
			// }
			//
			// img[alt*="logo"] {
			//   max-width: 200px; /* contains "logo" */
			// }
			//
			// input[type="email"] {
			//   background-image: url('email-icon.png');
			// }
			//
			// [data-status="active"] {
			//   border-left: 4px solid green;
			// }
		}
		print(css.render())
	}
}
