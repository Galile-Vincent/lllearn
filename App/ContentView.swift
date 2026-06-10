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
  }
}

struct LibraryView: View {
  @Bindable var store: StudyStore
  @Binding var selectedPhoto: PhotosPickerItem?
  @State private var showImporter = false

  var body: some View {
    let importTitle = store.isImporting ? "Extracting" : "Add Problem"
    let importSymbol = store.isImporting ? "sparkles" : "plus"

    ScrollView {
      VStack(alignment: .leading, spacing: 28) {
        HeaderView(title: "VStudy", subtitle: "LaTeX-first problem library")

        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 22) {
          AddFolderCard()

          ForEach(store.folders) { folder in
            Button {
              withAnimation(.snappy) {
                store.selectedFolder = folder
              }
            } label: {
              FolderCard(
                folder: folder,
                count: store.count(for: folder),
                isSelected: store.selectedFolder == folder
              )
            }
            .buttonStyle(.plain)
          }
        }

        ProblemListSection(store: store)
      }
      .padding(24)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .safeAreaInset(edge: .bottom) {
      PhotosPicker(selection: $selectedPhoto, matching: .images) {
        Label(importTitle, systemImage: importSymbol)
          .font(.headline)
          .foregroundStyle(.white)
          .padding(.horizontal, 22)
          .padding(.vertical, 16)
          .background(.cyan.gradient, in: Capsule())
          .shadow(color: .cyan.opacity(0.35), radius: 20, y: 10)
      }
      .disabled(store.isImporting)
      .padding(.bottom, 10)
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
        .background(.white.opacity(0.1), in: Circle())
        .overlay(Circle().stroke(.white.opacity(0.16)))
        .accessibilityLabel("Profile")
    }
  }
}

struct AddFolderCard: View {
  var body: some View {
    VStack(spacing: 14) {
      Image(systemName: "plus")
        .font(.system(size: 34, weight: .bold))
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 96)
        .overlay {
          UnevenRoundedRectangle(topLeadingRadius: 26, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 12)
            .stroke(.white.opacity(0.58), style: StrokeStyle(lineWidth: 2, dash: [7]))
        }

      Text("Add Folder")
        .font(.headline.weight(.black))
        .foregroundStyle(.white)
    }
    .accessibilityElement(children: .combine)
  }
}

struct FolderCard: View {
  var folder: SubjectFolder
  var count: Int
  var isSelected: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      ZStack(alignment: .bottomTrailing) {
        UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: 10)
          .fill(folder.tint.gradient.opacity(isSelected ? 0.9 : 0.58))
          .overlay(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 26)
              .fill(.white.opacity(0.08))
              .frame(height: 52)
              .overlay(RoundedRectangle(cornerRadius: 26).stroke(.white.opacity(0.16)))
          }

        Image(systemName: folder.symbol)
          .font(.system(size: 28, weight: .heavy))
          .foregroundStyle(folder.tint)
          .frame(width: 58, height: 58)
          .background(.black.opacity(0.38), in: RoundedRectangle(cornerRadius: 20))
          .padding(12)
      }
      .frame(height: 112)
      .shadow(color: folder.tint.opacity(isSelected ? 0.34 : 0.14), radius: 18, y: 10)

      HStack(spacing: 8) {
        Text(folder.rawValue)
          .font(.headline.weight(.black))
          .foregroundStyle(.white)
          .lineLimit(1)
          .minimumScaleFactor(0.72)

        Text("\(count)")
          .font(.caption.weight(.black))
          .foregroundStyle(.white.opacity(0.78))
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(.white.opacity(0.12), in: Capsule())
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(folder.rawValue), \(count) problems")
  }
}

struct ProblemListSection: View {
  @Bindable var store: StudyStore

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Text(store.selectedFolder.rawValue)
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
            ProblemRow(problem: problem)
          }
          .buttonStyle(.plain)
        }
      }
    }
  }
}

struct ProblemRow: View {
  var problem: StudyProblem

  var body: some View {
    HStack(spacing: 14) {
      RoundedRectangle(cornerRadius: 22)
        .fill(problem.folder.tint.gradient)
        .frame(width: 70, height: 70)
        .overlay {
          Image(systemName: problem.folder.symbol)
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
    .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.08)))
  }
}

struct StudyBackground: View {
  var body: some View {
    LinearGradient(
      colors: [
        Color(red: 0.02, green: 0.08, blue: 0.10),
        Color(red: 0.05, green: 0.18, blue: 0.20),
        Color(red: 0.03, green: 0.11, blue: 0.09)
      ],
      startPoint: .top,
      endPoint: .bottom
    )
    .ignoresSafeArea()
  }
}
