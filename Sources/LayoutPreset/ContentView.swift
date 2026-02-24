import SwiftUI

struct ContentView: View {
  @EnvironmentObject private var viewModel: LayoutViewModel
  @EnvironmentObject private var localizationManager: LocalizationManager
  @Binding var preferredColorScheme: ColorScheme?
  @Environment(\.colorScheme) private var systemColorScheme

  var body: some View {
    ZStack {
      LinearGradient(
        colors: [Color(nsColor: .windowBackgroundColor).opacity(0.6), Color(nsColor: .controlBackgroundColor)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
      .ignoresSafeArea()

      VStack(alignment: .leading, spacing: 16) {
        header
        saveCard
        layoutsCard
      }
      .padding(.horizontal, 20)
      .padding(.vertical, 24)
    }
    .onAppear {
      viewModel.refresh()
    }
  }

  private var header: some View {
    HStack {
      VStack(alignment: .leading, spacing: 4) {
        Text(localized("app_title"))
          .font(.system(.title, design: .rounded).bold())
        Text(localized("app_subtitle"))
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      Spacer()
      HStack(spacing: 8) {
        Button {
          toggleColorScheme()
        } label: {
          Image(systemName: isDarkMode ? "sun.max.fill" : "moon.fill")
        }
        .buttonStyle(.borderedProminent)
        .help(isDarkMode ? localized("help_light_mode") : localized("help_dark_mode"))

        Button(localizationManager.currentLanguage == .en ? localized("lang_to_korean") : localized("lang_to_english")) {
          localizationManager.toggleLanguage()
        }
        .buttonStyle(.bordered)
        .help(localizationManager.currentLanguage == .en ? localized("help_to_korean") : localized("help_to_english"))
      }
    }
  }

  private var saveCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(localized("save_title"))
        .font(.headline)
      Text(localized("save_description"))
        .font(.caption)
        .foregroundStyle(.secondary)

      HStack(spacing: 10) {
        TextField(localized("layout_name_default"), text: $viewModel.layoutName)
          .textFieldStyle(.roundedBorder)
          .frame(maxWidth: .infinity)
          .disabled(viewModel.isBusy)
        if viewModel.isSaving {
          ProgressView()
            .controlSize(.small)
            .scaleEffect(0.8)
        }
        Button(localized("save_button"), systemImage: "bookmark.fill") {
          viewModel.saveCurrentLayout()
        }
        .keyboardShortcut("s", modifiers: [.command])
        .buttonStyle(.borderedProminent)
        .frame(width: 100)
        .disabled(viewModel.isBusy)
      }
    }
    .padding(16)
    .padding(.vertical, 5)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
  }

  private var layoutsCard: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(localized("saved_layouts_title"))
        .font(.headline)

      if viewModel.layouts.isEmpty {
        Text(localized("no_saved_layouts"))
          .font(.callout)
          .foregroundStyle(.secondary)
          .padding(12)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
      } else {
        ScrollView {
          LazyVStack(spacing: 16) {
            ForEach(viewModel.layouts) { layout in
              VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                  VStack(alignment: .leading, spacing: 4) {
                    Text(layout.name)
                      .font(.headline)
                    Text(layout.createdAt.formatted(.dateTime.year().month().day().hour().minute()))
                      .font(.caption)
                      .foregroundStyle(.secondary)
                  }
                  Spacer()
                  Text(localized("layout_window_count", layout.windows.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 10)
                    .background(Color.accentColor.opacity(0.1), in: Capsule())
                }

                HStack(spacing: 8) {
                  Button(localized("restore_button"), systemImage: "arrow.triangle.2.circlepath") {
                    viewModel.applyLayout(layout)
                  }
                  .keyboardShortcut("o", modifiers: [.command])
                  .buttonStyle(.bordered)
                  .disabled(viewModel.isBusy)

                  Button(localized("delete_button"), systemImage: "trash", role: .destructive) {
                    viewModel.deleteLayout(layout)
                  }
                  .buttonStyle(.bordered)
                  .disabled(viewModel.isBusy)

                  if viewModel.isRestoring(layoutId: layout.id) {
                    ProgressView()
                      .controlSize(.small)
                      .scaleEffect(0.8)
                  }
                }
              }
              .padding(.vertical, 12)
              .padding(.horizontal, 14)
              .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                  .fill(isDarkMode ? Color.white.opacity(0.08) : Color.white.opacity(0.24))
              )
              .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                  .strokeBorder(isDarkMode ? Color.white.opacity(0.18) : Color.secondary.opacity(0.25), lineWidth: 1)
              )
            }
          }
          .padding(.top, 4)
          .padding(.trailing, 6)
        }
        .scrollIndicators(.hidden)
        .frame(maxHeight: .infinity)
      }
    }
    .padding(16)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    .frame(maxHeight: .infinity)
  }

  private var isDarkMode: Bool {
    (preferredColorScheme ?? systemColorScheme) == .dark
  }

  private func toggleColorScheme() {
    preferredColorScheme = isDarkMode ? .light : .dark
  }

  private func localized(_ key: String, _ args: CVarArg...) -> String {
    if args.isEmpty {
      return localizationManager.localized(key)
    }
    return localizationManager.localized(key, arguments: args)
  }
}
