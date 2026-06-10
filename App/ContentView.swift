import LaTeXSwiftUI
import PhotosUI
import SwiftUI

struct ContentView: View {
  @Environment(\.colorScheme) private var colorScheme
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
        .tint(StudyPalette.accent(colorScheme))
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
  }
}

struct LibraryView: View {
  @Environment(\.colorScheme) private var colorScheme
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
        VStack(alignment: .leading, spacing: 24) {
          HeaderView(
            title: "VStudy",
            subtitle: "\(store.problems.count) saved problems"
          )

          if isEditingFolders {
            HStack {
              Label("Tap a folder to edit", systemImage: "hand.tap")
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(StudyPalette.secondaryText(colorScheme))

              Spacer()

              Button("Done") {
                withAnimation(.snappy) {
                  isEditingFolders = false
                }
              }
              .font(.system(.headline, design: .rounded).weight(.heavy))
              .foregroundStyle(StudyPalette.primaryText(colorScheme))
              .padding(.horizontal, 16)
              .padding(.vertical, 10)
              .premiumGlass(
                cornerRadius: 20,
                tint: StudyPalette.accent(colorScheme),
                interactive: true
              )
            }
            .padding(.horizontal, 2)
            .transition(.opacity.combined(with: .move(edge: .top)))
          }

          LazyVGrid(
            columns: [
              GridItem(.flexible(), spacing: 12),
              GridItem(.flexible(), spacing: 12)
            ],
            spacing: 12
          ) {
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
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 96)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .safeAreaInset(edge: .bottom) {
      PhotosPicker(selection: $selectedPhoto, matching: .images) {
        HStack(spacing: 10) {
          Image(systemName: importSymbol)
            .font(.system(size: 20, weight: .heavy))

          Text(importTitle)
            .font(.system(.headline, design: .rounded).weight(.heavy))
        }
        .foregroundStyle(StudyPalette.buttonText(colorScheme))
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .background(StudyPalette.accentGradient(colorScheme), in: Capsule())
        .premiumGlass(
          cornerRadius: 28,
          tint: StudyPalette.accent(colorScheme),
          interactive: true
        )
        .shadow(color: StudyPalette.accent(colorScheme).opacity(0.26), radius: 20, y: 10)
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
  @Environment(\.colorScheme) private var colorScheme
  var title: String
  var subtitle: String

  var body: some View {
    HStack(alignment: .top) {
      VStack(alignment: .leading, spacing: 6) {
        Text(title)
          .font(.system(.largeTitle, design: .rounded).weight(.heavy))
          .foregroundStyle(StudyPalette.primaryText(colorScheme))

        Text(subtitle)
          .font(.system(.subheadline, design: .rounded).weight(.semibold))
          .foregroundStyle(StudyPalette.secondaryText(colorScheme))
      }

      Spacer()

      Button("Profile", systemImage: "person.crop.circle") {}
        .labelStyle(.iconOnly)
        .font(.system(size: 25, weight: .bold))
        .foregroundStyle(StudyPalette.primaryText(colorScheme))
        .frame(width: 48, height: 48)
        .premiumGlass(
          cornerRadius: 24,
          tint: StudyPalette.glassTint(colorScheme),
          interactive: true
        )
        .accessibilityLabel("Profile")
    }
  }
}

struct AddFolderCard: View {
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    VStack(spacing: 8) {
      ZStack {
        FolderShape()
          .stroke(
            StudyPalette.primaryText(colorScheme).opacity(0.58),
            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round, dash: [5, 5])
          )
          .background {
            FolderShape()
              .fill(StudyPalette.accent(colorScheme).opacity(colorScheme == .dark ? 0.16 : 0.10))
          }
          .overlay {
            Image(systemName: "plus")
              .font(.system(size: 30, weight: .heavy))
              .foregroundStyle(StudyPalette.primaryText(colorScheme))
              .offset(y: 7)
          }
      }
      .frame(height: 134)

      Text("Add Folder")
        .font(.system(.headline, design: .rounded).weight(.heavy))
        .foregroundStyle(StudyPalette.primaryText(colorScheme))
        .lineLimit(1)
        .minimumScaleFactor(0.74)
    }
    .frame(maxWidth: .infinity, minHeight: 174)
    .padding(.vertical, 6)
    .accessibilityElement(children: .combine)
  }
}

struct FolderCard: View {
  @Environment(\.colorScheme) private var colorScheme
  var folder: StudyFolder
  var count: Int
  var isSelected: Bool
  var isEditing: Bool
  var index: Int

  var body: some View {
    VStack(spacing: 8) {
      FolderGlyph(tint: folder.tint.color, symbol: folder.symbol, isSelected: isSelected)
        .frame(height: 134)

      HStack(alignment: .firstTextBaseline, spacing: 6) {
        Text(folder.name)
          .font(.system(.headline, design: .rounded).weight(.heavy))
          .foregroundStyle(StudyPalette.primaryText(colorScheme))
          .lineLimit(1)
          .minimumScaleFactor(0.74)

        Text("\(count)")
          .font(.system(.caption, design: .rounded).weight(.heavy))
          .foregroundStyle(StudyPalette.primaryText(colorScheme).opacity(0.78))
          .padding(.horizontal, 7)
          .padding(.vertical, 3)
          .background(StudyPalette.primaryText(colorScheme).opacity(0.08), in: Capsule())
      }
    }
    .frame(maxWidth: .infinity, minHeight: 174)
    .padding(.vertical, 6)
    .background {
      if isSelected {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
          .fill(StudyPalette.selectionFill(colorScheme))
          .transition(.opacity)
      }
    }
    .rotationEffect(.degrees(isEditing ? (index.isMultiple(of: 2) ? -2.2 : 2.2) : 0))
    .scaleEffect(isEditing ? 0.98 : 1)
    .animation(.easeInOut(duration: 0.14).repeatForever(autoreverses: true), value: isEditing)
    .overlay(alignment: .topTrailing) {
      if isEditing {
        Image(systemName: "pencil")
          .font(.caption.weight(.black))
          .foregroundStyle(StudyPalette.buttonText(colorScheme))
          .frame(width: 28, height: 28)
          .background(StudyPalette.accent(colorScheme), in: Circle())
          .offset(x: 8, y: -8)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(folder.name), \(count) problems")
  }
}

struct ProblemListSection: View {
  @Environment(\.colorScheme) private var colorScheme
  @Bindable var store: StudyStore

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text(store.selectedFolder.name)
          .font(.system(.title3, design: .rounded).weight(.heavy))
          .foregroundStyle(StudyPalette.primaryText(colorScheme))

        Spacer()

        Text("\(store.filteredProblems.count) 題")
          .font(.system(.subheadline, design: .rounded).weight(.bold))
          .foregroundStyle(StudyPalette.secondaryText(colorScheme))
      }
      .padding(.top, 2)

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
  @Environment(\.colorScheme) private var colorScheme
  var problem: StudyProblem
  var folder: StudyFolder

  var body: some View {
    HStack(spacing: 12) {
      RoundedRectangle(cornerRadius: 20, style: .continuous)
        .fill(folder.tint.color.opacity(colorScheme == .dark ? 0.20 : 0.14))
        .frame(width: 70, height: 70)
        .overlay {
          Image(systemName: folder.symbol)
            .font(.title2.weight(.bold))
            .foregroundStyle(folder.tint.color)
        }

      VStack(alignment: .leading, spacing: 7) {
        Text(problem.title)
          .font(.system(.headline, design: .rounded).weight(.heavy))
          .foregroundStyle(StudyPalette.primaryText(colorScheme))
          .lineLimit(2)

        Text(problem.createdAt, style: .date)
          .font(.system(.subheadline, design: .rounded).weight(.semibold))
          .foregroundStyle(StudyPalette.secondaryText(colorScheme))
      }

      Spacer()

      Image(systemName: "chevron.right")
        .font(.system(size: 16, weight: .heavy))
        .foregroundStyle(StudyPalette.secondaryText(colorScheme))
        .frame(width: 38, height: 38)
        .background(StudyPalette.surface(colorScheme), in: Circle())
    }
    .padding(12)
    .premiumGlass(cornerRadius: 24, tint: StudyPalette.glassTint(colorScheme), interactive: true)
    .overlay {
      RoundedRectangle(cornerRadius: 24, style: .continuous)
        .stroke(StudyPalette.hairline(colorScheme), lineWidth: 1)
    }
  }
}

struct StudyBackground: View {
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    LinearGradient(
      colors: StudyPalette.background(colorScheme),
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
    .overlay {
      Rectangle()
        .fill(StudyPalette.topWash(colorScheme))
        .mask(
          LinearGradient(
            colors: [.white, .clear],
            startPoint: .top,
            endPoint: .bottom
          )
        )
    }
    .overlay(alignment: .bottom) {
      LinearGradient(
        colors: [
          .clear,
          StudyPalette.bottomWash(colorScheme)
        ],
        startPoint: .top,
        endPoint: .bottom
      )
      .frame(height: 240)
    }
    .ignoresSafeArea()
  }
}

struct FolderShape: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let radius = min(rect.width, rect.height) * 0.18
    let tabWidth = rect.width * 0.42
    let tabHeight = rect.height * 0.16

    let topLeft = CGPoint(x: rect.minX, y: rect.minY)
    let tabTopRight = CGPoint(x: rect.minX + tabWidth - tabHeight * 0.4, y: rect.minY)
    let tabBottomRight = CGPoint(x: rect.minX + tabWidth + tabHeight * 0.4, y: rect.minY + tabHeight)
    let bodyTopRight = CGPoint(x: rect.maxX, y: rect.minY + tabHeight)
    let bottomRight = CGPoint(x: rect.maxX, y: rect.maxY)
    let bottomLeft = CGPoint(x: rect.minX, y: rect.maxY)

    path.move(to: CGPoint(x: rect.minX, y: rect.midY))
    path.addArc(tangent1End: topLeft, tangent2End: tabTopRight, radius: radius)
    path.addArc(tangent1End: tabTopRight, tangent2End: tabBottomRight, radius: radius)
    path.addArc(tangent1End: tabBottomRight, tangent2End: bodyTopRight, radius: radius * 0.5)
    path.addArc(tangent1End: bodyTopRight, tangent2End: bottomRight, radius: radius)
    path.addArc(tangent1End: bottomRight, tangent2End: bottomLeft, radius: radius)
    path.addArc(tangent1End: bottomLeft, tangent2End: topLeft, radius: radius)
    path.closeSubpath()
    return path
  }
}

struct FolderPocketShape: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let radius = min(rect.width, rect.height) * 0.2
    let topLeft = CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.38)
    let topRight = CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.44)
    let bottomRight = CGPoint(x: rect.maxX, y: rect.maxY)
    let bottomLeft = CGPoint(x: rect.minX, y: rect.maxY)

    path.move(to: CGPoint(x: rect.minX, y: rect.midY))
    path.addArc(tangent1End: topLeft, tangent2End: topRight, radius: radius)
    path.addArc(tangent1End: topRight, tangent2End: bottomRight, radius: radius)
    path.addArc(tangent1End: bottomRight, tangent2End: bottomLeft, radius: radius)
    path.addArc(tangent1End: bottomLeft, tangent2End: topLeft, radius: radius)
    path.closeSubpath()
    return path
  }
}

struct FolderGlyph: View {
  @Environment(\.colorScheme) private var colorScheme
  var tint: Color
  var symbol: String
  var isSelected: Bool = false
  var symbolSize: CGFloat = 28
  var badgeSize: CGFloat = 50
  var badgeCorner: CGFloat = 16
  var badgePadding: CGFloat = 12
  var flapHeight: CGFloat = 0

  var body: some View {
    GeometryReader { geometry in
      let width = geometry.size.width
      let height = geometry.size.height
      let folderWidth = width * 0.94
      let folderHeight = height * 0.88

      ZStack {
        FolderShape()
          .fill(StudyPalette.glassTint(colorScheme).opacity(colorScheme == .dark ? 0.70 : 0.26))
          .frame(width: folderWidth, height: folderHeight)
          .glassShape(FolderShape(), tint: tint.opacity(colorScheme == .dark ? 0.26 : 0.18))

        FolderPocketShape()
          .fill(StudyPalette.glassTint(colorScheme).opacity(colorScheme == .dark ? 0.82 : 0.38))
          .frame(width: folderWidth, height: folderHeight)
          .glassShape(FolderPocketShape(), tint: tint.opacity(colorScheme == .dark ? 0.30 : 0.18))
          .overlay(alignment: .bottomTrailing) {
            Image(systemName: symbol)
              .font(.system(size: symbolSize, weight: .heavy))
              .foregroundStyle(tint)
              .frame(width: badgeSize, height: badgeSize)
              .background(
                StudyPalette.surface(colorScheme),
                in: RoundedRectangle(cornerRadius: badgeCorner, style: .continuous)
              )
              .rotationEffect(.degrees(-5))
              .padding(badgePadding)
          }
      }
      .overlay {
        if isSelected {
          FolderPocketShape()
            .stroke(StudyPalette.accent(colorScheme).opacity(0.48), lineWidth: 2)
            .frame(width: folderWidth, height: folderHeight)
        }
      }
      .shadow(color: tint.opacity(isSelected ? 0.24 : 0.12), radius: isSelected ? 18 : 10, y: 8)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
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
  func glassShape<GlassShape: Shape>(_ shape: GlassShape, tint: Color, interactive: Bool = false) -> some View {
    if #available(iOS 26.0, *) {
      if interactive {
        self.glassEffect(.regular.tint(tint).interactive(), in: shape)
      } else {
        self.glassEffect(.regular.tint(tint), in: shape)
      }
    } else {
      self.background(.ultraThinMaterial, in: shape)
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

enum StudyPalette {
  static func background(_ scheme: ColorScheme) -> [Color] {
    if scheme == .dark {
      return [
        Color(red: 0.08, green: 0.13, blue: 0.14),
        Color(red: 0.13, green: 0.20, blue: 0.18),
        Color(red: 0.10, green: 0.10, blue: 0.15)
      ]
    }

    return [
      Color(red: 0.92, green: 0.97, blue: 0.95),
      Color(red: 0.99, green: 0.93, blue: 0.80),
      Color(red: 0.90, green: 0.95, blue: 0.88)
    ]
  }

  static func topWash(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.97, green: 0.78, blue: 0.47).opacity(0.10)
      : Color.white.opacity(0.28)
  }

  static func bottomWash(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.31, green: 0.72, blue: 0.68).opacity(0.12)
      : Color(red: 0.52, green: 0.76, blue: 0.64).opacity(0.20)
  }

  static func primaryText(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.96, green: 0.95, blue: 0.90)
      : Color(red: 0.14, green: 0.17, blue: 0.15)
  }

  static func secondaryText(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.96, green: 0.95, blue: 0.90).opacity(0.62)
      : Color(red: 0.25, green: 0.31, blue: 0.28).opacity(0.62)
  }

  static func accent(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.80, green: 0.53, blue: 0.31)
      : Color(red: 0.72, green: 0.34, blue: 0.22)
  }

  static func accentGradient(_ scheme: ColorScheme) -> LinearGradient {
    LinearGradient(
      colors: [
        Color(red: 0.92, green: 0.56, blue: 0.32),
        Color(red: 0.55, green: 0.74, blue: 0.57)
      ],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
  }

  static func buttonText(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.13, green: 0.10, blue: 0.08)
      : Color.white
  }

  static func glassTint(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.76, green: 0.91, blue: 0.83).opacity(0.13)
      : Color.white.opacity(0.50)
  }

  static func surface(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.12, green: 0.17, blue: 0.16).opacity(0.82)
      : Color(red: 0.99, green: 0.96, blue: 0.88).opacity(0.74)
  }

  static func selectionFill(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.95, green: 0.70, blue: 0.42).opacity(0.09)
      : Color(red: 0.70, green: 0.38, blue: 0.18).opacity(0.08)
  }

  static func hairline(_ scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color.white.opacity(0.09)
      : Color(red: 0.23, green: 0.21, blue: 0.16).opacity(0.08)
  }
}
