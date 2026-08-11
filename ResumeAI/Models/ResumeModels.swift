import Foundation

/// AI 优化后的简历数据结构
struct ResumeData: Codable, Equatable {
    var name: String
    var title: String
    var email: String
    var phone: String
    var location: String
    var linkedin: String
    var summary: String
    var experience: [ExperienceItem]
    var education: [EducationItem]
    var skills: [String]
    var languages: [String]
    var certifications: [String]
    var photoData: Data?       // JPEG 照片数据

    struct ExperienceItem: Codable, Equatable, Identifiable {
        var id = UUID()
        var company: String
        var role: String
        var duration: String
        var bullets: [String]
    }

    struct EducationItem: Codable, Equatable, Identifiable {
        var id = UUID()
        var school: String
        var degree: String
        var year: String
    }

    static let empty = ResumeData(
        name: "", title: "", email: "", phone: "", location: "", linkedin: "",
        summary: "", experience: [], education: [],
        skills: [], languages: [], certifications: [], photoData: nil
    )

    /// 从 AI 返回的 JSON 字典解析
    static func from(dict: [String: Any]) -> ResumeData {
        let exp = (dict["experience"] as? [[String: Any]])?.map { item in
            ExperienceItem(
                company: item["company"] as? String ?? "",
                role: item["role"] as? String ?? "",
                duration: item["duration"] as? String ?? "",
                bullets: item["bullets"] as? [String] ?? []
            )
        } ?? []

        let edu = (dict["education"] as? [[String: Any]])?.map { item in
            EducationItem(
                school: item["school"] as? String ?? "",
                degree: item["degree"] as? String ?? "",
                year: item["year"] as? String ?? ""
            )
        } ?? []

        return ResumeData(
            name: dict["name"] as? String ?? "",
            title: dict["title"] as? String ?? "",
            email: dict["email"] as? String ?? "",
            phone: dict["phone"] as? String ?? "",
            location: dict["location"] as? String ?? "",
            linkedin: dict["linkedin"] as? String ?? "",
            summary: dict["summary"] as? String ?? "",
            experience: exp,
            education: edu,
            skills: dict["skills"] as? [String] ?? [],
            languages: dict["languages"] as? [String] ?? [],
            certifications: dict["certifications"] as? [String] ?? [],
            photoData: nil
        )
    }

    var isEmpty: Bool {
        name.isEmpty && title.isEmpty && summary.isEmpty && experience.isEmpty
    }
}
