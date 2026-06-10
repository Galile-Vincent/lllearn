import LaTeXSwiftUI
import PhotosUI
import SwiftUI

struct ContentView: View {
  @State private var store = StudyStore()
  @State private var selectedTab = 0
  @State private var selectedPhoto: PhotosPickerItem?

  var body: some View {
    NavigationStack {
      ZStack {
        StudyBackground()

        TabView(selection: $selectedTab) {
          Tab("Library", systemImage: "folder", value: 0) {
            LibraryView(store: store, selectedPhoto: $selectedPhoto)
          }

          Tab("Map", systemImage: "point.3.connected.trianglepath.dotted", value: 1) {
            KnowledgeMapView(store: store)
          }

          Tab("Exam", systemImage: "doc.richtext", value: 2) {
            ExamNotesView(store: store)
          }

          Tab("Focus", systemImage: "hourglass", value: 3) {
            ScreenTimeView(store: store)
          }
        }
        .tint(.cyan)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
      }
      .toolbarVisibility(.hidden, for: .navigationBar)
      .sheet(item: $store.selectedProblem) { problem in
        ProblemDetailView(store: store, problem: problem)
      }
      .fullScreenCover(item: $store.pendingReview) { review in
        ReviewGateView(store: store, review: review)
      }
      .onChange(of: selectedPhoto) {
        Task {
          await store.importProblem(from: selectedPhoto)
          selectedPhoto = nil
        }
      }
    }
    .preferredColorScheme(.dark)
  }
}

struct LibraryView: View {
  @Bindable var store: StudyStore
  @Binding var selectedPhoto: PhotosPickerItem?
  @State private var isEditingFolders = false
  @State private var editingRequest: FolderEditorRequest?
  @State private var editFeedback = 0

  var body: some View {
    let importTitle = store.isImporting ? "Extracting" : "Add Problem"
    let importSymbol = store.isImporting ? "sparkles" : "plus"

    ZStack {
      StudyBackground()

      ScrollView {
        VStack(alignment: .leading, spacing: 28) {
        HeaderView(title: "VStudy", subtitle: "LaTeX-first problem library")

        if isEditingFolders {
          HStack {
            Label("Tap a folder to edit", systemImage: "hand.tap")
              .font(.subheadline.weight(.bold))
              .foregroundStyle(.white.opacity(0.72))

            Spacer()

            Button("Done") {
              withAnimation(.snappy) {
                isEditingFolders = false
              }
            }
            .font(.headline.weight(.black))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .premiumGlass(cornerRadius: 20, tint: .cyan, interactive: true)
          }
          .transition(.opacity.combined(with: .move(edge: .top)))
        }

        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 22) {
          Button {
            editingRequest = FolderEditorRequest(folder: nil)
          } label: {
            AddFolderCard()
          }
          .buttonStyle(.plain)

          ForEach(Array(store.visibleFolders.enumerated()), id: \.element.id) { index, folder in
            Button {
              if isEditingFolders, folder.id != StudyFolder.all.id {
                editingRequest = FolderEditorRequest(folder: folder)
              } else {
                withAnimation(.snappy) {
                  store.selectedFolderID = folder.id
                }
              }
            } label: {
              FolderCard(
                folder: folder,
                count: store.count(for: folder),
                isSelected: store.selectedFolderID == folder.id,
                isEditing: isEditingFolders && folder.id != StudyFolder.all.id,
                index: index
              )
            }
            .buttonStyle(.plain)
            .simultaneousGesture(
              LongPressGesture(minimumDuration: 0.35).onEnded { _ in
                guard folder.id != StudyFolder.all.id else { return }
                withAnimation(.bouncy) {
                  isEditingFolders = true
                  editFeedback += 1
                }
              }
            )
          }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: editFeedback)

          ProblemListSection(store: store)
        }
        .padding(24)
        .padding(.bottom, 96)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .safeAreaInset(edge: .bottom) {
      PhotosPicker(selection: $selectedPhoto, matching: .images) {
        Label(importTitle, systemImage: importSymbol)
          .font(.headline)
          .foregroundStyle(.white)
          .padding(.horizontal, 22)
          .padding(.vertical, 16)
          .background(.cyan.gradient, in: Capsule())
          .premiumGlass(cornerRadius: 28, tint: .cyan, interactive: true)
          .shadow(color: .cyan.opacity(0.35), radius: 20, y: 10)
      }
      .disabled(store.isImporting)
      .padding(.bottom, 10)
    }
    .sheet(item: $editingRequest) { request in
      FolderEditorView(store: store, request: request)
    }
  }
}

struct HeaderView: View {
  var title: String
  var subtitle: String

  var body: some View {
    HStack(alignment: .center) {
      VStack(alignment: .leading, spacing: 6) {
        Text(title)
          .font(.system(size: 42, weight: .black, design: .rounded))
          .foregroundStyle(.white)

        Text(subtitle)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.white.opacity(0.62))
      }

      Spacer()

      Button("Profile", systemImage: "person.crop.circle") {}
        .labelStyle(.iconOnly)
        .font(.system(size: 24, weight: .bold))
        .foregroundStyle(.white)
        .frame(width: 58, height: 58)
        .background(.white.opacity(0.08), in: Circle())
        .overlay(Circle().stroke(.white.opacity(0.16)))
        .shadow(color: .cyan.opacity(0.18), radius: 18, y: 8)
        .accessibilityLabel("Profile")
    }
  }
}

struct AddFolderCard: View {
  var body: some View {
    VStack(spacing: 14) {
      ZStack {
        UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 12)
          .fill(.white.opacity(0.055))
          .overlay {
            UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 12)
              .stroke(.cyan.opacity(0.36), style: StrokeStyle(lineWidth: 2, dash: [8]))
          }

        Image(systemName: "plus")
          .font(.system(size: 34, weight: .bold))
          .foregroundStyle(.white.opacity(0.9))
          .frame(width: 62, height: 62)
          .background(.cyan.opacity(0.18), in: Circle())
      }
      .frame(height: 112)
      .shadow(color: .cyan.opacity(0.12), radius: 18, y: 8)

      Text("Add Folder")
        .font(.headline.weight(.black))
        .foregroundStyle(.white)
    }
    .accessibilityElement(children: .combine)
  }
}

struct FolderCard: View {
  var folder: StudyFolder
  var count: Int
  var isSelected: Bool
  var isEditing: Bool
  var index: Int

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      ZStack(alignment: .bottomTrailing) {
        UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 10)
          .fill(folder.tint.color.gradient)
          .overlay(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 26)
              .fill(.white.opacity(0.13))
              .frame(height: 52)
              .overlay(RoundedRectangle(cornerRadius: 26).stroke(.white.opacity(0.22)))
          }
          .overlay {
            UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 10)
              .stroke(isSelected ? .white.opacity(0.34) : .white.opacity(0.13), lineWidth: isSelected ? 2 : 1)
          }

        Image(systemName: folder.symbol)
          .font(.system(size: 28, weight: .heavy))
          .foregroundStyle(.white)
          .frame(width: 58, height: 58)
          .background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 20))
          .padding(12)
      }
      .frame(height: 112)
      .shadow(color: folder.tint.color.opacity(isSelected ? 0.42 : 0.22), radius: isSelected ? 24 : 14, y: 10)

      HStack(spacing: 8) {
        Text(folder.name)
          .font(.headline.weight(.black))
          .foregroundStyle(.white)
          .lineLimit(1)
          .minimumScaleFactor(0.72)

        Text("\(count)")
          .font(.caption.weight(.black))
          .foregroundStyle(.white.opacity(0.78))
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(.white.opacity(0.16), in: Capsule())
      }
    }
    .rotationEffect(.degrees(isEditing ? (index.isMultiple(of: 2) ? -2.2 : 2.2) : 0))
    .scaleEffect(isEditing ? 0.98 : 1)
    .animation(.easeInOut(duration: 0.14).repeatForever(autoreverses: true), value: isEditing)
    .overlay(alignment: .topTrailing) {
      if isEditing {
        Image(systemName: "pencil")
          .font(.caption.weight(.black))
          .foregroundStyle(.white)
          .frame(width: 28, height: 28)
          .background(.black.opacity(0.42), in: Circle())
          .offset(x: 8, y: -8)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(folder.name), \(count) problems")
  }
}

struct ProblemListSection: View {
  @Bindable var store: StudyStore

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Text(store.selectedFolder.name)
          .font(.title2.weight(.black))
          .foregroundStyle(.white)

        Spacer()

        Text("\(store.filteredProblems.count) 題")
          .font(.subheadline.weight(.bold))
          .foregroundStyle(.white.opacity(0.62))
      }

      LazyVStack(spacing: 14) {
        ForEach(store.filteredProblems) { problem in
          Button {
            store.selectedProblem = problem
          } label: {
            ProblemRow(problem: problem, folder: store.folder(for: problem.folderID))
          }
          .buttonStyle(.plain)
        }
      }
    }
  }
}

struct ProblemRow: View {
  var problem: StudyProblem
  var folder: StudyFolder

  var body: some View {
    HStack(spacing: 14) {
      RoundedRectangle(cornerRadius: 22)
        .fill(folder.tint.color.gradient)
        .frame(width: 70, height: 70)
        .overlay {
          Image(systemName: folder.symbol)
            .font(.title2.weight(.bold))
            .foregroundStyle(.white)
        }

      VStack(alignment: .leading, spacing: 7) {
        Text(problem.title)
          .font(.headline.weight(.black))
          .foregroundStyle(.white)
          .lineLimit(2)

        Text(problem.createdAt, style: .date)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.white.opacity(0.56))
      }

      Spacer()

      Image(systemName: "folder")
        .font(.title3.weight(.bold))
        .foregroundStyle(.cyan)
        .frame(width: 46, height: 46)
        .background(.cyan.opacity(0.12), in: Circle())
    }
    .padding(14)
    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 28))
    .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.1)))
    .shadow(color: folder.tint.color.opacity(0.1), radius: 16, y: 8)
  }
}

struct StudyBackground: View {
  var body: some View {
    LinearGradient(
      colors: [
        Color(red: 0.02, green: 0.07, blue: 0.10),
        Color(red: 0.07, green: 0.14, blue: 0.18),
        Color(red: 0.02, green: 0.09, blue: 0.11)
      ],
      startPoint: .top,
      endPoint: .bottom
    )
    .ignoresSafeArea()
  }
}

extension View {
  @ViewBuilder
  func premiumGlass(cornerRadius: CGFloat, tint: Color = .white, interactive: Bool = false) -> some View {
    if #available(iOS 26.0, *) {
      if interactive {
        self.glassEffect(.regular.tint(tint.opacity(0.16)).interactive(), in: .rect(cornerRadius: cornerRadius))
      } else {
        self.glassEffect(.regular.tint(tint.opacity(0.12)), in: .rect(cornerRadius: cornerRadius))
      }
    } else {
      self
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius))
        .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(.white.opacity(0.12)))
    }
  }
}
