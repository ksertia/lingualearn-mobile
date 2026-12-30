import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:tibi/helpers/services/security/connected_devices_service.dart';
import 'package:tibi/helpers/theme/app_colors.dart';
import 'package:tibi/models/security/connected_device_model.dart';

class ConnectedDevicesPage extends StatefulWidget {
  const ConnectedDevicesPage({super.key});

  @override
  State<ConnectedDevicesPage> createState() => _ConnectedDevicesPageState();
}

class _ConnectedDevicesPageState extends State<ConnectedDevicesPage> {
  List<ConnectedDeviceModel> _devices = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _revokingSessionId;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final devices = await ConnectedDevicesService.getConnectedDevices();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _isLoading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _requestErrorMessage(error);
        _isLoading = false;
      });
    } on ConnectedDevicesException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Les données des appareils reçues sont invalides.';
        _isLoading = false;
      });
    }
  }

  String _requestErrorMessage(DioException error) {
    final status = error.response?.statusCode;
    if (status == 401) return 'Ta session a expiré. Reconnecte-toi.';
    if (status == 403) return 'Tu n’es pas autorisé à voir ces sessions.';
    if (status == 404) {
      return 'Le service des appareils connectés n’est pas encore disponible.';
    }
    if (status != null && status >= 500) {
      return 'Le serveur ne peut pas charger les appareils pour le moment.';
    }
    if (error.response == null) {
      return 'Vérifie ta connexion internet puis réessaie.';
    }
    return 'Impossible de charger les appareils connectés.';
  }

  Future<void> _confirmRevoke(ConnectedDeviceModel device) async {
    final shouldRevoke = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card(context),
        title: Text(
          'Déconnecter cet appareil ?',
          style: TextStyle(color: AppColors.textPrimary(context)),
        ),
        content: Text(
          'Sa session sera révoquée et il devra se reconnecter.',
          style: TextStyle(color: AppColors.textSecondary(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Déconnecter',
              style: TextStyle(color: Color(0xFFDC2626)),
            ),
          ),
        ],
      ),
    );

    if (shouldRevoke != true) return;
    setState(() => _revokingSessionId = device.id);

    try {
      await ConnectedDevicesService.revokeSession(device.id);
      if (!mounted) return;
      setState(() {
        _devices = _devices.where((item) => item.id != device.id).toList();
        _revokingSessionId = null;
      });
      _showMessage('Appareil déconnecté.');
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() => _revokingSessionId = null);
      _showMessage(_requestErrorMessage(error), isError: true);
    } on ConnectedDevicesException catch (error) {
      if (!mounted) return;
      setState(() => _revokingSessionId = null);
      _showMessage(error.message, isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? const Color(0xFFDC2626) : const Color(0xFF188329),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = AppColors.textPrimary(context);

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        backgroundColor: AppColors.bg(context),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: Get.back,
          icon: Icon(Icons.arrow_back_rounded, color: textColor),
        ),
        title: Text(
          'Appareils connectés',
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadDevices,
        color: const Color(0xFFF27F22),
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 240,
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFFF27F22)),
            ),
          ),
        ],
      );
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 90),
          Icon(
            Icons.devices_other_rounded,
            size: 52,
            color: AppColors.textSecondary(context),
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary(context)),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton.icon(
              onPressed: _loadDevices,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
            ),
          ),
        ],
      );
    }

    if (_devices.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 90),
          Icon(
            Icons.devices_rounded,
            size: 52,
            color: AppColors.textSecondary(context),
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun appareil connecté.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary(context)),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _devices.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) =>
          _buildDeviceCard(context, _devices[index]),
    );
  }

  Widget _buildDeviceCard(BuildContext context, ConnectedDeviceModel device) {
    final platform = device.platform.toLowerCase();
    final icon = platform.contains('android')
        ? Icons.phone_android_rounded
        : platform.contains('ios') || platform.contains('iphone')
            ? Icons.phone_iphone_rounded
            : platform.contains('web') ||
                    platform.contains('windows') ||
                    platform.contains('mac')
                ? Icons.computer_rounded
                : Icons.devices_other_rounded;
    final isRevoking = _revokingSessionId == device.id;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF27F22).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: const Color(0xFFF27F22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.deviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary(context),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (device.platform.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        device.platform,
                        style: TextStyle(
                          color: AppColors.textSecondary(context),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (device.isCurrent)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF188329).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Cet appareil',
                    style: TextStyle(
                      color: Color(0xFF188329),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Dernière activité : ${_formatDate(device.lastActiveAt ?? device.createdAt)}',
            style: TextStyle(
              color: AppColors.textSecondary(context),
              fontSize: 12,
            ),
          ),
          if (!device.isCurrent) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _revokingSessionId == null && !isRevoking
                    ? () => _confirmRevoke(device)
                    : null,
                icon: isRevoking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFDC2626),
                        ),
                      )
                    : const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Déconnecter'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Date inconnue';
    return DateFormat("dd/MM/yyyy 'à' HH:mm").format(date.toLocal());
  }
}
