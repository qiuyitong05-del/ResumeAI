import Foundation

/// 简历 HTML 模板 — Word标准中文简历格式
/// A4 (595pt × 842pt)，页边距 2.54cm，微软雅黑
struct ResumeTemplate {

    static func html(for resume: ResumeData, language: String = "zh") -> String {
        let isZH = language == "zh"

        var html = ""
        html += "<!DOCTYPE html><html lang=\"\(isZH ? "zh" : "en")\"><head><meta charset=\"UTF-8\">"
        html += css()
        html += "</head><body>"
        html += headerHTML(resume, isZH: isZH)
        html += educationHTML(resume.education, isZH: isZH)
        html += experienceHTML(resume.experience, isZH: isZH)
        html += skillsHTML(resume.skills, isZH: isZH)
        if !resume.summary.isEmpty {
            html += selfEvalHTML(resume.summary, isZH: isZH)
        }
        html += "</body></html>"
        return html
    }

    // MARK: - CSS — Word标准简历排版

    private static func css() -> String {
        """
        <style>
        *{margin:0;padding:0;box-sizing:border-box}
        body{
          font-family:'Microsoft YaHei','PingFang SC','Noto Sans SC','Heiti SC',sans-serif;
          font-size:11pt;
          line-height:1.15;
          color:#000;
          width:575pt;
          padding:0;
          margin:10pt 10pt;
          text-align:left;
        }
        /* ── 个人信息区（居中） ── */
        .header{text-align:center;margin-bottom:14pt}
        .header .name{font-size:16pt;font-weight:700;letter-spacing:2pt;margin-bottom:6pt}
        .header .info-line{font-size:10.5pt;color:#333;margin-bottom:2pt}
        .header .info-line span{margin:0 6pt}
        /* ── 区块标题 ── */
        .section-title{
          font-size:12pt;font-weight:700;
          border-bottom:1.5pt solid #000;
          padding-bottom:2pt;margin:12pt 0 5pt 0;
          letter-spacing:1pt;
        }
        /* ── 教育背景 ── */
        .edu-row{display:flex;justify-content:space-between;align-items:baseline;margin-bottom:2pt}
        .edu-left{font-size:11pt;font-weight:500}
        .edu-right{font-size:10.5pt;color:#555;white-space:nowrap}
        .edu-detail{font-size:10.5pt;color:#333;margin-left:0;padding-left:0}
        .edu-detail li{list-style:none;margin-bottom:1pt}
        .edu-detail li::before{content:"• ";color:#000}
        /* ── 实习/项目经历 ── */
        .exp-item{margin-bottom:8pt}
        .exp-header{display:flex;justify-content:space-between;align-items:baseline;margin-bottom:2pt}
        .exp-left{font-size:11pt;font-weight:700}
        .exp-right{font-size:10.5pt;color:#555;white-space:nowrap}
        .exp-sub{font-size:10.5pt;color:#555;margin-bottom:3pt}
        .exp-bullets{margin:0;padding-left:0}
        .exp-bullets li{list-style:none;font-size:10.5pt;margin-bottom:1pt;color:#333}
        .exp-bullets li::before{content:"• ";color:#000}
        /* ── 技能 ── */
        .skill-group{margin-bottom:3pt;font-size:10.5pt}
        .skill-group strong{font-size:10.5pt;font-weight:700}
        /* ── 自我评价 ── */
        .self-eval{font-size:10.5pt;color:#333;line-height:1.15}
        /* ── 照片 ── */
        .photo{width:70pt;height:70pt;border-radius:50%;object-fit:cover;display:block;margin:0 auto 6pt auto}
        </style>
        """
    }

    // MARK: - 个人信息（居中）

    private static func headerHTML(_ r: ResumeData, isZH: Bool) -> String {
        // 照片
        let photoHTML: String
        if let photoData = r.photoData, !photoData.isEmpty {
            let base64 = photoData.base64EncodedString()
            photoHTML = "<img src=\"data:image/jpeg;base64,\(base64)\" class=\"photo\">"
        } else {
            photoHTML = ""
        }

        // 信息行
        var lines: [String] = []

        // 第一行：姓名
        if !r.name.isEmpty {
            lines.append("<div class=\"name\">\(escape(r.name))</div>")
        }

        // 第二行：电话 | 邮箱
        var line2: [String] = []
        if !r.phone.isEmpty { line2.append("<span>电话：\(escape(r.phone))</span>") }
        if !r.email.isEmpty { line2.append("<span>邮箱：\(escape(r.email))</span>") }
        if !line2.isEmpty {
            lines.append("<div class=\"info-line\">\(line2.joined(separator: "<span>|</span>"))</div>")
        }

        // 第三行：现居地 | 求职意向 | 作品集
        var line3: [String] = []
        if !r.location.isEmpty { line3.append("<span>现居地：\(escape(r.location))</span>") }
        if !r.title.isEmpty { line3.append("<span>求职意向：\(escape(r.title))</span>") }
        if !r.linkedin.isEmpty { line3.append("<span>作品集链接：\(escape(r.linkedin))</span>") }
        if !line3.isEmpty {
            lines.append("<div class=\"info-line\">\(line3.joined(separator: "<span>|</span>"))</div>")
        }

        let content = photoHTML + lines.joined(separator: "\n")
        return "<div class=\"header\">\n\(content)\n</div>\n"
    }

    // MARK: - 教育背景

    private static func educationHTML(_ edus: [ResumeData.EducationItem], isZH: Bool) -> String {
        guard !edus.isEmpty else { return "" }
        let title = isZH ? "教育背景" : "Education"

        var items = ""
        for edu in edus {
            items += """
            <div class="edu-row">
              <span class="edu-left">\(escape(edu.school)) | \(escape(edu.degree))</span>
              <span class="edu-right">\(escape(edu.year))</span>
            </div>
            """
        }

        return sectionHTML(title: title, content: items)
    }

    // MARK: - 实习经历

    private static func experienceHTML(_ exps: [ResumeData.ExperienceItem], isZH: Bool) -> String {
        guard !exps.isEmpty else { return "" }
        let title = isZH ? "实习经历" : "Work Experience"

        let items = exps.map { exp in
            let bullets = exp.bullets.map { "<li>\(escape($0))</li>" }.joined()
            let roleLine = exp.role.isEmpty ? "" : "<div class=\"exp-sub\">\(escape(exp.role))</div>"
            return """
            <div class="exp-item">
            <div class="exp-header">
              <span class="exp-left">\(escape(exp.company))</span>
              <span class="exp-right">\(escape(exp.duration))</span>
            </div>
            \(roleLine)
            <ul class="exp-bullets">\(bullets)</ul>
            </div>
            """
        }.joined()
        return sectionHTML(title: title, content: items)
    }

    // MARK: - 专业技能

    private static func skillsHTML(_ skills: [String], isZH: Bool) -> String {
        guard !skills.isEmpty else { return "" }
        let title = isZH ? "专业技能" : "Skills"

        // 用中文顿号分隔技能
        let content = "<div class=\"skill-group\">\(escape(skills.joined(separator: "、")))\n</div>"

        return sectionHTML(title: title, content: content)
    }

    // MARK: - 自我评价

    private static func selfEvalHTML(_ summary: String, isZH: Bool) -> String {
        let title = isZH ? "自我评价" : "Self-Assessment"
        let content = "<div class=\"self-eval\">\(escape(summary))</div>"
        return sectionHTML(title: title, content: content)
    }

    // MARK: - Helpers

    private static func sectionHTML(title: String, content: String) -> String {
        """
        <div class="section-title">\(escape(title))</div>
        \(content)

        """
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
         .replacingOccurrences(of: "<", with: "&lt;")
         .replacingOccurrences(of: ">", with: "&gt;")
         .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
