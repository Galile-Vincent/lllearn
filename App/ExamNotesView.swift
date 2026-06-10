import LaTeXSwiftUI
import SwiftUI
import UIKit

struct ExamNotesView: View {
  @Environment(\.colorScheme) private var colorScheme
  @Bindable var store: StudyStore
  @State private var selectedFolderID = StudyFolder.all.id
  @State private var latestNote: ExamNote?
  @State private var exportDocument: ExportDocument?

  private var selectedFolder: StudyFolder {
    store.folder(for: selectedFolderID)
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        HeaderView(title: "Pre Exam", subtitle: "One-tap notes from folders and tutor questions")

        VStack(alignment: .leading, spacing: 16) {
          Picker("Folder", selection: $selectedFolderID) {
            ForEach(store.visibleFolders) { folder in
              Label(folder.name, systemImage: folder.symbol)
                .tag(folder.id)
            }
          }
          .pickerStyle(.menu)
          .tint(StudyPalette.primaryText(colorScheme))
          .padding(14)
          .frame(maxWidth: .infinity, alignment: .leading)
          .premiumGlass(cornerRadius: 20, tint: StudyPalette.glassTint(colorScheme), interactive: true)

          Button {
            withAnimation(.snappy) {
              latestNote = store.generateExamNote(for: selectedFolder)
            }
          } label: {
            Label("Generate Exam Note", systemImage: "sparkles")
              .font(.system(.headline, design: .rounded).weight(.heavy))
              .foregroundStyle(StudyPalette.buttonText(colorScheme))
              .frame(maxWidth: .infinity)
              .padding(.vertical, 16)
              .background(StudyPalette.accentGradient(colorScheme), in: RoundedRectangle(cornerRadius: 20))
          }
        }
        .padding(18)
        .premiumGlass(cornerRadius: 28, tint: StudyPalette.glassTint(colorScheme))

        if let latestNote {
          ExamNoteCard(note: latestNote) {
            if let url = PDFExportService().export(note: latestNote) {
              exportDocument = ExportDocument(url: url)
            }
          }
        } else {
          EmptyNoteState()
        }

        if !store.examNotes.isEmpty {
          VStack(alignment: .leading, spacing: 12) {
            Text("Generated Notes")
              .font(.system(.title3, design: .rounded).weight(.heavy))
              .foregroundStyle(StudyPalette.primaryText(colorScheme))

            ForEach(store.examNotes) { note in
              Button {
                latestNote = note
              } label: {
                HStack {
                  Image(systemName: note.folder.symbol)
                    .foregroundStyle(note.folder.tint.color)
                    .frame(width: 42, height: 42)
                    .background(note.folder.tint.color.opacity(0.13), in: Circle())

                  VStack(alignment: .leading, spacing: 4) {
                    Text(note.title)
                      .font(.system(.headline, design: .rounded).weight(.heavy))
                      .foregroundStyle(StudyPalette.primaryText(colorScheme))

                    Text(note.generatedAt, style: .date)
                      .font(.system(.caption, design: .rounded).weight(.semibold))
                      .foregroundStyle(StudyPalette.secondaryText(colorScheme))
                  }

                  Spacer()
                }
                .padding(14)
                .premiumGlass(cornerRadius: 20, tint: StudyPalette.glassTint(colorScheme), interactive: true)
              }
              .buttonStyle(.plain)
            }
          }
        }
      }
      .padding(24)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .background(StudyBackground())
    .sheet(item: $exportDocument) { document in
      ShareSheet(items: [document.url])
    }
  }
}

struct ExamNoteCard: View {
  @Environment(\.colorScheme) private var colorScheme
  var note: ExamNote
  var export: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        VStack(alignment: .leading, spacing: 6) {
          Text(note.title)
            .font(.system(.title2, design: .rounded).weight(.heavy))
            .foregroundStyle(StudyPalette.primaryText(colorScheme))

          Text("LaTeX-ready review note")
            .font(.system(.subheadline, design: .rounded).weight(.semibold))
            .foregroundStyle(StudyPalette.secondaryText(colorScheme))
        }

        Spacer()

        Button("Export PDF", systemImage: "square.and.arrow.down") {
          export()
        }
        .labelStyle(.iconOnly)
        .font(.system(.headline, design: .rounded).weight(.heavy))
        .foregroundStyle(StudyPalette.primaryText(colorScheme))
        .frame(width: 48, height: 48)
        .premiumGlass(cornerRadius: 24, tint: StudyPalette.glassTint(colorScheme), interactive: true)
        .accessibilityLabel("Export PDF")
      }

      LatexBlock(text: note.markdown)
    }
    .padding(20)
    .premiumGlass(cornerRadius: 28, tint: StudyPalette.glassTint(colorScheme))
    .overlay(RoundedRectangle(cornerRadius: 28).stroke(StudyPalette.hairline(colorScheme)))
  }
}

struct EmptyNoteState: View {
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    VStack(spacing: 14) {
      Image(systemName: "doc.text.magnifyingglass")
        .font(.system(size: 42, weight: .bold))
        .foregroundStyle(StudyPalette.accent(colorScheme))

      Text("Choose a folder and generate a focused exam note.")
        .font(.system(.headline, design: .rounded).weight(.bold))
        .foregroundStyle(StudyPalette.secondaryText(colorScheme))
        .multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity)
    .padding(28)
    .premiumGlass(cornerRadius: 28, tint: StudyPalette.glassTint(colorScheme))
  }
}

struct ExamNotePDFView: View {
  var note: ExamNote

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text(note.title)
        .font(.largeTitle.weight(.black))
        .foregroundStyle(.black)

      Text(note.markdown)
        .font(.body)
        .foregroundStyle(.black)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(48)
    .frame(width: 612, height: 792, alignment: .topLeading)
    .background(.white)
  }
}

struct ShareSheet: UIViewControllerRepresentable {
  var items: [Any]

  func makeUIViewController(context: Context) -> UIActivityViewController {
    UIActivityViewController(activityItems: items, applicationActivities: nil)
  }

  func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ExportDocument: Identifiable {
  var id = UUID()
  var url: URL
}
