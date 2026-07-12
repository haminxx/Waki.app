import SwiftUI

/// LiveNote-style settings: premium banner, layout tiles, grouped rows.
struct PreferencesView: View {
    @State private var showTodoLiveActivity = UserPreferences.showTodoLiveActivity
    @State private var lockScreenStyle = UserPreferences.lockScreenStyle
    @State private var richNotificationsEnabled = UserPreferences.richNotificationsEnabled
    @State private var appearance = "System"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Settings")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Palette.primaryText)
                    .padding(.top, 8)

                PremiumBanner()

                customSection
                newSection
                generalSection
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .onChange(of: showTodoLiveActivity) { _, v in UserPreferences.showTodoLiveActivity = v }
        .onChange(of: lockScreenStyle) { _, v in UserPreferences.lockScreenStyle = v }
        .onChange(of: richNotificationsEnabled) { _, v in UserPreferences.richNotificationsEnabled = v }
    }

    private var customSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingsSectionHeader(title: "Custom", badge: "PRO")

            HStack(spacing: 10) {
                LayoutPreviewTile(title: "Schedule", systemImage: "list.bullet", locked: true)
                LayoutPreviewTile(title: "Calendar", systemImage: "calendar")
                LayoutPreviewTile(title: "Dual", systemImage: "rectangle.split.1x2", locked: true)
                LayoutPreviewTile(title: "Memo", systemImage: "note.text")
            }
            .padding(.bottom, 4)

            SettingsGroup {
                SettingsRow(icon: "platter.filled.top.iphone", iconColor: Theme.Palette.proGold, title: "Dynamic Island", value: "Basic")
                SettingsInsetDivider()
                SettingsRow(icon: "character.textbox", iconColor: Theme.Palette.proGold, title: "Change label")
                SettingsInsetDivider()
                SettingsRow(icon: "photo.on.rectangle.angled", iconColor: Theme.Palette.proGold, title: "Background photo settings")
            }
        }
    }

    private var newSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingsSectionHeader(title: "New", badge: "NEW", badgeColor: .red)

            SettingsGroup {
                SettingsRow(icon: "checkmark.circle", title: "To-Do Icon Style")
                SettingsInsetDivider()
                SettingsToggleRow(icon: "arrow.triangle.2.circlepath", title: "Sync with Reminders", isOn: $showTodoLiveActivity)
                SettingsInsetDivider()
                SettingsRow(icon: "button.programmable", title: "Action Button", value: "Shortcut")
                SettingsInsetDivider()
                SettingsRow(icon: "camera.viewfinder", title: "Camera Control", value: "Waki")
            }
        }
    }

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingsSectionHeader(title: "General")

            SettingsGroup {
                SettingsRow(icon: "circle.lefthalf.filled", title: "Appearance", value: appearance)
                SettingsInsetDivider()
                SettingsRow(icon: "paintpalette.fill", title: "Background Color")
                SettingsInsetDivider()
                SettingsToggleRow(icon: "photo.on.rectangle.angled", iconColor: .purple, title: "Rich Media Alerts", isOn: $richNotificationsEnabled)
                SettingsInsetDivider()
                SettingsRow(
                    icon: "bell.badge",
                    iconColor: Theme.Palette.processing,
                    title: "Timed Alerts",
                    value: "From speech"
                )
                SettingsInsetDivider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Lock Screen Style")
                        .font(.subheadline)
                        .foregroundStyle(Theme.Palette.primaryText)
                    Picker("Style", selection: $lockScreenStyle) {
                        ForEach(LockScreenTodoStyle.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.vertical, 4)
            }
        }
    }
}

#Preview {
    PreferencesView().background(Theme.Palette.background)
}
