import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controller/auth/register_controller.dart';
import '../../helpers/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _kOrange = Color(0xFFF27F22);

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with SingleTickerProviderStateMixin {
  final controller = Get.put(RegisterController());
  int currentStep = 0;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  // static const _green       = Color(0xFF188329);

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void nextStep() {
    if (controller.formKey.currentState!.validate()) {
      if (currentStep < 1) {
        _animCtrl.reverse().then((_) {
          setState(() => currentStep++);
          _animCtrl.forward();
        });
      } else {
        controller.onRegister();
      }
    }
  }

  void previousStep() {
    if (currentStep > 0) {
      _animCtrl.reverse().then((_) {
        setState(() => currentStep--);
        _animCtrl.forward();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgForm(context),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_kOrange, _kOrange],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (currentStep == 0)
                      InkWell(
                        onTap: () => Get.back(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.arrow_back_ios_rounded,
                              color: Colors.white, size: 18),
                        ),
                      )
                    else
                      const SizedBox(height: 36),
                    const SizedBox(height: 16),
                    Text(
                      currentStep == 0
                          ? "Informations\npersonnelles"
                          : "Sécurité\ndu compte",
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: List.generate(2, (i) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i == 0 ? 6 : 0),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: 5,
                              decoration: BoxDecoration(
                                color: i < currentStep
                                    ? Colors.white
                                    : i == currentStep
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          "Étape ${currentStep + 1} sur 2",
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (currentStep == 1) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.50),
                                  width: 1),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle_rounded,
                                    color: Colors.black, size: 11),
                                SizedBox(width: 4),
                                Text(
                                  'Étape 1 complète',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Form(
                key: controller.formKey,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: currentStep == 0 ? _buildStep1() : _buildStep2(),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Row(
              children: [
                if (currentStep > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: previousStep,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: _kOrange, width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text(
                        "Précédent",
                        style: TextStyle(
                            color: _kOrange, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Obx(() {
                    final termsAccepted = controller.hasAcceptedTerms.value &&
                        controller.termsVersion.value?.isNotEmpty == true;
                    final isDisabled = controller.isLoading.value ||
                        (currentStep == 1 && !termsAccepted);
                    return ElevatedButton(
                      onPressed: isDisabled ? null : nextStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kOrange,
                        disabledBackgroundColor: Colors.grey.shade400,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: controller.isLoading.value
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: _kOrange, strokeWidth: 2),
                            )
                          : Text(
                              currentStep == 1 ? "S'inscrire" : "Suivant",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: currentStep == 0
          ? Container(
              color: AppColors.bgForm(context),
              padding: const EdgeInsets.only(bottom: 24, top: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Déjà un compte ?  ",
                    style: TextStyle(
                        color: AppColors.textSecondary(context), fontSize: 14),
                  ),
                  GestureDetector(
                    onTap: () => Get.toNamed('/login'),
                    child: const Text(
                      "Se connecter",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _kOrange,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildStep1() {
    return Column(
      children: [
        _buildField(
          label: "Prénom",
          textController: controller.firstName,
          hint: "Entrez votre prénom",
          icon: Icons.person_outline_rounded,
          validator: (v) => v!.isEmpty ? "Prénom requis" : null,
        ),
        const SizedBox(height: 16),
        _buildField(
          label: "Nom",
          textController: controller.lastName,
          hint: "Entrez votre nom",
          icon: Icons.badge_outlined,
          validator: (v) => v!.isEmpty ? "Nom requis" : null,
        ),
        const SizedBox(height: 16),
        _buildField(
          label: "Email",
          textController: controller.email,
          hint: "exemple@mail.com",
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          validator: (v) => v!.isEmpty ? "Email requis" : null,
        ),
        const SizedBox(height: 16),
        _buildField(
          label: "Téléphone",
          textController: controller.phone,
          hint: "+XXX XXX XXXXX",
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          validator: (v) => v!.isEmpty ? "Téléphone requis" : null,
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel("Mot de passe"),
        GetBuilder<RegisterController>(
          builder: (_) => TextFormField(
            controller: controller.password,
            obscureText: !controller.showPassword,
            decoration: _inputDeco(
              hint: "Minimum 6 caractères",
              icon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                icon: Icon(
                  controller.showPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey,
                  size: 20,
                ),
                onPressed: controller.toggleShowPassword,
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return "Obligatoire";
              if (v.length < 6) return "Minimum 6 caractères";
              return null;
            },
          ),
        ),
        const SizedBox(height: 16),
        _buildLabel("Confirmer le mot de passe"),
        TextFormField(
          controller: controller.confirmPassword,
          obscureText: true,
          decoration: _inputDeco(
            hint: "Répétez le mot de passe",
            icon: Icons.lock_reset_rounded,
          ),
          validator: (v) {
            if (v == null || v.isEmpty) return "Obligatoire";
            if (v != controller.password.text) {
              return "Mots de passe différents";
            }
            return null;
          },
        ),
        const SizedBox(height: 24),
        // ── Code de parrainage (optionnel) ──────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color.fromARGB(65, 242, 176, 34),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kOrange, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 252, 236, 220),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.card_giftcard_rounded,
                        color: Colors.black, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Code de parrainage',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Optionnel',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: controller.referralCode,
                textCapitalization: TextCapitalization.characters,
                decoration: _inputDeco(
                  hint: "Ex : LL-ABC12345",
                  icon: Icons.confirmation_number_outlined,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Si quelqu\'un vous a partagé son code, entrez-le ici.',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textPrimary(context),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildTermsAcceptance(),
      ],
    );
  }

  Widget _buildTermsAcceptance() {
    return Obx(() {
      if (controller.isTermsLoading.value) {
        return const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _kOrange,
              ),
            ),
            SizedBox(width: 12),
            Text('Chargement des conditions...'),
          ],
        );
      }

      if (controller.termsVersion.value == null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              controller.termsLoadError.value ??
                  'Les conditions sont indisponibles.',
              style: TextStyle(
                color: AppColors.textSecondary(context),
                fontSize: 13,
              ),
            ),
            TextButton(
              onPressed: controller.loadTerms,
              child: const Text('Réessayer'),
            ),
          ],
        );
      }

      final canOpenTerms =
          (controller.termsContent.value?.trim().isNotEmpty ?? false) ||
              (controller.termsUrl.value?.trim().isNotEmpty ?? false);

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: controller.hasAcceptedTerms.value,
            activeColor: _kOrange,
            onChanged: (value) => controller.setTermsAccepted(value ?? false),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                children: [
                  Text(
                    "J'accepte les ",
                    style: TextStyle(
                      color: AppColors.textPrimary(context),
                      fontSize: 14,
                    ),
                  ),
                  if (canOpenTerms)
                    InkWell(
                      onTap: _openTerms,
                      child: const Text(
                        "conditions d'utilisation",
                        style: TextStyle(
                          color: _kOrange,
                          fontSize: 14,
                          decoration: TextDecoration.underline,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Text(
                      "conditions d'utilisation",
                      style: TextStyle(
                        color: AppColors.textPrimary(context),
                        fontSize: 14,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      );
    });
  }

  Future<void> _openTerms() async {
    final content = controller.termsContent.value;
    if (content != null && content.trim().isNotEmpty) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => Container(
          height: MediaQuery.of(sheetContext).size.height * 0.8,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.card(sheetContext),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Conditions d'utilisation — version "
                "${controller.termsVersion.value}",
                style: TextStyle(
                  color: AppColors.textPrimary(sheetContext),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    content,
                    style: TextStyle(
                      color: AppColors.textPrimary(sheetContext),
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    final url = controller.termsUrl.value;
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri != null && await launchUrl(uri)) return;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Le texte des conditions n'est pas disponible."),
        ),
      );
    }
  }

  Widget _buildField({
    required String label,
    required TextEditingController textController,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        TextFormField(
          controller: textController,
          keyboardType: keyboardType,
          validator: validator,
          decoration: _inputDeco(hint: hint, icon: icon),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textLabel(context),
        ),
      ),
    );
  }

  InputDecoration _inputDeco({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final fill = AppColors.inputFill(context);
    final bdr = AppColors.border(context);
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textHint(context), fontSize: 14),
      prefixIcon: Icon(icon, color: AppColors.textSecondary(context), size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: bdr),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: bdr),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _kOrange, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }
}
