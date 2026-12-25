import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mathdb_app/ui/core/theme/mathdb_theme.dart';
import 'package:mathdb_app/ui/core/widgets/math_text.dart';

String _debugFlatten(List<MathNode> nodes) {
  final buf = StringBuffer();
  for (final n in nodes) {
    switch (n) {
      case MathTextNode(:final text):
        buf.write(text);
      case MathStyledNode(:final children):
        buf.write(_debugFlatten(children));
      case MathScriptNode(:final sup, :final sub):
        if (sub != null) buf.write('_{${_debugFlatten(sub)}}');
        if (sup != null) buf.write('^{${_debugFlatten(sup)}}');
      case MathFracNode(:final numerator, :final denominator):
        buf.write(
          'FRAC(${_debugFlatten(numerator)},${_debugFlatten(denominator)})',
        );
      case MathSqrtNode(:final radicand, :final index):
        if (index != null) {
          buf.write('SQRT[${_debugFlatten(index)}](${_debugFlatten(radicand)})');
        } else {
          buf.write('SQRT(${_debugFlatten(radicand)})');
        }
    }
  }
  return buf.toString();
}

void main() {
  group('parseMathInline', () {
    test('parses real MathDB bare operators and scripts', () {
      expect(
        _debugFlatten(parseMathInline('sum_{k=1}^{p-1} 1/k ≡ 0 (mod p^2)')),
        '∑_{k=1}^{p-1} 1/k ≡ 0 (mod p^{2})',
      );
      expect(
        _debugFlatten(parseMathInline(r'alpha_{\bar\delta}(G(R^2, {1}))')),
        'α_{δ\u0304}(G(R^{2}, {1}))',
      );
      expect(
        _debugFlatten(parseMathInline(r'dim_{End^0(B)} H^1(B, Q)')),
        'dim_{End^{0}(B)} H^{1}(B, Q)',
      );
      expect(
        _debugFlatten(parseMathInline('|τ(p)| ≤ 2p^(11/2)')),
        '|τ(p)| ≤ 2p^{11/2}',
      );
    });

    test('parses unbraced multi-letter scripts and ASCII operators', () {
      expect(
        _debugFlatten(parseMathInline('pi_k O^top_X')),
        'π_{k} O_{X}^{top}',
      );
      expect(
        _debugFlatten(parseMathInline('E_3(Lambda) <= C_epsilon |Lambda|^{3+epsilon}')),
        'E_{3}(Λ) ≤ C_{ε} |Λ|^{3+ε}',
      );
      expect(
        _debugFlatten(parseMathInline('Op^{nilp}_LG(D_y)')),
        'Op_{LG}^{nilp}(D_{y})',
      );
      expect(
        _debugFlatten(parseMathInline('A^{⊗k} -> A and c(F) >= γ n^2')),
        'A^{⊗k} → A and c(F) ≥ γ n^{2}',
      );
      expect(
        _debugFlatten(parseMathInline(r'd^4x and sqrt(2*pi) and \widetilde{L} and \wedge and \xrightarrow{f}')),
        'd^{4}x and SQRT(2*π) and L\u0303 and ∧ and ⟶^{f}',
      );
    });

    test('parses real MathDB LaTeX commands and accents', () {
      expect(
        _debugFlatten(parseMathInline(r'T^n \subset \mathbb{C}^n')),
        'T^{n} ⊂ ℂ^{n}',
      );
      expect(
        _debugFlatten(parseMathInline(r'\tilde{L}')),
        'L\u0303',
      );
      expect(
        _debugFlatten(parseMathInline(r'b_2^+ > 1')),
        'b_{2}^{+} > 1',
      );
      expect(
        _debugFlatten(parseMathInline(r'x = \pm c_1(K)')),
        'x = ± c_{1}(K)',
      );
      expect(
        _debugFlatten(parseMathInline(r'n_{\pm K} = \pm 1')),
        'n_{± K} = ± 1',
      );
    });

    test('preserves unrecognized backslash in left quotients', () {
      expect(
        _debugFlatten(parseMathInline(r'l^x\GL_1(A_l)')),
        r'l^{x}\GL_{1}(A_{l})',
      );
    });

    test('preserves URLs with underscores verbatim', () {
      const url = 'https://example.org/foo_bar_baz';
      expect(_debugFlatten(parseMathInline(url)), url);
    });

    test('parses standard delimited inline and display LaTeX', () {
      expect(
        _debugFlatten(parseMathInline(r'Einstein wrote $E = mc^2$.')),
        'Einstein wrote E = mc^{2}.',
      );
      expect(
        _debugFlatten(parseMathInline(r'\(a^2 + b^2 = c^2\)')),
        'a^{2} + b^{2} = c^{2}',
      );
      final blocks = parseMathBlocks(
        r'Gaussian: $$\frac{1}{\sqrt{2\pi}} \int_{-\infty}^{\infty} e^{-x^2/2} dx = 1$$',
      );
      expect(blocks.length, 2);
      expect(blocks[0].isDisplay, isFalse);
      expect(blocks[1].isDisplay, isTrue);
      expect(
        _debugFlatten(blocks[1].nodes),
        'FRAC(1,SQRT(2π)) ∫_{-∞}^{∞} e^{-x^{2}/2} dx = 1',
      );
    });
  });

  group('Full MathDB corpus regression', () {
    test('parses all entries and bridges with no leftover raw LaTeX commands', () {
      final file = File('assets/data/mathdb_bundle.json');
      expect(file.existsSync(), isTrue);
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final entries = data['entries'] as List<dynamic>;
      final bridges = data['bridges'] as List<dynamic>;

      final rawLatexCmd = RegExp(
        r'\\(omega|mathbb|mathcal|mathfrak|mathrm|operatorname|frac|sqrt|widetilde|widehat|tilde|hat|bar|wedge|vee|xrightarrow|in|infty|pm|le|leq|ge|geq|neq|subset|subseteq|to|otimes|oplus|times|cdot|sum|int|partial|alpha|beta|gamma|delta|epsilon|eta|theta|lambda|mu|nu|pi|rho|sigma|tau|phi|chi|psi|Gamma|Delta|Theta|Lambda|Sigma|Omega|cong|equiv|cap|mid|setminus|langle|rangle|leftrightarrow|hookrightarrow|mapsto|dots|dagger|flat|exp|dim|ker|inf)\b',
      );

      String plainRawText(List<MathNode> nodes) {
        final buf = StringBuffer();
        for (final n in nodes) {
          switch (n) {
            case MathTextNode(:final text):
              buf.write(text);
            case MathStyledNode(:final children):
              buf.write(plainRawText(children));
            case MathScriptNode(:final sup, :final sub):
              if (sub != null) buf.write(plainRawText(sub));
              if (sup != null) buf.write(plainRawText(sup));
            case MathFracNode(:final numerator, :final denominator):
              buf.write(plainRawText(numerator));
              buf.write(plainRawText(denominator));
            case MathSqrtNode(:final radicand, :final index):
              if (index != null) buf.write(plainRawText(index));
              buf.write(plainRawText(radicand));
          }
        }
        return buf.toString();
      }

      final failures = <String>[];

      void checkField(String id, String field, String? value) {
        if (value == null || value.isEmpty) return;
        final blocks = parseMathBlocks(value);
        final rendered = blocks.map((b) => plainRawText(b.nodes)).join(' ');
        final cmdMatch = rawLatexCmd.firstMatch(rendered);
        if (cmdMatch != null) {
          failures.add('$id:$field raw cmd ${cmdMatch.group(0)}');
        }
        if (rendered.contains('^{') || rendered.contains('_{')) {
          failures.add('$id:$field raw braced script');
        }
        if (rendered.contains('<=') ||
            rendered.contains('>=') ||
            rendered.contains('->')) {
          failures.add('$id:$field raw ASCII operator');
        }
      }

      for (final raw in entries) {
        final e = raw as Map<String, dynamic>;
        final id = e['entry_id'] as String;
        checkField(id, 'name', e['name'] as String?);
        checkField(id, 'statement_summary', e['statement_summary'] as String?);
        checkField(id, 'resolution_details', e['resolution_details'] as String?);
      }
      for (final raw in bridges) {
        final b = raw as Map<String, dynamic>;
        checkField(
          b['bridge_id'] as String,
          'mechanism',
          b['mechanism'] as String?,
        );
      }

      expect(failures, isEmpty, reason: failures.take(20).join('\n'));
    });
  });

  group('MathText widget', () {
    testWidgets('renders inline, display, selectable, and clamped math',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildMathDbTheme(Brightness.light),
          home: const Scaffold(
            body: Column(
              children: [
                MathText(r'T^n \subset \mathbb{C}^n and \frac{1}{2}'),
                MathText(
                  r'$$\frac{1}{\sqrt{2\pi}} \int_{-\infty}^{\infty} e^{-x^2/2} dx = 1$$',
                  selectable: true,
                ),
                MathText(
                  r'sum_{k=1}^{p-1} 1/k ≡ 0 (mod p^2) with extra trailing prose',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MathText), findsNWidgets(3));
      expect(find.byType(SelectionArea), findsOneWidget);
      expect(find.textContaining('√'), findsOneWidget);
    });
  });
}
