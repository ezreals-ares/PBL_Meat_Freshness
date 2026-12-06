import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme/theme.dart';
import '../../widgets/pressable_scale.dart';

/// Pilihan jenis daging yang didukung model SVM MeatFresh AI.
///
/// Aplikasi ini hanya mengklasifikasi **daging merah**, sehingga opsi non-daging
/// merah seperti `Ayam` sengaja tidak lagi disediakan. Nilai inilah yang
/// diteruskan apa adanya ke `ScanProvider.meatType` (mis. `'Daging Sapi'`).
const List<String> kRedMeatTypeOptions = <String>[
  'Daging Sapi',
  'Daging Kambing',
  'Daging Domba',
  'Daging Babi',
];

/// Label opsi terakhir agar pengguna dapat mengetik nama daging sendiri.
const String kCustomMeatTypeOption = 'Custom';

/// Teks bantuan singkat yang selalu tampil di bawah dropdown.
const String kRedMeatHelperNote =
    'Khusus daging merah (sapi, kambing, domba, babi) — bukan unggas '
    'seperti ayam atau bebek.';

/// Subjudul pada bottom sheet pemilih jenis daging.
const String kMeatTypeSheetSubtitle =
    'Khusus daging merah — bukan daging putih/unggas seperti ayam atau bebek';

/// Placeholder trigger saat belum ada jenis daging yang dipilih.
const String kMeatTypePlaceholder = 'Pilih jenis daging merah';

String _slug(String label) => label.toLowerCase().replaceAll(' ', '_');

/// Key stabil untuk opsi pada bottom sheet, mis. `meat_type_option_daging_sapi`.
Key meatTypeOptionKey(String label) => Key('meat_type_option_${_slug(label)}');

/// Key trigger dropdown (kompatibel dengan key pemilih lama).
const Key kMeatTypeSelectorKey = Key('meat_type_selector');

/// Key isi bottom sheet pemilih jenis daging.
const Key kMeatTypeSheetKey = Key('meat_type_sheet');

/// Key tombol hapus (`×`) pada trigger dropdown.
const Key kMeatTypeClearKey = Key('meat_type_clear');

/// Key untuk `TextField` nama daging kustom.
const Key kMeatTypeCustomFieldKey = Key('meat_type_custom_field');

/// Pemilih `meat_type` berupa dropdown mobile + bottom sheet daging merah.
///
/// Perilaku:
/// - Ketuk trigger -> `showModalBottomSheet` berisi opsi daging merah + `Custom`.
/// - Pilih preset -> `onChanged(label)` dan sheet tertutup.
/// - Pilih `Custom` -> kolom teks muncul di bawah dropdown (autofocus); teks
///   di-trim, `null` bila kosong.
/// - Tombol `×` pada trigger mereset pilihan (termasuk mode `Custom`).
class MeatTypeSelector extends StatefulWidget {
  final String? selectedMeatType;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  const MeatTypeSelector({
    super.key,
    required this.selectedMeatType,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<MeatTypeSelector> createState() => _MeatTypeSelectorState();
}

class _MeatTypeSelectorState extends State<MeatTypeSelector> {
  final TextEditingController _customController = TextEditingController();
  final FocusNode _customFocusNode = FocusNode();
  bool _isCustomMode = false;

  @override
  void initState() {
    super.initState();
    final current = widget.selectedMeatType;
    if (current != null && !kRedMeatTypeOptions.contains(current)) {
      _isCustomMode = true;
      _customController.text = current;
    }
  }

  @override
  void didUpdateWidget(covariant MeatTypeSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nilai preset dari luar (mis. provider direset) menutup mode Custom.
    final current = widget.selectedMeatType;
    if (_isCustomMode &&
        current != null &&
        kRedMeatTypeOptions.contains(current)) {
      _isCustomMode = false;
      _customController.clear();
    }
  }

  @override
  void dispose() {
    _customController.dispose();
    _customFocusNode.dispose();
    super.dispose();
  }

  Future<void> _openPicker() async {
    if (!widget.enabled) return;
    FocusScope.of(context).unfocus();

    final selection = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.appColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => _MeatTypePickerSheet(
        selectedMeatType: widget.selectedMeatType,
        isCustomSelected: _isCustomMode,
      ),
    );

    if (!mounted || selection == null) return;
    if (selection == kCustomMeatTypeOption) {
      _activateCustomMode();
    } else {
      _selectPreset(selection);
    }
  }

  void _selectPreset(String label) {
    _customController.clear();
    _customFocusNode.unfocus();
    setState(() => _isCustomMode = false);
    widget.onChanged(label);
  }

  void _activateCustomMode() {
    final current = widget.selectedMeatType;
    _customController.text =
        (current != null && !kRedMeatTypeOptions.contains(current))
        ? current
        : '';
    setState(() => _isCustomMode = true);
    widget.onChanged(_trimmedCustomValue);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isCustomMode) {
        _customFocusNode.requestFocus();
      }
    });
  }

  void _handleClear() {
    _customController.clear();
    _customFocusNode.unfocus();
    setState(() => _isCustomMode = false);
    widget.onChanged(null);
  }

  String? get _trimmedCustomValue {
    final trimmed = _customController.text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _handleCustomChanged(String value) {
    final trimmed = value.trim();
    widget.onChanged(trimmed.isEmpty ? null : trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDropdownTrigger(),
        if (_isCustomMode) ...[
          const SizedBox(height: 8),
          TextField(
            key: kMeatTypeCustomFieldKey,
            controller: _customController,
            focusNode: _customFocusNode,
            enabled: widget.enabled,
            maxLength: 32,
            textInputAction: TextInputAction.done,
            onChanged: _handleCustomChanged,
            style: AppTextStyles.bodySm.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              isDense: true,
              counterText: '',
              hintText: s.meatTypeCustomHint,
              hintStyle: AppTextStyles.bodySm.copyWith(
                color: colors.textTertiary,
                fontWeight: FontWeight.w500,
              ),
              filled: true,
              fillColor: colors.bgCanvas,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(
                  color: colors.borderDefault,
                  width: 1.2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(
                  color: colors.borderDefault,
                  width: 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: colors.textTertiary,
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                s.meatTypeHelperNote,
                style: AppTextStyles.bodySm.copyWith(
                  color: colors.textTertiary,
                  fontSize: 11,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDropdownTrigger() {
    final colors = context.appColors;
    final s = AppStrings.of(context);
    final value = widget.selectedMeatType?.trim();
    final hasValue = value != null && value.isNotEmpty;
    final displayValue = hasValue
        ? value
        : _isCustomMode
        ? s.meatTypeCustomPlaceholder
        : s.meatTypePlaceholder;

    return Semantics(
      button: true,
      label:
          '${s.meatTypeOptional}, ${hasValue ? value : s.meatTypePlaceholder}',
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.55,
        child: PressableScale(
          pressedScale: 0.98,
          enableHaptic: false,
          onTap: widget.enabled ? _openPicker : () {},
          child: Container(
            key: kMeatTypeSelectorKey,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
            decoration: BoxDecoration(
              color: colors.bgCanvas,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: hasValue
                    ? AppColors.primary.withValues(alpha: 0.45)
                    : colors.borderDefault,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.meatTypeOptional,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSm.copyWith(
                          color: colors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        displayValue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMd.copyWith(
                          color: hasValue
                              ? colors.textPrimary
                              : colors.textTertiary,
                          fontWeight: hasValue
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasValue || _isCustomMode)
                  GestureDetector(
                    key: kMeatTypeClearKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.enabled ? _handleClear : null,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 22,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet pemilih jenis daging merah dengan status centang/radio.
class _MeatTypePickerSheet extends StatelessWidget {
  final String? selectedMeatType;
  final bool isCustomSelected;

  const _MeatTypePickerSheet({
    required this.selectedMeatType,
    required this.isCustomSelected,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final colors = context.appColors;
    final s = AppStrings.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: SingleChildScrollView(
          key: kMeatTypeSheetKey,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.meatTypeSheetTitle,
                style: context.appText.headlineSm.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                s.meatTypeHelper,
                style: AppTextStyles.bodySm.copyWith(
                  color: colors.textSecondary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              for (final label in kRedMeatTypeOptions)
                _MeatTypeOptionTile(
                  key: meatTypeOptionKey(label),
                  label: s.meatOptionLabel(label),
                  selected:
                      !isCustomSelected && selectedMeatType?.trim() == label,
                  onTap: () => Navigator.of(context).pop(label),
                ),
              _MeatTypeOptionTile(
                key: meatTypeOptionKey(kCustomMeatTypeOption),
                label: s.customOption,
                subtitle: s.meatTypeCustomLabel,
                selected: isCustomSelected,
                onTap: () => Navigator.of(context).pop(kCustomMeatTypeOption),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeatTypeOptionTile extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _MeatTypeOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fg = selected ? colors.primaryDark : colors.textPrimary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? colors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMd.copyWith(
                          color: fg,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySm.copyWith(
                            color: colors.textTertiary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: selected ? colors.primaryDark : colors.borderDefault,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
