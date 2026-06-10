import SwiftUI

struct ScreenTimeView: View {
  @Bindable var store: StudyStore
  @AppStorage("screenTimeReviewEnabled") private var reviewEnabled = true
  @State private var newAppName = ""

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        HeaderView(title: "Focus Gate", subtitle: "Review one problem before selected apps")

        VStack(alignment: .leading, spacing: 18) {
          Toggle(isOn: $reviewEnabled) {
            Label("Require review before opening selected apps", systemImage: "lock.shield")
              .font(.headline.weight(.black))
              .foregroundStyle(.white)
          }
          .toggleStyle(.switch)
          .tint(.cyan)

          HStack(spacing: 10) {
            TextField("App name", text: $newAppName)
              .textFieldStyle(.plain)
              .foregroundStyle(.white)
              .padding(14)
              .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))

            Button("Add", systemImage: "plus") {
              addApp()
            }
            .labelStyle(.iconOnly)
            .font(.headline.weight(.black))
            .foregroundStyle(.white)
            .frame(width: 48, height: 48)
            .background(.cyan.gradient, in: Circle())
            .accessibilityLabel("Add app")
          }
        }
        .padding(18)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 28))

        VStack(alignment: .leading, spacing: 12) {
          Text("Selected Apps")
            .font(.title3.weight(.black))
            .foregroundStyle(.white)

          ForEach(store.screenTimeApps, id: \.self) { app in
            HStack {
              Image(systemName: "app.badge")
                .foregroundStyle(.cyan)
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.08), in: Circle())

              Text(app)
                .font(.headline.weight(.black))
                .foregroundStyle(.white)

              Spacer()

              Image(systemName: reviewEnabled ? "checkmark.shield" : "shield.slash")
                .foregroundStyle(reviewEnabled ? .cyan : .white.opacity(0.42))
            }
            .padding(14)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20))
          }
        }

        Button {
          store.startScreenTimeReview()
        } label: {
          Label("Preview Review Gate", systemImage: "play.fill")
            .font(.headline.weight(.black))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.orange.gradient, in: RoundedRectangle(cornerRadius: 20))
        }

        Text("Device app shielding requires Screen Time authorization and Apple entitlement approval for production. This build includes the review interaction and setup surface so the learning flow can be tested now.")
          .font(.footnote.weight(.semibold))
          .foregroundStyle(.white.opacity(0.56))
      }
      .padding(24)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .background(StudyBackground())
  }

  private func addApp() {
    let trimmed = newAppName.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    withAnimation(.snappy) {
      store.screenTimeApps.append(trimmed)
      newAppName = ""
    }
  }
}

struct ReviewGateView: View {
  @Bindable var store: StudyStore
  var review: ScreenTimeReview

  @State private var selectedOption: String?
  @State private var showHint = false

  var body: some View {
    ZStack {
      DetailBackground(folder: store.folder(for: review.problem.folderID))

      VStack(alignment: .leading, spacing: 24) {
        HStack {
          VStack(alignment: .leading, spacing: 6) {
            Text("Review Before \(review.appName)")
              .font(.title.weight(.black))
              .foregroundStyle(.white)

            Text("Solve one quick recall step to continue.")
              .font(.subheadline.weight(.semibold))
              .foregroundStyle(.white.opacity(0.62))
          }

          Spacer()
        }

        ProblemLatexCard(problem: review.problem, showOptions: true) {}

        if showHint {
          LatexBlock(text: "提示：先找題目問的是「水氣來源」還是「溫度」。只判斷這一步就好。")
            .padding(14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
            .transition(.opacity)
        }

        VStack(spacing: 12) {
          Button {
            withAnimation(.snappy) {
              showHint = true
            }
          } label: {
            Label("Need a Hint", systemImage: "lightbulb")
              .frame(maxWidth: .infinity)
              .padding(.vertical, 14)
              .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))
          }

          Button {
            store.passReview()
          } label: {
            Label("I Reviewed It", systemImage: "checkmark")
              .font(.headline.weight(.black))
              .frame(maxWidth: .infinity)
              .padding(.vertical, 16)
              .background(.cyan.gradient, in: RoundedRectangle(cornerRadius: 20))
          }
        }
        .foregroundStyle(.white)

        Spacer()
      }
      .padding(24)
    }
  }
}
