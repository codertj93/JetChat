//
//  ScannerViewController.swift
//  JChat
//
//  Created by JIGUANG on 2017/8/16.
//  Copyright © 2017年 HXHG. All rights reserved.
//

import UIKit
import AVFoundation
import RxSwift
import RxCocoa

/// 二维码扫描控制器。
/// 遵循 RxSwift + MVVM 架构规范，由 ScannerViewModel 统一处理扫码结果解析与业务跳转。
class ScannerViewController: BaseViewController {

    // MARK: - ViewModel & Triggers

    private let viewModel = ScannerViewModel()
    private let scannedCodeTrigger = PublishSubject<String>()
    private let sessionQueue = DispatchQueue(label: "com.jetchat.scanner.session")

    final let borderW = CGFloat(240)
    private var borderY: CGFloat {
        max(0, (view.bounds.height - borderW) * 0.5)
    }

    private var isStopAnimate = false
    private var isAnimating = false

    // MARK: - Subviews

    private lazy var borderView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "icon_qrc_border")
        return imageView
    }()

    private lazy var qrcLine: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "icon_qrc_line")
        return imageView
    }()

    private lazy var maskLayer: CAShapeLayer = {
        let layer = CAShapeLayer()
        layer.fillRule = .evenOdd
        layer.fillColor = UIColor.black.withAlphaComponent(0.5).cgColor
        return layer
    }()

    private lazy var tipsLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.text = AppStrings.scannerViewfinderHint
        label.textColor = .appThemeHexColor()
        label.textAlignment = .center
        label.numberOfLines = 2
        return label
    }()

    fileprivate lazy var session: AVCaptureSession = {
        let session = AVCaptureSession()
        let device = AVCaptureDevice.default(for: .video)
        var input: AVCaptureDeviceInput?
        do {
            if let device = device {
                input = try AVCaptureDeviceInput(device: device)
            }
        } catch {
            appLogError("二维码扫描配置失败：\(error.localizedDescription)")
        }
        if let input = input {
            session.addInput(input)
        }
        let output = AVCaptureMetadataOutput()
        session.addOutput(output)
        output.metadataObjectTypes = [.qr]
        output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)

        return session
    }()

    fileprivate lazy var previewLayer: AVCaptureVideoPreviewLayer = {
        let previewLayer = AVCaptureVideoPreviewLayer(session: self.session)
        return previewLayer
    }()

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = AppStrings.scannerTitle
        view.backgroundColor = .white
        extendedLayoutIncludesOpaqueBars = true

        let authStatus = AVCaptureDevice.authorizationStatus(for: .video)
        if authStatus == .restricted || authStatus == .denied {
            showPermissionAlert()
            return
        }

        previewLayer.frame = view.bounds
        view.layer.addSublayer(previewLayer)
        view.layer.addSublayer(maskLayer)
        startSessionRunning()

        view.addSubview(borderView)
        view.addSubview(qrcLine)
        view.addSubview(tipsLabel)
        layoutScannerOverlay()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(startQRCAnimate),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.setBackgroundImage(UIImage(), for: .default)
        navigationController?.navigationBar.shadowImage = UIImage()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        startSessionRunning()
        isStopAnimate = false
        isAnimating = false
        startQRCAnimate()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isStopAnimate = true
        stopSessionRunning()
        navigationController?.navigationBar.setBackgroundImage(nil, for: .default)
        navigationController?.navigationBar.shadowImage = nil
        qrcLine.layer.removeAllAnimations()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        previewLayer.frame = view.bounds
        layoutScannerOverlay()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        stopSessionRunning()
    }

    // MARK: - Camera Session Control

    private func startSessionRunning() {
        sessionQueue.async { [weak self] in
            guard let self = self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    private func stopSessionRunning() {
        sessionQueue.async { [weak self] in
            guard let self = self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    override func bindViewModel() {
        super.bindViewModel()

        let input = ScannerViewModel.Input(
            scannedCodeTrigger: scannedCodeTrigger.asObservable()
        )
        let output = viewModel.transform(input: input)

        output.scanResult
            .emit(onNext: { [weak self] result in
                guard let self = self else { return }
                switch result {
                case .openURL(let url):
                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                    self.navigationController?.popViewController(animated: true)
                case .message(let text):
                    JTProgressHUD.showSuccess(text)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        self.navigationController?.popViewController(animated: true)
                    }
                }
            })
            .disposed(by: rx.disposeBag)
    }

    private func showPermissionAlert() {
        let alert = UIAlertController(
            title: AppStrings.scannerCameraPermissionTitle,
            message: AppStrings.scannerCameraPermissionMessage,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: AppStrings.commonCancel, style: .cancel))
        alert.addAction(UIAlertAction(title: AppStrings.scannerGoToSettings, style: .default) { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        })
        present(alert, animated: true)
    }

    private func layoutScannerOverlay() {
        let borderFrame = CGRect(
            x: (view.bounds.width - borderW) * 0.5,
            y: borderY,
            width: borderW,
            height: borderW
        )
        borderView.frame = borderFrame
        qrcLine.frame = CGRect(
            x: (view.bounds.width - 190) * 0.5,
            y: borderY,
            width: 190,
            height: 6
        )

        let path = UIBezierPath(rect: view.bounds)
        path.append(UIBezierPath(rect: borderFrame))
        maskLayer.path = path.cgPath

        tipsLabel.frame = CGRect(
            x: 10,
            y: borderFrame.maxY + 17.5,
            width: max(0, view.bounds.width - 20),
            height: 40
        )
    }

    @objc func startQRCAnimate() {
        if isStopAnimate || isAnimating {
            return
        }
        isAnimating = true
        qrcLine.frame = CGRect(x: (self.view.bounds.width - 190) / 2, y: borderY, width: 190, height: 6)
        UIView.animate(withDuration: 2.5, animations: { [weak self] in
            guard let self = self else { return }
            self.qrcLine.frame = CGRect(x: (self.view.bounds.width - 190) / 2, y: self.borderY + self.borderW - 5, width: 190, height: 6)
        }) { [weak self] finish in
            guard let self = self else { return }
            self.isAnimating = false
            self.qrcLine.frame = CGRect(x: (self.view.bounds.width - 190) / 2, y: self.borderY, width: 190, height: 6)
            if finish && !self.isStopAnimate {
                self.startQRCAnimate()
            }
        }
    }
}

// MARK: - AVCaptureMetadataOutputObjectsDelegate

extension ScannerViewController: AVCaptureMetadataOutputObjectsDelegate {

    func metadataOutput(_ captureOutput: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        for metadataObject in metadataObjects {
            guard let object = metadataObject as? AVMetadataMachineReadableCodeObject else {
                continue
            }

            let barCodeObject = previewLayer.transformedMetadataObject(for: object)
            guard let frame = barCodeObject?.bounds else {
                continue
            }

            let validFrame = CGRect(x: (view.bounds.width - borderW) / 2, y: borderY, width: borderW, height: borderW)
            if frame.origin.x < validFrame.origin.x || frame.origin.x + frame.size.width > validFrame.origin.x + validFrame.size.width {
                continue
            }

            if frame.size.width > validFrame.size.width {
                continue
            }

            if frame.origin.y < validFrame.origin.y || frame.origin.y + frame.size.height > validFrame.origin.y + validFrame.size.height {
                continue
            }

            if frame.size.height > validFrame.size.height {
                continue
            }

            if object.type == .qr, let rawCode = object.stringValue {
                stopSessionRunning()
                scannedCodeTrigger.onNext(rawCode)
                break
            }
        }
    }
}
