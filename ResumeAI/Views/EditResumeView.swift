import SwiftUI

struct EditResumeView: View {
    @EnvironmentObject var vm: ResumeViewModel
    @State private var showPDFPreview = false
    @State private var showImagePicker = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 头部信息
                headerSection

                // 个人概述
                sectionTitle("个人概述")
                TextEditor(text: $vm.editedResume.summary)
                    .font(.body)
                    .frame(minHeight: 80)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)

                // 工作经历
                sectionTitle("工作经历")
                ForEach($vm.editedResume.experience) { $exp in
                    experienceCard($exp)
                }

                // 教育背景
                sectionTitle("教育背景")
                ForEach($vm.editedResume.education) { $edu in
                    educationRow($edu)
                }

                // 技能
                sectionTitle("技能")
                skillEditor

                // 语言
                sectionTitle("语言")
                ForEach($vm.editedResume.languages.indices, id: \.self) { i in
                    TextField("语言", text: $vm.editedResume.languages[i])
                        .textFieldStyle(.roundedBorder)
                        .font(.body)
                }

                // 证书
                sectionTitle("证书")
                ForEach($vm.editedResume.certifications.indices, id: \.self) { i in
                    TextField("证书", text: $vm.editedResume.certifications[i])
                        .textFieldStyle(.roundedBorder)
                        .font(.body)
                }

                // 生成 PDF 按钮
                Button {
                    Task {
                        await vm.generatePDF()
                        showPDFPreview = true
                    }
                } label: {
                    HStack {
                        if vm.isGeneratingPDF {
                            ProgressView().tint(.white)
                            Text("生成 PDF…")
                        } else {
                            Image(systemName: "doc.richtext")
                            Text("生成 PDF 简历")
                        }
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.green)
                    .cornerRadius(12)
                }
                .disabled(vm.isGeneratingPDF)

                if let err = vm.errorMessage {
                    Text(err).font(.caption).foregroundColor(.red)
                }
            }
            .padding()
        }
        .navigationTitle("编辑简历")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("重置") { vm.reset() }
            }
        }
        .sheet(isPresented: $showPDFPreview) {
            if let url = vm.pdfURL {
                PDFShareView(pdfURL: url)
            }
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePicker(imageData: $vm.editedResume.photoData)
        }
    }

    // MARK: - 子视图

    var headerSection: some View {
        VStack(spacing: 6) {
            // 照片区域
            Button {
                showImagePicker = true
            } label: {
                if let data = vm.editedResume.photoData,
                   let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.blue, lineWidth: 2))
                } else {
                    ZStack {
                        Circle()
                            .fill(Color(.systemGray5))
                            .frame(width: 80, height: 80)
                        VStack(spacing: 2) {
                            Image(systemName: "camera.fill")
                                .font(.title3)
                            Text("添加照片")
                                .font(.caption2)
                        }
                        .foregroundColor(.gray)
                    }
                }
            }
            .padding(.bottom, 4)

            TextField("姓名", text: $vm.editedResume.name)
                .font(.title.bold())
                .multilineTextAlignment(.center)

            TextField("职位", text: $vm.editedResume.title)
                .font(.title3)
                .foregroundColor(.blue)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                TextField("Email", text: $vm.editedResume.email)
                TextField("电话", text: $vm.editedResume.phone)
                TextField("地点", text: $vm.editedResume.location)
            }
            .font(.caption)
            .multilineTextAlignment(.center)
        }
        .textFieldStyle(.roundedBorder)
        .padding()
        .background(Color.blue.opacity(0.05))
        .cornerRadius(12)
    }

    func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundColor(.blue)
            .padding(.top, 4)
    }

    func experienceCard(_ exp: Binding<ResumeData.ExperienceItem>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                TextField("公司", text: exp.company)
                    .font(.body.bold())
                TextField("职位", text: exp.role)
                    .font(.body)
            }
            TextField("时间 (如 2020.06 - 2023.03)", text: exp.duration)
                .font(.caption)
                .foregroundColor(.secondary)

            ForEach(exp.bullets.indices, id: \.self) { i in
                HStack(alignment: .top) {
                    Text("•").foregroundColor(.blue)
                    TextField("要点", text: exp.bullets[i], axis: .vertical)
                        .font(.body)
                }
            }
        }
        .textFieldStyle(.roundedBorder)
        .padding(10)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }

    func educationRow(_ edu: Binding<ResumeData.EducationItem>) -> some View {
        HStack {
            TextField("学校", text: edu.school)
                .font(.body.bold())
            TextField("学位", text: edu.degree)
                .font(.body)
            TextField("年份", text: edu.year)
                .font(.caption)
                .frame(width: 100)
        }
        .textFieldStyle(.roundedBorder)
        .padding(.vertical, 2)
    }

    var skillEditor: some View {
        VStack(alignment: .leading, spacing: 4) {
            FlowLayout(spacing: 6) {
                ForEach($vm.editedResume.skills.indices, id: \.self) { i in
                    HStack(spacing: 2) {
                        TextField("技能", text: $vm.editedResume.skills[i])
                            .font(.caption)
                            .frame(width: 100)
                        Button {
                            vm.editedResume.skills.remove(at: i)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(6)
                }
                Button {
                    vm.editedResume.skills.append("新技能")
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.body)
                        .foregroundColor(.blue)
                }
            }
        }
    }
}

// MARK: - PDF 分享页

struct PDFShareView: View {
    let pdfURL: URL
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            VStack {
                Spacer()

                Image(systemName: "doc.richtext.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.green)
                Text("PDF 已生成！")
                    .font(.title2.bold())
                    .padding(.top)

                Spacer()

                ShareLink(item: pdfURL) {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("分享 / 发送简历")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.blue)
                    .cornerRadius(12)
                }
                .padding(.horizontal)

                Button { dismiss() } label: {
                    Text("回到编辑")
                        .font(.body)
                        .padding(.vertical, 10)
                }
                .padding(.bottom, 30)
            }
            .navigationTitle("简历 PDF")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - FlowLayout 工具

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal: proposal, subviews: subviews)
        let height = rows.last?.maxY ?? 0
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(proposal: proposal, subviews: subviews)
        for (index, rect) in rows.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + rect.minX, y: bounds.minY + rect.minY), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> [CGRect] {
        let maxWidth = proposal.width ?? .infinity
        var rects: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            rects.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return rects
    }
}
