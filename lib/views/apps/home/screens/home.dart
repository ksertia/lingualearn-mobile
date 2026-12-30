import 'package:dio/dio.dart';
import 'dart:async';
import 'package:tibi/controller/apps/langue/langue_controller.dart';
import 'package:tibi/controller/apps/moduls/home_controller.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/controller/apps/user_progress/user_progress_controller.dart';
import 'package:tibi/helpers/services/souscription/sousciption_service.dart';
import 'package:tibi/helpers/services/themes/theme_service.dart';
import 'package:tibi/helpers/services/themes/sub_theme_service.dart';
import 'package:tibi/helpers/services/progression/progression_detail_service.dart';
import 'package:tibi/helpers/services/standard/standard_content_service.dart';
import 'package:tibi/helpers/storage/local_storage.dart';
import 'package:tibi/helpers/theme/app_colors.dart';
import 'package:tibi/models/progression/level_module_progress_model.dart';
import 'package:tibi/models/standard/standard_content_model.dart';
import 'package:tibi/models/themes/theme_model.dart';
import 'package:tibi/models/themes/sub_theme_model.dart';
import 'package:tibi/models/user_progress/user_progress_model.dart';
import 'package:tibi/views/apps/home/screens/module_page.dart';
import 'package:tibi/views/apps/home/screens/standard_session_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tibi/widgets/bottom_bar/navigation_provider.dart';
import 'package:tibi/widgets/mascots/zaki_mascot.dart';
import '../../../../controller/apps/settings/settings_controller.dart';
import '../../../../controller/apps/notifications/notification_controller.dart';

const _kGreen = Color(0xFF188329);
const _kGreenDark = Color(0xFF0F5C1C);
const Color _kOrange = Color(0xFFF27F22);

const _kLangColors = [
  [Color(0xFF188329), Color(0xFF0F5C1C)],
  [Color(0xFFF27F22), Color(0xFFBF5A0F)],
  [Color(0xFF0EA5E9), Color(0xFF0369A1)],
  [Color(0xFF7C3AED), Color(0xFF5B21B6)],
  [Color(0xFFF5BF1E), Color(0xFF8B6B00)],
];

List<Color> _langColors(String name) {
  final i = name.isNotEmpty ? name.codeUnitAt(0) % _kLangColors.length : 0;
  return [_kLangColors[i][0], _kLangColors[i][1]];
}

class AcceuilleSreen extends StatefulWidget {
  const AcceuilleSreen({super.key});

  @override
  State<AcceuilleSreen> createState() => _AcceuilleSreenState();
}

class _AcceuilleSreenState extends State<AcceuilleSreen>
    with SingleTickerProviderStateMixin {
  final SessionController session = Get.find<SessionController>();
  late final UserProgressController progressCtrl;
  late final LanguagesController _languagesCtrl;
  late final NotificationController _notifCtrl;
  final controller = Get.put(SettingsController());
  late BuildContext _ctx;

  final RxInt _currentLangPage = 0.obs;
  late PageController _pageController;

  bool _isSubscriptionActive = true;
  bool _hasProgressError = false;
  String _progressErrorMsg = '';
  final ThemeService _themeService = ThemeService();
  final SubThemeService _subThemeService = SubThemeService();
  // Thème / sous-thème "en cours" par niveau (niveau → thèmes → sous-thèmes).
  final Map<String, ThemeModel?> _currentThemeByLevel = {};
  final Map<String, SubThemeModel?> _currentSubThemeByLevel = {};
  final Map<String, List<ThemeModel>> _themesByLevel = {};
  // Aperçu de la prochaine session du mode Standard, par langue.
  final Map<String, StandardSession> _nextStandardByLanguage = {};
  final Map<String, LevelModuleProgress?> _levelModuleProgressByLevel = {};

  bool _isFirstVisit = false;
  int _selectedLearningMode = 0;
  Timer? _deletionCountdownTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    progressCtrl = Get.isRegistered<UserProgressController>()
        ? Get.find<UserProgressController>()
        : Get.put(UserProgressController());
    _languagesCtrl = Get.isRegistered<LanguagesController>()
        ? Get.find<LanguagesController>()
        : Get.put(LanguagesController());
    _notifCtrl = Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : Get.put(NotificationController());
    _loadProgressSafe();
    _checkSubscription();
    _initGuide();
    _deletionCountdownTimer = Timer.periodic(const Duration(hours: 1), (_) {
      if (!mounted) return;
      if (controller.user.value?.deletionRequestedAt != null) {
        setState(() {});
      }
    });
  }

  Future<void> _initGuide() async {
    final prefs = await SharedPreferences.getInstance();
    final visited = prefs.getBool('home_first_visit_done') ?? false;
    if (!mounted) return;
    setState(() => _isFirstVisit = !visited);
    if (!visited) {
      await prefs.setBool('home_first_visit_done', true);
    }
  }

  @override
  void dispose() {
    _deletionCountdownTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  // ─── Error handling ───────────────────────────────────────────────────────

  Future<void> _loadProgressSafe() async {
    if (!mounted) return;
    setState(() {
      _hasProgressError = false;
      _progressErrorMsg = '';
    });
    try {
      await progressCtrl.loadProgress();
      _loadCurrentThemesAndSubThemes();
      _loadLevelModuleProgress();
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _hasProgressError = true;
        _progressErrorMsg = _dioErrorMsg(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasProgressError = true;
        _progressErrorMsg = 'Une erreur inattendue s\'est produite.';
      });
    }
  }

  void _loadCurrentThemesAndSubThemes() {
    final entries = progressCtrl.progressList;
    for (final entry in entries) {
      _loadNextStandardSession(entry.language.id, entry.language.name);
      final levelId = entry.level.id;
      if (levelId.isEmpty || _currentThemeByLevel.containsKey(levelId))
        continue;
      _loadCurrentThemeAndSubTheme(levelId);
    }
  }

  Future<void> _loadNextStandardSession(
      String languageId, String languageName) async {
    if (languageId.isEmpty) return;
    try {
      final next = await StandardContentService.peekNextSession(
        languageId: languageId,
        languageName: languageName,
      );
      if (!mounted) return;
      setState(() => _nextStandardByLanguage[languageId] = next);
    } catch (_) {}
  }

  // Même source que la page Progression (GET /progress/user/.../level/...) :
  // `entry.level.totalModules/completedModules` de /users/my-progress reste
  // à 0, donc on va chercher la vraie répartition module par module ici.
  void _loadLevelModuleProgress() {
    final userId = session.userId.value.isNotEmpty
        ? session.userId.value
        : (session.user?.id ?? '');
    if (userId.isEmpty) return;
    final entries = progressCtrl.progressList;
    for (final entry in entries) {
      final levelId = entry.level.id;
      if (levelId.isEmpty || _levelModuleProgressByLevel.containsKey(levelId))
        continue;
      _levelModuleProgressByLevel[levelId] = null;
      ProgressionDetailService.getLevelModuleProgress(
              userId: userId, levelId: levelId)
          .then((result) {
        if (!mounted) return;
        setState(() => _levelModuleProgressByLevel[levelId] = result);
      });
    }
  }

  // Thème en cours = premier thème démarré non terminé, sinon premier thème
  // non terminé (dans l'ordre `index`) ; même règle pour le sous-thème.
  Future<void> _loadCurrentThemeAndSubTheme(String levelId) async {
    _currentThemeByLevel[levelId] = null;
    final userId = session.userId.value.isNotEmpty
        ? session.userId.value
        : (session.user?.id ?? '');
    try {
      final themes =
          await _themeService.getThemesByLevel(levelId, userId: userId);
      if (themes.isEmpty) return;
      themes.sort((a, b) => a.index.compareTo(b.index));
      if (mounted) setState(() => _themesByLevel[levelId] = themes);
      final theme =
          themes.firstWhereOrNull((t) => t.isStarted && !t.isCompleted) ??
              themes.firstWhereOrNull((t) => !t.isCompleted) ??
              themes.last;
      if (!mounted) return;
      setState(() => _currentThemeByLevel[levelId] = theme);

      final subThemes =
          await _subThemeService.getSubThemesByTheme(theme.id, userId: userId);
      if (subThemes.isEmpty) return;
      subThemes.sort((a, b) => a.index.compareTo(b.index));
      final subTheme =
          subThemes.firstWhereOrNull((st) => st.isStarted && !st.isCompleted) ??
              subThemes.firstWhereOrNull((st) => !st.isCompleted) ??
              subThemes.last;
      if (!mounted) return;
      setState(() => _currentSubThemeByLevel[levelId] = subTheme);
    } catch (_) {}
  }

  String _dioErrorMsg(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'Connexion trop lente. Vérifie ta connexion internet.';
    }
    if (e.type == DioExceptionType.connectionError || e.response == null) {
      return 'Pas de connexion internet. Vérifie ton réseau.';
    }
    final status = e.response?.statusCode ?? 0;
    if (status == 401 || status == 403)
      return 'Session expirée. Reconnecte-toi.';
    if (status >= 500)
      return 'Erreur serveur. Réessaie dans quelques instants.';
    return 'Impossible de charger tes données. Réessaie.';
  }

  Future<void> _checkSubscription() async {
    try {
      final planService = Get.put(PlanService());
      final data = await planService.checkCurrentSubscription();
      if (!mounted) return;
      if (data == null) {
        setState(() => _isSubscriptionActive = false);
        return;
      }
      final sub = data['subscription'];
      final active = data['isActive'] == true ||
          data['active'] == true ||
          data['status']?.toString().toLowerCase() == 'active' ||
          data['hasActiveSubscription'] == true ||
          (sub is Map &&
              (sub['status']?.toString().toLowerCase() == 'active' ||
                  sub['isActive'] == true));
      setState(() => _isSubscriptionActive = active);
    } on DioException catch (e) {
      if (!mounted) return;
      // Réseau absent → fail-open pour ne pas bloquer l'utilisateur
      setState(() => _isSubscriptionActive = e.response == null);
    } catch (_) {
      // Erreur inattendue → ne pas bloquer
    }
  }

  @override
  Widget build(BuildContext context) {
    _ctx = context;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.bg(context),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait([_loadProgressSafe(), _checkSubscription()]);
            },
            color: _kGreen,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _buildHeader(),
                  Obx(() {
                    final deletionRequestedAt =
                        controller.user.value?.deletionRequestedAt;
                    if (deletionRequestedAt == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: _buildDeletionNotice(
                        context,
                        _remainingDeletionDays(deletionRequestedAt),
                      ),
                    );
                  }),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 26),
                        _buildSectionTitleLangue("Mes langues", "Ajouter"),
                        const SizedBox(height: 14),
                        _buildLanguageSection(),
                        const SizedBox(height: 28),
                        _buildSectionTitle("Ton apprentissage"),
                        const SizedBox(height: 14),
                        _buildLearningModes(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: _buildFixedActionButton(),
      ),
    );
  }

  int _remainingDeletionDays(DateTime requestedAt) {
    final deadline = requestedAt.toUtc().add(const Duration(days: 30));
    final remaining = deadline.difference(DateTime.now().toUtc());
    if (remaining.isNegative) return 0;
    return (remaining.inMicroseconds / Duration.microsecondsPerDay).ceil();
  }

  Widget _buildDeletionNotice(BuildContext context, int daysRemaining) {
    final isDark = AppColors.isDark(context);
    final foreground =
        isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    return Material(
      color: isDark ? const Color(0xFF451A1A) : const Color(0xFFFEF2F2),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: context.read<NavigationProvider>().goToSettings,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: foreground.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: foreground, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  daysRemaining == 0
                      ? 'Suppression imminente'
                      : 'Suppression dans $daysRemaining '
                          '${daysRemaining == 1 ? 'jour' : 'jours'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Gérer',
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, color: foreground, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFixedActionButton() {
    final isStandard = _selectedLearningMode == 0;
    return SafeArea(
      top: false,
      child: Container(
        color: AppColors.bg(_ctx),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: isStandard ? _openStandardMode : _showLanguagePickerSheet,
            borderRadius: BorderRadius.circular(15),
            child: Ink(
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF8520), Color(0xFFF26718)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _kOrange.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  isStandard ? 'Lancer une session' : 'Voir les thèmes',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final navigationProvider = context.watch<NavigationProvider>();
    final firstName =
        session.user?.firstName ?? LocalStorage.getUserName() ?? "Apprenant";

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12,
        MediaQuery.of(context).padding.top + 8,
        12,
        16,
      ),
      decoration: const BoxDecoration(
        color: _kOrange,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Text(
                            "Ti",
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 1,
                              letterSpacing: -2.2,
                              color: Colors.green,
                            ),
                          ),
                          Text(
                            "Bi",
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 1,
                              letterSpacing: -2.2,
                              color: _kOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 5,
                      height: 25,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Les langues du Burkina,\nnotre richesse !",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Obx(() {
                final count = _notifCtrl.unreadCount.value;
                return GestureDetector(
                  onTap: () => Get.toNamed('/notifications'),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color:
                                const Color(0xFF2F3E4E).withValues(alpha: 0.18),
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: Color(0xFF2C3A4A),
                          size: 26,
                        ),
                      ),
                      if (count > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF26B2B),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: Text(
                              count > 99 ? '99+' : '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                "Salut,",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1.08,
                ),
              ),
              Text(
                " $firstName",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1.08,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            "Prêt à continuer ton apprentissage ?",
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _buildStatChip(
                  Icons.home_rounded,
                  "Accueil",
                  selected: navigationProvider.currentIndex == 0,
                  onTap: () => navigationProvider.setCurrentIndex(0),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildStatChip(
                  Icons.emoji_events_rounded,
                  "Progression",
                  selected: navigationProvider.currentIndex == 2,
                  onTap: () => navigationProvider.setCurrentIndex(2),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildStatChip(
                  Icons.person_rounded,
                  "Profil",
                  selected: navigationProvider.currentIndex == 3,
                  onTap: () => navigationProvider.setCurrentIndex(3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  //------------------------------------------------------------------------

  Widget _buildStatChip(
    IconData icon,
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    final fg = label == "Profil" || label == "Progression"
        ? Colors.white
        : selected
            ? _kOrange
            : const Color(0xFF2C3A4A);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFB56E),
          borderRadius: BorderRadius.circular(18),
          border: selected
              ? Border.all(color: const Color(0xFF9C3F00), width: 1.5)
              : null,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: fg,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Mes langues ──────────────────────────────────────────────────────────

  Widget _buildLanguageSection() {
    if (_hasProgressError) {
      return _buildErrorWidget(
        icon: Icons.wifi_off_rounded,
        message: _progressErrorMsg,
        onRetry: _loadProgressSafe,
      );
    }

    return Obx(() {
      if (progressCtrl.isLoading.value) return _buildLangSkeleton();

      final entries = progressCtrl.progressList;
      if (entries.isEmpty) return _buildNoLanguageCard();

      if (entries.length == 1) return _buildLangCard(entries.first);

      return Column(
        children: [
          SizedBox(
            height: 100,
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (i) => _currentLangPage.value = i,
              itemCount: entries.length,
              itemBuilder: (_, i) => Padding(
                padding:
                    EdgeInsets.only(right: i < entries.length - 1 ? 10 : 0),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: _buildLangCard(entries[i]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Obx(() => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  entries.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _currentLangPage.value == i ? 22 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _currentLangPage.value == i
                          ? _kOrange
                          : _kOrange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              )),
        ],
      );
    });
  }

  Widget _buildErrorWidget({
    required IconData icon,
    required String message,
    required VoidCallback onRetry,
    Color color = const Color(0xFFE53E3E),
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.card(_ctx),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary(_ctx),
                height: 1.5),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text("Réessayer"),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kGreen,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLangCard(UserProgressEntry entry) {
    final levelThemes = _themesByLevel[entry.level.id];
    final levelModules = _levelModuleProgressByLevel[entry.level.id];
    final int pctInt;
    if (levelThemes != null && levelThemes.isNotEmpty) {
      final sum = levelThemes.fold<num>(
          0,
          (acc, t) =>
              acc + (t.progressPercentage ?? (t.isCompleted ? 100 : 0)));
      pctInt = (sum / levelThemes.length).round().clamp(0, 100);
    } else {
      final int totalModules;
      final int completedModules;
      if (levelModules != null) {
        totalModules = levelModules.modules.length;
        completedModules =
            levelModules.modules.where((m) => m.isCompleted).length;
      } else {
        totalModules = entry.level.totalModules;
        completedModules = entry.level.completedModules;
      }
      pctInt = totalModules > 0
          ? ((completedModules / totalModules) * 100).round()
          : 0;
    }
    final pct = (pctInt / 100.0).clamp(0.0, 1.0);
    final code = entry.language.code.toUpperCase();
    final shortCode = code.length >= 2 ? code.substring(0, 2) : code;
    // final currentTheme = _currentThemeByLevel[entry.level.id]?.title;
    // final currentStep = entry.step?.title;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.card(_ctx),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kOrange.withValues(alpha: 0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF922E), Color(0xFFF2691C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: _kOrange.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  shortCode,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      entry.language.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.textPrimary(_ctx),
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _kOrange.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: _kOrange.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Text(
                        entry.level.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kOrange,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        value: pct,
                        strokeWidth: 3.2,
                        backgroundColor: _kOrange.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation(_kOrange),
                      ),
                    ),
                    Text(
                      '$pctInt%',
                      style: const TextStyle(
                          color: _kOrange,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
            ],
          ),
          /*
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 5,
              backgroundColor: _kOrange.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation(_kOrange),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                currentTheme != null
                    ? Icons.menu_book_rounded
                    : Icons.flag_outlined,
                color: AppColors.textSecondary(_ctx),
                size: 13,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  currentTheme ??
                      (currentStep?.isNotEmpty == true
                          ? currentStep!
                          : "Continue ton aventure !"),
                  style: TextStyle(
                      color: AppColors.textSecondary(_ctx), fontSize: 11.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          */
        ],
      ),
    );
  }

  Widget _buildNoLanguageCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.card(_ctx),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _kGreen.withValues(alpha: 0.12), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: AppColors.shadow(_ctx),
              blurRadius: 16,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                _kGreen.withValues(alpha: 0.10),
                _kOrange.withValues(alpha: 0.08),
              ]),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.language_rounded, size: 38, color: _kGreen),
          ),
          const SizedBox(height: 14),
          Text("Aucune langue en cours",
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.textPrimary(_ctx))),
          const SizedBox(height: 6),
          Text("Commence par choisir une langue à apprendre",
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textSecondary(_ctx), fontSize: 13)),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _showAddLanguageSheet,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text("Choisir une langue"),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kOrange,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLangSkeleton() {
    return Shimmer.fromColors(
      baseColor: AppColors.cardAlt(_ctx),
      highlightColor: AppColors.card(_ctx),
      child: Container(
        width: double.infinity,
        height: 170,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(width: 120, height: 16, color: Colors.white),
                      const SizedBox(height: 8),
                      Container(width: 70, height: 12, color: Colors.white),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              height: 8,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 16),
            Container(width: 150, height: 12, color: Colors.white),
          ],
        ),
      ),
    );
  }

  // ─── Modes d'apprentissage ────────────────────────────────────────────────
  // Standard : contenu poussé session par session, sans liste de thèmes
  // (données moquées pour l'instant, voir StandardContentService).
  // Personnalisé : parcours structuré thèmes → sous-thèmes.

  Widget _buildLearningModes() {
    return Obx(() {
      final entries = progressCtrl.progressList;
      final entry = entries.isEmpty
          ? null
          : entries[_currentLangPage.value.clamp(0, entries.length - 1)];

      final nextSession =
          entry == null ? null : _nextStandardByLanguage[entry.language.id];
      final themes = entry == null ? null : _themesByLevel[entry.level.id];
      final currentTheme =
          entry == null ? null : _currentThemeByLevel[entry.level.id];
      final personalizedInfo = currentTheme != null && currentTheme.isStarted
          ? currentTheme.title
          : '${themes?.length ?? 0} thèmes à explorer';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.isDark(_ctx)
                  ? AppColors.cardAlt(_ctx)
                  : const Color(0xFFFFF1E4),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildLearningModeTab(
                    label: 'Standard',
                    icon: Icons.school_rounded,
                    color: _kOrange,
                    index: 0,
                  ),
                ),
                Expanded(
                  child: _buildLearningModeTab(
                    label: 'Personnalisé',
                    icon: Icons.tune_rounded,
                    color: _kOrange,
                    index: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: _selectedLearningMode == 0
                ? KeyedSubtree(
                    key: const ValueKey('standard'),
                    child: _buildModeCard(
                      leading: const ZakiMascot(
                        mood: ZakiMood.happy,
                        size: ZakiSize.md,
                      ),
                      title: 'Laisse-toi guider',
                      description:
                          'TiBi te propose du contenu progressivement, pour t’aider à apprendre à ton rythme.',
                      infoLabel: 'Prochaine session :',
                      info: nextSession?.title ??
                          'Des sessions prêtes à l’emploi',
                      infoDetail: nextSession == null
                          ? null
                          : '${nextSession.estimatedMinutes} min',
                    ),
                  )
                : KeyedSubtree(
                    key: const ValueKey('personalized'),
                    child: _buildModeCard(
                      leading: const ZakiMascot(
                        mood: ZakiMood.happy,
                        size: ZakiSize.md,
                      ),
                      title: 'Choisis ton parcours',
                      description:
                          'Explore les thèmes et sous-thèmes dans l’ordre qui te convient.',
                      infoLabel: currentTheme?.isStarted == true
                          ? 'Thème en cours :'
                          : 'Parcours disponible :',
                      info: personalizedInfo,
                      infoDetail: null,
                    ),
                  ),
          ),
        ],
      );
    });
  }

  Widget _buildLearningModeTab({
    required String label,
    required IconData icon,
    required Color color,
    required int index,
  }) {
    final isSelected = _selectedLearningMode == index;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _selectedLearningMode = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 36,
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFFFF8A24), Color(0xFFFF7018)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 17,
                  color:
                      isSelected ? Colors.white : AppColors.textPrimary(_ctx)),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color:
                      isSelected ? Colors.white : AppColors.textPrimary(_ctx),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required Widget leading,
    required String title,
    required String description,
    required String infoLabel,
    required String info,
    required String? infoDetail,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.isDark(_ctx)
                ? const Color(0xFF1F2933)
                : const Color(0xFFEAF7FC),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 100,
                height: 82,
                child: leading,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary(_ctx),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.3,
                        color: AppColors.textSecondary(_ctx),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.card(_ctx),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kOrange.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _kOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: _kOrange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      infoLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kOrange,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            info,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textPrimary(_ctx),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (infoDetail != null) ...[
                          const SizedBox(width: 5),
                          Text(
                            '· $infoDetail',
                            style: TextStyle(
                              color: AppColors.textSecondary(_ctx),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _kOrange.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: _kOrange,
                  size: 21,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openStandardMode() async {
    final entry = _currentEntryOrNotify();
    if (entry == null) return;
    await Get.to(
      () => StandardSessionPage(
        languageId: entry.language.id,
        languageName: entry.language.name,
      ),
      transition: Transition.downToUp,
    );
    _loadNextStandardSession(entry.language.id, entry.language.name);
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_kOrange, _kOrange],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Text(title,
            style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary(_ctx))),
      ],
    );
  }

  Widget _buildSectionTitleLangue(String title, String subtitle) {
    return Obx(() {
      final enrolledLanguageIds =
          progressCtrl.progressList.map((entry) => entry.language.id).toSet();
      final allLanguagesSelected = _languagesCtrl.allLanguages.isNotEmpty &&
          _languagesCtrl.allLanguages
              .every((language) => enrolledLanguageIds.contains(language.id));
      final actionLabel = allLanguagesSelected ? 'Voir tout' : subtitle;

      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_kOrange, _kOrange],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Text(title,
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary(_ctx))),
            ],
          ),
          if (controller.user.value?.accountType != 'sub_account_learner')
            GestureDetector(
              onTap: allLanguagesSelected
                  ? _showAllLanguagesSheet
                  : _showAddLanguageSheet,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.cardAlt(_ctx),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel,
                      style: const TextStyle(
                        color: _kOrange,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      allLanguagesSelected
                          ? Icons.chevron_right_rounded
                          : Icons.add_rounded,
                      color: _kOrange,
                      size: 15,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }

  // ─── Add language bottom sheet ────────────────────────────────────────────

  void _showAllLanguagesSheet() {
    final entries = progressCtrl.progressList.toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Container(
          height: MediaQuery.of(sheetContext).size.height * 0.82,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: BoxDecoration(
            color: AppColors.bg(sheetContext),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider(sheetContext),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Mes langues',
                  style: TextStyle(
                    color: AppColors.textPrimary(sheetContext),
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_context, _index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (_, index) => _buildLangCard(entries[index]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddLanguageSheet() {
    final langCtrl = Get.isRegistered<LanguagesController>()
        ? Get.find<LanguagesController>()
        : Get.put(LanguagesController());

    langCtrl.selectedLanguage.value = null;
    langCtrl.selectedLevel.value = null;
    langCtrl.languageLevels.clear();
    langCtrl.loadAllLanguages();

    final enrolledIds =
        progressCtrl.progressList.map((e) => e.language.id).toSet();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddLanguageSheet(
        langCtrl: langCtrl,
        enrolledIds: enrolledIds,
        onSuccess: (String languageId) async {
          Get.snackbar(
            'Langue ajoutée',
            'Chargement en cours…',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: _kGreen,
            colorText: Colors.white,
            margin: const EdgeInsets.all(16),
            borderRadius: 16,
            icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
            duration: const Duration(seconds: 12),
          );
          // Poll silencieux — ne touche ni isLoading ni progressList.
          // On attend que le backend inscrive la nouvelle langue.
          bool found = false;
          for (int i = 0; i < 10; i++) {
            await Future.delayed(const Duration(milliseconds: 1500));
            final snapshot = await progressCtrl.fetchSilent();
            if (snapshot != null &&
                snapshot.any((e) => e.language.id == languageId)) {
              found = true;
              break;
            }
          }
          Get.closeCurrentSnackbar();
          if (found) {
            Get.snackbar(
              'Langue ajoutée',
              'La nouvelle langue est maintenant disponible.',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: _kGreen,
              colorText: Colors.white,
              margin: const EdgeInsets.all(16),
              borderRadius: 16,
              icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
              duration: const Duration(seconds: 3),
            );
          }
          Get.offAllNamed('/HomeScreen');
        },
      ),
    );
  }

  // ─── Language picker bottom sheet ─────────────────────────────────────────

  void _navigateToThemes(UserProgressEntry entry) {
    session.selectedLanguageId.value = entry.language.id;
    session.selectedLevelId.value = entry.level.id;
    if (Get.isRegistered<HomeController>()) {
      Get.delete<HomeController>(force: true);
    }
    Get.to(
      () => const HomePage(),
      arguments: {
        'languageId': entry.language.id,
        'levelId': entry.level.id,
      },
    );
  }

  void _showLanguagePickerSheet() {
    final entry = _currentEntryOrNotify();
    if (entry != null) _navigateToThemes(entry);
  }

  // Langue actuellement visible dans le PageView, ou null (avec un message
  // à l'utilisateur) si les langues sont en chargement, en erreur ou absentes.
  UserProgressEntry? _currentEntryOrNotify() {
    if (progressCtrl.isLoading.value) {
      Get.snackbar(
        'Chargement...',
        'Tes langues sont en cours de chargement.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        backgroundColor: _kOrange,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 16,
      );
      return null;
    }

    if (_hasProgressError) {
      Get.snackbar(
        'Erreur de chargement',
        _progressErrorMsg,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFE53E3E),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 16,
        mainButton: TextButton(
          onPressed: () {
            Get.closeCurrentSnackbar();
            _loadProgressSafe();
          },
          child: const Text('Réessayer',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      );
      return null;
    }

    final entries = progressCtrl.progressList;

    if (entries.isEmpty) {
      Get.snackbar(
        'Aucune langue inscrite',
        'Tu n\'as pas encore de langue assignée.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 16,
      );
      return null;
    }

    return entries[_currentLangPage.value.clamp(0, entries.length - 1)];
  }
}

// ─── Add Language Bottom Sheet ───────────────────────────────────────────────

class _AddLanguageSheet extends StatefulWidget {
  final LanguagesController langCtrl;
  final Set<String> enrolledIds;
  final void Function(String languageId) onSuccess;

  const _AddLanguageSheet({
    required this.langCtrl,
    required this.enrolledIds,
    required this.onSuccess,
  });

  @override
  State<_AddLanguageSheet> createState() => _AddLanguageSheetState();
}

class _AddLanguageSheetState extends State<_AddLanguageSheet> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 32),
      child: _step == 0 ? _buildLanguageStep() : _buildLevelStep(),
    );
  }

  Widget _buildDragHandle(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.divider(context),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildLanguageStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDragHandle(context),
        const SizedBox(height: 18),
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kOrange, _kOrange],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              "Ajouter une langue",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary(context)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Text(
            "Choisis la langue que tu veux apprendre",
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
          ),
        ),
        const SizedBox(height: 18),
        Obx(() {
          if (widget.langCtrl.isLoading.value) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child:
                    CircularProgressIndicator(color: _kGreen, strokeWidth: 2.5),
              ),
            );
          }
          if (widget.langCtrl.allLanguages.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.language_rounded,
                        size: 40, color: Colors.grey.shade300),
                    const SizedBox(height: 10),
                    Text(
                      "Aucune langue disponible",
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    ),
                  ],
                ),
              ),
            );
          }
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.langCtrl.allLanguages.length,
              itemBuilder: (_, i) {
                final lang = widget.langCtrl.allLanguages[i];
                final isEnrolled = widget.enrolledIds.contains(lang.id);
                final code = lang.code.toUpperCase();
                final shortCode =
                    code.length >= 2 ? code.substring(0, 2) : code;
                final colors = _langColors(lang.name);
                final c1 = colors[0];
                return GestureDetector(
                  onTap: isEnrolled
                      ? null
                      : () async {
                          widget.langCtrl.languageLevels.clear();
                          final ok =
                              await widget.langCtrl.selectLanguageOnly(lang);
                          if (!ok) return;
                          await widget.langCtrl.loadLanguageLevels();
                          if (mounted) setState(() => _step = 1);
                        },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isEnrolled
                          ? _kGreen.withValues(alpha: 0.05)
                          : AppColors.card(context),
                      borderRadius: BorderRadius.circular(20),
                      border: isEnrolled
                          ? Border.all(color: _kGreen, width: 1.8)
                          : null,
                      boxShadow: isEnrolled
                          ? []
                          : [
                              BoxShadow(
                                color: c1.withValues(alpha: 0.10),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isEnrolled
                                  ? [_kOrange, _kOrange]
                                  : [c1, c1.withValues(alpha: 0.72)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: isEnrolled
                              ? const Icon(Icons.check_rounded,
                                  color: Colors.white, size: 22)
                              : Text(shortCode,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(lang.name,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: isEnrolled
                                          ? _kGreen
                                          : AppColors.textPrimary(context))),
                              const SizedBox(height: 2),
                              if (isEnrolled)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: _kGreen.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    "Déjà inscrit",
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: _kGreen,
                                        fontWeight: FontWeight.w600),
                                  ),
                                )
                              else if (lang.description.isNotEmpty)
                                Text(lang.description,
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[500]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        if (!isEnrolled)
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _kGreen.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.chevron_right_rounded,
                                color: _kGreen, size: 20),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLevelStep() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDragHandle(context),
        const SizedBox(height: 18),
        Row(
          children: [
            GestureDetector(
              onTap: () => setState(() => _step = 0),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.07),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(Icons.arrow_back_ios_new,
                    size: 16, color: AppColors.textPrimary(context)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Obx(() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Choisir un niveau",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary(context)),
                      ),
                      Text(
                        widget.langCtrl.selectedLanguage.value?.name ?? '',
                        style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary(context)),
                      ),
                    ],
                  )),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Obx(() {
          if (widget.langCtrl.isLoadingLevels.value) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child:
                    CircularProgressIndicator(color: _kGreen, strokeWidth: 2.5),
              ),
            );
          }
          final levels = widget.langCtrl.languageLevels;
          if (levels.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(Icons.bar_chart_rounded,
                        size: 40, color: Colors.grey.shade300),
                    const SizedBox(height: 10),
                    Text(
                      "Aucun niveau disponible",
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    ),
                  ],
                ),
              ),
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.35,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: levels.length,
                  itemBuilder: (_, i) {
                    final level = levels[i];
                    final levelId = level is Map
                        ? level['id']?.toString() ?? ''
                        : level?.id?.toString() ?? '';
                    final levelName = level is Map
                        ? level['name']?.toString() ?? 'Niveau'
                        : level?.name?.toString() ?? 'Niveau';
                    return Obx(() {
                      final sel = widget.langCtrl.selectedLevel.value;
                      final selId = sel == null
                          ? ''
                          : sel is Map
                              ? sel['id']?.toString() ?? ''
                              : sel?.id?.toString() ?? '';
                      final isSelected = selId == levelId && levelId.isNotEmpty;
                      return GestureDetector(
                        onTap: () =>
                            widget.langCtrl.selectedLevel.value = level,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? _kGreen.withValues(alpha: 0.07)
                                : AppColors.card(context),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected ? _kGreen : Colors.transparent,
                              width: 2,
                            ),
                            boxShadow: isSelected
                                ? []
                                : [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? const LinearGradient(
                                          colors: [_kGreen, _kGreenDark],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        )
                                      : null,
                                  color: isSelected
                                      ? null
                                      : AppColors.cardAlt(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.grey[400],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  levelName,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? _kGreen
                                        : AppColors.textPrimary(context),
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(Icons.check_circle_rounded,
                                    color: _kGreen, size: 22),
                            ],
                          ),
                        ),
                      );
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),
              Obx(() => SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: widget.langCtrl.isLoading.value ||
                              widget.langCtrl.selectedLevel.value == null
                          ? null
                          : () async {
                              final langId =
                                  widget.langCtrl.selectedLanguage.value?.id ??
                                      '';
                              final ok = await widget.langCtrl
                                  .addLanguageLevelToList();
                              if (ok && mounted) {
                                Navigator.of(context).pop();
                                widget.onSuccess(langId);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kOrange,
                        disabledBackgroundColor: Colors.grey.shade200,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: widget.langCtrl.isLoading.value
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Text(
                              "Confirmer",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15),
                            ),
                    ),
                  )),
            ],
          );
        }),
      ],
    );
  }
}
