import 'package:flutter/material.dart';
import '../../theme/theme.dart';

/// Merender teks Markdown dari respons Gemini menjadi widget Flutter terstruktur
/// tanpa ketergantungan package eksternal, dengan dukungan seleksi teks.
class AiMarkdownText extends StatefulWidget {
  final String data;
  final TextStyle? baseStyle;

  const AiMarkdownText({
    super.key,
    required this.data,
    this.baseStyle,
  });

  @override
  State<AiMarkdownText> createState() => _AiMarkdownTextState();
}

class _AiMarkdownTextState extends State<AiMarkdownText> {
  late Widget _cachedContent;
  AppSurfaceColors? _cachedColors;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final colors = context.appColors;
    if (_cachedColors != colors) {
      _cachedColors = colors;
      _cachedContent = _buildMarkdownContent(colors);
    }
  }

  @override
  void didUpdateWidget(covariant AiMarkdownText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data ||
        oldWidget.baseStyle != widget.baseStyle) {
      _cachedContent = _buildMarkdownContent(
        _cachedColors ?? context.appColors,
      );
    }
  }

  Widget _buildMarkdownContent(AppSurfaceColors colors) {
    final effectiveStyle = widget.baseStyle ??
        TextStyle(
          fontSize: 14,
          height: 1.55,
          color: colors.textPrimary,
        );

    final blocks = _parseMarkdownBlocks(widget.data);
    if (blocks.isEmpty) {
      return SelectionArea(
        child: Text(widget.data.trim(), style: effectiveStyle),
      );
    }

    final children = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (i > 0) {
        final prev = blocks[i - 1];
        children.add(
          SizedBox(
            height: _spacingBetween(prev, block),
          ),
        );
      }
      children.add(_buildBlockWidget(block, effectiveStyle, colors));
    }

    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: _cachedContent);
  }

  double _spacingBetween(_MdBlock prev, _MdBlock next) {
    if ((prev is _MdBulletItem && next is _MdBulletItem) ||
        (prev is _MdNumberedItem && next is _MdNumberedItem)) {
      return 6;
    }
    if (next is _MdHeadingBlock) {
      return 14;
    }
    if (prev is _MdHeadingBlock) {
      return 6;
    }
    if (prev is _MdDividerBlock || next is _MdDividerBlock) {
      return 10;
    }
    return 10;
  }

  Widget _buildBlockWidget(
    _MdBlock block,
    TextStyle baseStyle,
    AppSurfaceColors colors,
  ) {
    if (block is _MdHeadingBlock) {
      final TextStyle headingStyle;
      switch (block.level) {
        case 1:
          headingStyle = baseStyle.copyWith(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            height: 1.35,
            color: colors.primaryDark,
          );
          break;
        case 2:
          headingStyle = baseStyle.copyWith(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            height: 1.35,
            color: colors.textPrimary,
          );
          break;
        default:
          headingStyle = baseStyle.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            height: 1.4,
            color: colors.amberInk,
          );
          break;
      }

      return Text.rich(
        TextSpan(
          style: headingStyle,
          children: parseMarkdownInlineSpans(block.text, headingStyle, colors),
        ),
      );
    }

    if (block is _MdBulletItem) {
      return Padding(
        padding: EdgeInsets.only(left: block.indentLevel * 14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                block.indentLevel == 0 ? '•' : '◦',
                style: baseStyle.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.amberInk,
                ),
              ),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: baseStyle,
                  children: parseMarkdownInlineSpans(block.text, baseStyle, colors),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (block is _MdNumberedItem) {
      return Padding(
        padding: EdgeInsets.only(left: block.indentLevel * 14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 22),
              child: Text(
                '${block.number}.',
                style: baseStyle.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.amberInk,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: baseStyle,
                  children: parseMarkdownInlineSpans(block.text, baseStyle, colors),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (block is _MdQuoteBlock) {
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: colors.accentSoft.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(AppRadius.xs),
          border: const Border(
            left: BorderSide(color: AppColors.accent, width: 3),
          ),
        ),
        child: Text.rich(
          TextSpan(
            style: baseStyle,
            children: parseMarkdownInlineSpans(block.text, baseStyle, colors),
          ),
        ),
      );
    }

    if (block is _MdCodeBlock) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.xs),
          border: Border.all(color: colors.borderDefault),
        ),
        child: Text(
          block.code,
          style: baseStyle.copyWith(
            fontFamily: 'monospace',
            fontSize: (baseStyle.fontSize ?? 14) - 1.0,
            color: colors.primaryDark,
          ),
        ),
      );
    }

    if (block is _MdDividerBlock) {
      return Divider(
        height: 1,
        thickness: 1,
        color: colors.borderDefault,
      );
    }

    final paragraph = block as _MdParagraphBlock;
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: parseMarkdownInlineSpans(paragraph.text, baseStyle, colors),
      ),
    );
  }
}

sealed class _MdBlock {
  const _MdBlock();
}

class _MdHeadingBlock extends _MdBlock {
  final int level;
  final String text;

  const _MdHeadingBlock(this.level, this.text);
}

class _MdParagraphBlock extends _MdBlock {
  final String text;

  const _MdParagraphBlock(this.text);
}

class _MdBulletItem extends _MdBlock {
  final int indentLevel;
  final String text;

  const _MdBulletItem(this.indentLevel, this.text);
}

class _MdNumberedItem extends _MdBlock {
  final int indentLevel;
  final String number;
  final String text;

  const _MdNumberedItem(this.indentLevel, this.number, this.text);
}

class _MdQuoteBlock extends _MdBlock {
  final String text;

  const _MdQuoteBlock(this.text);
}

class _MdCodeBlock extends _MdBlock {
  final String code;

  const _MdCodeBlock(this.code);
}

class _MdDividerBlock extends _MdBlock {
  const _MdDividerBlock();
}

final _fenceStartRegex = RegExp(r'^\s{0,3}```');
final _dividerRegex = RegExp(r'^\s{0,3}([-*_])(?:\s*\1){2,}\s*$');
final _headingRegex = RegExp(r'^\s{0,3}(#{1,6})\s+(.+?)\s*#*\s*$');
final _blockquoteRegex = RegExp(r'^\s{0,3}>\s?(.*)$');
final _bulletRegex = RegExp(r'^(\s*)[-*+•]\s+(.*)$');
final _numberedRegex = RegExp(r'^(\s*)(\d+)[.)]\s+(.*)$');

List<_MdBlock> _parseMarkdownBlocks(String raw) {
  final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n');

  final blocks = <_MdBlock>[];
  final paragraphLines = <String>[];
  final quoteLines = <String>[];
  final codeLines = <String>[];
  var inCodeBlock = false;

  void flushParagraph() {
    if (paragraphLines.isEmpty) return;
    blocks.add(_MdParagraphBlock(paragraphLines.join('\n')));
    paragraphLines.clear();
  }

  void flushQuote() {
    if (quoteLines.isEmpty) return;
    blocks.add(_MdQuoteBlock(quoteLines.join('\n')));
    quoteLines.clear();
  }

  for (final line in lines) {
    if (inCodeBlock) {
      if (_fenceStartRegex.hasMatch(line)) {
        blocks.add(_MdCodeBlock(codeLines.join('\n')));
        codeLines.clear();
        inCodeBlock = false;
      } else {
        codeLines.add(line);
      }
      continue;
    }

    if (_fenceStartRegex.hasMatch(line)) {
      flushParagraph();
      flushQuote();
      inCodeBlock = true;
      continue;
    }

    if (line.trim().isEmpty) {
      flushParagraph();
      flushQuote();
      continue;
    }

    final quoteMatch = _blockquoteRegex.firstMatch(line);
    if (quoteMatch != null) {
      flushParagraph();
      quoteLines.add(quoteMatch.group(1)!.trimRight());
      continue;
    }
    flushQuote();

    if (_dividerRegex.hasMatch(line)) {
      flushParagraph();
      blocks.add(const _MdDividerBlock());
      continue;
    }

    final headingMatch = _headingRegex.firstMatch(line);
    if (headingMatch != null) {
      flushParagraph();
      blocks.add(
        _MdHeadingBlock(
          headingMatch.group(1)!.length,
          headingMatch.group(2)!.trim(),
        ),
      );
      continue;
    }

    final bulletMatch = _bulletRegex.firstMatch(line);
    if (bulletMatch != null) {
      flushParagraph();
      final spaces = bulletMatch.group(1)!.length;
      final indent = (spaces ~/ 2).clamp(0, 3);
      blocks.add(_MdBulletItem(indent, bulletMatch.group(2)!.trim()));
      continue;
    }

    final numberedMatch = _numberedRegex.firstMatch(line);
    if (numberedMatch != null) {
      flushParagraph();
      final spaces = numberedMatch.group(1)!.length;
      final indent = (spaces ~/ 2).clamp(0, 3);
      blocks.add(
        _MdNumberedItem(
          indent,
          numberedMatch.group(2)!,
          numberedMatch.group(3)!.trim(),
        ),
      );
      continue;
    }

    paragraphLines.add(line.trimRight());
  }

  if (inCodeBlock && codeLines.isNotEmpty) {
    blocks.add(_MdCodeBlock(codeLines.join('\n')));
  }
  flushQuote();
  flushParagraph();

  return blocks;
}

const _escapableChars = r'\*_`#[]~';

bool _isWordChar(int codeUnit) =>
    (codeUnit >= 48 && codeUnit <= 57) ||
    (codeUnit >= 65 && codeUnit <= 90) ||
    (codeUnit >= 97 && codeUnit <= 122);

bool _isWhitespaceChar(int codeUnit) =>
    codeUnit == 32 || codeUnit == 9 || codeUnit == 10 || codeUnit == 13;

int _findClosingToken(String input, int start, String token) {
  var i = start;
  while (i <= input.length - token.length) {
    final ch = input[i];
    if (ch == '\\' && i + 1 < input.length && _escapableChars.contains(input[i + 1])) {
      i += 2;
      continue;
    }
    if (input.startsWith(token, i)) {
      return i;
    }
    i++;
  }
  return -1;
}

/// Menangani kasus `**bold *italic***` di mana 3+ tanda `*` berurutan di akhir
/// harus menutup `*italic*` lebih dulu sebelum `**bold**`.
int _findClosingDoubleStar(String input, int start) {
  var idx = _findClosingToken(input, start, '**');
  while (idx != -1) {
    final inner = input.substring(start, idx);
    if (inner.trim().isNotEmpty) {
      if (idx + 2 < input.length &&
          input[idx + 2] == '*' &&
          _hasOddUnescapedChar(inner, '*')) {
        return idx + 1;
      }
      return idx;
    }
    idx = _findClosingToken(input, idx + 2, '**');
  }
  return -1;
}

bool _hasOddUnescapedChar(String s, String target) {
  var count = 0;
  var i = 0;
  while (i < s.length) {
    if (s[i] == '\\' && i + 1 < s.length && _escapableChars.contains(s[i + 1])) {
      i += 2;
      continue;
    }
    if (s[i] == target) {
      count++;
    }
    i++;
  }
  return count.isOdd;
}

int _findClosingWordBoundedDouble(String input, int start, String token) {
  var idx = _findClosingToken(input, start, token);
  while (idx != -1) {
    final afterIdx = idx + token.length;
    final afterOk =
        afterIdx >= input.length || !_isWordChar(input.codeUnitAt(afterIdx));
    final inner = input.substring(start, idx);
    if (afterOk && inner.trim().isNotEmpty) {
      return idx;
    }
    idx = _findClosingToken(input, idx + token.length, token);
  }
  return -1;
}

int _findClosingSingleStar(String input, int start) {
  var i = start;
  while (i < input.length) {
    final ch = input[i];
    if (ch == '\\' && i + 1 < input.length && _escapableChars.contains(input[i + 1])) {
      i += 2;
      continue;
    }
    if (ch == '*') {
      final isDouble = i + 1 < input.length && input[i + 1] == '*';
      final prevIsSpace =
          i == start || _isWhitespaceChar(input.codeUnitAt(i - 1));
      if (!isDouble && !prevIsSpace && i > start) {
        return i;
      }
      if (isDouble) {
        i += 2;
        continue;
      }
    }
    i++;
  }
  return -1;
}

int _findClosingSingleUnderscore(String input, int start) {
  var i = start;
  while (i < input.length) {
    final ch = input[i];
    if (ch == '\\' && i + 1 < input.length && _escapableChars.contains(input[i + 1])) {
      i += 2;
      continue;
    }
    if (ch == '_') {
      final isDouble = i + 1 < input.length && input[i + 1] == '_';
      final prevIsSpace =
          i == start || _isWhitespaceChar(input.codeUnitAt(i - 1));
      final afterOk =
          i + 1 >= input.length || !_isWordChar(input.codeUnitAt(i + 1));
      if (!isDouble && !prevIsSpace && afterOk && i > start) {
        return i;
      }
      if (isDouble) {
        i += 2;
        continue;
      }
    }
    i++;
  }
  return -1;
}

/// Mengurai inline Markdown (`**bold**`, `*italic*`, `` `code` ``, `[text](url)`,
/// `~~strike~~`) menjadi daftar [InlineSpan] yang aman untuk `Text.rich`.
List<InlineSpan> parseMarkdownInlineSpans(
  String input,
  TextStyle baseStyle, [
  AppSurfaceColors? palette,
]) {
  final surfaceColors = palette ?? AppSurfaceColors.light;
  final spans = <InlineSpan>[];
  final buffer = StringBuffer();

  void flushBuffer() {
    if (buffer.isEmpty) return;
    spans.add(TextSpan(text: buffer.toString()));
    buffer.clear();
  }

  var i = 0;
  while (i < input.length) {
    final ch = input[i];

    // 1. Backslash escape
    if (ch == '\\' &&
        i + 1 < input.length &&
        _escapableChars.contains(input[i + 1])) {
      buffer.write(input[i + 1]);
      i += 2;
      continue;
    }

    // 2. Inline code `...`
    if (ch == '`') {
      final closeIdx = input.indexOf('`', i + 1);
      if (closeIdx > i + 1 && !input.substring(i + 1, closeIdx).contains('\n')) {
        flushBuffer();
        spans.add(
          TextSpan(
            text: input.substring(i + 1, closeIdx),
            style: baseStyle.copyWith(
              fontFamily: 'monospace',
              fontSize: (baseStyle.fontSize ?? 14) - 0.5,
              backgroundColor: surfaceColors.surfaceContainer,
              color: surfaceColors.primaryDark,
            ),
          ),
        );
        i = closeIdx + 1;
        continue;
      }
    }

    // 3. Link [label](url)
    if (ch == '[') {
      final midIdx = input.indexOf('](', i + 1);
      if (midIdx > i + 1) {
        final label = input.substring(i + 1, midIdx);
        final closeParen = input.indexOf(')', midIdx + 2);
        if (closeParen > midIdx + 2 && !label.contains('\n')) {
          final url = input.substring(midIdx + 2, closeParen).trim();
          if (url.isNotEmpty && !url.contains('\n')) {
            flushBuffer();
            final linkStyle = baseStyle.copyWith(
              color: AppColors.primary,
              decoration: TextDecoration.underline,
            );
            spans.add(
              TextSpan(
                style: linkStyle,
                children: parseMarkdownInlineSpans(label, linkStyle, surfaceColors),
              ),
            );
            i = closeParen + 1;
            continue;
          }
        }
      }
    }

    // 4. Bold + Italic ***...***
    if (input.startsWith('***', i)) {
      final closeIdx = _findClosingToken(input, i + 3, '***');
      if (closeIdx > i + 3) {
        final inner = input.substring(i + 3, closeIdx);
        if (inner.trim().isNotEmpty) {
          flushBuffer();
          final nextStyle = baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            fontStyle: FontStyle.italic,
          );
          spans.add(
            TextSpan(
              style: nextStyle,
              children: parseMarkdownInlineSpans(inner, nextStyle, surfaceColors),
            ),
          );
          i = closeIdx + 3;
          continue;
        }
      }
    }

    // 5. Bold **...**
    if (input.startsWith('**', i)) {
      final closeIdx = _findClosingDoubleStar(input, i + 2);
      if (closeIdx > i + 2) {
        flushBuffer();
        final inner = input.substring(i + 2, closeIdx);
        final nextStyle = baseStyle.copyWith(fontWeight: FontWeight.w700);
        spans.add(
          TextSpan(
            style: nextStyle,
            children: parseMarkdownInlineSpans(inner, nextStyle, surfaceColors),
          ),
        );
        i = closeIdx + 2;
        continue;
      }
    }

    // 6. Bold __...__ (hanya di batas kata agar snake_case tetap aman)
    if (input.startsWith('__', i) &&
        (i == 0 || !_isWordChar(input.codeUnitAt(i - 1)))) {
      final closeIdx = _findClosingWordBoundedDouble(input, i + 2, '__');
      if (closeIdx > i + 2) {
        flushBuffer();
        final inner = input.substring(i + 2, closeIdx);
        final nextStyle = baseStyle.copyWith(fontWeight: FontWeight.w700);
        spans.add(
          TextSpan(
            style: nextStyle,
            children: parseMarkdownInlineSpans(inner, nextStyle, surfaceColors),
          ),
        );
        i = closeIdx + 2;
        continue;
      }
    }

    // 7. Strikethrough ~~...~~
    if (input.startsWith('~~', i)) {
      final closeIdx = _findClosingToken(input, i + 2, '~~');
      if (closeIdx > i + 2) {
        final inner = input.substring(i + 2, closeIdx);
        if (inner.trim().isNotEmpty) {
          flushBuffer();
          final nextStyle =
              baseStyle.copyWith(decoration: TextDecoration.lineThrough);
          spans.add(
            TextSpan(
              style: nextStyle,
              children: parseMarkdownInlineSpans(inner, nextStyle, surfaceColors),
            ),
          );
          i = closeIdx + 2;
          continue;
        }
      }
    }

    // 8. Italic *...*
    if (ch == '*' &&
        !input.startsWith('**', i) &&
        i + 1 < input.length &&
        !_isWhitespaceChar(input.codeUnitAt(i + 1)) &&
        input[i + 1] != '*') {
      final closeIdx = _findClosingSingleStar(input, i + 1);
      if (closeIdx > i + 1) {
        flushBuffer();
        final inner = input.substring(i + 1, closeIdx);
        final nextStyle = baseStyle.copyWith(fontStyle: FontStyle.italic);
        spans.add(
          TextSpan(
            style: nextStyle,
            children: parseMarkdownInlineSpans(inner, nextStyle, surfaceColors),
          ),
        );
        i = closeIdx + 1;
        continue;
      }
    }

    // 9. Italic _..._ (hanya di batas kata agar half_fresh / non_meat tidak termodifikasi)
    if (ch == '_' &&
        !input.startsWith('__', i) &&
        (i == 0 || !_isWordChar(input.codeUnitAt(i - 1))) &&
        i + 1 < input.length &&
        !_isWhitespaceChar(input.codeUnitAt(i + 1)) &&
        input[i + 1] != '_') {
      final closeIdx = _findClosingSingleUnderscore(input, i + 1);
      if (closeIdx > i + 1) {
        flushBuffer();
        final inner = input.substring(i + 1, closeIdx);
        final nextStyle = baseStyle.copyWith(fontStyle: FontStyle.italic);
        spans.add(
          TextSpan(
            style: nextStyle,
            children: parseMarkdownInlineSpans(inner, nextStyle, surfaceColors),
          ),
        );
        i = closeIdx + 1;
        continue;
      }
    }

    // 10. Karakter biasa
    buffer.write(ch);
    i++;
  }

  flushBuffer();
  return spans;
}
