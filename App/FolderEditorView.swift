import SwiftUI

struct FolderEditorRequest: Identifiable {
  var id = UUID()
  var folder: StudyFolder?
}

struct FolderEditorView: View {
  @Bindable var store: StudyStore
  var request: FolderEditorRequest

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
            .font(.headline.weight(.black))
            .foregroundStyle(.white)
        }

        ToolbarItem(placement: .confirmationAction) {
          Button("完成") {
            save()
          }
          .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
      .toolbarColorScheme(.dark, for: .navigationBar)
    }
    .onAppear {
      isNameFocused = request.folder == nil
    }
    .sensoryFeedback(.selection, trigger: selectedTint)
    .sensoryFeedback(.selection, trigger: selectedSymbol)
  }

  private var editorHeader: some View {
    Text("Make folders feel like subjects, not storage.")
      .font(.subheadline.weight(.bold))
      .foregroundStyle(.white.opacity(0.58))
      .frame(maxWidth: .infinity, alignment: .center)
      .accessibilityHidden(true)
  }

  private var folderPreview: some View {
    ZStack(alignment: .bottomTrailing) {
      UnevenRoundedRectangle(topLeadingRadius: 42, bottomLeadingRadius: 34, bottomTrailingRadius: 34, topTrailingRadius: 16)
        .fill(selectedTint.color.gradient.opacity(0.78))
        .overlay(alignment: .bottom) {
          RoundedRectangle(cornerRadius: 32)
            .fill(.white.opacity(0.12))
            .frame(height: 72)
            .overlay(RoundedRectangle(cornerRadius: 32).stroke(.white.opacity(0.18)))
        }
        .frame(width: 244, height: 176)
        .shadow(color: selectedTint.color.opacity(0.32), radius: 28, y: 14)

      Image(systemName: selectedSymbol)
        .font(.system(size: 42, weight: .black))
        .foregroundStyle(.white)
        .frame(width: 82, height: 82)
        .background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 26))
        .padding(18)
    }
    .frame(maxWidth: .infinity)
    .accessibilityLabel("Folder preview")
  }

  private var nameField: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("名稱")
        .font(.headline.weight(.black))
        .foregroundStyle(.white)

      TextField("科目名稱", text: $name)
        .focused($isNameFocused)
        .textInputAutocapitalization(.words)
        .font(.title3.weight(.bold))
        .foregroundStyle(.white)
        .padding(18)
        .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.14)))
    }
  }

  private var colorPicker: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("顏色")
        .font(.headline.weight(.black))
        .foregroundStyle(.white)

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
                    .foregroundStyle(.white)
                }
              }
              .overlay(Circle().stroke(.white.opacity(selectedTint == tint ? 0.72 : 0), lineWidth: 3))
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
        .font(.headline.weight(.black))
        .foregroundStyle(.white)

      LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 14) {
        ForEach(symbols, id: \.self) { symbol in
          Button {
            selectedSymbol = symbol
          } label: {
            Image(systemName: symbol)
              .font(.system(size: 25, weight: .black))
              .foregroundStyle(selectedSymbol == symbol ? .white : .cyan)
              .frame(maxWidth: .infinity)
              .frame(height: 68)
              .background(selectedSymbol == symbol ? selectedTint.color.opacity(0.88) : .white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
              .overlay(RoundedRectangle(cornerRadius: 20).stroke(.cyan.opacity(0.2)))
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
