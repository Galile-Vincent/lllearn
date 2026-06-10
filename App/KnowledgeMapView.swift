import SwiftUI

struct KnowledgeMapView: View {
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
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 30))
        .overlay(RoundedRectangle(cornerRadius: 30).stroke(.white.opacity(0.1)))

        VStack(alignment: .leading, spacing: 12) {
          Text("Review Priority")
            .font(.title3.weight(.black))
            .foregroundStyle(.white)

          ForEach(tags.prefix(5)) { tag in
            HStack {
              VStack(alignment: .leading, spacing: 4) {
                Text(tag.name)
                  .font(.headline.weight(.black))
                  .foregroundStyle(.white)

                Text(tag.related.isEmpty ? "No linked tags yet" : tag.related.joined(separator: " · "))
                  .font(.caption.weight(.semibold))
                  .foregroundStyle(.white.opacity(0.58))
              }

              Spacer()

              Text("\(Int(tag.mastery * 100))%")
                .font(.headline.weight(.black))
                .foregroundStyle(tag.mastery < 0.5 ? .orange : .cyan)
            }
            .padding(16)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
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
  var tag: KnowledgeTag
  var index: Int
  var count: Int

  private var angle: Double {
    Double(index) / Double(count) * .pi * 2
  }

  private var radius: CGFloat {
    tag.mastery < 0.5 ? 122 : 98
  }

  var body: some View {
    VStack(spacing: 8) {
      Text(tag.name)
        .font(.headline.weight(.black))
        .foregroundStyle(.white)
        .minimumScaleFactor(0.7)
        .lineLimit(1)

      Text("\(Int(tag.mastery * 100))%")
        .font(.caption.weight(.black))
        .foregroundStyle(.white.opacity(0.72))
    }
    .padding(14)
    .frame(width: tag.mastery < 0.5 ? 128 : 112, height: tag.mastery < 0.5 ? 128 : 112)
    .background((tag.mastery < 0.5 ? Color.orange : Color.cyan).gradient, in: Circle())
    .overlay(Circle().stroke(.white.opacity(0.28)))
    .shadow(color: (tag.mastery < 0.5 ? Color.orange : Color.cyan).opacity(0.28), radius: 22, y: 10)
    .offset(x: cos(angle) * radius, y: sin(angle) * radius)
    .animation(.smooth, value: tag.mastery)
    .accessibilityElement(children: .combine)
  }
}
