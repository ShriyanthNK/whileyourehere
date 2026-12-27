import StoreKit
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.requestReview) private var requestReview
    @State private var shortScreen = false

    var body: some View {
        ZStack {
        GeometryReader { proxy in
            screen
                .sheet(item: Binding(get: { model.sheet }, set: { if $0 == nil { closeSheet() } })) { kind in
                    switch kind {
                    case .switcher: SwitchSheet()
                    case .help: HelpSheet()
                    case .privacy: PrivacySheet()
                    case .talkDay: TalkDaySheet()
                    case .reminders: ReminderSheet()
                    case .secondAsk: ReminderSheet(again: true)
                    }
                }
                .environment(\.hasBottomInset, proxy.safeAreaInsets.bottom > 0)
                .environment(\.shortScreen, proxy.size.height < 700)
        }
        // Above everything that changes, so the page on its way out isn't swept away with it.
        if let leaving = model.leaving {
            LeavingPage(leaving: leaving) { if model.leaving?.id == leaving.id { model.leaving = nil } }
                .id(leaving.id)
                .zIndex(1)
        }
        if let visit = model.paywall {
            PaywallScreen(visit: visit)
                .id(visit.personID)
                .environment(\.shortScreen, shortScreen)
                .transition(.move(edge: .bottom))
                .zIndex(2)
                .accessibilityAddTraits(.isModal)
        }
        }
        .animation(.snappy(duration: 0.3), value: model.paywall)
        .onGeometryChange(for: Bool.self) { $0.size.height < 700 } action: { shortScreen = $0 }
        .onChange(of: model.shouldAskReview) { _, ask in
            guard ask else { return }
            model.shouldAskReview = false
            requestReview()
        }
    }

    /// Swiping the help sheet away counts as having seen its tip, the same as its close button.
    private func closeSheet() {
        if model.sheet == .help, !model.state.seenRedrawTip { model.change { $0.state.seenRedrawTip = true } }
        model.sheet = nil
    }

    @ViewBuilder private var screen: some View {
        if model.state.setup.step != .done {
            SetupFlow()
        } else if let overlay = model.overlay {
            switch overlay {
            case .find(let id): OneFindScreen(findID: id)
            case .editFind(let id): EditFindScreen(findID: id).id(id)
            case .person(let id): EditPersonScreen(personID: id)
            case .answers: AnswersScreen()
            case .place(let id):
                if let person = model.state.person(id) {
                    PlacePickerScreen(name: person.name, current: person.world, back: { model.closeOverlay() }) { world in
                        model.change { $0.setPlace(id, world) }
                        model.closeOverlay()
                    }
                }
            }
        } else {
            switch model.state.route {
            case .tabs: MainTabs()
            case .pick(let id, let deck):
                if let person = model.state.person(id) { PickCardScreen(person: person, deck: deck) } else { MainTabs() }
            case .mission: MissionScreen()
            case .sent: SentScreen()
            case .save(let id): SaveFindScreen(findID: id).id(id)
            case .itsUp(let id): ItsUpScreen(findID: id).id(id)
            case .remind: ReminderDrop()
            case .seasonDone(let id): SeasonDoneScreen(personID: id)
            }
        }
    }
}

struct MainTabs: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch model.tab {
                case .home: HomeScreen()
                case .collection: CollectionScreen()
                case .settings: SettingsScreen()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(model.tab)
            .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 16)), removal: .identity))
        }
        .background((model.currentPerson?.world ?? .fridge).background.ignoresSafeArea())
        .animation(.snappy(duration: 0.28), value: model.tab)
        .safeAreaInset(edge: .bottom, spacing: 0) { TabBar() }
    }
}

struct TabBar: View {
    @Environment(AppModel.self) private var model
    @Environment(\.hasBottomInset) private var hasBottomInset
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var pill

    var body: some View {
        // Every tab takes the person's world.
        let person = model.tab == .collection
            ? model.state.person(model.collectionPerson) ?? model.currentPerson
            : model.currentPerson
        let world = person?.world ?? .fridge
        HStack(spacing: 0) {
            tab("Home", .home, world)
            tab("Collection", .collection, world)
            tab("Settings", .settings, world)
        }
        .animation(reduceMotion ? nil : .glide, value: model.tab)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        // Phones with a home indicator already keep 34 points clear underneath. The tabs sit
        // down into most of that, and stay above the indicator, so there's no empty band.
        .padding(.bottom, hasBottomInset ? -16 : 8)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26)
                .fill(world.theme.tabBar).ignoresSafeArea(edges: .bottom)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func tab(_ title: String, _ value: AppTab, _ world: World) -> some View {
        let selected = model.tab == value
        return Button {
            if model.tab != value { Haptics.select() }
            model.tab = value
            if value == .home {
                model.collectionPerson = nil
                model.celebrateIfNeeded()
            }
        } label: {
            Text(title).font(.body(16, heavy: true)).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(selected ? world.theme.tabSelectedText : world.theme.tabText)
                .frame(maxWidth: .infinity, minHeight: 48)
                // All four corners round: the bar's 26, less the 10 or so the tab sits inside it.
                .background {
                    if selected {
                        RoundedRectangle(cornerRadius: 18).fill(world.theme.tabSelected)
                            .matchedGeometryEffect(id: "tab", in: pill)
                    }
                }
                .contentShape(.rect)
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("tab \(title)")
    }
}
