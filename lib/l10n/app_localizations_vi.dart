// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'Mind Grid';

  @override
  String get appTagline => 'Trò chơi ghi nhớ màu sắc';

  @override
  String get appDescription =>
      'Thử thách trí nhớ thị giác qua việc ghi nhớ và tái hiện các bảng màu sinh động.';

  @override
  String get buttonPlay => 'Chơi';

  @override
  String get buttonCampaign => 'Chiến dịch';

  @override
  String get buttonEndless => 'Vô tận';

  @override
  String get buttonSettings => 'Cài đặt';

  @override
  String get buttonContinue => 'Tiếp tục';

  @override
  String get buttonRestart => 'Chơi lại';

  @override
  String get buttonReplay => 'Xem lại mẫu';

  @override
  String get buttonNextLevel => 'Màn tiếp theo';

  @override
  String get buttonRetry => 'Thử lại';

  @override
  String get buttonClose => 'Đóng';

  @override
  String get buttonCancel => 'Hủy';

  @override
  String get buttonConfirm => 'Xác nhận';

  @override
  String get buttonBack => 'Quay lại';

  @override
  String livesCount(int count) {
    return 'Lượt chơi: $count/3';
  }

  @override
  String hintsCount(int count) {
    return 'Gợi ý: $count/2';
  }

  @override
  String mistakesCount(int current) {
    return 'Lỗi: $current/3';
  }

  @override
  String elapsedTime(String time) {
    return 'Thời gian: $time';
  }

  @override
  String chapterTitle(int chapter) {
    return 'Chương $chapter';
  }

  @override
  String levelTitle(int level) {
    return 'Màn $level';
  }

  @override
  String get phaseMemorize => 'Ghi nhớ bảng màu!';

  @override
  String get phaseReconstruct => 'Tái hiện lại bảng màu';

  @override
  String memorizeCountdown(int seconds) {
    return 'Còn lại ${seconds}s';
  }

  @override
  String get actionPeekPattern => 'Xem lại mẫu (3s)';

  @override
  String get cellLocked => 'Ô đã khóa';

  @override
  String get cellIncorrect => 'Sai màu! Đã ghi nhận lỗi.';

  @override
  String get victoryTitle => 'Hoàn thành màn chơi!';

  @override
  String get gameOverTitle => 'Hết lượt lỗi!';

  @override
  String get gameOverSubtitle =>
      'Bạn đã chạm giới hạn 3 lỗi trong lượt chơi này.';

  @override
  String get reviveWithAd => 'Hồi sinh (+2 Lượt lỗi)';

  @override
  String get adLoading => 'Đang tải video...';

  @override
  String get adNotReady => 'Quảng cáo chưa sẵn sàng. Vui lòng thử lại sau.';

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get settingsLanguage => 'Ngôn ngữ';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get soundSfx => 'Hiệu ứng âm thanh';

  @override
  String get soundBgm => 'Nhạc nền';

  @override
  String get soundHaptics => 'Rung phản hồi';

  @override
  String get privacyPolicy => 'Chính sách quyền riêng tư';

  @override
  String get howToPlay => 'Hướng dẫn cách chơi';

  @override
  String get soundEnabled => 'Âm thanh: Bật';

  @override
  String get soundDisabled => 'Âm thanh: Tắt';

  @override
  String get hintAdTitle => 'Hết lượt gợi ý miễn phí';

  @override
  String get hintAdMessage =>
      'Bạn đã sử dụng hết 2 lượt gợi ý miễn phí của màn chơi này. Xem video quảng cáo ngắn để nhận thêm 1 lượt gợi ý?';

  @override
  String get replayAdTitle => 'Hết lượt xem lại miễn phí';

  @override
  String get replayAdMessage =>
      'Bạn đã sử dụng lượt xem lại miễn phí của màn chơi này. Xem video quảng cáo ngắn để xem lại bảng mẫu trong 3 giây?';

  @override
  String get shieldRevivalTitle => 'Hết khiên bảo vệ!';

  @override
  String get shieldRevivalMessage =>
      'Bạn đã hết khiên! Xem quảng cáo để hồi phục 3 khiên và tiếp tục màn chơi?';

  @override
  String get dailyPlayAdTitle => 'Hết lượt chơi hôm nay';

  @override
  String get dailyPlayAdMessage =>
      'Bạn đã sử dụng hết lượt chơi hôm nay. Xem video quảng cáo ngắn để nhận thêm 1 lượt chơi ngay?';

  @override
  String get restartConfirmTitle => 'Xác nhận chơi lại';

  @override
  String get restartConfirmMessage =>
      'Bạn có chắc muốn chơi lại? Tiến trình hiện tại sẽ bị mất và bạn sẽ mất 1 lượt chơi hôm nay.';
}
