//
//  AppStrings.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import Foundation

/// 统一多语言强类型语义化常量定义
public enum AppStrings {
    /// 温馨提示 (Tips)
    public static var commonTips: String {
        return "common_tips".localized
    }

    /// 确定 (Confirm)
    public static var commonConfirm: String {
        return "common_confirm".localized
    }

    /// 确认 (Confirm)
    public static var commonConfirmAlt: String {
        return "common_confirm_alt".localized
    }

    /// 取消 (Cancel)
    public static var commonCancel: String {
        return "common_cancel".localized
    }

    /// 保存 (Save)
    public static var commonSave: String {
        return "common_save".localized
    }

    /// 正在保存... (Saving...)
    public static var commonSaving: String {
        return "common_saving".localized
    }

    /// 正在发送... (Sending...)
    public static var commonSending: String {
        return "common_sending".localized
    }

    /// 发送 (Send)
    public static var commonSend: String {
        return "common_send".localized
    }

    /// 删除 (Delete)
    public static var commonDelete: String {
        return "common_delete".localized
    }

    /// 复制 (Copy)
    public static var commonCopy: String {
        return "common_copy".localized
    }

    /// 复制成功 (Copied Successfully)
    public static var commonCopied: String {
        return "common_copied".localized
    }

    /// 转发 (Forward)
    public static var commonForward: String {
        return "common_forward".localized
    }

    /// 隐藏 (Hide)
    public static var commonHide: String {
        return "common_hide".localized
    }

    /// 展开 (Expand)
    public static var commonExpand: String {
        return "common_expand".localized
    }

    /// 收起 (Collapse)
    public static var commonCollapse: String {
        return "common_collapse".localized
    }

    /// 请输入... (Please enter...)
    public static var commonInputPlaceholder: String {
        return "common_input_placeholder".localized
    }

    /// 会话 (Chat)
    public static var tabConversation: String {
        return "tab_conversation".localized
    }

    /// 群组 (Group)
    public static var tabGroup: String {
        return "tab_group".localized
    }

    /// 好友 (Friends)
    public static var tabContacts: String {
        return "tab_contacts".localized
    }

    /// 我 (Me)
    public static var tabProfile: String {
        return "tab_profile".localized
    }

    /// 设置 (Settings)
    public static var settingsTitle: String {
        return "settings_title".localized
    }

    /// 语言设置 (Language Settings)
    public static var settingsLanguage: String {
        return "settings_language".localized
    }

    /// 版本 (Version)
    public static var settingsVersion: String {
        return "settings_version".localized
    }

    /// 版本号: (Version:)
    public static var settingsVersionNumber: String {
        return "settings_version_number".localized
    }

    /// 已是最新版本 (Latest Version)
    public static var settingsLatestVersion: String {
        return "settings_latest_version".localized
    }

    /// 简体中文 (Simplified Chinese)
    public static var settingsLanguageChinese: String {
        return "settings_language_chinese".localized
    }

    /// 英文 (English)
    public static var settingsLanguageEnglish: String {
        return "settings_language_english".localized
    }

    /// 清除图片缓存 (Clear Image Cache)
    public static var settingsClearImageCache: String {
        return "settings_clear_image_cache".localized
    }

    /// 清除成功 (Cleared Successfully)
    public static var settingsClearCacheSuccess: String {
        return "settings_clear_cache_success".localized
    }

    /// 主题模式 (Theme Mode)
    public static var settingsThemeTitle: String {
        return "settings_theme_title".localized
    }

    /// 白天模式 (Light Mode)
    public static var settingsThemeLight: String {
        return "settings_theme_light".localized
    }

    /// 黑夜模式 (Dark Mode)
    public static var settingsThemeDark: String {
        return "settings_theme_dark".localized
    }

    /// 跟随系统 (Follow System)
    public static var settingsThemeSystem: String {
        return "settings_theme_system".localized
    }

    /// 选取后，将跟随系统设定模式 (Follow system display mode)
    public static var settingsThemeSystemDesc: String {
        return "settings_theme_system_desc".localized
    }

    /// 作者github (Author GitHub)
    public static var settingsAuthorGithub: String {
        return "settings_author_github".localized
    }

    /// 当前网络已断开 (Network disconnected)
    public static var networkDisconnected: String {
        return "network_disconnected".localized
    }

    /// 发起单聊 (New Chat)
    public static var conversationActionSingleChat: String {
        return "conversation_action_single_chat".localized
    }

    /// 发起群聊 (New Group)
    public static var conversationActionGroupChat: String {
        return "conversation_action_group_chat".localized
    }

    /// 添加朋友 (Add Friends)
    public static var conversationActionAddFriend: String {
        return "conversation_action_add_friend".localized
    }

    /// 扫一扫 (Scan)
    public static var conversationActionScan: String {
        return "conversation_action_scan".localized
    }

    /// 全部已读 (Read All)
    public static var conversationMarkAllRead: String {
        return "conversation_mark_all_read".localized
    }

    /// 已清除全部未读消息数 (All unread messages cleared)
    public static var conversationClearedUnread: String {
        return "conversation_cleared_unread".localized
    }

    /// 群聊 (Group Chat)
    public static var groupListTitle: String {
        return "group_list_title".localized
    }

    /// 加入群 (Join Group)
    public static var groupJoin: String {
        return "group_join".localized
    }

    /// 删除所有群组 (Delete All Groups)
    public static var groupDeleteAll: String {
        return "group_delete_all".localized
    }

    /// 确定删除全部群组吗？ (Are you sure to delete all groups?)
    public static var groupDeleteAllAlertTitle: String {
        return "group_delete_all_alert_title".localized
    }

    /// 删除后，会话记录也将清除 (After deletion, session records will also be cleared)
    public static var groupDeleteAllAlertMessage: String {
        return "group_delete_all_alert_message".localized
    }

    /// 退出群 (Exit Group)
    public static var groupQuitTitle: String {
        return "group_quit_title".localized
    }

    /// 确定退出当前群组吗？ (Are you sure you want to leave the current group?)
    public static var groupQuitAlertTitle: String {
        return "group_quit_alert_title".localized
    }

    /// 你已退出%@群聊 (You have quit %@ group chat)
    public static var groupQuitSuccessFormat: String {
        return "group_quit_success_format".localized
    }

    /// 添加好友 (Add Contact)
    public static var contactsAddFriend: String {
        return "contacts_add_friend".localized
    }

    /// 删除所有好友 (Delete All Contacts)
    public static var contactsDeleteAll: String {
        return "contacts_delete_all".localized
    }

    /// 确定删除全部好友吗？ (Are you sure to delete all friends?)
    public static var contactsDeleteAllAlertTitle: String {
        return "contacts_delete_all_alert_title".localized
    }

    /// 确定删除该好友吗？ (Are you sure to delete this friend?)
    public static var contactsDeleteAlertTitle: String {
        return "contacts_delete_alert_title".localized
    }

    /// 个人信息 (Personal Information)
    public static var contactsProfileTitle: String {
        return "contacts_profile_title".localized
    }

    /// 用户名： (Username:)
    public static var contactsUsernamePrefix: String {
        return "contacts_username_prefix".localized
    }

    /// 备注名： (Remark name:)
    public static var contactsRemarkPrefix: String {
        return "contacts_remark_prefix".localized
    }

    /// 发消息 (Send Message)
    public static var contactsSendMessage: String {
        return "contacts_send_message".localized
    }

    /// 备注名称不超过12个字 (Remark name no more than 12 words)
    public static var contactsRemarkLimit: String {
        return "contacts_remark_limit".localized
    }

    /// 修改备注名称 (Modify Remark Name)
    public static var contactsEditRemarkTitle: String {
        return "contacts_edit_remark_title".localized
    }

    /// 设置备注名 (Set Remark Name)
    public static var contactsSetRemarkPlaceholder: String {
        return "contacts_set_remark_placeholder".localized
    }

    /// 扫一扫 (Scan)
    public static var scannerTitle: String {
        return "scanner_title".localized
    }

    /// 将取景框对准二维码，即可自动扫描 (Aim viewfinder at QR code to scan automatically)
    public static var scannerViewfinderHint: String {
        return "scanner_viewfinder_hint".localized
    }

    /// 无法访问相机 (Camera Access Required)
    public static var scannerCameraPermissionTitle: String {
        return "scanner_camera_permission_title".localized
    }

    /// 请在设备的设置中允许访问相机。 (Please allow camera access in device Settings.)
    public static var scannerCameraPermissionMessage: String {
        return "scanner_camera_permission_message".localized
    }

    /// 去设置 (Settings)
    public static var scannerGoToSettings: String {
        return "scanner_go_to_settings".localized
    }

    /// 消息转发 (Forward)
    public static var chatForwardTitle: String {
        return "chat_forward_title".localized
    }

    /// 图片 (Album)
    public static var chatMenuAlbum: String {
        return "chat_menu_album".localized
    }

    /// 拍照 (Camera)
    public static var chatMenuCamera: String {
        return "chat_menu_camera".localized
    }

    /// 视频 (Video)
    public static var chatMenuVideo: String {
        return "chat_menu_video".localized
    }

    /// 位置 (Location)
    public static var chatMenuLocation: String {
        return "chat_menu_location".localized
    }

    /// 语音 (Voice)
    public static var chatMenuVoice: String {
        return "chat_menu_voice".localized
    }

    /// 钱包 (Wallet)
    public static var chatMenuWallet: String {
        return "chat_menu_wallet".localized
    }

    /// 转账 (Transfer)
    public static var chatMenuTransfer: String {
        return "chat_menu_transfer".localized
    }

    /// 名片 (Card)
    public static var chatMenuCard: String {
        return "chat_menu_card".localized
    }

    /// 收藏 (Favorites)
    public static var chatMenuCollection: String {
        return "chat_menu_collection".localized
    }

    /// 朋友圈 (Moments)
    public static var momentsTitle: String {
        return "moments_title".localized
    }

    /// 评论 (Comment)
    public static var momentsComment: String {
        return "moments_comment".localized
    }

    /// 赞 (Like)
    public static var momentsLike: String {
        return "moments_like".localized
    }

    /// 昨天 (Yesterday)
    public static var dateYesterday: String {
        return "date_yesterday".localized
    }

    /// 今天 (Today)
    public static var dateToday: String {
        return "date_today".localized
    }

    /// 星期一 (Monday)
    public static var dateMonday: String {
        return "date_monday".localized
    }

    /// 星期二 (Tuesday)
    public static var dateTuesday: String {
        return "date_tuesday".localized
    }

    /// 星期三 (Wednesday)
    public static var dateWednesday: String {
        return "date_wednesday".localized
    }

    /// 星期四 (Thursday)
    public static var dateThursday: String {
        return "date_thursday".localized
    }

    /// 星期五 (Friday)
    public static var dateFriday: String {
        return "date_friday".localized
    }

    /// 星期六 (Saturday)
    public static var dateSaturday: String {
        return "date_saturday".localized
    }

    /// 星期日 (Sunday)
    public static var dateSunday: String {
        return "date_sunday".localized
    }

    /// 【图片】 ([Photo])
    public static var chatMessageTagImage: String {
        return "chat_message_tag_image".localized
    }

    /// 【视频】 ([Video])
    public static var chatMessageTagVideo: String {
        return "chat_message_tag_video".localized
    }

    /// 转发失败：%@ (Forward failed: %@)
    public static var chatForwardFailedFormat: String {
        return "chat_forward_failed_format".localized
    }

    /// %d 位联系人 (%d Contacts)
    public static var contactsCountFormat: String {
        return "contacts_count_format".localized
    }

    /// 群聊： (Group: )
    public static var groupNamePrefix: String {
        return "group_name_prefix".localized
    }

    /// 无法识别的内容 (Unrecognized QR code content)
    public static var scannerUnrecognizedContent: String {
        return "scanner_unrecognized_content".localized
    }

    /// 保存图片 (Save Image)
    public static var photoSaveImage: String {
        return "photo_save_image".localized
    }

    /// 保存视频 (Save Video)
    public static var photoSaveVideo: String {
        return "photo_save_video".localized
    }

    /// 正在下载图片... (Downloading image...)
    public static var photoDownloadingImage: String {
        return "photo_downloading_image".localized
    }

    /// 图片下载失败：%@ (Failed to download image: %@)
    public static var photoDownloadImageFailedFormat: String {
        return "photo_download_image_failed_format".localized
    }

    /// 图片尚未加载完成 (Image is still loading)
    public static var photoImageNotReady: String {
        return "photo_image_not_ready".localized
    }

    /// 正在缓存视频... (Caching video...)
    public static var photoCachingVideo: String {
        return "photo_caching_video".localized
    }

    /// 视频下载失败 (Failed to download video)
    public static var photoDownloadVideoFailed: String {
        return "photo_download_video_failed".localized
    }

    /// 请在设置中开启相册访问权限 (Please allow Photos access in Settings)
    public static var photoPermissionDenied: String {
        return "photo_permission_denied".localized
    }

    /// 保存失败：%@ (Failed to save: %@)
    public static var photoSaveFailedFormat: String {
        return "photo_save_failed_format".localized
    }

    /// 已保存至系统相册 (Saved to Photos)
    public static var photoSavedToAlbum: String {
        return "photo_saved_to_album".localized
    }

    /// 所选媒体类型不受支持 (Unsupported media type)
    public static var mediaErrorUnsupportedType: String {
        return "media_error_unsupported_type".localized
    }

    /// 无法创建视频导出任务 (Unable to create video export session)
    public static var mediaErrorExportSessionFailed: String {
        return "media_error_export_session_failed".localized
    }

    /// 视频导出失败：%@ (Video export failed: %@)
    public static var mediaErrorExportFailedFormat: String {
        return "media_error_export_failed_format".localized
    }

    /// 媒体文件写入失败 (Failed to save media file)
    public static var mediaErrorWriteFailed: String {
        return "media_error_write_failed".localized
    }

    /// 导出任务未完成 (Video export did not complete)
    public static var mediaErrorExportIncomplete: String {
        return "media_error_export_incomplete".localized
    }

    /// 回复%@：%@ (Reply %@: %@)
    public static var momentsReplyContentFormat: String {
        return "moments_reply_content_format".localized
    }

    /// 回复%@： (Reply %@: )
    public static var momentsReplyPlaceholderFormat: String {
        return "moments_reply_placeholder_format".localized
    }

    /// 查看 %@ 的主页 (View %@'s Profile)
    public static var momentsViewProfileFormat: String {
        return "moments_view_profile_format".localized
    }

    /// 进入话题 %@ (View Topic %@)
    public static var momentsEnterTopicFormat: String {
        return "moments_enter_topic_format".localized
    }

    /// 朋友圈资源不存在：%@.json (Moments resource not found: %@.json)
    public static var momentsErrorResourceNotFoundFormat: String {
        return "moments_error_resource_not_found_format".localized
    }

    /// 朋友圈数据结构无效 (Invalid Moments data format)
    public static var momentsErrorInvalidData: String {
        return "moments_error_invalid_data".localized
    }

    /// 刷新失败：%@ (Refresh failed: %@)
    public static var momentsErrorRefreshFailedFormat: String {
        return "moments_error_refresh_failed_format".localized
    }

    /// 加载更多失败：%@ (Load more failed: %@)
    public static var momentsErrorLoadMoreFailedFormat: String {
        return "moments_error_load_more_failed_format".localized
    }

    // MARK: - 高频极简捷别名 (Ultra-convenient Shortcuts)

    /// 确定
    public static var confirm: String { commonConfirm }
    /// 取消
    public static var cancel: String { commonCancel }
    /// 保存
    public static var save: String { commonSave }
    /// 删除
    public static var delete: String { commonDelete }
    /// 发送
    public static var send: String { commonSend }
    /// 提示
    public static var tips: String { commonTips }
    /// 设置
    public static var settings: String { settingsTitle }
    /// 会话
    public static var chat: String { tabConversation }
    /// 群组
    public static var group: String { tabGroup }
    /// 好友
    public static var contacts: String { tabContacts }
    /// 我
    public static var me: String { tabProfile }
    /// 朋友圈
    public static var moments: String { momentsTitle }
    /// 扫一扫
    public static var scan: String { scannerTitle }

    // MARK: - 格式化辅助方法

    /// 便捷多语言格式化输出
    /// - Parameters:
    ///   - formatKey: 多语言文案或模板字符串
    ///   - arguments: 格式化参数
    /// - Returns: 格式化后的本地化字符串
    public static func format(_ formatKey: String, _ arguments: CVarArg...) -> String {
        let pattern = formatKey.localized
        return String(format: pattern, arguments: arguments)
    }
}

/// 国际化文案简写别名，方便开发者以 `L10n.confirm`、`L10n.chat` 极简快速调用
public typealias L10n = AppStrings
