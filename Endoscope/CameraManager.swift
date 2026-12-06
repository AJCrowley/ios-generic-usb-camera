import AVFoundation
import Combine

struct CameraInfo: Identifiable, Hashable {
    let id: String
    let name: String
    let type: String
    let formats: [String]
}

final class CameraManager: NSObject, ObservableObject {
    let session = AVCaptureSession()
    @Published var devices: [AVCaptureDevice] = []
    @Published var selectedID: String?
    @Published var authorized = false
    @Published var status = "Starting…"

    private let queue = DispatchQueue(label: "camera.session")
    private let discovery = AVCaptureDevice.DiscoverySession(
        deviceTypes: [.external, .builtInWideAngleCamera, .builtInUltraWideCamera, .builtInTelephotoCamera],
        mediaType: .video, position: .unspecified)
    private var obs: NSKeyValueObservation?

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: authorized = true; begin()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { self.authorized = ok; ok ? self.begin() : (self.status = "Camera access denied. Enable it in Settings.") }
            }
        default: status = "Camera access denied. Enable it in Settings."
        }
    }

    private func begin() {
        obs = discovery.observe(\.devices, options: [.initial, .new]) { [weak self] _, _ in
            DispatchQueue.main.async { self?.refresh() }
        }
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVCaptureDevice.wasConnectedNotification, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        nc.addObserver(forName: AVCaptureDevice.wasDisconnectedNotification, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        refresh()
    }

    private func refresh() {
        devices = discovery.devices
        // Prefer an external camera; fall back to current selection or first device.
        if let sel = selectedID, devices.contains(where: { $0.uniqueID == sel }) {
            // keep
        } else {
            let pick = devices.first(where: { $0.deviceType == .external }) ?? devices.first
            select(pick)
        }
        if devices.isEmpty { status = "No cameras found." }
    }

    func select(_ device: AVCaptureDevice?) {
        selectedID = device?.uniqueID
        queue.async { [self] in
            session.beginConfiguration()
            session.inputs.forEach { session.removeInput($0) }
            var msg = "No camera"
            if let device {
                do {
                    let input = try AVCaptureDeviceInput(device: device)
                    if session.canAddInput(input) { session.addInput(input); msg = "Live: \(device.localizedName)" }
                    else { msg = "Cannot use \(device.localizedName)" }
                } catch { msg = "Error: \(error.localizedDescription)" }
            }
            session.commitConfiguration()
            if !session.isRunning { session.startRunning() }
            DispatchQueue.main.async { self.status = msg }
        }
    }

    func stop() { queue.async { self.session.stopRunning() } }

    var infos: [CameraInfo] {
        devices.map { d in
            CameraInfo(id: d.uniqueID, name: d.localizedName,
                       type: d.deviceType == .external ? "external" : d.deviceType.rawValue,
                       formats: d.formats.map {
                           let dim = CMVideoFormatDescriptionGetDimensions($0.formatDescription)
                           return "\(dim.width)x\(dim.height)"
                       })
        }
    }
}
