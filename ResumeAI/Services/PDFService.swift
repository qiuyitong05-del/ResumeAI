import UIKit
import WebKit

/// HTML → PDF 生成服务
/// A4 (595pt × 842pt)，标准页边距 2.54cm 由 HTML CSS 控制
@MainActor
final class PDFService: NSObject {
    static let shared = PDFService()

    /// A4 宽度 (pt)
    static let a4Width: CGFloat = 595
    /// A4 高度 (pt)
    static let a4Height: CGFloat = 842
    /// 单页内容可用高度（减去 10pt × 2 上下边距）
    static let contentHeight: CGFloat = a4Height - 20

    private var webViewRef: WKWebView?
    private var delegateRef: LoadDelegate?

    private override init() {}

    /// 从 resume 数据生成完整 PDF 文件 URL
    func generatePDF(from resume: ResumeData, language: String = "zh") async throws -> URL {
        let html = ResumeTemplate.html(for: resume, language: language)

        return try await withThrowingTaskGroup(of: URL.self) { group in
            group.addTask { @MainActor in
                try await self.renderAndExportPDF(html: html)
            }

            group.addTask {
                try await Task.sleep(nanoseconds: 30_000_000_000)
                throw PDFError.timeout
            }

            guard let result = try await group.next() else {
                throw PDFError.unknown
            }
            group.cancelAll()
            return result
        }
    }

    private func renderAndExportPDF(html: String) async throws -> URL {
        // WebView 宽度 = A4 宽度
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: Self.a4Width, height: Self.a4Height))
        let prefs = WKWebpagePreferences()
        prefs.allowsContentJavaScript = true
        webView.configuration.defaultWebpagePreferences = prefs
        webView.isOpaque = false
        webView.backgroundColor = .white
        webView.scrollView.isScrollEnabled = false
        self.webViewRef = webView

        // 加载 HTML
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            let loadDelegate = LoadDelegate(continuation: cont)
            self.delegateRef = loadDelegate
            webView.navigationDelegate = loadDelegate
            webView.loadHTMLString(html, baseURL: nil)
        }

        // 等渲染稳定
        try await Task.sleep(nanoseconds: 400_000_000)

        // JS 测量内容真实高度
        let bodyHeight: CGFloat = try await withCheckedThrowingContinuation { cont in
            webView.evaluateJavaScript("document.body.scrollHeight") { result, error in
                if let error = error {
                    cont.resume(throwing: error)
                } else if let height = result as? CGFloat, height > 0 {
                    cont.resume(returning: height)
                } else if let height = result as? Double, height > 0 {
                    cont.resume(returning: CGFloat(height))
                } else if let height = result as? Int, height > 0 {
                    cont.resume(returning: CGFloat(height))
                } else {
                    cont.resume(returning: Self.a4Height)
                }
            }
        }

        // PDF 高度：取内容高度和单页可用高度中的较小值（一页简历）
        let pdfHeight = min(bodyHeight, Self.contentHeight)

        // 调整 WebView 尺寸产生正确页面
        webView.frame = CGRect(x: 0, y: 0, width: Self.a4Width, height: bodyHeight)

        // 等重排
        try await Task.sleep(nanoseconds: 200_000_000)

        // 生成 PDF
        let pdfData: Data = try await withCheckedThrowingContinuation { cont in
            let config = WKPDFConfiguration()
            config.rect = CGRect(x: 0, y: 0, width: Self.a4Width, height: pdfHeight)

            webView.createPDF(configuration: config) { result in
                switch result {
                case .success(let data):
                    cont.resume(returning: data)
                case .failure(let error):
                    cont.resume(throwing: PDFError.renderFailed(error))
                }
            }
        }

        // 清理
        self.webViewRef = nil
        self.delegateRef = nil

        // 保存到临时文件
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Resume_\(Int(Date().timeIntervalSince1970)).pdf")
        try pdfData.write(to: url)
        return url
    }
}

// MARK: - 加载完成回调

private final class LoadDelegate: NSObject, WKNavigationDelegate {
    let continuation: CheckedContinuation<Void, Error>

    init(continuation: CheckedContinuation<Void, Error>) {
        self.continuation = continuation
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        continuation.resume()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        continuation.resume(throwing: PDFError.loadFailed(error))
    }
}

// MARK: - 错误类型

enum PDFError: LocalizedError {
    case timeout
    case unknown
    case loadFailed(Error)
    case renderFailed(Error)

    var errorDescription: String? {
        switch self {
        case .timeout:
            return "PDF 生成超时，请重试"
        case .unknown:
            return "PDF 生成失败，请重试"
        case .loadFailed(let err):
            return "PDF 加载失败: \(err.localizedDescription)"
        case .renderFailed(let err):
            return "PDF 渲染失败: \(err.localizedDescription)"
        }
    }
}
