import Foundation
import SwiftUI

struct StudyFolder: Identifiable, Hashable, Codable {
  var id: String
  var name: String
  var symbol: String
  var tint: FolderTint

  static var all: StudyFolder {
    StudyFolder(id: "all", name: "All Problems", symbol: "tray.full", tint: .cyan)
  }

  static var defaults: [StudyFolder] {
    [
      StudyFolder(id: "english", name: "English", symbol: "book.closed", tint: .teal),
      StudyFolder(id: "math", name: "數學", symbol: "function", tint: .orange),
      StudyFolder(id: "geography", name: "Geography", symbol: "globe.asia.australia", tint: .green),
      StudyFolder(id: "chemistry", name: "Chemistry", symbol: "testtube.2", tint: .purple)
    ]
  }
}

enum FolderTint: String, CaseIterable, Identifiable, Codable {
  case blue
  case green
  case cyan
  case red
  case orange
  case purple
  case pink
  case teal
  case indigo
  case yellow

  var id: String { rawValue }

  var color: Color {
    switch self {
    case .blue: .blue
    case .green: .green
    case .cyan: .cyan
    case .red: .red
    case .orange: .orange
    case .purple: .purple
    case .pink: .pink
    case .teal: .teal
    case .indigo: .indigo
    case .yellow: .yellow
    }
  }
}

enum TutorMode: String, CaseIterable, Identifiable {
  case guide = "Guide"
  case explain = "詳解"

  var id: String { rawValue }
}

struct StudyProblem: Identifiable, Hashable {
  var id = UUID()
  var title: String
  var problemText: String
  var options: [String]
  var folderID: String
  var tags: [KnowledgeTag]
  var createdAt: Date
  var sourceImageName: String?
  var conversations: [TutorMessage]

  var latexBody: String {
    var lines = [problemText]
    if !options.isEmpty {
      lines.append("")
      lines.append("**選項：**")
      for option in options {
        lines.append(option)
      }
    }
    return lines.joined(separator: "\n")
  }
}

struct KnowledgeTag: Identifiable, Hashable {
  var id = UUID()
  var name: String
  var mastery: Double
  var related: [String]
}

struct TutorMessage: Identifiable, Hashable {
  var id = UUID()
  var role: TutorRole
  var text: String
  var createdAt = Date()
}

enum TutorRole: String, Hashable {
  case learner
  case tutor
}

struct ExamNote: Identifiable, Hashable {
  var id = UUID()
  var folder: StudyFolder
  var title: String
  var markdown: String
  var generatedAt: Date
}

struct ScreenTimeReview: Identifiable, Hashable {
  var id = UUID()
  var appName: String
  var problem: StudyProblem
  var isPassed = false
}
