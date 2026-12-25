import 'package:flutter/material.dart';

import '../../core/services/installed_apps_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/wavy_divider.dart';

/// Menampilkan modal bottom sheet pemilih aplikasi terinstal di perangkat
/// untuk ditambahkan ke daftar Aplikasi Terpantau Auto-Capture.
Future<DeviceAppItem?> showAppPickerSheet({
  required BuildContext context,
  required Set<String> alreadyMonitoredPackages,
  required Future<List<DeviceAppItem>> Function() loadApps,
  Future<void> Function()? onRescan,
}) {
  return showModalBottomSheet<DeviceAppItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.35),
    builder: (context) => _AppPickerSheetContent(
      alreadyMonitoredPackages: alreadyMonitoredPackages,
      loadApps: loadApps,
      onRescan: onRescan,
    ),
  );
}

class _AppPickerSheetContent extends StatefulWidget {
  const _AppPickerSheetContent({
    required this.alreadyMonitoredPackages,
    required this.loadApps,
    this.onRescan,
  });

  final Set<String> alreadyMonitoredPackages;
  final Future<List<DeviceAppItem>> Function() loadApps;
  final Future<void> Function()? onRescan;

  @override
  State<_AppPickerSheetContent> createState() => _AppPickerSheetContentState();
}

class _AppPickerSheetContentState extends State<_AppPickerSheetContent> {
  final TextEditingController _searchController = TextEditingController();
  List<DeviceAppItem> _allApps = const <DeviceAppItem>[];
  bool _isLoading = true;
  bool _isRescanning = false;
  String? _errorMessage;
  String _query = '';

  late final Set<String> _monitoredLower;

  @override
  void initState() {
    super.initState();
    _monitoredLower = widget.alreadyMonitoredPackages
        .map((p) => p.toLowerCase())
        .toSet();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final apps = await widget.loadApps();
      if (!mounted) return;
      setState(() {
        _allApps = apps;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat daftar aplikasi dari perangkat.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleRescan() async {
    if (widget.onRescan == null || _isRescanning) return;
    setState(() => _isRescanning = true);
    try {
      await widget.onRescan!();
      await _load();
    } finally {
      if (mounted) {
        setState(() => _isRescanning = false);
      }
    }
  }

  List<DeviceAppItem> get _filteredApps {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _allApps;
    return _allApps
        .where(
          (a) =>
              a.name.toLowerCase().contains(q) ||
              a.packageName.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final bottomPad = mq.padding.bottom;
    final sheetHeight = (mq.size.height * 0.80).clamp(380.0, 680.0);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 460,
        maxHeight: sheetHeight,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: AppColors.border, width: 1),
            left: BorderSide(color: AppColors.border, width: 1),
            right: BorderSide(color: AppColors.border, width: 1),
          ),
        ),
        padding: EdgeInsets.only(bottom: bottomPad > 0 ? bottomPad : 14),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.waveBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tambah Aplikasi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.onRescan != null) ...[
                    Material(
                      color: AppColors.infoCardBlue,
                      shape: const StadiumBorder(
                        side: BorderSide(
                          color: AppColors.infoCardBorder,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _isRescanning ? null : _handleRescan,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_isRescanning)
                                const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                    color: AppColors.textPrimary,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.refresh_rounded,
                                  size: 14,
                                  color: AppColors.textPrimary,
                                ),
                              const SizedBox(width: 4),
                              const Text(
                                'Pindai',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Material(
                    color: AppColors.inputFill,
                    shape: const CircleBorder(
                      side: BorderSide(color: AppColors.border, width: 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const WavyDivider(
              height: 10,
              amplitude: 1.8,
              cycles: 5.0,
              strokeWidth: 1.2,
              color: AppColors.waveBorder,
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Pilih e-wallet atau m-banking yang terinstal. Aplikasi populer pakai parser Tier 1 (spesifik), lainnya otomatis pakai Tier 2 (generik).',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 42,
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _query = val),
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari nama aplikasi atau package...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF9A978F),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.inputFill,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(
                        color: AppColors.waveBorder,
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.primary,
            ),
            SizedBox(height: 12),
            Text(
              'Memindai aplikasi terinstal...',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: AppColors.alertCoral,
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _load,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final apps = _filteredApps;
    if (apps.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            _query.trim().isNotEmpty
                ? 'Tidak ada aplikasi yang cocok dengan "$_query".'
                : 'Belum ada aplikasi lain terdeteksi di perangkat ini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
      itemCount: apps.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final app = apps[index];
        final isMonitored =
            _monitoredLower.contains(app.packageName.toLowerCase());

        return _AppPickerRow(
          app: app,
          isMonitored: isMonitored,
          onTap: isMonitored ? null : () => Navigator.of(context).pop(app),
        );
      },
    );
  }
}

class _AppPickerRow extends StatelessWidget {
  const _AppPickerRow({
    required this.app,
    required this.isMonitored,
    this.onTap,
  });

  final DeviceAppItem app;
  final bool isMonitored;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final badgeBg = isMonitored
        ? AppColors.safeGreenTint
        : app.isPopularFinanceApp
            ? AppColors.infoCardBlue
            : AppColors.cashBadgeBg;
    final badgeBorder = isMonitored
        ? AppColors.safeGreenBorder
        : app.isPopularFinanceApp
            ? AppColors.infoCardBorder
            : AppColors.waveBorder;
    final badgeLabel = isMonitored
        ? 'Dipantau'
        : app.isPopularFinanceApp
            ? 'Tier 1'
            : 'Tier 2';

    return Material(
      color: AppColors.inputFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isMonitored ? AppColors.safeGreen : AppColors.border,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.primaryTint.withValues(alpha: 0.35),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              _AppIconTile(app: app),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app.packageName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: badgeBorder, width: 0.9),
                ),
                child: Text(
                  badgeLabel,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppIconTile extends StatelessWidget {
  const _AppIconTile({required this.app});

  final DeviceAppItem app;

  @override
  Widget build(BuildContext context) {
    final bytes = app.iconBytes;
    if (bytes != null && bytes.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          bytes,
          width: 38,
          height: 38,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackIcon(),
        ),
      );
    }
    return _fallbackIcon();
  }

  Widget _fallbackIcon() {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: app.isPopularFinanceApp
            ? AppColors.infoCardBlue
            : AppColors.cashBadgeBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: app.isPopularFinanceApp
              ? AppColors.infoCardBorder
              : AppColors.waveBorder,
          width: 1,
        ),
      ),
      child: Icon(
        app.isPopularFinanceApp
            ? Icons.account_balance_wallet_outlined
            : Icons.apps_rounded,
        size: 19,
        color: AppColors.textPrimary,
      ),
    );
  }
}
