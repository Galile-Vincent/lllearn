import SwiftUI

struct KnowledgeMapView: View {
  @Environment(\.colorScheme) private var colorScheme
  @Bindable var store: StudyStore

  private var tags: [KnowledgeTag] {
    Array(Dictionary(grouping: store.problems.flatMap(\.tags), by: \.name).compactMap { _, values in
      guard let first = values.first else { return nil }
      let mastery = values.map(\.mastery).reduce(0, +) / Double(values.count)
      return KnowledgeTag(name: first.name, mastery: mastery, related: first.related)
    })
    .sorted { $0.mastery < $1.mastery }
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        HeaderView(title: "Knowledge Map", subtitle: "Connected tags from your problem history")

        ZStack {
          ForEach(Array(tags.enumerated()), id: \.element.id) { index, tag in
            MapNode(tag: tag, index: index, count: max(tags.count, 1))
          }
        }
        .frame(height: 420)
        .frame(maxWidth: .infinity)
        .premiumGlass(cornerRadius: 30, tint: StudyPalette.glassTint(colorScheme))
        .overlay(RoundedRectangle(cornerRadius: 30).stroke(StudyPalette.hairline(colorScheme)))

        VStack(alignment: .leading, spacing: 12) {
          Text("Review Priority")
            .font(.system(.title3, design: .rounded).weight(.heavy))
            .foregroundStyle(StudyPalette.primaryText(colorScheme))

          ForEach(tags.prefix(5)) { tag in
            HStack {
              VStack(alignment: .leading, spacing: 4) {
                Text(tag.name)
                  .font(.system(.headline, design: .rounded).weight(.heavy))
                  .foregroundStyle(StudyPalette.primaryText(colorScheme))

                Text(tag.related.isEmpty ? "No linked tags yet" : tag.related.joined(separator: " · "))
                  .font(.system(.caption, design: .rounded).weight(.semibold))
                  .foregroundStyle(StudyPalette.secondaryText(colorScheme))
              }

              Spacer()

              Text("\(Int(tag.mastery * 100))%")
                .font(.system(.headline, design: .rounded).weight(.heavy))
                .foregroundStyle(tag.mastery < 0.5 ? .orange : StudyPalette.accent(colorScheme))
            }
            .padding(16)
            .premiumGlass(cornerRadius: 20, tint: StudyPalette.glassTint(colorScheme))
          }
        }
      }
      .padding(24)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .background(StudyBackground())
  }
}

struct MapNode: View {
  @Environment(\.colorScheme) private var colorScheme
  var tag: KnowledgeTag
  var index: Int
  var count: Int

  private var angle: Double {
    Double(index) / Double(count) * .pi * 2
  }

  private var radius: CGFloat {
    tag.mastery < 0.5 ? 122 : 98
  }

  private var nodeColor: Color {
    tag.mastery < 0.5 ? .orange : StudyPalette.accent(colorScheme)
  }

  var body: some View {
    VStack(spacing: 8) {
      Text(tag.name)
        .font(.system(.headline, design: .rounded).weight(.heavy))
        .foregroundStyle(StudyPalette.buttonText(colorScheme))
        .minimumScaleFactor(0.7)
        .lineLimit(1)

      Text("\(Int(tag.mastery * 100))%")
        .font(.system(.caption, design: .rounded).weight(.heavy))
        .foregroundStyle(StudyPalette.buttonText(colorScheme).opacity(0.72))
    }
    .padding(14)
    .frame(width: tag.mastery < 0.5 ? 128 : 112, height: tag.mastery < 0.5 ? 128 : 112)
    .background(nodeColor.gradient, in: Circle())
    .overlay(Circle().stroke(.white.opacity(colorScheme == .dark ? 0.28 : 0.36)))
    .shadow(color: nodeColor.opacity(0.28), radius: 22, y: 10)
    .offset(x: cos(angle) * radius, y: sin(angle) * radius)
    .animation(.smooth, value: tag.mastery)
    .accessibilityElement(children: .combine)
  }
}
