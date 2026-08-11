import SwiftUI
import Combine

@MainActor
final class ResumeViewModel: ObservableObject {
    @Published var rawInput: String = ""
    @Published var resume: ResumeData = .empty
    @Published var editedResume: ResumeData = .empty
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var pdfURL: URL?
    @Published var isGeneratingPDF = false
    @Published var language: String = "zh"
    @Published var showSettings = false

    /// 是否有 AI 返回的结果
    var hasResult: Bool { !resume.isEmpty }

    /// 调用 AI 优化简历
    func optimize() async {
        guard !rawInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "请先输入你的简历信息"
            return
        }

        guard AIService.shared.isConfigured else {
            errorMessage = "请先设置 API Key（点击右上角齿轮）"
            showSettings = true
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let jsonString = try await AIService.shared.optimizeResume(
                rawInput: rawInput,
                language: language
            )

            // 打印原始响应以便调试（仅 Debug 模式下可见）
            #if DEBUG
            print("🤖 AI 原始响应 (前500字): \(String(jsonString.prefix(500)))")
            #endif

            guard let jsonData = jsonString.data(using: .utf8) else {
                errorMessage = "响应编码失败，请重试"
                isLoading = false
                return
            }

            do {
                guard let dict = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
                    errorMessage = "AI 返回的不是 JSON 格式，请重试"
                    isLoading = false
                    return
                }
                resume = ResumeData.from(dict: dict)
                editedResume = resume
            } catch let parseError {
                errorMessage = "JSON 解析失败: \(parseError.localizedDescription)\n请重试或简化输入"
                #if DEBUG
                print("❌ JSON 解析失败，原始内容: \(jsonString)")
                #endif
                isLoading = false
                return
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    /// 生成 PDF
    func generatePDF() async {
        isGeneratingPDF = true
        do {
            pdfURL = try await PDFService.shared.generatePDF(
                from: editedResume,
                language: language
            )
        } catch {
            errorMessage = "PDF 生成失败: \(error.localizedDescription)"
        }
        isGeneratingPDF = false
    }

    /// 重置所有状态
    func reset() {
        rawInput = ""
        resume = .empty
        editedResume = .empty
        errorMessage = nil
        pdfURL = nil
    }
}
