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
      .fullScreenCover(item: $store.selectedProblem) { problem in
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
  @State private var foldersAppeared = false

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
          .folderEntrance(index: 0, appeared: foldersAppeared)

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
            .folderEntrance(index: index + 1, appeared: foldersAppeared)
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
        .onAppear { foldersAppeared = true }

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
        FolderShape()
          .fill(.white.opacity(0.05))
          .overlay {
            FolderShape()
              .stroke(.cyan.opacity(0.42), style: StrokeStyle(lineWidth: 2, dash: [8]))
          }

        Image(systemName: "plus")
          .font(.system(size: 34, weight: .bold))
          .foregroundStyle(.white.opacity(0.9))
      }
      .frame(height: 118)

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
      FolderGlyph(tint: folder.tint.color, symbol: folder.symbol, isSelected: isSelected)
        .frame(height: 118)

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

/// A classic folder silhouette: full-height left tab that steps down into the body.
struct FolderShape: Shape {
  var tabWidthRatio: CGFloat = 0.52
  var tabHeightRatio: CGFloat = 0.22
  var cornerRadius: CGFloat = 22

  func path(in rect: CGRect) -> Path {
    let w = rect.width
    let h = rect.height
    let r = min(cornerRadius, h / 3)
    let tabH = h * tabHeightRatio
    let tabW = w * tabWidthRatio
    let slope = r * 1.4

    var p = Path()
    p.move(to: CGPoint(x: 0, y: r))
    p.addQuadCurve(to: CGPoint(x: r, y: 0), control: CGPoint(x: 0, y: 0))
    p.addLine(to: CGPoint(x: tabW - slope, y: 0))
    p.addQuadCurve(to: CGPoint(x: tabW + slope * 0.5, y: tabH), control: CGPoint(x: tabW, y: 0))
    p.addLine(to: CGPoint(x: w - r, y: tabH))
    p.addQuadCurve(to: CGPoint(x: w, y: tabH + r), control: CGPoint(x: w, y: tabH))
    p.addLine(to: CGPoint(x: w, y: h - r))
    p.addQuadCurve(to: CGPoint(x: w - r, y: h), control: CGPoint(x: w, y: h))
    p.addLine(to: CGPoint(x: r, y: h))
    p.addQuadCurve(to: CGPoint(x: 0, y: h - r), control: CGPoint(x: 0, y: h))
    p.closeSubpath()
    return p
  }
}

/// The visual folder: a liquid-glass folder shape with a front flap and a symbol badge.
struct FolderGlyph: View {
  var tint: Color
  var symbol: String
  var isSelected: Bool = false
  var symbolSize: CGFloat = 28
  var badgeSize: CGFloat = 58
  var badgeCorner: CGFloat = 20
  var badgePadding: CGFloat = 12
  var flapHeight: CGFloat = 50

  var body: some View {
    ZStack(alignment: .bottomTrailing) {
      FolderShape()
        .fill(tint.opacity(0.55).gradient)
        .overlay(alignment: .bottom) {
          RoundedRectangle(cornerRadius: badgeCorner + 4, style: .continuous)
            .fill(.white.opacity(0.14))
            .overlay(RoundedRectangle(cornerRadius: badgeCorner + 4, style: .continuous).stroke(.white.opacity(0.22)))
            .frame(height: flapHeight)
            .padding(.horizontal, 7)
            .padding(.bottom, 7)
        }
        .overlay {
          FolderShape().stroke(.white.opacity(isSelected ? 0.42 : 0.16), lineWidth: isSelected ? 2 : 1)
        }
        .glassFolder(tint: tint)
        .shadow(color: tint.opacity(isSelected ? 0.42 : 0.22), radius: isSelected ? 24 : 14, y: 10)

      Image(systemName: symbol)
        .font(.system(size: symbolSize, weight: .heavy))
        .foregroundStyle(.white)
        .frame(width: badgeSize, height: badgeSize)
        .background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: badgeCorner, style: .continuous))
        .padding(badgePadding)
    }
  }
}

/// Staggered entrance for folder cards.
struct FolderEntrance: ViewModifier {
  var index: Int
  var appeared: Bool

  func body(content: Content) -> some View {
    content
      .opacity(appeared ? 1 : 0)
      .scaleEffect(appeared ? 1 : 0.84, anchor: .bottom)
      .offset(y: appeared ? 0 : 28)
      .animation(.spring(duration: 0.55, bounce: 0.34).delay(Double(index) * 0.07), value: appeared)
  }
}

extension View {
  func folderEntrance(index: Int, appeared: Bool) -> some View {
    modifier(FolderEntrance(index: index, appeared: appeared))
  }

  @ViewBuilder
  func glassFolder(tint: Color) -> some View {
    if #available(iOS 26.0, *) {
      self.glassEffect(.regular.tint(tint.opacity(0.3)).interactive(), in: FolderShape())
    } else {
      self
    }
  }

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
