import 'package:tibi/controller/apps/settings/child_language_assign_controller.dart';
import 'package:tibi/helpers/theme/app_colors.dart';
import 'package:tibi/models/child_model.dart';
import 'package:tibi/models/language_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

const Color _kGreen = Color(0xFF188329);
const Color _kOrange = Color(0xFFF27F22);
const Color _kblack = Color(0xFF374151);

class _LevelMeta {
  final Color color;
  final IconData icon;
  final String label;
  const _LevelMeta(this.color, this.icon, this.label);
}

const _levelMeta = [
  _LevelMeta(_kblack, Icons.grass_rounded, 'Niveau de base'),
  _LevelMeta(_kOrange, Icons.park_rounded, 'Niveau intermédiaire'),
  _LevelMeta(_kGreen, Icons.forest_rounded, 'Niveau avancé'),
];

class ChildLanguagesPage extends StatefulWidget {
  final ChildModel child;
  const ChildLanguagesPage({super.key, required this.child});

  @override
  State<ChildLanguagesPage> createState() => _ChildLanguagesPageState();
}

class _ChildLanguagesPageState extends State<ChildLanguagesPage> {
  final ChildLanguageAssignController controller =
      Get.put(ChildLanguageAssignController());
  late BuildContext _ctx;

  String? selectedLanguageId;

  @override
  void initState() {
    super.initState();
    controller.fetchLanguages();
    controller.fetchEnrolledLanguages(widget.child.id);
    ever(controller.justAssigned, (bool assigned) {
      if (assigned) {
        controller.justAssigned.value = false;
        Get.key.currentState?.pop();
        Get.key.currentState?.pop();
      }
    });
  }

  String _childName() {
    final name = widget.child.displayName;
    return name.isNotEmpty ? name : 'compte enfant';
  }

  Future<void> _openLevelsBottomSheetForSelected() async {
    if (selectedLanguageId == null) return;
    final lang = controller.languages.firstWhere(
      (l) => l.id == selectedLanguageId,
      orElse: () => LanguageModel(id: '', name: '', code: '', isActive: false),
    );
    if (lang.id.isEmpty) return;
    await _openLevelsSheet(lang);
  }

  Future<void> _openLevelsSheet(LanguageModel language) async {
    if (language.id.isEmpty) return;
    controller.selectedLanguage.value = language;
    await controller.fetchLevels(language.id);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LevelsBottomSheet(
        controller: controller,
        childId: widget.child.id,
      ),
    );
  }

  Future<void> _confirmUnassign(LanguageModel language) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border(context),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Retirer cette langue ?',
                style: TextStyle(
                  color: AppColors.textPrimary(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Retirer ${language.name ?? 'cette langue'} du compte de ${_childName()} ?',
                style: TextStyle(
                  color: AppColors.textSecondary(context),
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary(context),
                        minimumSize: const Size.fromHeight(48),
                        side: BorderSide(color: AppColors.border(context)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Annuler'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Retirer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) {
      await controller.unassign(
        childId: widget.child.id,
        languageId: language.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _ctx = context;
    final topPad = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: AppColors.bgAlt(context),
      body: Column(
        children: [
          _buildHeader(topPad),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                children: [
                  Expanded(child: _buildLanguageList()),
                  _buildValidateButton(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────

  Widget _buildHeader(double topPad) {
    final name = _childName();

    return Container(
      padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kOrange, _kOrange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 34, height: 34),
              icon: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 15),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Gérer les langues',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 21,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Pour $name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Liste des langues ────────────────────────────────────────────────────────

  Widget _buildLanguageList() {
    return Obx(() {
      if (controller.isFetchingLanguages.value &&
          controller.languages.isEmpty) {
        return const Center(
            child:
                CircularProgressIndicator(color: _kOrange, strokeWidth: 2.5));
      }

      final list =
          controller.languages.where((l) => l.isActive == true).toList();

      if (list.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                    color: Color(0xFFF3F4F6), shape: BoxShape.circle),
                child: const Icon(Icons.language_rounded,
                    color: Color(0xFFD1D5DB), size: 38),
              ),
              const SizedBox(height: 14),
              const Text('Aucune langue disponible',
                  style: TextStyle(
                      color: Color(0xFF111827),
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
            ],
          ),
        );
      }

      final enrolled = list
          .where((l) => controller.enrolledLanguageIds.contains(l.id))
          .toList();
      final available = list
          .where((l) => !controller.enrolledLanguageIds.contains(l.id))
          .toList();

      return RefreshIndicator(
        color: _kOrange,
        onRefresh: controller.fetchLanguages,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            if (enrolled.isNotEmpty) ...[
              _sectionHeader('Déjà inscrit', _kGreen),
              const SizedBox(height: 10),
              ...enrolled.map((l) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _languageTile(l, isEnrolled: true),
                  )),
              const SizedBox(height: 14),
            ],
            if (available.isNotEmpty) ...[
              _sectionHeader('Langues disponibles', _kOrange),
              const SizedBox(height: 10),
              ...available.map((l) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _languageTile(l, isEnrolled: false),
                  )),
            ],
          ],
        ),
      );
    });
  }

  Widget _sectionHeader(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.9),
        ),
      ],
    );
  }

  Widget _languageTile(LanguageModel lang, {required bool isEnrolled}) {
    final isSelected = selectedLanguageId == lang.id;

    final Color borderColor = isSelected
        ? _kOrange
        : isEnrolled
            ? _kGreen.withValues(alpha: 0.40)
            : AppColors.border(_ctx);
    final Color nameColor = isSelected
        ? _kOrange
        : isEnrolled
            ? _kGreen
            : AppColors.textPrimary(_ctx);
    final Color iconBg = isSelected
        ? _kOrange.withValues(alpha: 0.09)
        : isEnrolled
            ? _kGreen.withValues(alpha: 0.08)
            : AppColors.cardAlt(_ctx);

    return GestureDetector(
      onTap: isEnrolled
          ? null
          : () => setState(() => selectedLanguageId = lang.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isEnrolled ? AppColors.cardAlt(_ctx) : AppColors.card(_ctx),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: isSelected ? 2 : 1.5),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? _kOrange.withValues(alpha: 0.14)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: isSelected ? 16 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Column(
            children: [
              // Barre couleur en haut si sélectionné
              if (isSelected)
                Container(
                  height: 3,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [_kOrange, _kOrange]),
                  ),
                ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    // Emoji dans carré arrondi
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: iconBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.language_rounded,
                        size: 26,
                        color: isSelected
                            ? _kOrange
                            : isEnrolled
                                ? _kGreen
                                : const Color(0xFF9CA3AF),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.name ?? 'Langue',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: nameColor),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            children: [
                              if (lang.code != null)
                                _chip(
                                  lang.code!.toUpperCase(),
                                  AppColors.cardAlt(_ctx),
                                  AppColors.textSecondary(_ctx),
                                ),
                              if (isEnrolled)
                                _chip('✓ Inscrit',
                                    _kGreen.withValues(alpha: 0.10), _kGreen),
                              if (isSelected)
                                _chip('Sélectionné',
                                    _kOrange.withValues(alpha: 0.10), _kOrange),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Indicateur droite
                    if (isSelected)
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_kOrange, _kOrange],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: _kOrange.withValues(alpha: 0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 3))
                          ],
                        ),
                        child: const Icon(Icons.check_rounded,
                            color: Colors.white, size: 15),
                      )
                    else if (isEnrolled)
                      Obx(() {
                        final isRemoving =
                            controller.removingLanguageIds.contains(lang.id);
                        return SizedBox(
                          width: 36,
                          height: 36,
                          child: IconButton(
                            tooltip: 'Retirer la langue',
                            padding: EdgeInsets.zero,
                            onPressed: isRemoving
                                ? null
                                : () => _confirmUnassign(lang),
                            icon: isRemoving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.redAccent,
                                    ),
                                  )
                                : const Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: Colors.redAccent,
                                    size: 24,
                                  ),
                          ),
                        );
                      })
                    else
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppColors.cardAlt(_ctx),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary(_ctx),
                          size: 18,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, color: textColor, fontWeight: FontWeight.w700)),
    );
  }

  // ── Bouton valider ───────────────────────────────────────────────────────────

  Widget _buildValidateButton() {
    final active = selectedLanguageId != null;
    return GestureDetector(
      onTap: active ? _openLevelsBottomSheetForSelected : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 54,
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [_kOrange, _kOrange],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight)
              : null,
          color: active ? null : const Color(0xFFEEEEEE),
          borderRadius: BorderRadius.circular(16),
          boxShadow: active
              ? [
                  BoxShadow(
                      color: _kOrange.withValues(alpha: 0.32),
                      blurRadius: 14,
                      offset: const Offset(0, 5))
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.layers_rounded,
                color: active ? Colors.white : Colors.grey.shade400, size: 20),
            const SizedBox(width: 8),
            Text(
              active ? 'Choisir un niveau' : 'Sélectionnez une langue',
              style: TextStyle(
                color: active ? Colors.white : Colors.grey.shade400,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bottom sheet : choix du niveau ──────────────────────────────────────────

class _LevelsBottomSheet extends StatelessWidget {
  final ChildLanguageAssignController controller;
  final String? childId;

  const _LevelsBottomSheet({required this.controller, required this.childId});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          // Header fixe
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Obx(() {
              final lang = controller.selectedLanguage.value;
              final langName = (lang?.name ?? '').toString();
              return Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF9E0),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: _kOrange.withValues(alpha: 0.22)),
                    ),
                    child: const Icon(Icons.layers_rounded,
                        color: _kOrange, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Choisir un niveau',
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary(context))),
                        if (langName.isNotEmpty)
                          Text(langName,
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF9CA3AF))),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(
                          color: Color(0xFFF3F4F6), shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded,
                          color: Color(0xFF9CA3AF), size: 17),
                    ),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(height: 16),
          // Contenu scrollable
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
              child: Obx(() {
                final lang = controller.selectedLanguage.value;
                final languageId = (lang?.id ?? '').toString();

                if (controller.isFetchingLevels.value) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: _kOrange, strokeWidth: 2.5)),
                  );
                }

                if (controller.levels.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Container(
                          width: 70,
                          height: 70,
                          decoration: const BoxDecoration(
                              color: Color(0xFFF3F4F6), shape: BoxShape.circle),
                          child: const Icon(Icons.layers_outlined,
                              color: Color(0xFFD1D5DB), size: 32),
                        ),
                        const SizedBox(height: 14),
                        const Text('Aucun niveau disponible',
                            style: TextStyle(
                                color: Color(0xFF6B7280),
                                fontWeight: FontWeight.w600,
                                fontSize: 14)),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    // Tuiles de niveaux
                    ...controller.levels.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final level = entry.value;
                      final id = level.id;
                      final name = (level.name ?? '').toString();
                      final desc = (level.description ?? '').toString();
                      final meta = _levelMeta[idx % _levelMeta.length];

                      return Obx(() {
                        final selected = controller.selectedLevelId.value == id;
                        return GestureDetector(
                          onTap: () => controller.selectedLevelId.value = id,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? _kOrange
                                    : const Color(0xFFEEEEEE),
                                width: selected ? 2 : 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: selected
                                      ? _kOrange.withValues(alpha: 0.14)
                                      : Colors.black.withValues(alpha: 0.04),
                                  blurRadius: selected ? 16 : 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Column(
                                children: [
                                  if (selected)
                                    Container(
                                      height: 3,
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [_kOrange, _kOrange],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        // Icône niveau
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? _kOrange
                                                : meta.color
                                                    .withValues(alpha: 0.10),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            boxShadow: selected
                                                ? [
                                                    BoxShadow(
                                                        color:
                                                            _kOrange.withValues(
                                                                alpha: 0.35),
                                                        blurRadius: 10,
                                                        offset:
                                                            const Offset(0, 4))
                                                  ]
                                                : [],
                                          ),
                                          alignment: Alignment.center,
                                          child: Icon(
                                            meta.icon,
                                            size: 22,
                                            color: selected
                                                ? Colors.white
                                                : meta.color,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name.isEmpty
                                                    ? 'Niveau ${idx + 1}'
                                                    : name,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: selected
                                                      ? _kOrange
                                                      : AppColors.textPrimary(
                                                          context),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              if (desc.trim().isNotEmpty)
                                                Text(desc,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 12,
                                                        color:
                                                            Color(0xFF9CA3AF),
                                                        height: 1.4))
                                              else
                                                Text(
                                                  meta.label,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: meta.color
                                                        .withValues(
                                                            alpha: 0.70),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        // Sélecteur
                                        if (selected)
                                          Container(
                                            width: 28,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              color: _kOrange,
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                    color: _kOrange.withValues(
                                                        alpha: 0.35),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 3))
                                              ],
                                            ),
                                            child: const Icon(
                                                Icons.check_rounded,
                                                color: Colors.white,
                                                size: 15),
                                          )
                                        else
                                          Container(
                                            width: 28,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color:
                                                      const Color(0xFFDDDDDD),
                                                  width: 2),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      });
                    }),

                    const SizedBox(height: 8),

                    // Bouton assigner
                    Obx(() {
                      final loading = controller.isAssigning.value;
                      final canAssign =
                          controller.selectedLevelId.value.isNotEmpty &&
                              !loading;
                      return GestureDetector(
                        onTap: canAssign
                            ? () async {
                                if (childId == null || childId!.isEmpty) return;
                                if (languageId.isEmpty) return;
                                final levelId =
                                    controller.selectedLevelId.value;
                                if (levelId.isEmpty) return;
                                await controller.assign(
                                  childId: childId!,
                                  languageId: languageId,
                                  levelId: levelId,
                                );
                              }
                            : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: canAssign
                                ? const LinearGradient(
                                    colors: [_kOrange, _kOrange],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  )
                                : null,
                            color: canAssign ? null : const Color(0xFFEEEEEE),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: canAssign
                                ? [
                                    BoxShadow(
                                        color: _kOrange.withValues(alpha: 0.32),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5))
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: loading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5, color: Colors.white))
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle_rounded,
                                          color: canAssign
                                              ? Colors.white
                                              : Colors.grey.shade400,
                                          size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        canAssign
                                            ? 'Assigner ce niveau'
                                            : 'Sélectionnez un niveau',
                                        style: TextStyle(
                                          color: canAssign
                                              ? Colors.white
                                              : Colors.grey.shade400,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
