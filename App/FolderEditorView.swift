import SwiftUI

struct FolderEditorRequest: Identifiable {
  var id = UUID()
  var folder: StudyFolder?
}

struct FolderEditorView: View {
  @Bindable var store: StudyStore
  var request: FolderEditorRequest

  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.dismiss) private var dismiss
  @FocusState private var isNameFocused: Bool
  @State private var name: String
  @State private var selectedTint: FolderTint
  @State private var selectedSymbol: String

  private let symbols = [
    "function", "textformat.abc", "testtube.2", "globe.asia.australia",
    "book.closed", "ruler", "atom", "paintpalette",
    "music.note", "laptopcomputer", "brain.head.profile", "star"
  ]

  init(store: StudyStore, request: FolderEditorRequest) {
    self.store = store
    self.request = request
    _name = State(initialValue: request.folder?.name ?? "")
    _selectedTint = State(initialValue: request.folder?.tint ?? .cyan)
    _selectedSymbol = State(initialValue: request.folder?.symbol ?? "testtube.2")
  }

  var body: some View {
    NavigationStack {
      ZStack {
        StudyBackground()

        ScrollView {
          VStack(alignment: .leading, spacing: 28) {
            editorHeader
            folderPreview
            nameField
            colorPicker
            symbolPicker
          }
          .padding(28)
          .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("取消") {
            dismiss()
          }
        }

        ToolbarItem(placement: .principal) {
          Text(request.folder == nil ? "新增科目" : "編輯科目")
            .font(.headline.weight(.heavy))
            .foregroundStyle(StudyPalette.primaryText(colorScheme))
        }

        ToolbarItem(placement: .confirmationAction) {
          Button("完成") {
            save()
          }
          .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
    }
    .onAppear {
      isNameFocused = request.folder == nil
    }
    .sensoryFeedback(.selection, trigger: selectedTint)
    .sensoryFeedback(.selection, trigger: selectedSymbol)
  }

  private var editorHeader: some View {
    Text("Make folders feel like subjects, not storage.")
      .font(.system(.subheadline, design: .rounded).weight(.bold))
      .foregroundStyle(StudyPalette.secondaryText(colorScheme))
      .frame(maxWidth: .infinity, alignment: .center)
      .accessibilityHidden(true)
  }

  private var folderPreview: some View {
    FolderGlyph(
      tint: selectedTint.color,
      symbol: selectedSymbol,
      symbolSize: 42,
      badgeSize: 82,
      badgeCorner: 26,
      badgePadding: 18,
      flapHeight: 72
    )
    .frame(width: 244, height: 176)
    .frame(maxWidth: .infinity)
    .animation(.snappy, value: selectedTint)
    .animation(.snappy, value: selectedSymbol)
    .accessibilityLabel("Folder preview")
  }

  private var nameField: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("名稱")
        .font(.system(.headline, design: .rounded).weight(.heavy))
        .foregroundStyle(StudyPalette.primaryText(colorScheme))

      TextField("科目名稱", text: $name)
        .focused($isNameFocused)
        .textInputAutocapitalization(.words)
        .font(.system(.title3, design: .rounded).weight(.bold))
        .foregroundStyle(StudyPalette.primaryText(colorScheme))
        .padding(18)
        .premiumGlass(cornerRadius: 20, tint: StudyPalette.glassTint(colorScheme), interactive: true)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(StudyPalette.hairline(colorScheme)))
    }
  }

  private var colorPicker: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("顏色")
        .font(.system(.headline, design: .rounded).weight(.heavy))
        .foregroundStyle(StudyPalette.primaryText(colorScheme))

      LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 18) {
        ForEach(FolderTint.allCases) { tint in
          Button {
            selectedTint = tint
          } label: {
            Circle()
              .fill(tint.color.gradient)
              .frame(width: 56, height: 56)
              .overlay {
                if selectedTint == tint {
                  Image(systemName: "checkmark")
                    .font(.title2.weight(.black))
                    .foregroundStyle(StudyPalette.buttonText(colorScheme))
                }
              }
              .overlay(Circle().stroke(StudyPalette.primaryText(colorScheme).opacity(selectedTint == tint ? 0.72 : 0), lineWidth: 3))
          }
          .buttonStyle(.plain)
          .accessibilityLabel("\(tint.rawValue) color")
        }
      }
    }
  }

  private var symbolPicker: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("圖示")
        .font(.system(.headline, design: .rounded).weight(.heavy))
        .foregroundStyle(StudyPalette.primaryText(colorScheme))

      LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 14) {
        ForEach(symbols, id: \.self) { symbol in
          Button {
            selectedSymbol = symbol
          } label: {
            Image(systemName: symbol)
              .font(.system(size: 25, weight: .black))
              .foregroundStyle(selectedSymbol == symbol ? StudyPalette.buttonText(colorScheme) : StudyPalette.accent(colorScheme))
              .frame(maxWidth: .infinity)
              .frame(height: 68)
              .background(selectedSymbol == symbol ? selectedTint.color.opacity(0.88) : StudyPalette.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20))
              .overlay(RoundedRectangle(cornerRadius: 20).stroke(StudyPalette.hairline(colorScheme)))
          }
          .buttonStyle(.plain)
          .accessibilityLabel(symbol)
        }
      }
    }
  }

  private func save() {
    if let folder = request.folder {
      store.updateFolder(folder, name: name, symbol: selectedSymbol, tint: selectedTint)
    } else {
      store.addFolder(name: name, symbol: selectedSymbol, tint: selectedTint)
    }
    dismiss()
  }
}
