import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants.dart';
import '../../../domain/models/classification_result.dart';
import '../../../domain/models/llm_advice.dart';
import '../../../domain/repositories/llm_advice_repository.dart';
import '../../theme/result_ui_ext.dart';
import '../../theme/theme.dart';
import '../../widgets/pressable_scale.dart';
import 'ai_markdown_text.dart';

/// Kartu aksi "Tanya AI Gemini" yang tampil di Layar Hasil Scan.
class AskAiCard extends StatelessWidget {
  final ClassificationResult result;
  final LlmAdviceRepository? adviceRepository;

  const AskAiCard({
    super.key,
    required this.result,
    this.adviceRepository,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: () => _openAskAiBottomSheet(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF9ED), Color(0xFFFFF1DA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: const Color(0xFFF0D5A8),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8A5300).withValues(alpha: 0.08),
              offset: const Offset(0, 4),
              blurRadius: 14,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.35),
                    offset: const Offset(0, 4),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.onAccent,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'TANYA AI GEMINI',
                        style: AppTextStyles.labelMd.copyWith(
                          color: const Color(0xFF7A4A00),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8A5300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'GEMINI',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Konsultasi cara simpan, batas aman, & saran pengolahan daging.',
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Color(0xFF9E6500),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  void _openAskAiBottomSheet(BuildContext context) {
    final repo =
        adviceRepository ?? Provider.of<LlmAdviceRepository?>(context, listen: false);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AskAiBottomSheet(
        result: result,
        adviceRepository: repo,
      ),
    );
  }
}

/// Bottom Sheet interaktif konsultasi AI Google AI Studio (Gemini).
class AskAiBottomSheet extends StatefulWidget {
  final ClassificationResult result;
  final LlmAdviceRepository? adviceRepository;

  const AskAiBottomSheet({
    super.key,
    required this.result,
    this.adviceRepository,
  });

  @override
  State<AskAiBottomSheet> createState() => _AskAiBottomSheetState();
}

class _AskAiBottomSheetState extends State<AskAiBottomSheet> {
  final TextEditingController _questionController = TextEditingController();

  bool _loading = true;
  String? _error;
  LlmAdvice? _adviceResult;
  String? _lastQuestion;

  @override
  void initState() {
    super.initState();
    _fetchAdvice();
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _fetchAdvice({String? customQuestion}) async {
    final repo = widget.adviceRepository;
    if (repo == null) {
      setState(() {
        _loading = false;
        _error = 'Layanan Asisten AI Gemini belum tersedia.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      if (customQuestion != null) {
        _lastQuestion = customQuestion;
      }
    });

    final outcome = await repo.getAdvice(
      label: widget.result.result,
      confidence: widget.result.confidence,
      meatType: widget.result.meatType,
      question: customQuestion,
    );

    if (!mounted) return;
    if (outcome.failure != null || outcome.advice == null) {
      setState(() {
        _error = outcome.failure?.message ??
            'Gagal memuat saran dari Google AI Studio Gemini.';
        _loading = false;
      });
    } else {
      setState(() {
        _adviceResult = outcome.advice;
        _loading = false;
      });
    }
  }

  void _sendQuestion() {
    final text = _questionController.text.trim();
    if (text.isEmpty || _loading) return;
    _questionController.clear();
    FocusScope.of(context).unfocus();
    _fetchAdvice(customQuestion: text);
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final isSpoiled = widget.result.result.toLowerCase().contains('spoil') ||
        widget.result.result.toLowerCase().contains('busuk');

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
            // Handle bar
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.borderDefault,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Header bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.amberInk,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KONSULTASI AI GEMINI',
                          style: AppTextStyles.labelSm.copyWith(
                            letterSpacing: 1.0,
                            color: AppColors.textTertiary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Pakar Keamanan & Kualitas Daging',
                          style: AppTextStyles.headlineSm.copyWith(
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textSecondary,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Info chip ringkasan status daging
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: widget.result.statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: widget.result.statusColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.result.statusIcon,
                      size: 18,
                      color: widget.result.statusColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Konteks: ${widget.result.meatType ?? "Daging"} • Status ${widget.result.displayName} (${widget.result.confidencePercent})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: widget.result.statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.borderSubtle),

            // Konten percakapan / saran AI
            Expanded(
              child: RepaintBoundary(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_lastQuestion != null) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            _lastQuestion!,
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_loading) ...[
                      const SizedBox(height: 40),
                      const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          'Menghubungi Gemini AI untuk analisis daging...',
                          style: AppTextStyles.bodySm.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ] else if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.errorContainer,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.error,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Gagal Memuat Saran AI',
                                    style: TextStyle(
                                      color: AppColors.error,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _error!,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () => _fetchAdvice(
                                customQuestion: _lastQuestion,
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text('Coba Lagi'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_adviceResult != null) ...[
                      if (_adviceResult!.safetyWarning != null ||
                          (isSpoiled &&
                              widget.result.result !=
                                  AppConstants.nonMeatLabel)) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.statusSpoiledSoft,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                              color: AppColors.statusSpoiled.withValues(alpha: 0.5),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: AppColors.statusSpoiled,
                                size: 24,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _adviceResult!.safetyWarning ??
                                      'PERINGATAN: Daging berstatus BUSUK tidak aman dikonsumsi meskipun dimasak atau direbus!',
                                  style: const TextStyle(
                                    color: AppColors.statusSpoiledInk,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.bgCanvas,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: AiMarkdownText(
                          data: _adviceResult!.advice,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Model: ${_adviceResult!.model} • Selalu periksa fisik & aroma daging sebelum memasak.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ),
            ),

            // Bar input pertanyaan di bawah
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                border: const Border(
                  top: BorderSide(color: AppColors.borderSubtle),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    offset: const Offset(0, -3),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendQuestion(),
                      decoration: InputDecoration(
                        hintText: 'Tanyakan hal lain (cth: resep/daya tahan)...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textTertiary,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        filled: true,
                        fillColor: AppColors.bgCanvas,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          borderSide:
                              const BorderSide(color: AppColors.borderDefault),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          borderSide:
                              const BorderSide(color: AppColors.borderDefault),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          borderSide: const BorderSide(
                            color: AppColors.accent,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.35),
                          offset: const Offset(0, 3),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded),
                      color: AppColors.onAccent,
                      iconSize: 20,
                      onPressed: _loading ? null : _sendQuestion,
                      tooltip: 'Kirim Pertanyaan',
                    ),
                  ),
                ],
              ),
            ),
            const _KeyboardInsetSpacer(),
          ],
        ),
    );
  }
}

class _KeyboardInsetSpacer extends StatelessWidget {
  const _KeyboardInsetSpacer();

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPadding =
        bottomInset > 0 ? 0.0 : MediaQuery.viewPaddingOf(context).bottom;
    return SizedBox(height: bottomInset + bottomPadding);
  }
}
