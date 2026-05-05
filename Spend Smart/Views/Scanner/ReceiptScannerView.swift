import SwiftUI
import AVFoundation
import Vision
import PhotosUI

struct ReceiptScannerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var scannedAmount: Double?
    @Binding var scannedImageData: Data?

    @State private var photoItem: PhotosPickerItem?
    @State private var capturedImage: UIImage?
    @State private var isProcessing = false
    @State private var statusMessage = ""

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background.ignoresSafeArea()

                VStack(spacing: DesignSystem.Spacing.lg) {
                    #if targetEnvironment(simulator)
                    simulatorView
                    #else
                    cameraView
                    #endif

                    if let img = capturedImage {
                        previewAndConfirm(image: img)
                    }

                    if isProcessing {
                        ProgressView("Scanning receipt…")
                            .tint(DesignSystem.Colors.accent)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                    }

                    if !statusMessage.isEmpty {
                        Text(statusMessage)
                            .font(DesignSystem.Typography.body())
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, DesignSystem.Spacing.lg)
                    }
                }
                .padding(.top, DesignSystem.Spacing.lg)
            }
            .navigationTitle("Scan Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    #if targetEnvironment(simulator)
    private var simulatorView: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 72))
                .foregroundStyle(DesignSystem.Colors.textTertiary)

            Text("Camera not available on Simulator.\nUse the photo library instead.")
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .multilineTextAlignment(.center)

            PhotosPicker(selection: $photoItem, matching: .images) {
                SSButton("Choose from Library") {}
            }
            .onChange(of: photoItem) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let img  = UIImage(data: data) {
                        capturedImage = img
                        scannedImageData = data
                        processImage(img)
                    }
                }
            }
        }
    }
    #else
    private var cameraView: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            CameraPreviewRepresentable(capturedImage: $capturedImage, imageData: $scannedImageData, onCapture: processImage)
                .frame(height: 380)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.large))

            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack {
                    Image(systemName: "photo.on.rectangle")
                    Text("From Library")
                }
                .font(DesignSystem.Typography.chip())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
            }
            .onChange(of: photoItem) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let img  = UIImage(data: data) {
                        capturedImage = img
                        scannedImageData = data
                        processImage(img)
                    }
                }
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
    }
    #endif

    private func previewAndConfirm(image: UIImage) -> some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 200)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))

            if let amount = scannedAmount {
                HStack {
                    Text("Detected amount:")
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                    Text(CurrencyService.shared.format(amount: amount))
                        .font(DesignSystem.Typography.cardTitle())
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
                .font(DesignSystem.Typography.body())
            }

            SSButton("Use This Receipt") { dismiss() }
                .padding(.horizontal, DesignSystem.Spacing.md)
        }
    }

    private func processImage(_ image: UIImage) {
        isProcessing = true
        statusMessage = ""
        Task {
            if let amount = await ReceiptScannerService.shared.extractAmount(from: image) {
                scannedAmount = amount
                statusMessage = "Amount detected: \(CurrencyService.shared.format(amount: amount))"
            } else {
                statusMessage = "No amount detected. You can enter it manually."
            }
            isProcessing = false
        }
    }
}

#if !targetEnvironment(simulator)
struct CameraPreviewRepresentable: UIViewControllerRepresentable {
    @Binding var capturedImage: UIImage?
    @Binding var imageData: Data?
    let onCapture: (UIImage) -> Void

    func makeUIViewController(context: Context) -> CameraPreviewController {
        let vc = CameraPreviewController()
        vc.delegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ uiVC: CameraPreviewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: CameraPreviewDelegate {
        let parent: CameraPreviewRepresentable
        init(_ parent: CameraPreviewRepresentable) { self.parent = parent }
        func didCapture(image: UIImage, data: Data) {
            parent.capturedImage = image
            parent.imageData = data
            parent.onCapture(image)
        }
    }
}

protocol CameraPreviewDelegate: AnyObject {
    func didCapture(image: UIImage, data: Data)
}

final class CameraPreviewController: UIViewController {
    weak var delegate: CameraPreviewDelegate?
    private let session  = AVCaptureSession()
    private var preview: AVCaptureVideoPreviewLayer?
    private let output   = AVCapturePhotoOutput()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupSession()
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        preview?.frame = view.bounds
    }

    private func setupSession() {
        session.sessionPreset = .photo
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else { return }
        if session.canAddInput(input)  { session.addInput(input) }
        if session.canAddOutput(output) { session.addOutput(output) }

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(layer)
        preview = layer

        let btn = UIButton(type: .system)
        btn.setTitle("Capture", for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.backgroundColor = UIColor(red: 0.13, green: 0.77, blue: 0.37, alpha: 1)
        btn.layer.cornerRadius = 32
        btn.frame = CGRect(x: view.bounds.midX - 60, y: view.bounds.maxY - 120, width: 120, height: 64)
        btn.autoresizingMask = [.flexibleTopMargin, .flexibleLeftMargin, .flexibleRightMargin]
        btn.addTarget(self, action: #selector(capture), for: .touchUpInside)
        view.addSubview(btn)

        DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
    }

    @objc private func capture() {
        let settings = AVCapturePhotoSettings()
        output.capturePhoto(with: settings, delegate: self)
    }
}

extension CameraPreviewController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let data = photo.fileDataRepresentation(), let img = UIImage(data: data) else { return }
        DispatchQueue.main.async { self.delegate?.didCapture(image: img, data: data) }
    }
}
#endif
