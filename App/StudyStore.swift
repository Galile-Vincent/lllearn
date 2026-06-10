import Foundation
import Observation
import PhotosUI
import SwiftUI
import UIKit

@Observable
@MainActor
final class StudyStore {
  var folders: [StudyFolder]
  var problems: [StudyProblem] = StudyStore.samples
  var selectedFolderID: String = StudyFolder.all.id
  var selectedProblem: StudyProblem?
  var examNotes: [ExamNote] = []
  var screenTimeApps: [String] = ["Messages", "Short Videos"]
  var pendingReview: ScreenTimeReview?
  var isImporting = false

  private var extractionService = ProblemExtractionService()
  private var taggingService = TaggingService()
  private var tutorService = TutorService()

  init() {
    if let data = UserDefaults.standard.data(forKey: "studyFolders"),
       let decoded = try? JSONDecoder().decode([StudyFolder].self, from: data),
       !decoded.isEmpty {
      folders = decoded
    } else {
      folders = StudyFolder.defaults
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
    return folders.first { $0.id == id } ?? StudyFolder.defaults.first { $0.id == id } ?? .all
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
    saveFolders()
  }

  func updateFolder(_ folder: StudyFolder, name: String, symbol: String, tint: FolderTint) {
    guard let index = folders.firstIndex(where: { $0.id == folder.id }) else { return }
    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
    folders[index].name = trimmed.isEmpty ? folder.name : trimmed
    folders[index].symbol = symbol
    folders[index].tint = tint
    saveFolders()
  }

  private func saveFolders() {
    if let data = try? JSONEncoder().encode(folders) {
      UserDefaults.standard.set(data, forKey: "studyFolders")
    }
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

  static var samples: [StudyProblem] {
    let geoTags = [
      KnowledgeTag(name: "地形雨", mastery: 0.42, related: ["盛行風", "水氣來源"]),
      KnowledgeTag(name: "盛行風", mastery: 0.35, related: ["地形雨", "非洲氣候"]),
      KnowledgeTag(name: "水氣來源", mastery: 0.5, related: ["盛行風"])
    ]

    return [
      StudyProblem(
        title: "Geography Question about Moroccan Skiing",
        problemText: "在摩洛哥的亞特拉斯山脈滑雪是一種獨特的「非洲滑雪」體驗。主要滑雪場位於馬拉喀什附近的 Oukaimeden，海拔高達 $2,600-3,200$ 公尺。請問亞特拉斯山的降雪最可能是下列哪一個方向的風帶來的水氣？",
        options: ["A. 來自大西洋的西風", "B. 來自撒哈拉沙漠的東風", "C. 來自地中海的東北風", "D. 來自印度洋的季風"],
        folderID: "geography",
        tags: geoTags,
        createdAt: .now.addingTimeInterval(-86400),
        sourceImageName: nil,
        conversations: [
          TutorMessage(role: .tutor, text: "先看題目裡的水氣來源，不急著選答案。\n\n哪個選項最像是從海洋帶來濕空氣？")
        ]
      ),
      StudyProblem(
        title: "下列表格中的數據，哪一組最可能表示硫酸水溶液？",
        problemText: "下列表格中的數據，哪一組最可能表示 $1.5\\,M$ 的硫酸水溶液？請根據濃度、導電度與酸鹼性判斷。",
        options: ["A. pH 接近 $7$", "B. pH 小於 $2$", "C. 不導電", "D. 呈鹼性"],
        folderID: "chemistry",
        tags: [
          KnowledgeTag(name: "強酸", mastery: 0.46, related: ["電解質"]),
          KnowledgeTag(name: "莫耳濃度", mastery: 0.51, related: ["強酸"])
        ],
        createdAt: .now.addingTimeInterval(-172800),
        sourceImageName: nil,
        conversations: []
      ),
      StudyProblem(
        title: "下列敘述何者錯誤？",
        problemText: "閱讀短文後，判斷下列敘述何者與作者觀點不一致。",
        options: ["A. 作者支持保留原文脈絡", "B. 作者認為例子可協助理解", "C. 作者完全否定比較閱讀", "D. 作者提醒讀者注意語氣"],
        folderID: "english",
        tags: [
          KnowledgeTag(name: "作者觀點", mastery: 0.57, related: ["反向題"]),
          KnowledgeTag(name: "反向題", mastery: 0.33, related: ["作者觀點"])
        ],
        createdAt: .now.addingTimeInterval(-259200),
        sourceImageName: nil,
        conversations: []
      )
    ]
  }
}
