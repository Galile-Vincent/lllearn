import Foundation
import Observation
import PhotosUI
import SwiftUI
import UIKit

@Observable
@MainActor
final class StudyStore {
  var folders: [StudyFolder]
  var problems: [StudyProblem]
  var selectedFolderID: String = StudyFolder.all.id
  var selectedProblem: StudyProblem?
  var examNotes: [ExamNote]
  var screenTimeApps: [String] = ["Messages", "Short Videos"]
  var pendingReview: ScreenTimeReview?
  var isImporting = false

  @ObservationIgnored private let cloudStore = NSUbiquitousKeyValueStore.default
  @ObservationIgnored private var cloudObserver: NSObjectProtocol?
  private var extractionService = ProblemExtractionService()
  private var taggingService = TaggingService()
  private var tutorService = TutorService()

  init() {
    folders = []
    problems = []
    examNotes = []
    loadCloudSnapshot()
    cloudStore.synchronize()
    cloudObserver = NotificationCenter.default.addObserver(
      forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
      object: cloudStore,
      queue: .main
    ) { [weak self] _ in
      Task { @MainActor in
        self?.loadCloudSnapshot()
      }
    }
  }

  var filteredProblems: [StudyProblem] {
    if selectedFolderID == StudyFolder.all.id { return problems }
    return problems.filter { $0.folderID == selectedFolderID }
  }

  var visibleFolders: [StudyFolder] {
    [StudyFolder.all] + folders
  }

  var selectedFolder: StudyFolder {
    folder(for: selectedFolderID)
  }

  func folder(for id: String) -> StudyFolder {
    if id == StudyFolder.all.id { return .all }
    return folders.first { $0.id == id } ?? inferredFolder(for: id)
  }

  func count(for folder: StudyFolder) -> Int {
    if folder.id == StudyFolder.all.id { return problems.count }
    return problems.filter { $0.folderID == folder.id }.count
  }

  func addFolder(name: String, symbol: String, tint: FolderTint) {
    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
    let folder = StudyFolder(
      id: "folder-\(UUID().uuidString)",
      name: trimmed.isEmpty ? "New Folder" : trimmed,
      symbol: symbol,
      tint: tint
    )
    folders.append(folder)
    selectedFolderID = folder.id
    saveCloudSnapshot()
  }

  func updateFolder(_ folder: StudyFolder, name: String, symbol: String, tint: FolderTint) {
    guard let index = folders.firstIndex(where: { $0.id == folder.id }) else { return }
    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
    folders[index].name = trimmed.isEmpty ? folder.name : trimmed
    folders[index].symbol = symbol
    folders[index].tint = tint
    saveCloudSnapshot()
  }

  func importProblem(from item: PhotosPickerItem?) async {
    isImporting = true
    defer { isImporting = false }

    var image: UIImage?
    if let data = try? await item?.loadTransferable(type: Data.self) {
      image = UIImage(data: data)
    }

    let draft = await extractionService.extract(from: image)
    let tags = taggingService.tags(for: draft)
    ensureFolderExists(for: draft.folderID)
    let problem = StudyProblem(
      title: draft.title,
      problemText: draft.problemText,
      options: draft.options,
      folderID: draft.folderID,
      tags: tags,
      createdAt: Date(),
      sourceImageName: nil,
      conversations: [
        TutorMessage(
          role: .tutor,
          text: "我已經把題目整理成可閱讀的格式了。先不要急著看答案，我們可以從題目線索開始推理。\n\n你想先判斷哪個關鍵字？"
        )
      ]
    )

    problems.insert(problem, at: 0)
    selectedFolderID = problem.folderID
    selectedProblem = problem
    saveCloudSnapshot()
  }

  func addFolder(named name: String) {
    addFolder(name: name, symbol: "folder", tint: .cyan)
  }

  func sendTutorMessage(_ text: String, mode: TutorMode, for problem: StudyProblem) {
    guard let index = problems.firstIndex(where: { $0.id == problem.id }) else { return }
    let learner = TutorMessage(role: .learner, text: text)
    problems[index].conversations.append(learner)

    let reply = tutorService.reply(to: text, mode: mode, problem: problems[index])
    problems[index].conversations.append(TutorMessage(role: .tutor, text: reply))
    selectedProblem = problems[index]
    saveCloudSnapshot()
  }

  func generateExamNote(for folder: StudyFolder) -> ExamNote {
    let folderProblems = folder.id == StudyFolder.all.id ? problems : problems.filter { $0.folderID == folder.id }
    let weakTags = folderProblems
      .flatMap(\.tags)
      .sorted { $0.mastery < $1.mastery }
      .prefix(4)
      .map(\.name)

    let askedQuestions = folderProblems
      .flatMap(\.conversations)
      .filter { $0.role == .learner }
      .map(\.text)
      .prefix(3)

    let markdown = """
    **考前重點：** 這份筆記根據 \(folder.name) 題目與提問紀錄整理，優先補強低掌握度概念。

    **需要補強：** \(weakTags.isEmpty ? "尚未累積足夠標籤" : weakTags.joined(separator: "、"))

    1. **先建立判斷規則：** 遇到題目時先找條件，再找限制，最後才選答案。

    2. **整理錯因：** 如果一直卡住，通常不是計算問題，而是沒有把關鍵線索轉成概念。

    3. **提問紀錄：** \(askedQuestions.isEmpty ? "目前還沒有學生提問。" : askedQuestions.joined(separator: " / "))

    **練習：** 選一題舊題，只用一句話說明「這題真正考的是什麼」。
    """

    let note = ExamNote(
      folder: folder,
      title: "\(folder.name) Exam Note",
      markdown: markdown,
      generatedAt: Date()
    )
    examNotes.insert(note, at: 0)
    saveCloudSnapshot()
    return note
  }

  func startScreenTimeReview() {
    guard let problem = problems.first else { return }
    pendingReview = ScreenTimeReview(appName: screenTimeApps.first ?? "Selected App", problem: problem)
  }

  func passReview() {
    pendingReview?.isPassed = true
    pendingReview = nil
  }

  private func loadCloudSnapshot() {
    guard let data = cloudStore.data(forKey: CloudSnapshot.key),
          let snapshot = try? JSONDecoder().decode(CloudSnapshot.self, from: data) else {
      return
    }

    folders = snapshot.folders
    problems = snapshot.problems
    examNotes = snapshot.examNotes
  }

  private func saveCloudSnapshot() {
    let snapshot = CloudSnapshot(
      folders: folders,
      problems: problems,
      examNotes: examNotes
    )
    guard let data = try? JSONEncoder().encode(snapshot) else { return }
    cloudStore.set(data, forKey: CloudSnapshot.key)
    cloudStore.synchronize()
  }

  private func ensureFolderExists(for id: String) {
    guard id != StudyFolder.all.id, folders.contains(where: { $0.id == id }) == false else { return }
    folders.append(inferredFolder(for: id))
  }

  private func inferredFolder(for id: String) -> StudyFolder {
    switch id {
    case "math":
      StudyFolder(id: id, name: "數學", symbol: "function", tint: .orange)
    case "chemistry":
      StudyFolder(id: id, name: "Chemistry", symbol: "testtube.2", tint: .purple)
    case "geography":
      StudyFolder(id: id, name: "Geography", symbol: "globe.asia.australia", tint: .green)
    case "english":
      StudyFolder(id: id, name: "English", symbol: "book.closed", tint: .teal)
    default:
      StudyFolder(id: id, name: "Imported", symbol: "folder", tint: .cyan)
    }
  }
}

private struct CloudSnapshot: Codable {
  static var key: String { "studyCloudSnapshot.v1" }

  var folders: [StudyFolder]
  var problems: [StudyProblem]
  var examNotes: [ExamNote]
}
