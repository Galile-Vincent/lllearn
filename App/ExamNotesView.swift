import LaTeXSwiftUI
import SwiftUI
import UIKit

struct ExamNotesView: View {
  @Bindable var store: StudyStore
  @State private var selectedFolderID = "english"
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
            ForEach(store.folders) { folder in
              Label(folder.name, systemImage: folder.symbol)
                .tag(folder.id)
            }
          }
          .pickerStyle(.menu)
          .tint(.white)
          .padding(14)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))

          Button {
            withAnimation(.snappy) {
              latestNote = store.generateExamNote(for: selectedFolder)
            }
          } label: {
            Label("Generate Exam Note", systemImage: "sparkles")
              .font(.headline.weight(.black))
              .foregroundStyle(.white)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 16)
              .background(.cyan.gradient, in: RoundedRectangle(cornerRadius: 20))
          }
        }
        .padding(18)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 28))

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
              .font(.title3.weight(.black))
              .foregroundStyle(.white)

            ForEach(store.examNotes) { note in
              Button {
                latestNote = note
              } label: {
                HStack {
                  Image(systemName: note.folder.symbol)
                    .foregroundStyle(note.folder.tint.color)
                    .frame(width: 42, height: 42)
                    .background(.white.opacity(0.08), in: Circle())

                  VStack(alignment: .leading, spacing: 4) {
                    Text(note.title)
                      .font(.headline.weight(.black))
                      .foregroundStyle(.white)

                    Text(note.generatedAt, style: .date)
                      .font(.caption.weight(.semibold))
                      .foregroundStyle(.white.opacity(0.58))
                  }

                  Spacer()
                }
                .padding(14)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20))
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
  var note: ExamNote
  var export: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        VStack(alignment: .leading, spacing: 6) {
          Text(note.title)
            .font(.title2.weight(.black))
            .foregroundStyle(.white)

          Text("LaTeX-ready review note")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.58))
        }

        Spacer()

        Button("Export PDF", systemImage: "square.and.arrow.down") {
          export()
        }
        .labelStyle(.iconOnly)
        .font(.headline.weight(.black))
        .foregroundStyle(.white)
        .frame(width: 48, height: 48)
        .background(.white.opacity(0.1), in: Circle())
        .accessibilityLabel("Export PDF")
      }

      LatexBlock(text: note.markdown)
    }
    .padding(20)
    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 28))
    .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.12)))
  }
}

struct EmptyNoteState: View {
  var body: some View {
    VStack(spacing: 14) {
      Image(systemName: "doc.text.magnifyingglass")
        .font(.system(size: 42, weight: .bold))
        .foregroundStyle(.cyan)

      Text("Choose a folder and generate a focused exam note.")
        .font(.headline.weight(.bold))
        .foregroundStyle(.white.opacity(0.78))
        .multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity)
    .padding(28)
    .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 28))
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
