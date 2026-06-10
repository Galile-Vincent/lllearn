import LaTeXSwiftUI
import SwiftUI

struct ProblemDetailView: View {
  @Bindable var store: StudyStore
  var problem: StudyProblem

  @Environment(\.dismiss) private var dismiss
  @State private var tutorInput = ""
  @State private var tutorMode: TutorMode = .guide
  @State private var showOptions = false

  private var currentProblem: StudyProblem {
    store.problems.first { $0.id == problem.id } ?? problem
  }

  private var currentFolder: StudyFolder {
    store.folder(for: currentProblem.folderID)
  }

  var body: some View {
    ZStack {
      DetailBackground(folder: currentFolder)

      ScrollView {
        VStack(alignment: .leading, spacing: 24) {
          detailToolbar

          VStack(alignment: .leading, spacing: 18) {
            Text("題目詳情")
              .font(.system(size: 38, weight: .black, design: .rounded))
              .foregroundStyle(.white)

            ProblemLatexCard(problem: currentProblem, showOptions: showOptions) {
              withAnimation(.snappy) {
                showOptions.toggle()
              }
            }
          }

          TagStrip(tags: currentProblem.tags)

          TutorPanel(
            problem: currentProblem,
            input: $tutorInput,
            mode: $tutorMode
          ) {
            sendTutorMessage()
          }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
  }

  private var detailToolbar: some View {
    HStack {
      Button("Back", systemImage: "chevron.left") {
        dismiss()
      }
      .labelStyle(.iconOnly)
      .font(.title2.weight(.bold))
      .foregroundStyle(.white)
      .frame(width: 56, height: 56)
      .background(.white.opacity(0.1), in: Circle())
      .accessibilityLabel("Close problem")

      Spacer()

      Picker("Tutor mode", selection: $tutorMode) {
        ForEach(TutorMode.allCases) { mode in
          Label(mode.rawValue, systemImage: mode == .guide ? "sparkles" : "text.bubble")
            .tag(mode)
        }
      }
      .pickerStyle(.segmented)
      .frame(maxWidth: 220)

      Spacer()

      Image(systemName: currentFolder.symbol)
        .font(.title2.weight(.black))
        .foregroundStyle(.white)
        .frame(width: 56, height: 56)
        .background(currentFolder.tint.color.opacity(0.28), in: Circle())
    }
  }

  private func sendTutorMessage() {
    let trimmed = tutorInput.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    withAnimation(.snappy) {
      store.sendTutorMessage(trimmed, mode: tutorMode, for: currentProblem)
      tutorInput = ""
    }
  }
}

struct ProblemLatexCard: View {
  var problem: StudyProblem
  var showOptions: Bool
  var toggleOptions: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text(problem.title)
        .font(.title2.weight(.black))
        .foregroundStyle(.white)

      LatexBlock(text: problem.problemText)
        .font(.body)

      Button {
        toggleOptions()
      } label: {
        HStack {
          Label(showOptions ? "Hide Options" : "顯示選項", systemImage: "list.bullet.rectangle")
          Spacer()
          Text("\(problem.options.count)")
            .font(.headline.weight(.black))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.12), in: Capsule())
          Image(systemName: showOptions ? "chevron.up" : "chevron.down")
        }
        .font(.headline.weight(.bold))
        .foregroundStyle(.white)
        .padding(.vertical, 8)
      }

      if showOptions {
        VStack(alignment: .leading, spacing: 10) {
          ForEach(problem.options, id: \.self) { option in
            LatexBlock(text: option)
              .padding(12)
              .frame(maxWidth: .infinity, alignment: .leading)
              .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
          }
        }
        .transition(.move(edge: .top).combined(with: .opacity))
      }
    }
    .padding(22)
    .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 30))
    .overlay(RoundedRectangle(cornerRadius: 30).stroke(.white.opacity(0.16)))
  }
}

struct TagStrip: View {
  var tags: [KnowledgeTag]

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Knowledge Tags")
        .font(.headline.weight(.black))
        .foregroundStyle(.white)

      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 10) {
          ForEach(tags) { tag in
            VStack(alignment: .leading, spacing: 8) {
              Text(tag.name)
                .font(.subheadline.weight(.black))
                .foregroundStyle(.white)

              ProgressView(value: tag.mastery)
                .tint(tag.mastery < 0.5 ? .orange : .cyan)
                .frame(width: 110)

              Text("\(Int(tag.mastery * 100))% mastery")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.58))
            }
            .padding(14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
          }
        }
      }
    }
  }
}

struct TutorPanel: View {
  var problem: StudyProblem
  @Binding var input: String
  @Binding var mode: TutorMode
  var send: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Text(mode == .guide ? "Guided Tutor" : "Detailed Explanation")
          .font(.title3.weight(.black))
          .foregroundStyle(.white)

        Spacer()

        Image(systemName: mode == .guide ? "sparkles" : "text.bubble")
          .foregroundStyle(.cyan)
      }

      LazyVStack(spacing: 12) {
        ForEach(problem.conversations) { message in
          TutorBubble(message: message)
        }
      }

      HStack(spacing: 10) {
        TextField("Ask a question…", text: $input, axis: .vertical)
          .textFieldStyle(.plain)
          .foregroundStyle(.white)
          .padding(14)
          .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
          .lineLimit(1...4)

        Button("Send", systemImage: "arrow.up") {
          send()
        }
        .labelStyle(.iconOnly)
        .font(.headline.weight(.black))
        .foregroundStyle(.white)
        .frame(width: 48, height: 48)
        .background(.cyan.gradient, in: Circle())
        .accessibilityLabel("Send tutor message")
      }
    }
    .padding(20)
    .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 28))
  }
}

struct TutorBubble: View {
  var message: TutorMessage

  var body: some View {
    HStack {
      if message.role == .learner { Spacer(minLength: 42) }

      LatexBlock(text: message.text)
        .padding(14)
        .background(message.role == .learner ? .cyan.opacity(0.28) : .white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.08)))

      if message.role == .tutor { Spacer(minLength: 42) }
    }
  }
}

struct LatexBlock: View {
  var text: String

  var body: some View {
    LaTeX(text)
      .parsingMode(.onlyEquations)
      .foregroundStyle(.white.opacity(0.92))
      .frame(maxWidth: .infinity, alignment: .leading)
      .textSelection(.enabled)
  }
}

struct DetailBackground: View {
  var folder: StudyFolder

  var body: some View {
    LinearGradient(
      colors: [
        folder.tint.color.opacity(0.48),
        Color(red: 0.11, green: 0.10, blue: 0.05),
        Color(red: 0.04, green: 0.05, blue: 0.04)
      ],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
    .ignoresSafeArea()
  }
}
