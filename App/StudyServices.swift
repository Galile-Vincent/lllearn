import Foundation
import PhotosUI
import SwiftUI
import UIKit
import Vision

struct ExtractedProblemDraft {
  var title: String
  var problemText: String
  var options: [String]
  var folder: SubjectFolder
}

struct ProblemExtractionService {
  func extract(from image: UIImage?) async -> ExtractedProblemDraft {
    let recognized = await recognizeText(in: image)
    let text = recognized.isEmpty ? sampleProblem : recognized
    let lines = text
      .components(separatedBy: .newlines)
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }

    let options = lines.filter { line in
      line.range(of: #"^[A-Dabcd][\).、]"#, options: .regularExpression) != nil
    }
    let problemLines = lines.filter { line in !options.contains(line) }
    let problemText = problemLines.isEmpty ? sampleProblem : problemLines.joined(separator: "\n")

    return ExtractedProblemDraft(
      title: title(from: problemText),
      problemText: normalizeMath(problemText),
      options: options.map(normalizeMath),
      folder: inferFolder(from: problemText)
    )
  }

  private func recognizeText(in image: UIImage?) async -> String {
    guard let cgImage = image?.cgImage else { return "" }

    return await withCheckedContinuation { continuation in
      let request = VNRecognizeTextRequest { request, _ in
        let observations = request.results as? [VNRecognizedTextObservation] ?? []
        let text = observations
          .compactMap { $0.topCandidates(1).first?.string }
          .joined(separator: "\n")
        continuation.resume(returning: text)
      }
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = true

      let handler = VNImageRequestHandler(cgImage: cgImage)
      do {
        try handler.perform([request])
      } catch {
        continuation.resume(returning: "")
      }
    }
  }

  private func title(from text: String) -> String {
    let firstLine = text.components(separatedBy: .newlines).first ?? "New Problem"
    return String(firstLine.prefix(58))
  }

  private func inferFolder(from text: String) -> SubjectFolder {
    let lower = text.lowercased()
    if lower.contains("function") || lower.contains("solve") || text.contains("方程") { return .math }
    if lower.contains("molecule") || lower.contains("acid") || text.contains("溶液") { return .chemistry }
    if lower.contains("morocco") || lower.contains("wind") || text.contains("地形") { return .geography }
    return .english
  }

  private func normalizeMath(_ input: String) -> String {
    input
      .replacingOccurrences(of: "√", with: "$\\sqrt{}$")
      .replacingOccurrences(of: " ≤ ", with: " $\\\\le$ ")
      .replacingOccurrences(of: " ≥ ", with: " $\\\\ge$ ")
  }

  private var sampleProblem: String {
    """
    在摩洛哥的亞特拉斯山脈滑雪是一種獨特的「非洲滑雪」體驗。主要滑雪場位於馬拉喀什附近的 Oukaimeden，海拔高達 2,600-3,200 公尺。請問亞特拉斯山的降雪最可能是下列哪一個方向的風帶來的水氣？
    A. 來自大西洋的西風
    B. 來自撒哈拉沙漠的東風
    C. 來自地中海的東北風
    D. 來自印度洋的季風
    """
  }
}

struct TaggingService {
  func tags(for draft: ExtractedProblemDraft) -> [KnowledgeTag] {
    let text = draft.problemText.lowercased()
    if text.contains("morocco") || text.contains("亞特拉斯") {
      return [
        KnowledgeTag(name: "地形雨", mastery: 0.42, related: ["盛行風", "水氣來源"]),
        KnowledgeTag(name: "盛行風", mastery: 0.35, related: ["地形雨", "非洲氣候"]),
        KnowledgeTag(name: "非洲氣候", mastery: 0.58, related: ["水氣來源"])
      ]
    }
    if text.contains("function") || text.contains("方程") {
      return [
        KnowledgeTag(name: "函數圖形", mastery: 0.54, related: ["代數轉換"]),
        KnowledgeTag(name: "代數轉換", mastery: 0.38, related: ["函數圖形"])
      ]
    }
    return [
      KnowledgeTag(name: "閱讀理解", mastery: 0.62, related: ["關鍵字判讀"]),
      KnowledgeTag(name: "關鍵字判讀", mastery: 0.48, related: ["閱讀理解"])
    ]
  }
}

struct TutorService {
  func reply(to text: String, mode: TutorMode, problem: StudyProblem) -> String {
    if mode == .explain || text.contains("詳解") || text.lowercased().contains("answer") {
      return explanation(for: problem)
    }

    if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      return "先不用急著選答案。這題的核心是判斷「水氣從哪裡來」。請先圈出題目裡跟位置、山脈、風向有關的線索。\n\n你覺得最重要的一個地理線索是哪一句？"
    }

    return "你已經抓到一部分方向了。下一步先比較兩個來源：沙漠風通常乾燥，而海洋風比較可能帶來水氣。題目提到摩洛哥和亞特拉斯山，地形會讓迎風坡降雨或降雪。\n\n如果只看「水氣來源」，哪個選項最像是從海洋吹來？"
  }

  private func explanation(for problem: StudyProblem) -> String {
    """
    **重點：** 這題要先判斷降雪需要水氣，再判斷哪個風向能把水氣帶到亞特拉斯山。

    1. **找水氣來源：** 降雪不是只靠低溫，還需要空氣含有足夠水氣。

    2. **比較選項：** 撒哈拉沙漠來的風通常乾燥；大西洋來的西風比較可能帶來濕潤空氣。

    3. **套用地形：** 濕空氣遇到山脈被迫抬升，冷卻後形成降水或降雪，這就是地形雨的概念。

    **答案：** 最合理的是來自大西洋的西風。

    **再試一次：** 如果山脈另一側是乾燥背風坡，降水量會增加還是減少？
    """
  }

  static var guidePromptTemplate: String {
    """
    You are Le Learn's conversation tutor. Do not rush to the answer. Diagnose the learner state, make one cognitive move, and end with exactly one focused question. Return only LaTeXSwiftUI-compatible Markdown. Match the learner's language, use Traditional Chinese Taiwan when appropriate, and put every math expression inside $...$ or $$...$$.
    """
  }
}

@MainActor
struct PDFExportService {
  func export(note: ExamNote) -> URL? {
    let renderer = ImageRenderer(content: ExamNotePDFView(note: note))
    let url = FileManager.default.temporaryDirectory
      .appending(path: "\(note.title.replacingOccurrences(of: " ", with: "-")).pdf")

    renderer.render { size, context in
      var mediaBox = CGRect(origin: .zero, size: size)
      guard let consumer = CGDataConsumer(url: url as CFURL),
            let pdf = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
        return
      }
      pdf.beginPDFPage(nil)
      context(pdf)
      pdf.endPDFPage()
      pdf.closePDF()
    }
    return url
  }
}
