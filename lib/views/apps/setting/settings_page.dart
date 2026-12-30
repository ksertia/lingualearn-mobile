import 'package:tibi/controller/apps/settings/settings_controller.dart';
import 'package:tibi/helpers/constant/images.dart';
import 'package:tibi/helpers/storage/local_storage.dart';
import 'package:tibi/helpers/theme/app_colors.dart';
import 'package:tibi/helpers/theme/app_notifier.dart';
import 'package:tibi/helpers/utils/ui_mixins.dart';
import 'package:tibi/views/apps/setting/widget/contact_support.dart';
import 'package:tibi/views/apps/setting/widget/help.dart';
import 'package:tibi/views/apps/setting/widget/logout_bottom_sheet.dart';
import 'package:tibi/views/apps/setting/widget/abonnement/subsciption_plan.dart';
import 'package:tibi/views/apps/profile/edit_profile.dart';
import 'package:tibi/views/apps/setting/connected_devices_page.dart';
import 'package:tibi/views/ui/apploader.dart';
import 'package:tibi/widgets/bottom_bar/navigation_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

const Color _kGreen = Color(0xFF188329);
const Color _kOrange = Color(0xFFF27F22);
const Color _kOrangeDark = Color(0xFFD9620F);

class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen>
    with SingleTickerProviderStateMixin, UIMixin {
  final controller = Get.put(SettingsController());

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Consumer<AppNotifier>(
        builder: (_, value, child) => Scaffold(
          body: Obx(() {
            if (controller.isLoading.value && controller.user.value == null) {
              return const AppLoader();
            }

            final user = controller.user.value;
            final bool isSub = user?.accountType == 'sub_account_learner';
            final bool isDark = AppColors.isDark(context);
            final Color bg = AppColors.bg(context);
            final Color cardBg = AppColors.card(context);
            final Color textPrimary = AppColors.textPrimary(context);
            final Color textSecondary = AppColors.textSecondary(context);
            final Color dividerColor = AppColors.divider(context);

            return Stack(
              children: [
                Container(color: bg),
                ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildHeader(user, isSub),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),

                          // ── Premium banner ─────────────────────────────
                          if (!isSub) ...[
                            _buildPremiumBanner(),
                            const SizedBox(height: 24),
                          ],

                          // ── Préférences ────────────────────────────────
                          _buildSectionTitle('Préférences', isDark),
                          const SizedBox(height: 10),
                          _buildCard(cardBg, [
                            _buildLanguageItem(
                                textPrimary, textSecondary, dividerColor),
                            _buildDarkModeItem(textPrimary),
                          ]),

                          const SizedBox(height: 24),

                          // ── Compte ─────────────────────────────────────
                          if (!isSub) ...[
                            _buildSectionTitle('Compte', isDark),
                            const SizedBox(height: 10),
                            _buildCard(cardBg, [
                              _buildItem(
                                icon: Icons.people_rounded,
                                iconBg: const Color(0xFFEDE9FF),
                                iconColor: const Color(0xFF7C3AED),
                                title: 'Rattacher un compte',
                                textColor: textPrimary,
                                dividerColor: dividerColor,
                                showDivider: true,
                                onTap: () => Get.toNamed('/souscomptes'),
                              ),
                              _buildItem(
                                icon: Icons.credit_card_rounded,
                                iconBg: const Color(0xFFFFF3E0),
                                iconColor: _kOrange,
                                title: 'Gérer mon abonnement',
                                textColor: textPrimary,
                                dividerColor: dividerColor,
                                showDivider: true,
                                onTap: () =>
                                    Get.toNamed('/subscription_details'),
                              ),
                              _buildItem(
                                icon: Icons.handshake_rounded,
                                iconBg: const Color(0xFFDCFCE7),
                                iconColor: _kGreen,
                                title: 'Système de parrainage',
                                textColor: textPrimary,
                                dividerColor: dividerColor,
                                showDivider: false,
                                onTap: () => Get.toNamed('/partenaire'),
                              ),
                            ]),
                            const SizedBox(height: 24),
                          ],

                          // ── Sécurité ───────────────────────────────────
                          _buildSectionTitle('Sécurité', isDark),
                          const SizedBox(height: 10),
                          _buildCard(cardBg, [
                            _buildItem(
                              icon: Icons.devices_rounded,
                              iconBg: const Color(0xFFE0F2FE),
                              iconColor: const Color(0xFF0EA5E9),
                              title: 'Appareils connectés',
                              textColor: textPrimary,
                              dividerColor: dividerColor,
                              showDivider: !isSub,
                              onTap: () =>
                                  Get.to(() => const ConnectedDevicesPage()),
                            ),
                            if (!isSub)
                              _buildItem(
                                icon: Icons.lock_rounded,
                                iconBg: const Color(0xFFFFE4E4),
                                iconColor: const Color(0xFFEF4444),
                                title: 'Changer le mot de passe',
                                textColor: textPrimary,
                                dividerColor: dividerColor,
                                showDivider: false,
                                onTap: () =>
                                    Get.toNamed('/change_password'),
                              ),
                          ]),

                          const SizedBox(height: 24),

                          // ── Support ────────────────────────────────────
                          _buildSectionTitle('Support', isDark),
                          const SizedBox(height: 10),
                          _buildCard(cardBg, [
                            _buildItem(
                              icon: Icons.help_outline_rounded,
                              iconBg: const Color(0xFFEDE9FF),
                              iconColor: const Color(0xFF7C3AED),
                              title: "Centre d'aide",
                              textColor: textPrimary,
                              dividerColor: dividerColor,
                              showDivider: true,
                              onTap: () => Get.to(() => const HelpPage()),
                            ),
                            _buildItem(
                              icon: Icons.chat_bubble_outline_rounded,
                              iconBg: const Color(0xFFE0F2FE),
                              iconColor: const Color(0xFF0EA5E9),
                              title: 'Contacter le support',
                              textColor: textPrimary,
                              dividerColor: dividerColor,
                              showDivider: true,
                              onTap: () =>
                                  Get.to(() => const ContactSupportPage()),
                            ),
                          ]),

                          const SizedBox(height: 24),

                          // ── Déconnexion ────────────────────────────────
                          Row(
                            children: [
                              Expanded(child: _buildLogoutButton()),
                              const SizedBox(width: 12),
                              Expanded(
                                child: controller
                                            .user.value?.deletionRequestedAt !=
                                        null
                                    ? _buildCancelAccountDeletionButton()
                                    : _buildDeleteAccountButton(),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),
                          Center(
                            child: Text(
                              'TiBi v1.0.0',
                              style: TextStyle(
                                fontSize: 12,
                                color: textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ],
                ),

                // Loading overlay
                if (controller.isLoading.value)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.35),
                      child: const Center(
                          child: CircularProgressIndicator(color: _kOrange)),
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Future<void> _openProfileEditor() async {
    await Get.to(
      () => ProfileDetails(
        returnToPreviousScreen: true,
        initialUser: controller.user.value,
      ),
    );
    await controller.fetchUserProfile();
  }

  // ── Header ──────────────────────────────────────────────────────────────────

  Widget _buildHeader(dynamic user, bool isSub) {
    String name;
    if (user == null) {
      name = LocalStorage.getUserName() ?? 'Apprenant';
    } else if (!isSub) {
      final profileName =
          '${user.firstName ?? ''} ${user.lastName ?? ''}'.trim();
      final savedName = LocalStorage.getUserName();
      final hasFreshName =
          profileName.isNotEmpty && profileName != (user.username ?? '');
      final hasSavedName =
          savedName != null && savedName.isNotEmpty && savedName != 'Apprenant';
      if (hasFreshName) {
        name = profileName;
      } else if (hasSavedName) {
        name = savedName;
      } else {
        name = user.username ?? 'Apprenant';
      }
    } else {
      name = user.username ?? LocalStorage.getUserName() ?? 'Apprenant';
    }

    final String subtitle = user?.email ?? user?.phone ?? '';
    final String accountLabel = isSub ? 'Sous-compte' : 'Apprenant';

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_kOrange, _kOrangeDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Cercles décoratifs en fond.
            Positioned(top: -50, right: -30, child: _headerBlob(150, 0.10)),
            Positioned(bottom: -60, right: 80, child: _headerBlob(110, 0.07)),
            Positioned(top: 40, left: -40, child: _headerBlob(80, 0.06)),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.of(context).padding.top + 10,
                20,
                22,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Barre du haut : retour + titre de la page
                  Row(
                    children: [
                      _buildBackButton(),
                      const SizedBox(width: 12),
                      const Text(
                        'Paramètres',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildProfileCard(name, subtitle, accountLabel, isSub),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Onglet de l'accueil → revient au tableau de bord ; page ouverte par
  // route (/settingScreen) → simple retour.
  Widget _buildBackButton() {
    return GestureDetector(
      onTap: () {
        final inTabs =
            context.findAncestorWidgetOfExactType<IndexedStack>() != null;
        if (inTabs) {
          context.read<NavigationProvider>().goToDashboard();
        } else {
          Get.back();
        }
      },
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1),
        ),
        child: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 17),
      ),
    );
  }

  Widget _headerBlob(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }

  // Carte profil translucide : avatar, nom, contact et type de compte.
  Widget _buildProfileCard(
      String name, String subtitle, String accountLabel, bool isSub) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(22),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.28), width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white.withValues(alpha: 0.20),
              backgroundImage: AssetImage(Images.avatars[2]),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.80),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSub
                            ? Icons.person_outline_rounded
                            : Icons.school_rounded,
                        color: _kOrangeDark,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        accountLabel,
                        style: const TextStyle(
                          color: _kOrangeDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: IconButton(
              tooltip: 'Modifier mon profil',
              onPressed: _openProfileEditor,
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.edit_rounded),
              color: Colors.white,
              iconSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  // ── Premium banner ─────────────────────────────────────────────────────────

  Widget _buildPremiumBanner() {
    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const SubscriptionPlansPage(isBottomSheet: true),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF27F22), Color(0xFFD95E00)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF27F22).withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.workspace_premium_rounded,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Passez au Premium',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Accès illimité à tous les parcours.',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30), width: 1),
              ),
              child: const Text(
                'Voir',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section title ──────────────────────────────────────────────────────────

  Widget _buildSectionTitle(String title, bool isDark) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_kOrange, _kOrange],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: isDark ? Colors.white70 : const Color(0xFF1A1A1A),
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  // ── Card container ─────────────────────────────────────────────────────────

  Widget _buildCard(Color bg, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  // ── Generic item ───────────────────────────────────────────────────────────

  Widget _buildItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    String? subtitle,
    required Color textColor,
    required Color dividerColor,
    required bool showDivider,
    required VoidCallback? onTap,
    bool showArrow = true,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                              color: textColor.withValues(alpha: 0.50),
                              fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                if (showArrow)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: iconColor.withValues(alpha: 0.70),
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.only(left: 70),
            child: Divider(height: 1, color: dividerColor),
          ),
      ],
    );
  }

  // ── Language item ──────────────────────────────────────────────────────────

  Widget _buildLanguageItem(
      Color textColor, Color subtitleColor, Color dividerColor) {
    return Column(
      children: [
        InkWell(
          onTap: () => Get.toNamed('/selectLanguageScreen'),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.translate_rounded,
                      color: Color(0xFF0EA5E9), size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Langue',
                    style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getCurrentLanguageName(),
                    style: const TextStyle(
                        color: _kOrange,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.chevron_right_rounded,
                      color: Color(0xFF0EA5E9), size: 18),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 70),
          child: Divider(height: 1, color: dividerColor),
        ),
      ],
    );
  }

  // ── Dark mode item ─────────────────────────────────────────────────────────

  Widget _buildDarkModeItem(Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.dark_mode_rounded,
                color: Color(0xFF334155), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Mode sombre',
              style: TextStyle(
                  color: textColor, fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: CupertinoSwitch(
              value: LocalStorage.getTheme() == 'Dark',
              activeTrackColor: _kOrange,
              onChanged: (val) {
                LocalStorage.setTheme(val ? 'Dark' : 'Light');
                Provider.of<AppNotifier>(context, listen: false).changeTheme();
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Logout button (standalone) ─────────────────────────────────────────────

  Widget _buildLogoutButton() {
    final textColor = AppColors.textPrimary(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: controller.isLoading.value ? null : () => _handleLogout(context),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border(context)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded,
                  color: AppColors.textSecondary(context), size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Se déconnecter',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteAccountButton() {
    final isDark = AppColors.isDark(context);
    final dangerColor =
        isDark ? const Color(0xFFFDA4AF) : const Color(0xFFBE123C);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: controller.isDeletingAccount.value
            ? null
            : () => _handleDeleteAccountRequest(context),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF4C1D2C) : const Color(0xFFFFE7EB),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: dangerColor.withValues(alpha: 0.32),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (controller.isDeletingAccount.value)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: dangerColor,
                  ),
                )
              else
                Icon(Icons.delete_outline_rounded,
                    color: dangerColor, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  controller.isDeletingAccount.value
                      ? 'Suppression...'
                      : 'Supprimer mon compte',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: dangerColor,
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCancelAccountDeletionButton() {
    final isDark = AppColors.isDark(context);
    const actionColor = Color(0xFF188329);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: controller.isCancelingDeletion.value
            ? null
            : _handleCancelAccountDeletion,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF153A28) : const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: actionColor.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (controller.isCancelingDeletion.value)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: actionColor,
                  ),
                )
              else
                const Icon(Icons.restore_rounded, color: actionColor, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  controller.isCancelingDeletion.value
                      ? 'Annulation...'
                      : 'Annuler la suppression',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: actionColor,
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleDeleteAccountRequest(BuildContext context) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: EdgeInsets.fromLTRB(
          20,
          24,
          20,
          MediaQuery.of(sheetContext).padding.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: AppColors.card(sheetContext),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Programmer la suppression du compte ?',
              style: TextStyle(
                color: AppColors.textPrimary(sheetContext),
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'La demande sera enregistrée maintenant. Ton compte restera '
              'actif et tu pourras continuer à l’utiliser ou annuler la '
              'demande pendant 30 jours. Après ce délai, la suppression sera '
              'définitive et les données personnelles seront anonymisées.',
              style: TextStyle(
                color: AppColors.textSecondary(sheetContext),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF6B7280),
                      side: const BorderSide(color: Color(0xFFD1D5DB)),
                    ),
                    child: const Text('Non'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE11D48),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Oui, programmer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await controller.onDeleteAccount();
  }

  Future<void> _handleCancelAccountDeletion() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: EdgeInsets.fromLTRB(
          20,
          24,
          20,
          MediaQuery.of(sheetContext).padding.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: AppColors.card(sheetContext),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Annuler la suppression du compte ?',
              style: TextStyle(
                color: AppColors.textPrimary(sheetContext),
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'La demande sera annulée et ton compte restera actif.',
              style: TextStyle(
                color: AppColors.textSecondary(sheetContext),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF6B7280),
                      side: const BorderSide(color: Color(0xFFD1D5DB)),
                    ),
                    child: const Text('Non'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF188329),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Oui, annuler'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await controller.onCancelAccountDeletion();
  }

  // ── Logout handler ─────────────────────────────────────────────────────────

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LogoutDeleteBottomSheet(
        title: 'Déconnexion',
        subTitle: 'Êtes-vous sûr de vouloir vous déconnecter ?',
      ),
    );
    if (confirmed == true) await controller.onLogout();
  }

  String _getCurrentLanguageName() {
    switch (controller.selectedLanguageIndex.value) {
      case 0:
        return 'Français';
      case 1:
        return 'Anglais';
      case 2:
        return 'Mooré';
      case 3:
        return 'Dioula';
      default:
        return 'Français';
    }
  }
}
