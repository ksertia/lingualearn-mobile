import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:tibi/controller/apps/profile/profile_controller.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/helpers/theme/app_colors.dart';
import 'package:tibi/models/user_model.dart';

class ProfileDetails extends StatefulWidget {
  final bool returnToPreviousScreen;
  final UserModel? initialUser;

  const ProfileDetails({
    super.key,
    this.returnToPreviousScreen = false,
    this.initialUser,
  });

  @override
  State<ProfileDetails> createState() => _ProfileDetailsState();
}

class _ProfileDetailsState extends State<ProfileDetails> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.isRegistered<ProfileController>()
        ? Get.find<ProfileController>()
        : Get.put(ProfileController());

    final sessionUser = Get.isRegistered<SessionController>()
        ? Get.find<SessionController>().user
        : null;
    final profileUser = widget.initialUser;
    _controller.firstName.text = _firstAvailable(
      profileUser?.firstName,
      sessionUser?.firstName,
    );
    _controller.lastName.text = _firstAvailable(
      profileUser?.lastName,
      sessionUser?.lastName,
    );
    _controller.email.text = _firstAvailable(
      profileUser?.email,
      sessionUser?.email,
    );
    _controller.phoneNumber.text = _firstAvailable(
      profileUser?.phone,
      sessionUser?.phone,
    );
  }

  String _firstAvailable(String? preferred, String? fallback) {
    if (preferred != null && preferred.trim().isNotEmpty) {
      return preferred;
    }
    return fallback ?? '';
  }

  void _goBack() {
    if (widget.returnToPreviousScreen) {
      Get.back();
    } else {
      Get.offNamed('/profile');
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final updated = await _controller.onUpdateProfile(
      firstName: _controller.firstName.text.trim(),
      lastName: _controller.lastName.text.trim(),
      email: _controller.email.text.trim(),
      phone: _controller.phoneNumber.text.trim(),
    );
    if (!updated || !mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card(context),
        icon: const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF188329),
          size: 48,
        ),
        title: Text(
          'Modification réussie',
          style: TextStyle(
            color: AppColors.textPrimary(context),
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Ton profil a été mis à jour.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'OK',
              style: TextStyle(color: Color(0xFFF27F22)),
            ),
          ),
        ],
      ),
    );

    if (mounted && widget.returnToPreviousScreen) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = AppColors.textPrimary(context);

    return PopScope(
      canPop: widget.returnToPreviousScreen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.bg(context),
        appBar: AppBar(
          backgroundColor: AppColors.bg(context),
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            onPressed: _goBack,
            icon: Icon(Icons.arrow_back_rounded, color: textColor),
          ),
          title: Text(
            'Modifier mon profil',
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Text(
                  'Mets à jour tes informations personnelles.',
                  style: TextStyle(
                    color: AppColors.textSecondary(context),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                _buildField(
                  context,
                  label: 'Nom',
                  icon: Icons.person_outline_rounded,
                  controller: _controller.lastName,
                  validator: _validateRequired,
                ),
                const SizedBox(height: 16),
                _buildField(
                  context,
                  label: 'Prénom',
                  icon: Icons.person_rounded,
                  controller: _controller.firstName,
                  validator: _validateRequired,
                ),
                const SizedBox(height: 16),
                _buildField(
                  context,
                  label: 'E-mail',
                  icon: Icons.email_outlined,
                  controller: _controller.email,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),
                const SizedBox(height: 16),
                _buildField(
                  context,
                  label: 'Numéro de téléphone',
                  icon: Icons.phone_outlined,
                  controller: _controller.phoneNumber,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9+ ()-]'),
                    ),
                  ],
                  validator: _validatePhone,
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: GetBuilder<ProfileController>(
              init: _controller,
              builder: (controller) => SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: controller.isProfileLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF27F22),
                    disabledBackgroundColor:
                        const Color(0xFFF27F22).withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: controller.isProfileLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Enregistrer les modifications',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    BuildContext context, {
    required String label,
    required IconData icon,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: TextInputAction.next,
      style: TextStyle(color: AppColors.textPrimary(context)),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: AppColors.textSecondary(context)),
        prefixIcon: Icon(icon, color: const Color(0xFFF27F22)),
        filled: true,
        fillColor: AppColors.card(context),
        errorMaxLines: 2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFF27F22), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      ),
    );
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ce champ est obligatoire.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'L’e-mail est obligatoire.';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Saisis une adresse e-mail valide.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.length < 6) {
      return 'Saisis un numéro de téléphone valide.';
    }
    return null;
  }
}
