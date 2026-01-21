import SwiftUI

@main
struct AIiOSApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            RemoteURLView()
                .tabItem {
                    Image(systemName: "globe")
                    Text("远程URL")
                }
            
            LocalHTMLView()
                .tabItem {
                    Image(systemName: "doc.text")
                    Text("本地HTML")
                }
        }
    }
}

struct RemoteURLView: View {
    var body: some View {
        WebViewContainer(url: URL(string: "https://www.example.com")!)
            .navigationTitle("远程URL")
    }
}

struct LocalHTMLView: View {
    var body: some View {
        if let htmlPath = Bundle.main.path(forResource: "demo", ofType: "html"),
           let htmlContent = try? String(contentsOfFile: htmlPath, encoding: .utf8) {
            WebViewContainer(
                url: URL(string: "file:///")!,
                htmlContent: htmlContent
            )
            .navigationTitle("本地HTML Demo")
        } else {
            VStack {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 50))
                    .foregroundColor(.orange)
                Text("无法加载本地HTML文件")
                    .font(.headline)
                    .padding()
                Text("请确保 demo.html 文件已添加到项目中")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}
