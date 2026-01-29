# Rain ☔️

A SwiftUI-inspired DSL for building type-safe HTML in Swift.

## Overview

Rain is a declarative HTML generation library that brings SwiftUI's elegant syntax to HTML development. Write HTML using pure Swift with compile-time safety, composable components, and a delightful developer experience.

```swift
Html {
    Head {
        Title { "Welcome to Rain" }
        Meta(charset: "UTF-8")
    }
    Body {
        Header {
            H1 { "Hello, Rain!" }
            Nav {
                A(href: "/") { "Home" }
                A(href: "/about") { "About" }
                A(href: "/contact") { "Contact" }
            }
        }
        Main {
            Article {
                H2 { "Building HTML with Swift" }
                P {
                    "Rain makes HTML generation "
                    Strong { "type-safe" }
                    " and "
                    Em { "enjoyable" }
                    "."
                }
            }
        }
    }
}
.render()
```

## Features

- **SwiftUI-like Syntax** - If you know SwiftUI, you already know Rain
- **Type Safety** - Catch HTML structure errors at compile time
- **Result Builders** - Leverage Swift's `@resultBuilder` for clean, declarative syntax
- **100+ HTML5 Elements** - Comprehensive support for modern HTML
- **Composable Components** - Build reusable view components
- **Conditional Rendering** - Use Swift's native control flow (`if`/`else`)
- **List Rendering** - `Foreach` for rendering collections
- **Fluent API** - Chain attribute modifiers for clean code
- **Zero Dependencies** - Pure Swift with no external dependencies

## Installation

### Swift Package Manager

Add Rain to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/zuzmuz/Rain.git", branch: "main")
]
```

Or in Xcode:
1. File > Add Package Dependencies
2. Enter the repository URL
3. Select version and add to your target

## Quick Start

### Basic HTML Document

```swift
import Rain

let page = Html {
    Head {
        Title { "My First Page" }
        Meta(charset: "UTF-8")
        Meta(name: "viewport", content: "width=device-width, initial-scale=1.0")
        Link(rel: "stylesheet", href: "styles.css")
    }
    Body {
        H1 { "Welcome!" }
        P { "This is my first Rain page." }
    }
}

let html = page.render()
// <!DOCTYPE html><html><head>...</head><body>...</body></html>
```

### Custom Components

Create reusable components by conforming to `View`:

```swift
struct BlogPost: View {
    let title: String
    let author: String
    let content: String

    var body: some View {
        Article {
            Header {
                H2 { title }
                P { "By \(author)" }
                    .class("author")
            }
            Section {
                P { content }
            }
            .class("content")
        }
        .class("blog-post")
    }
}

// Usage
Body {
    BlogPost(
        title: "Getting Started with Rain",
        author: "Jane Doe",
        content: "Rain makes HTML generation a breeze..."
    )
}
```

### Conditional Rendering

Use Swift's control flow naturally:

```swift
struct UserGreeting: View {
    let user: User?

    var body: some View {
        Div {
            if let user {
                P { "Welcome back, \(user.name)!" }
                Button { "Logout" }
                    .onclick("logout()")
            } else {
                P { "Please sign in" }
                A(href: "/login") { "Login" }
            }
        }
    }
}
```

### List Rendering

Render collections with `Foreach`:

```swift
struct TodoList: View {
    let todos: [Todo]

    var body: some View {
        Ul {
            Foreach(todos) { todo in
                Li {
                    Input(type: "checkbox")
                        .checked(todo.completed)
                    Span { todo.title }
                }
                .class(todo.completed ? "completed" : "")
            }
        }
        .class("todo-list")
    }
}
```

### Forms

Build forms with type safety:

```swift
Form {
    Div {
        Label(for: "email") { "Email" }
        Input(type: .email)
            .id("email")
            .name("email")
            .required()
    }
    .class("form-group")

    Div {
        Label(for: "password") { "Password" }
        Input(type: .password)
            .id("password")
            .name("password")
            .required()
    }
    .class("form-group")

    Button { "Sign In" }
        .type(.submit)
}
.action("/login")
.method(.post)
```

### Tables

Create structured tables easily:

```swift
Table {
    Thead {
        Tr {
            Th { "Name" }
            Th { "Email" }
            Th { "Status" }
        }
    }
    Tbody {
        Foreach(users) { user in
            Tr {
                Td { user.name }
                Td { user.email }
                Td { user.isActive ? "Active" : "Inactive" }
            }
        }
    }
}
.class("users-table")
```

## Advanced Usage

### Nested Components

Compose complex UIs from simple building blocks:

```swift
struct Layout<Content: View>: View {
    @TagBuilder var content: () -> Content

    var body: some View {
        Html {
            Head {
                Title { "My App" }
                Link(rel: "stylesheet", href: "/app.css")
            }
            Body {
                Header {
                    Nav {
                        A(href: "/") { "Home" }
                        A(href: "/about") { "About" }
                    }
                }
                Main {
                    content()
                }
                Footer {
                    P { "© 2024 My App" }
                }
            }
        }
    }
}

struct HomePage: View {
    var body: some View {
        Layout {
            H1 { "Welcome Home" }
            P { "This is the homepage." }
        }
    }
}
```

## Use Cases

### Server-Side Swift

Perfect for server-side Swift frameworks:

```swift
// Vapor
import Vapor

func routes(_ app: Application) throws {
    app.get { req -> Response in
        let html = Html {
            Head {
                Title { "My Vapor App" }
            }
            Body {
                H1 { "Hello from Vapor + Rain!" }
            }
        }

        return Response(
            status: .ok,
            headers: ["Content-Type": "text/html"],
            body: .init(string: html.render())
        )
    }
}
```

### Static Site Generation

Generate static HTML files:

```swift
struct Site {
    let pages: [(name: String, view: any View)]

    func generate(to outputDir: String) throws {
        for (name, view) in pages {
            let html = view.render()
            let path = "\(outputDir)/\(name).html"
            try html.write(toFile: path, atomically: true, encoding: .utf8)
        }
    }
}

let site = Site(pages: [
    ("index", HomePage()),
    ("about", AboutPage()),
    ("contact", ContactPage())
])

try site.generate(to: "public")
```

### Email Templates

Generate HTML email templates:

```swift
struct WelcomeEmail: View {
    let userName: String

    var body: some View {
        Html {
            Head {
                Style {
                    """
                    body { font-family: Arial, sans-serif; }
                    .button { background: #007AFF; color: white; padding: 10px 20px; }
                    """
                }
            }
            Body {
                H1 { "Welcome, \(userName)!" }
                P { "Thanks for signing up." }
                A { "Get Started" }
                    .href("https://example.com/start")
                    .class("button")
            }
        }
    }
}
```

## Documentation

Full documentation is available in the source code with Swift DocC comments. Generate documentation:

```bash
swift package generate-documentation
```

Or view Quick Help in Xcode by Option+Clicking on any type.

## Performance

Rain is designed for server-side rendering and static site generation where clarity and correctness are prioritized. The `render()` method produces clean HTML strings efficiently through string concatenation.

For high-performance scenarios, consider:
- Caching rendered output
- Streaming responses for large documents
- Pre-rendering static content at build time

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

## Roadmap

- [ ] Component library (common UI patterns)
- [ ] HTML validation utilities
- [ ] Performance optimizations
- [ ] Streaming render support
- [ ] Integration examples for popular frameworks
- [ ] Browser-safe HTML escaping utilities
- [ ] Accessibility helpers

## License

See the [LICENSE](LICENSE) file for license information.

## Credits

Inspired by [SwiftUI](https://developer.apple.com/xcode/swiftui/) and the Swift server-side ecosystem.

## Related Projects

- [Vapor](https://vapor.codes/) - Server-side Swift framework
- [swift-html](https://github.com/pointfreeco/swift-html) - Another HTML DSL approach
- [Plot](https://github.com/JohnSundell/Plot) - XML/HTML generation DSL

---

Made with ☔️ and Swift
