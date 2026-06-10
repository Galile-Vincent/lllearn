import Foundation
import SwiftUI

enum SubjectFolder: String, CaseIterable, Identifiable {
  case all = "All Problems"
  case english = "English"
  case math = "數學"
  case geography = "Geography"
  case chemistry = "Chemistry"

  var id: String { rawValue }

  var symbol: String {
    switch self {
    case .all: "tray.full"
    case .english: "book.closed"
    case .math: "function"
    case .geography: "globe.asia.australia"
    case .chemistry: "testtube.2"
    }
  }

  var tint: Color {
    switch self {
    case .all: .cyan
    case .english: .teal
    case .math: .orange
    case .geography: .green
    case .chemistry: .purple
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
  var folder: SubjectFolder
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
  var folder: SubjectFolder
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
