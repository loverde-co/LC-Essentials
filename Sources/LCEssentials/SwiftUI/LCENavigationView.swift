//
// Copyright (c) 2024 Loverde Co.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
#if canImport(SwiftUI) && os(iOS)
import SwiftUI

/// `LCENavigationState` is an `ObservableObject` that manages the state for `LCENavigationView`.
/// It includes published properties for managing button images, text, actions,
/// navigation bar visibility, and title/subtitle views.
@available(iOS 15, *)
class LCENavigationState: ObservableObject {
    /// The image view for the right button.
    @Published var rightButtonImage: AnyView? = nil
    /// The text for the right button.
    @Published var rightButtonText: Text = Text("")
    /// The action to perform when the right button is tapped.
    @Published var rightButtonAction: () -> Void = {}
    
    /// The image view for the left button.
    @Published var leftButtonImage: AnyView? = nil
    /// The text for the left button.
    @Published var leftButtonText: Text = Text("")
    /// The action to perform when the left button is tapped.
    @Published var leftButtonAction: () -> Void = {}
    
    /// A boolean value that controls the visibility of the navigation bar.
    @Published var hideNavigationBar: Bool = false

    /// The title view of the navigation bar.
    @Published var title: (any View) = Text("")
    /// The subtitle view of the navigation bar.
    @Published var subTitle: (any View) = Text("")
    /// The background color of the navigation bar.
    @Published var navigationBarBackgroundColor: Color = .clear

    /// Whether a left button was actually configured via `setLeftButton`.
    @Published var hasLeftButton: Bool = false
    /// Whether a right button was actually configured via `setRightButton`.
    @Published var hasRightButton: Bool = false
    /// Whether buttons should opt into the system Liquid Glass button style (iOS 26+). Off by default.
    @Published var useGlassButtons: Bool = false
}

/// `PreferenceKey` used to measure the widest side button so the title can be padded symmetrically and stay centered without overlapping either button.
@available(iOS 15, *)
private struct LCENavButtonWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat { 0 }
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

@available(iOS 15, *)
private extension View {
    /// Applies `.glass` button style on iOS 26+ when enabled, otherwise falls back to `.plain` — the navigation bar is not designed around glass, but stays opt-in ready.
    @ViewBuilder
    func lce_applyGlassIfEnabled(_ enabled: Bool) -> some View {
        if enabled {
            if #available(iOS 26.0, *) {
                self.buttonStyle(.glass)
            } else {
                self.buttonStyle(.plain)
            }
        } else {
            self.buttonStyle(.plain)
        }
    }
}

/// `LCENavigationView` is a SwiftUI `View` that provides a customizable navigation bar.
/// It allows setting left and right buttons, a title, and a subtitle.
@available(iOS 15, *)
public struct LCENavigationView<Content: View>: View {
    /// The observed state object for the navigation view.
    @ObservedObject private var state: LCENavigationState
    
    /// The content view displayed below the navigation bar.
    let content: Content

    /// The measured width of the widest side button, used to pad the title so it never overlaps either button.
    @State private var maxButtonWidth: CGFloat = 0

    /// Initializes a new `LCENavigationView` instance.
    /// - Parameters:
    ///   - title: The title view for the navigation bar. Defaults to an empty `Text`.
    ///   - subTitle: The subtitle view for the navigation bar. Defaults to an empty `Text`.
    ///   - content: A `ViewBuilder` that provides the content to be displayed below the navigation bar.
    public init(
        title: (any View) = Text(""),
        subTitle: (any View) = Text(""),
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        self._state = ObservedObject(
            wrappedValue: LCENavigationState()
        )
        self.state.title = title
        self.state.subTitle = subTitle
    }
    
    /// The body of the `LCENavigationView`.
    public var body: some View {
        VStack(spacing: 0) {
            if !state.hideNavigationBar {
                NavigationBarView
            }
            content
        }
        .navigationBarHidden(true)
    }

    /// The private `NavigationBarView` that lays out the navigation bar components.
    private var NavigationBarView: some View {
        ZStack {
            TitleView
                .padding(.horizontal, maxButtonWidth)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)

            HStack {
                if state.hasLeftButton {
                    NavLeftButton
                }
                Spacer()
                if state.hasRightButton {
                    NavRightButton
                }
            }
        }
        .font(.headline)
        .padding()
        .background {
            state.navigationBarBackgroundColor.ignoresSafeArea(edges: .top)
        }
        .onPreferenceChange(LCENavButtonWidthPreferenceKey.self) { maxButtonWidth = $0 }
    }

    /// The private `TitleView` that displays the title and subtitle.
    private var TitleView: some View {
        VStack {
            AnyView(state.title)
            if (try? state.subTitle.getTag() ?? "hidden" ) != "hidden" {
                AnyView(state.subTitle)
            }
        }
    }

    /// The private `NavLeftButton` view. Only rendered when `setLeftButton` was actually called — never a hidden placeholder.
    private var NavLeftButton: some View {
        Button(action: state.leftButtonAction) {
            HStack {
                if let image = state.leftButtonImage {
                    image
                }
                state.leftButtonText
            }
        }
        .lce_applyGlassIfEnabled(state.useGlassButtons)
        .background(
            GeometryReader { proxy in
                Color.clear.preference(key: LCENavButtonWidthPreferenceKey.self, value: proxy.size.width)
            }
        )
    }

    /// The private `NavRightButton` view. Only rendered when `setRightButton` was actually called — never a hidden placeholder.
    private var NavRightButton: some View {
        Button(action: state.rightButtonAction) {
            HStack {
                state.rightButtonText
                if let image = state.rightButtonImage {
                    image
                }
            }
        }
        .lce_applyGlassIfEnabled(state.useGlassButtons)
        .background(
            GeometryReader { proxy in
                Color.clear.preference(key: LCENavButtonWidthPreferenceKey.self, value: proxy.size.width)
            }
        )
    }
    
    /// Sets the configuration for the right button of the navigation bar.
    /// - Parameters:
    ///   - text: The `Text` to display on the button. Defaults to an empty `Text`.
    ///   - image: An optional `View` to use as the button's icon. Defaults to `nil`.
    ///   - action: The closure to execute when the button is tapped.
    /// - Returns: The `LCENavigationView` instance for chaining.
    public func setRightButton(
        text: Text = Text(""),
        image: (any View)? = nil,
        action: @escaping () -> Void
    ) -> LCENavigationView {
        if let image {
            state.rightButtonImage = AnyView(image)
        } else {
            state.rightButtonImage = nil
        }
        state.rightButtonText = text
        state.rightButtonAction = action
        state.hasRightButton = true

        return self
    }
    
    /// Sets the configuration for the left button of the navigation bar.
    /// - Parameters:
    ///   - text: The `Text` to display on the button. Defaults to an empty `Text`.
    ///   - image: An optional `View` to use as the button's icon. Defaults to `nil`.
    ///   - action: The closure to execute when the button is tapped.
    /// - Returns: The `LCENavigationView` instance for chaining.
    public func setLeftButton(
        text: Text = Text(""),
        image: (any View)? = nil,
        action: @escaping () -> Void
    ) -> LCENavigationView {
        if let image {
            state.leftButtonImage = AnyView(image)
        } else {
            state.leftButtonImage = nil
        }
        state.leftButtonText = text
        state.leftButtonAction = action
        state.hasLeftButton = true

        return self
    }

    /// Opts the navigation bar's buttons into the system Liquid Glass `.glass` button style on iOS 26+.
    /// The navigation bar is designed as a plain, non-glass component by default; call this to enable glass explicitly.
    /// - Parameter enabled: Whether buttons should use the glass style.
    /// - Returns: The `LCENavigationView` instance for chaining.
    public func setGlassButtonsEnabled(_ enabled: Bool) -> LCENavigationView {
        state.useGlassButtons = enabled
        return self
    }
    
    /// Sets the title and optional subtitle for the navigation bar.
    /// - Parameters:
    ///   - text: The `View` to use as the main title. Defaults to an empty `Text`.
    ///   - subTitle: An optional `View` to use as the subtitle. Defaults to `nil`.
    /// - Returns: The `LCENavigationView` instance for chaining.
    public func setTitle(
        text: (any View) = Text(""),
        subTitle: (any View)? = nil
    ) -> LCENavigationView {
        state.title = text
        state.subTitle = subTitle ?? Text("").tag("hidden")
        return self
    }
    
    /// Controls the visibility of the navigation bar.
    /// - Parameter hide: A boolean value indicating whether to hide (`true`) or show (`false`) the navigation bar.
    /// - Returns: The `LCENavigationView` instance for chaining.
    public func hideNavigationView(_ hide: Bool) -> LCENavigationView {
        state.hideNavigationBar = hide
        return self
    }
    
    /// Sets the background color for the navigation bar.
    /// - Parameter color: The color to use as the navigation bar background.
    /// - Returns: The `LCENavigationView` instance for chaining.
    public func setNavigationBarBackgroundColor(_ color: Color) -> LCENavigationView {
        state.navigationBarBackgroundColor = color
        return self
    }
}

//@available(iOS 15.0, *)
//struct LCENavigationView_Previews: PreviewProvider {
//    static var previews: some View {
//        LCENavigationView {
//            Text("Hello, World!")
//        }
//        .setTitle(text: Text("Hellow Nav Title"))
//        .setLeftButton(text: "Back") {
//            print("Button tapped!")
//        }
//    }
//}

#endif
