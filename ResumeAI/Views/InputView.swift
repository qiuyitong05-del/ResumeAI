import SwiftUI

struct InputView: View {
    @EnvironmentObject var vm: ResumeViewModel

    var body: some View {
        VStack(spacing: 0) {
            // 语言切换 + 设置
            HStack {
                Picker("语言", selection: $vm.language) {
                    Text("中文简历").tag("zh")
                    Text("English Resume").tag("en")
                }
                .pickerStyle(.segmented)
                .frame(width: 200)

                Spacer()

                Button { vm.showSettings = true } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.title3)
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)

            // 输入区域
            VStack(alignment: .leading, spacing: 6) {
                Text("随便输入你的信息，AI 帮你优化成专业简历")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextEditor(text: $vm.rawInput)
                    .font(.system(size: 15))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(10)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(.systemGray4), lineWidth: 0.5)
                    )
                    .overlay(alignment: .topLeading) {
                        if vm.rawInput.isEmpty {
                            Text("例如：\n我叫张三，5年iOS开发，在字节跳动和阿里巴巴工作过，做过抖音电商和小红书…\n本科清华计算机，会Swift/ObjC/Python…")
                                .font(.system(size: 14))
                                .foregroundColor(.gray.opacity(0.6))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 18)
                                .allowsHitTesting(false)
                        }
                    }
            }
            .padding()

            // 错误提示
            if let err = vm.errorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
                    .padding(.bottom, 4)
            }

            // 优化按钮
            Button {
                Task { await vm.optimize() }
            } label: {
                HStack {
                    if vm.isLoading {
                        ProgressView()
                            .tint(.white)
                        Text("AI 优化中…")
                    } else {
                        Image(systemName: "wand.and.stars")
                        Text("AI 优化生成")
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(vm.rawInput.trimmingCharacters(in: .whitespaces).isEmpty
                            ? Color.blue.opacity(0.4) : Color.blue)
                .cornerRadius(12)
            }
            .disabled(vm.rawInput.trimmingCharacters(in: .whitespaces).isEmpty || vm.isLoading)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .navigationTitle("简历 AI 优化")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $vm.showSettings) {
            SettingsView()
        }
    }
}

// MARK: - API 设置页

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @AppStorage("resume_ai_api_key") private var apiKey = ""
    @AppStorage("resume_ai_api_endpoint") private var endpoint = "https://api.deepseek.com/v1/chat/completions"
    @AppStorage("resume_ai_model") private var model = "deepseek-chat"

    var body: some View {
        NavigationStack {
            Form {
                Section("API 配置") {
                    TextField("API Key", text: $apiKey)
                        .font(.system(.caption, design: .monospaced))

                    TextField("API Endpoint", text: $endpoint)
                        .font(.caption)
                        .keyboardType(.URL)
                        .autocapitalization(.none)

                    TextField("Model", text: $model)
                        .font(.caption)
                        .autocapitalization(.none)
                }

                Section("说明") {
                    Text("默认使用 DeepSeek API（¥1/百万token）。\n\n注册获取 Key: platform.deepseek.com\n\n也支持任何 OpenAI 兼容接口。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
