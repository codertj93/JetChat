//
//  ScanQRCodeViewController.swift
//  JChat
//
//  Created by JIGUANG on 2017/8/16.
//  Copyright © 2017年 HXHG. All rights reserved.
//

import UIKit
import AVFoundation

class ScanQRCodeViewController: UIViewController {

    final let borderW = CGFloat(240)
    private var borderY: CGFloat {
        max(0, (view.bounds.height - borderW) * 0.5)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "扫一扫".rLocalized()
        view.backgroundColor = .white

        self.extendedLayoutIncludesOpaqueBars = true;

        let authStatus = AVCaptureDevice.authorizationStatus(for: .video)
        if authStatus == .restricted || authStatus == .denied {
            let alert = UIAlertController(
                title: "无法访问相机".rLocalized(),
                message: "请在设备的设置中允许访问相机。".rLocalized(),
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "取消".rLocalized(), style: .cancel))
            alert.addAction(UIAlertAction(title: "去设置".rLocalized(), style: .default) { _ in
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                }
            })
            present(alert, animated: true)
            return
        }

        previewLayer.frame = view.bounds
        view.layer.addSublayer(previewLayer)
        session.startRunning()

        view.addSubview(borderView)
        view.addSubview(qrcLine)
        view.addSubview(maskImageView)
        view.addSubview(tipsLabel)
        layoutScannerOverlay()

        NotificationCenter.default.addObserver(self, selector: #selector(startQRCAnimate), name: UIApplication.didBecomeActiveNotification, object: nil)
    }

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

    private lazy var maskImageView = UIImageView()
    private var lastMaskSize: CGSize = .zero

    private lazy var tipsLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.text = "将取景框对准二维码，即可自动扫描".rLocalized()
        label.textColor = .appThemeHexColor()
        label.textAlignment = .center
        label.numberOfLines = 2
        return label
    }()

    var isStopAnimate = false

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.setBackgroundImage(UIImage(), for: .default)
        navigationController?.navigationBar.shadowImage = UIImage()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        session.startRunning()
        isStopAnimate = false
        isAnimating = false
        startQRCAnimate()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isStopAnimate = true
        session.stopRunning()
        navigationController?.navigationBar.setBackgroundImage(nil, for: .default)
        navigationController?.navigationBar.shadowImage = nil
        self.qrcLine.layer.removeAllAnimations()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        previewLayer.frame = view.bounds
        layoutScannerOverlay()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    fileprivate lazy var session: AVCaptureSession = {
        var session = AVCaptureSession()
        var device = AVCaptureDevice.default(for: AVMediaType(rawValue: convertFromAVMediaType(AVMediaType.video)))
        var input: AVCaptureDeviceInput?
        do {
            guard let device = device else { return AVCaptureSession() }
            input = try AVCaptureDeviceInput(device: device)
        } catch {
            fyLogError("二维码扫描配置失败：\(error.localizedDescription)")
        }
        if let input = input {
            session.addInput(input)
        }
        var output = AVCaptureMetadataOutput()
        session.addOutput(output)
        output.metadataObjectTypes = [AVMetadataObject.ObjectType.qr]
        output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)

        return session
    }()

    fileprivate lazy var previewLayer: AVCaptureVideoPreviewLayer = {
        var previewLayer = AVCaptureVideoPreviewLayer(session: self.session)
        return previewLayer
    }()

    private func _getBackgroundImage() -> UIImage? {
        UIGraphicsBeginImageContext(view.frame.size)
        guard let ctx = UIGraphicsGetCurrentContext() else {
            return nil
        }
        ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.5)
        var drawRect = view.bounds
        ctx.fill(drawRect)
        drawRect = CGRect(x: (view.width - borderW) / 2, y: borderY, width: borderW, height: borderW)
        ctx.clear(drawRect)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image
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
        maskImageView.frame = view.bounds
        if view.bounds.size != lastMaskSize {
            lastMaskSize = view.bounds.size
            maskImageView.image = _getBackgroundImage()
        }
        tipsLabel.frame = CGRect(
            x: 10,
            y: borderFrame.maxY + 17.5,
            width: max(0, view.bounds.width - 20),
            height: 40
        )
    }

    var isAnimating = false

    @objc func startQRCAnimate() {
        if isStopAnimate || isAnimating {
            return
        }
        isAnimating = true
        qrcLine.frame = CGRect(x: (self.view.width - 190) / 2, y: borderY, width: 190, height: 6)
        UIView.animate(withDuration: 2.5, animations: { [weak self] in
            guard let self = self else { return }
            self.qrcLine.frame = CGRect(x: (self.view.width - 190) / 2, y: self.borderY + self.borderW - 5, width: 190, height: 6)
        }) { [weak self] finish in
            guard let self = self else { return }
            self.isAnimating = false
            self.qrcLine.frame = CGRect(x: (self.view.width - 190) / 2, y: self.borderY, width: 190, height: 6)
            if finish && !self.isStopAnimate {
                self.startQRCAnimate()
            }
        }
    }
}

// MARK: - AVCaptureMetadataOutputObjectsDelegate

extension ScanQRCodeViewController: AVCaptureMetadataOutputObjectsDelegate {

    func metadataOutput(_ captureOutput: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        for metadataObject in metadataObjects {
            guard let object = metadataObject as? AVMetadataMachineReadableCodeObject else {
                return
            }

            let barCodeObject = previewLayer.transformedMetadataObject(for: object)
            guard let frame = barCodeObject?.bounds else {
                return
            }

            let validFrame = CGRect(x: (view.width - borderW) / 2, y: borderY, width: borderW, height: borderW)
            if frame.origin.x < validFrame.origin.x || frame.origin.x + frame.size.width > validFrame.origin.x + validFrame.size.width {
                return
            }

            if frame.size.width > validFrame.size.width {
                return
            }

            if frame.origin.y < validFrame.origin.y || frame.origin.y + frame.size.height > validFrame.origin.y + validFrame.size.height {
                return
            }

            if frame.size.height > validFrame.size.height {
                return
            }

            if object.type.rawValue == convertFromAVMetadataObjectObjectType(AVMetadataObject.ObjectType.qr) {
                guard let url = object.stringValue else {
                    return
                }

                if let openURL = URL(string: url) {
                    if UIApplication.shared.canOpenURL(openURL) {
                        UIApplication.shared.open(openURL, options: [:], completionHandler: nil)
                    } else {
                        guard let safeURL = URL(string: "https://" + url) else {
                            return
                        }

                        UIApplication.shared.open(safeURL, options: [:], completionHandler: nil)
                    }
                    return
                }

                let jsonData = Data(url.utf8)

                let dict = try? JSONSerialization.jsonObject(with: jsonData, options: .mutableContainers)
                guard dict is NSDictionary else {
                    return
                }

                session.stopRunning()
            }
        }
    }


    func convertStringToDictionary(text: String) -> [String : AnyObject]? {
        if let data = text.data(using: .utf8) {
            do {
                return try JSONSerialization.jsonObject(with: data, options: [JSONSerialization.ReadingOptions.init(rawValue: 0)]) as? [String:AnyObject]
            } catch let error as NSError {
                fyLogError("二维码内容解析失败：\(error.localizedDescription)")
            }
        }
        return nil
    }
}

// Helper function inserted by Swift 4.2 migrator.
fileprivate func convertFromAVMediaType(_ input: AVMediaType) -> String {
	return input.rawValue
}

// Helper function inserted by Swift 4.2 migrator.
fileprivate func convertFromAVMetadataObjectObjectType(_ input: AVMetadataObject.ObjectType) -> String {
	return input.rawValue
}
