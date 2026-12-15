import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../ads/application/ad_providers.dart';
import '../../../age_gate/application/age_gate_providers.dart';

/// Modal dialog presenting the Mind Grid Privacy Policy.
/// Transparently details local data persistence, Age Gate screening,
/// Google Mobile Ads SDK child-directed controls, UMP consent options for
/// eligible adult users, and contact information.
class PrivacyPolicyDialog extends ConsumerStatefulWidget {
  const PrivacyPolicyDialog({super.key});

  static const String supportEmail = 'quynguyen123alq@gmail.com';
  static const String appPackageId = 'com.playmojo.mindgrid';

  @override
  ConsumerState<PrivacyPolicyDialog> createState() =>
      _PrivacyPolicyDialogState();
}

class _PrivacyPolicyDialogState extends ConsumerState<PrivacyPolicyDialog> {
  bool _isOpeningPrivacyOptions = false;

  Future<void> _handleOpenPrivacyOptions() async {
    if (_isOpeningPrivacyOptions) return;
    setState(() => _isOpeningPrivacyOptions = true);

    try {
      final coordinator = ref.read(adMobFamiliesCoordinatorProvider);
      final adService = ref.read(rewardedAdServiceProvider);
      final result = await coordinator.showAdultPrivacyOptions();
      if (result.canRequestAds) {
        final initialized = await coordinator.initializeMobileAds();
        if (initialized) {
          adService.reloadAd();
        } else {
          adService.clearUnconfiguredAd();
        }
      } else {
        adService.clearUnconfiguredAd();
      }
    } finally {
      if (mounted) {
        setState(() => _isOpeningPrivacyOptions = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isVi = Localizations.localeOf(context).languageCode == 'vi';
    final coordinator = ref.watch(adMobFamiliesCoordinatorProvider);
    final showPrivacyOptionsButton =
        coordinator.isAdultUser && coordinator.isPrivacyOptionsRequired;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(
          color: AppColors.borderSubtle,
          width: 1.5,
        ),
      ),
      elevation: 20,
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Icon Header
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.15),
                  border: Border.all(color: AppColors.accent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.25),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.privacy_tip_rounded,
                  color: AppColors.accent,
                  size: 36,
                ),
              ),
              const SizedBox(height: 14),

              // 2. Title & Subtitle
              Text(
                l10n.privacyPolicy,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                isVi
                    ? 'Cam kết bảo vệ dữ liệu và minh bạch quyền riêng tư'
                    : 'Our commitment to your privacy & data transparency',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // App ID & Effective Date Badges
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.borderHairline),
                    ),
                    child: const Text(
                      PrivacyPolicyDialog.appPackageId,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.borderHairline),
                    ),
                      child: Text(
                        isVi ? 'Hiệu lực: 12/2026' : 'Effective: Dec 2026',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. Scrollable Content Area with 10 Sections
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderHairline),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Section 1: Introduction
                        _buildSection(
                          icon: Icons.info_outline_rounded,
                          title: isVi ? '1. Giới thiệu' : '1. Introduction',
                          description: isVi
                              ? 'Chính sách quyền riêng tư này mô tả cách Mind Grid ("chúng tôi") xử lý thông tin khi bạn trải nghiệm trò chơi giải đố trí nhớ màu sắc Mind Grid (${PrivacyPolicyDialog.appPackageId}). Chúng tôi tôn trọng quyền riêng tư của bạn và cam kết bảo vệ dữ liệu một cách minh bạch, an toàn nhất.'
                              : 'This Privacy Policy outlines how Mind Grid ("we", "us", or "our") handles information when you play the Mind Grid color memory puzzle game (${PrivacyPolicyDialog.appPackageId}). We respect your privacy and are committed to transparent, secure data handling.',
                        ),

                        // Section 2: Information We Collect
                        _buildSection(
                          icon: Icons.inventory_2_outlined,
                          title: isVi ? '2. Thông tin chúng tôi thu thập' : '2. Information We Collect',
                          description: isVi
                              ? '• Không thu thập thông tin cá nhân: Chúng tôi KHÔNG thu thập họ tên, ngày sinh, email, số điện thoại, danh bạ hay vị trí GPS của bạn. Bạn có thể chơi ẩn danh hoàn toàn mà không cần tài khoản.\n• Phân nhóm độ tuổi tối thiểu: Khi mở ứng dụng lần đầu, cổng xác minh độ tuổi trung lập chỉ thu thập một nhóm tuổi tổng quát (Dưới 16, 16–17, hoặc Từ 18 tuổi trở lên) để áp dụng cấu hình quảng cáo an toàn theo độ tuổi. Dữ liệu này được lưu cục bộ riêng biệt trên thiết bị và bị loại trừ khỏi sao lưu đám mây.\n• Tiến độ cục bộ: Tiến trình chiến dịch (màn đã hoàn thành, số sao, thời gian hoàn thành, ván chơi dở dang) và cài đặt âm thanh/ngôn ngữ chỉ được lưu trên thiết bị qua SharedPreferences.\n• Dữ liệu kỹ thuật quảng cáo: Chỉ được xử lý bởi Google AdMob theo đúng cấu hình độ tuổi đã xác minh và trạng thái đồng ý khu vực (nếu áp dụng).'
                              : '• No Personal Information Collected: We do NOT collect your name, date of birth, email address, phone number, contacts, or GPS location. You can play anonymously without an account.\n• Minimal Age Bracket Screening: On first launch, a neutral Age Gate collects only a coarse age bracket (Under 16, 16–17, or 18 and above) to apply age-appropriate ad protections. This value is stored locally in isolated device storage excluded from cloud backup.\n• Local Game Progress: Campaign progress (completed levels, stars, best completion times, active sessions) and sound/language settings are stored solely on your device via SharedPreferences.\n• Advertising Technical Data: Processed by Google AdMob strictly according to your verified age category and applicable regional consent status.',
                        ),

                        // Section 3: Advertising and Google AdMob
                        _buildSection(
                          icon: Icons.ads_click_rounded,
                          title: isVi ? '3. Quảng cáo & Google AdMob' : '3. Advertising & Google AdMob',
                          description: isVi
                              ? 'Mind Grid tích hợp Google Mobile Ads SDK (AdMob) để cung cấp video quảng cáo phần thưởng hoàn toàn tự nguyện (nhận thêm gợi ý, xem lại bảng mẫu 3 giây, hồi phục 3 khiên bảo vệ, hoặc nhận thêm lượt chơi hằng ngày). SDK quảng cáo KHÔNG được khởi tạo trước khi hoàn tất xác minh độ tuổi.\n• Với người dùng dưới 18 tuổi hoặc chưa xác định độ tuổi: Ứng dụng cấu hình SDK ở chế độ hướng đến trẻ em (AgeRestrictedTreatment.child), giới hạn nội dung mức G (MaxAdContentRating.g) và gửi yêu cầu quảng cáo không cá nhân hóa (nonPersonalizedAds) để tắt quảng cáo theo sở thích và tiếp thị lại theo quy định của Google Mobile Ads SDK.\n• Với người dùng từ 18 tuổi trở lên: Việc chọn nhóm 18+ KHÔNG đồng nghĩa với việc đồng ý quảng cáo. Tại các khu vực yêu cầu (như EEA, Vương quốc Anh, Thụy Sĩ), ứng dụng sử dụng Google User Messaging Platform (UMP) để yêu cầu sự đồng ý trước khi khởi tạo hoặc tải quảng cáo, đồng thời vẫn duy trì mức nội dung G.'
                              : "Mind Grid integrates the Google Mobile Ads SDK (AdMob) solely for optional, user-initiated rewarded videos (extra hint, 3-second pattern replay peek, 3-shield revival, or extra daily play attempt). The ad SDK is NEVER initialized prior to Age Gate resolution.\n• For users under 18 or of unknown age: Mind Grid configures the SDK with child-directed treatment (AgeRestrictedTreatment.child), G maximum ad content rating (MaxAdContentRating.g), and non-personalized ad requests (nonPersonalizedAds) to restrict interest-based advertising and remarketing via Google Mobile Ads SDK controls.\n• For verified 18+ users: Selecting 18+ in the Age Gate does NOT constitute advertising consent. Where required by law (including the EEA, UK, and Switzerland), Mind Grid requests consent via Google's User Messaging Platform (UMP) before initializing or requesting ads while maintaining a G content rating.",
                        ),

                        // Section 4: How We Use Information
                        _buildSection(
                          icon: Icons.build_circle_outlined,
                          title: isVi ? '4. Mục đích sử dụng thông tin' : '4. How We Use Information',
                          description: isVi
                              ? 'Thông tin cục bộ và phân nhóm độ tuổi được sử dụng duy nhất cho các mục đích sau:\n• Áp dụng cấu hình quảng cáo an toàn, phù hợp độ tuổi và trạng thái đồng ý UMP trước khi tải bất kỳ quảng cáo nào.\n• Lưu trữ và khôi phục tiến độ màn chơi, sao và thời gian hoàn thành trên thiết bị.\n• Ghi nhớ tùy chọn âm thanh và ngôn ngữ giao diện (Tiếng Việt/Tiếng Anh).\n• Cung cấp phần thưởng trong game khi bạn chủ động chọn xem video quảng cáo.'
                              : 'Local state and coarse age bracket information are used strictly to:\n• Apply age-appropriate advertising safeguards and UMP consent checks before any ad SDK initialization or ad request.\n• Persist and restore campaign progress, stars, and completion times on your device.\n• Remember your sound toggles and chosen interface language (Vietnamese/English).\n• Deliver in-game rewards when you voluntarily choose to watch a rewarded video ad.',
                        ),

                        // Section 5: Third-Party Services and Data Sharing
                        _buildSection(
                          icon: Icons.share_rounded,
                          title: isVi ? '5. Dịch vụ bên thứ ba & Chia sẻ dữ liệu' : '5. Third-Party Services & Data Sharing',
                          description: isVi
                              ? 'Chúng tôi KHÔNG bán, cho thuê hoặc chia sẻ dữ liệu cá nhân người dùng cho bất kỳ bên thứ ba nào. SDK bên thứ ba duy nhất được tích hợp là Google Mobile Ads SDK (bao gồm Google UMP thuộc Google LLC). Mind Grid KHÔNG tích hợp mạng trung gian quảng cáo bên thứ ba (mediation adapters), Firebase, Google Analytics hay Crashlytics.'
                              : 'We do NOT sell, rent, or share personal user data with any third parties. The sole integrated third-party SDK is the Google Mobile Ads SDK (including Google UMP, provided by Google LLC). Mind Grid does NOT integrate third-party ad mediation adapters, Firebase, Google Analytics, or Crashlytics.',
                        ),

                        // Section 6: Data Storage, Security, and Deletion
                        _buildSection(
                          icon: Icons.security_rounded,
                          title: isVi ? '6. Lưu trữ, Thời gian lưu giữ & Xóa dữ liệu' : '6. Data Storage, Retention & Deletion',
                          description: isVi
                              ? 'Toàn bộ dữ liệu trò chơi và phân nhóm độ tuổi chỉ được lưu trong vùng nhớ bảo mật (sandbox) trên thiết bị của bạn; chúng tôi không vận hành máy chủ lưu trữ dữ liệu người dùng. Dữ liệu xác minh độ tuổi bị loại trừ khỏi Android Auto Backup và truyền dữ liệu giữa các thiết bị. Dữ liệu được lưu giữ cục bộ cho đến khi bạn xóa dữ liệu ứng dụng (Settings > Apps > Mind Grid > Clear Storage) hoặc gỡ cài đặt ứng dụng.'
                              : 'All gameplay progress and your age bracket are stored exclusively inside sandboxed local storage on your device; we do not operate cloud servers storing user data. Age verification storage is excluded from Android Auto Backup and device-to-device transfers. Data is retained locally until you clear application storage (Settings > Apps > Mind Grid > Clear Storage) or uninstall Mind Grid.',
                        ),

                        // Section 7: Children's Privacy
                        _buildSection(
                          icon: Icons.child_care_rounded,
                          title: isVi ? '7. Bảo vệ quyền riêng tư trẻ em' : "7. Children's Privacy Protections",
                          description: isVi
                              ? 'Mind Grid áp dụng cổng xác minh độ tuổi trung lập ngay khi khởi chạy lần đầu và mặc định cơ chế an toàn cho trẻ em (fail-closed) nếu chưa xác minh được độ tuổi. Chúng tôi không cố ý thu thập dữ liệu nhận dạng cá nhân (PII) từ trẻ em. Với người dùng dưới 18 tuổi, ứng dụng áp dụng cờ hướng đến trẻ em (AgeRestrictedTreatment.child), mức nội dung tối đa G và chỉ gửi yêu cầu quảng cáo không cá nhân hóa ở cấp độ SDK.'
                              : 'Mind Grid presents a neutral Age Gate on first launch and defaults to fail-closed child-safe safeguards whenever age is unverified. We do not knowingly collect personally identifiable information (PII) from children. For users under 18, child-directed treatment (AgeRestrictedTreatment.child), G maximum content rating, and non-personalized ad requests are configured at the SDK level.',
                        ),

                        // Section 8: User Choices and Privacy Controls
                        _buildSection(
                          icon: Icons.tune_rounded,
                          title: isVi ? '8. Quyền kiểm soát của người dùng' : '8. User Choices & Privacy Controls',
                          description: isVi
                              ? 'Bạn luôn có toàn quyền kiểm soát trải nghiệm của mình:\n• Chơi ngoại tuyến: Bạn có thể trải nghiệm toàn bộ câu đố trí nhớ mà không cần kết nối Internet.\n• Tùy chọn đồng ý quảng cáo (UMP): Khi áp dụng theo khu vực cho người dùng 18+, bạn có thể xem lại hoặc thay đổi lựa chọn đồng ý quảng cáo trực tiếp bằng nút "Quản lý tùy chọn quyền riêng tư quảng cáo" bên dưới.\n• Kiểm soát hệ thống & dữ liệu: Người dùng trưởng thành có thể đặt lại hoặc giới hạn quảng cáo trong Cài đặt quyền riêng tư của hệ điều hành, bật/tắt âm thanh trong ứng dụng hoặc xóa toàn bộ dữ liệu cục bộ bất cứ lúc nào.'
                              : 'You maintain full control over your privacy:\n• Offline Play: You can play the memory puzzles offline without an active internet connection.\n• Ad Consent Options (UMP): Where required by regional law for 18+ users, you can review or update your ad consent preferences directly via the "Manage Ad Privacy Options" button below.\n• System & Storage Controls: Adult users can also reset or limit ad personalization in Android/iOS system privacy settings, toggle audio in-app, or erase all locally stored data at any time.',
                        ),

                        // Section 9: Changes to This Privacy Policy
                        _buildSection(
                          icon: Icons.update_rounded,
                          title: isVi ? '9. Thay đổi chính sách' : '9. Changes to This Privacy Policy',
                          description: isVi
                              ? 'Chúng tôi có thể cập nhật Chính sách quyền riêng tư này theo thời gian nhằm phản ánh các cải tiến của trò chơi hoặc tuân thủ quy định pháp luật mới. Mọi cập nhật sẽ được hiển thị trực tiếp trong ứng dụng kèm theo ngày có hiệu lực.'
                              : 'We may update this Privacy Policy from time to time to reflect game enhancements or evolving legal standards. Any revisions will be presented directly within this dialog accompanied by an updated effective date.',
                        ),

                        // Section 10: Contact Information
                        _buildSection(
                          icon: Icons.email_outlined,
                          title: isVi ? '10. Thông tin liên hệ' : '10. Contact Information',
                          description: isVi
                              ? 'Nếu bạn có bất kỳ thắc mắc, phản hồi hoặc yêu cầu liên quan đến Chính sách quyền riêng tư của Mind Grid, vui lòng liên hệ với nhà phát triển qua email hỗ trợ:\n${PrivacyPolicyDialog.supportEmail}'
                              : 'If you have questions, feedback, or inquiries regarding this Privacy Policy for Mind Grid, please reach out to the developer at:\n${PrivacyPolicyDialog.supportEmail}',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 4. Optional UMP Privacy Options Button (for 18+ users in EEA/UK/CH)
              if (showPrivacyOptionsButton) ...[
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    key: const ValueKey('manage_ad_privacy_options_button'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      side: const BorderSide(color: AppColors.accent, width: 1.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isOpeningPrivacyOptions
                        ? null
                        : _handleOpenPrivacyOptions,
                    icon: _isOpeningPrivacyOptions
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          )
                        : const Icon(Icons.privacy_tip_outlined, size: 18),
                    label: Text(
                      isVi
                          ? 'Quản lý tùy chọn quyền riêng tư quảng cáo'
                          : 'Manage Ad Privacy Options',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // 5. Close Action Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    l10n.buttonClose,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.accent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
