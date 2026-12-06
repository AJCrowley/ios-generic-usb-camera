import SwiftUI

struct ContentView: View {
    @StateObject private var cam = CameraManager()
    @State private var rotation: CGFloat = 0
    @State private var showInfo = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()
            PreviewView(session: cam.session, rotation: rotation).ignoresSafeArea()

            VStack(spacing: 10) {
                Text(cam.status).font(.footnote).foregroundStyle(.white)
                    .padding(6).background(.black.opacity(0.6), in: Capsule())
                HStack(spacing: 24) {
                    if cam.devices.count > 1 {
                        Menu {
                            ForEach(cam.devices, id: \.uniqueID) { d in
                                Button(d.localizedName) { cam.select(d) }
                            }
                        } label: { Image(systemName: "camera.on.rectangle") }
                    }
                    Button { rotation = (rotation + 90).truncatingRemainder(dividingBy: 360) } label: {
                        Image(systemName: "rotate.right")
                    }
                    Button { showInfo = true } label: { Image(systemName: "info.circle") }
                }
                .font(.title2).foregroundStyle(.white)
                .padding(.bottom, 8)
            }
        }
        .onAppear { cam.start() }
        .onDisappear { cam.stop() }
        .sheet(isPresented: $showInfo) {
            NavigationStack {
                List {
                    if cam.infos.isEmpty { Text("No cameras detected") }
                    ForEach(cam.infos) { i in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(i.name).font(.headline)
                            Text(i.type).font(.caption).foregroundStyle(.secondary)
                            Text(Array(Set(i.formats)).sorted().joined(separator: ", ")).font(.caption2)
                        }
                    }
                }
                .navigationTitle("Detected cameras")
            }
        }
    }
}
