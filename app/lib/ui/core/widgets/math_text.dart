import 'package:material_ui/material_ui.dart';

/// AST node produced by [parseMathInline] and [parseMathBlocks].
sealed class MathNode {
  const MathNode();
}

final class MathTextNode extends MathNode {
  const MathTextNode(this.text);
  final String text;
}

final class MathStyledNode extends MathNode {
  const MathStyledNode(
    this.children, {
    this.italic = false,
    this.bold = false,
    this.overline = false,
  });
  final List<MathNode> children;
  final bool italic;
  final bool bold;
  final bool overline;
}

final class MathScriptNode extends MathNode {
  const MathScriptNode({
    this.sup,
    this.sub,
  });
  final List<MathNode>? sup;
  final List<MathNode>? sub;
}

final class MathFracNode extends MathNode {
  const MathFracNode({
    required this.numerator,
    required this.denominator,
  });
  final List<MathNode> numerator;
  final List<MathNode> denominator;
}

final class MathSqrtNode extends MathNode {
  const MathSqrtNode({
    required this.radicand,
    this.index,
  });
  final List<MathNode> radicand;
  final List<MathNode>? index;
}

final class MathBlock {
  const MathBlock({required this.nodes, required this.isDisplay});
  final List<MathNode> nodes;
  final bool isDisplay;
}

/// Splits text into prose/inline blocks and display math blocks (`$$...$$`, `\[...\]`).
List<MathBlock> parseMathBlocks(String input) {
  final blocks = <MathBlock>[];
  final pattern = RegExp(r'\$\$([\s\S]+?)\$\$|\\\[([\s\S]+?)\\\]');
  var cursor = 0;
  for (final match in pattern.allMatches(input)) {
    if (match.start > cursor) {
      final before = input.substring(cursor, match.start);
      if (before.trim().isNotEmpty) {
        blocks.add(MathBlock(nodes: parseMathInline(before), isDisplay: false));
      }
    }
    final expr = (match.group(1) ?? match.group(2) ?? '').trim();
    if (expr.isNotEmpty) {
      blocks.add(
        MathBlock(
          nodes: _parseMathSequence(expr, inMathMode: true),
          isDisplay: true,
        ),
      );
    }
    cursor = match.end;
  }
  if (cursor < input.length) {
    final rest = input.substring(cursor);
    if (rest.isNotEmpty) {
      blocks.add(MathBlock(nodes: parseMathInline(rest), isDisplay: false));
    }
  }
  if (blocks.isEmpty) {
    blocks.add(const MathBlock(nodes: [MathTextNode('')], isDisplay: false));
  }
  return blocks;
}

/// Parses inline prose with optional `$...$`, `\(...\)`, and bare LaTeX/math syntax.
List<MathNode> parseMathInline(String input) {
  return _parseMathSequence(input, inMathMode: false);
}

final _urlRegex = RegExp(r'^https?://[^\s<>]+');

const _bareGreekMap = <String, String>{
  'alpha': 'α',
  'beta': 'β',
  'gamma': 'γ',
  'delta': 'δ',
  'epsilon': 'ε',
  'eps': 'ε',
  'theta': 'θ',
  'lambda': 'λ',
  'mu': 'μ',
  'nu': 'ν',
  'pi': 'π',
  'rho': 'ρ',
  'sigma': 'σ',
  'tau': 'τ',
  'phi': 'φ',
  'chi': 'χ',
  'psi': 'ψ',
  'omega': 'ω',
  'Gamma': 'Γ',
  'Delta': 'Δ',
  'Theta': 'Θ',
  'Lambda': 'Λ',
  'Sigma': 'Σ',
  'Phi': 'Φ',
  'Psi': 'Ψ',
  'Omega': 'Ω',
};

const _bareMathModeWords = <String, String>{
  ..._bareGreekMap,
  'infty': '∞',
  'infinity': '∞',
  'ell': 'ℓ',
  'flat': '♭',
  'sharp': '♯',
  'subseteq': '⊆',
  'subset': '⊂',
  'in': '∈',
  'pm': '±',
  'times': '×',
  'otimes': '⊗',
  'oplus': '⊕',
};

const _bareOperatorMap = <String, String>{
  'sum': '∑',
  'prod': '∏',
  'int': '∫',
};

const _bareProseSafeWords = <String, String>{
  'infty': '∞',
  'subseteq': '⊆',
};

const _commandSymbols = <String, String>{
  // Greek lowercase
  'alpha': 'α',
  'beta': 'β',
  'gamma': 'γ',
  'delta': 'δ',
  'epsilon': 'ε',
  'varepsilon': 'ε',
  'zeta': 'ζ',
  'eta': 'η',
  'theta': 'θ',
  'vartheta': 'ϑ',
  'iota': 'ι',
  'kappa': 'κ',
  'lambda': 'λ',
  'mu': 'μ',
  'nu': 'ν',
  'xi': 'ξ',
  'pi': 'π',
  'varpi': 'ϖ',
  'rho': 'ρ',
  'varrho': 'ϱ',
  'sigma': 'σ',
  'varsigma': 'ς',
  'tau': 'τ',
  'upsilon': 'υ',
  'phi': 'ϕ',
  'varphi': 'φ',
  'chi': 'χ',
  'psi': 'ψ',
  'omega': 'ω',
  // Greek uppercase
  'Gamma': 'Γ',
  'Delta': 'Δ',
  'Theta': 'Θ',
  'Lambda': 'Λ',
  'Xi': 'Ξ',
  'Pi': 'Π',
  'Sigma': 'Σ',
  'Upsilon': 'Υ',
  'Phi': 'Φ',
  'Psi': 'Ψ',
  'Omega': 'Ω',
  // Operators and relations
  'in': '∈',
  'notin': '∉',
  'ni': '∋',
  'subset': '⊂',
  'subseteq': '⊆',
  'subsetneq': '⊊',
  'supset': '⊃',
  'supseteq': '⊇',
  'cap': '∩',
  'cup': '∪',
  'bigcap': '⋂',
  'bigcup': '⋃',
  'setminus': '∖',
  'emptyset': '∅',
  'varnothing': '∅',
  'infty': '∞',
  'pm': '±',
  'mp': '∓',
  'times': '×',
  'div': '÷',
  'otimes': '⊗',
  'oplus': '⊕',
  'odot': '⊙',
  'cdot': '·',
  'circ': '∘',
  'bullet': '•',
  'star': '⋆',
  'ast': '∗',
  'wedge': '∧',
  'vee': '∨',
  'le': '≤',
  'leq': '≤',
  'ge': '≥',
  'geq': '≥',
  'neq': '≠',
  'ne': '≠',
  'll': '≪',
  'gg': '≫',
  'approx': '≈',
  'equiv': '≡',
  'sim': '∼',
  'simeq': '≃',
  'cong': '≅',
  'propto': '∝',
  'to': '→',
  'rightarrow': '→',
  'leftarrow': '←',
  'leftrightarrow': '↔',
  'mapsto': '↦',
  'hookrightarrow': '↪',
  'twoheadrightarrow': '↠',
  'longrightarrow': '⟶',
  'Rightarrow': '⇒',
  'Leftarrow': '⇐',
  'Leftrightarrow': '⇔',
  'iff': '⟺',
  'implies': '⟹',
  'forall': '∀',
  'exists': '∃',
  'nexists': '∄',
  'neg': '¬',
  'land': '∧',
  'lor': '∨',
  'partial': '∂',
  'nabla': '∇',
  'sum': '∑',
  'prod': '∏',
  'coprod': '∐',
  'int': '∫',
  'iint': '∬',
  'oint': '∮',
  'mid': '∣',
  'nmid': '∤',
  'parallel': '∥',
  'perp': '⊥',
  'angle': '∠',
  'triangle': '△',
  'square': '□',
  'ell': 'ℓ',
  'hbar': 'ℏ',
  'aleph': 'ℵ',
  'wp': '℘',
  'Re': 'ℜ',
  'Im': 'ℑ',
  'dots': '…',
  'ldots': '…',
  'cdots': '⋯',
  'vdots': '⋮',
  'ddots': '⋱',
  'langle': '⟨',
  'rangle': '⟩',
  'lfloor': '⌊',
  'rfloor': '⌋',
  'lceil': '⌈',
  'rceil': '⌉',
  'dag': '†',
  'dagger': '†',
  'prime': '′',
  'deg': '°',
  'flat': '♭',
  'sharp': '♯',
  'natural': '♮',
  // Named math functions
  'exp': 'exp',
  'log': 'log',
  'ln': 'ln',
  'sin': 'sin',
  'cos': 'cos',
  'tan': 'tan',
  'det': 'det',
  'dim': 'dim',
  'ker': 'ker',
  'coker': 'coker',
  'hom': 'hom',
  'Hom': 'Hom',
  'End': 'End',
  'Aut': 'Aut',
  'Gal': 'Gal',
  'Spec': 'Spec',
  'lim': 'lim',
  'limsup': 'lim sup',
  'liminf': 'lim inf',
  'sup': 'sup',
  'inf': 'inf',
  'max': 'max',
  'min': 'min',
  'arg': 'arg',
  'gcd': 'gcd',
  'mod': 'mod',
  'Tr': 'Tr',
  'tr': 'tr',
  'rk': 'rk',
  'id': 'id',
  // Escaped delimiters and spacing
  '{': '{',
  '}': '}',
  '%': '%',
  '&': '&',
  '_': '_',
  '#': '#',
  r'$': r'$',
  ',': ' ',
  ';': ' ',
  ':': ' ',
  ' ': ' ',
  '!': '',
  'quad': '  ',
  'qquad': '    ',
  'left': '',
  'right': '',
  'big': '',
  'Big': '',
  'bigg': '',
  'Bigg': '',
  'limits': '',
  'nolimits': '',
  'displaystyle': '',
};

const _combiningAccents = <String, String>{
  'bar': '\u0304',
  'hat': '\u0302',
  'widehat': '\u0302',
  'tilde': '\u0303',
  'widetilde': '\u0303',
  'vec': '\u20D7',
  'dot': '\u0307',
  'ddot': '\u0308',
  'acute': '\u0301',
  'grave': '\u0300',
};

const _mathbbMap = <String, String>{
  'A': '𝔸',
  'B': '𝔹',
  'C': 'ℂ',
  'D': '𝔻',
  'E': '𝔼',
  'F': '𝔽',
  'G': '𝔾',
  'H': 'ℍ',
  'I': '𝕀',
  'J': '𝕁',
  'K': '𝕂',
  'L': '𝕃',
  'M': '𝕄',
  'N': 'ℕ',
  'O': '𝕆',
  'P': 'ℙ',
  'Q': 'ℚ',
  'R': 'ℝ',
  'S': '𝕊',
  'T': '𝕋',
  'U': '𝕌',
  'V': '𝕍',
  'W': '𝕎',
  'X': '𝕏',
  'Y': '𝕐',
  'Z': 'ℤ',
  'k': '𝕜',
  '1': '𝟙',
};

const _mathcalMap = <String, String>{
  'A': '𝒜',
  'B': 'ℬ',
  'C': '𝒞',
  'D': '𝒟',
  'E': 'ℰ',
  'F': 'ℱ',
  'G': '𝒢',
  'H': 'ℋ',
  'I': 'ℐ',
  'J': '𝒥',
  'K': '𝒦',
  'L': 'ℒ',
  'M': 'ℳ',
  'N': '𝒩',
  'O': '𝒪',
  'P': '𝒫',
  'Q': '𝒬',
  'R': 'ℛ',
  'S': '𝒮',
  'T': '𝒯',
  'U': '𝒰',
  'V': '𝒱',
  'W': '𝒲',
  'X': '𝒳',
  'Y': '𝒴',
  'Z': '𝒵',
};

const _mathfrakMap = <String, String>{
  'A': '𝔄',
  'B': '𝔅',
  'C': 'ℭ',
  'D': '𝔇',
  'E': '𝔈',
  'F': '𝔉',
  'G': '𝔊',
  'H': 'ℌ',
  'I': 'ℑ',
  'J': '𝔍',
  'K': '𝔎',
  'L': '𝔏',
  'M': '𝔐',
  'N': '𝔑',
  'O': '𝔒',
  'P': '𝔓',
  'Q': '𝔔',
  'R': 'ℜ',
  'S': '𝔖',
  'T': '𝔗',
  'U': '𝔘',
  'V': '𝔙',
  'W': '𝔚',
  'X': '𝔛',
  'Y': '𝔜',
  'Z': 'ℨ',
  'a': '𝔞',
  'b': '𝔟',
  'c': '𝔠',
  'd': '𝔡',
  'e': '𝔢',
  'f': '𝔣',
  'g': '𝔤',
  'h': '𝔥',
  'i': '𝔦',
  'j': '𝔧',
  'k': '𝔨',
  'l': '𝔩',
  'm': '𝔪',
  'n': '𝔫',
  'o': '𝔬',
  'p': '𝔭',
  'q': '𝔮',
  'r': '𝔯',
  's': '𝔰',
  't': '𝔱',
  'u': '𝔲',
  'v': '𝔳',
  'w': '𝔴',
  'x': '𝔵',
  'y': '𝔶',
  'z': '𝔷',
};

List<MathNode> _parseMathSequence(String input, {required bool inMathMode}) {
  final nodes = <MathNode>[];
  final textBuf = StringBuffer();
  var i = 0;

  void flushText() {
    if (textBuf.isNotEmpty) {
      nodes.add(MathTextNode(textBuf.toString()));
      textBuf.clear();
    }
  }

  while (i < input.length) {
    final ch = input[i];

    // Preserve URLs verbatim so underscores in paths are untouched.
    if (!inMathMode && ch == 'h' && i + 7 < input.length) {
      final urlMatch = _urlRegex.firstMatch(input.substring(i));
      if (urlMatch != null) {
        textBuf.write(urlMatch.group(0)!);
        i += urlMatch.end;
        continue;
      }
    }

    // Inline math delimiters: $...$
    if (!inMathMode && ch == r'$') {
      final closeIdx = input.indexOf(r'$', i + 1);
      if (closeIdx > i + 1) {
        flushText();
        final inner = input.substring(i + 1, closeIdx);
        nodes.addAll(_parseMathSequence(inner, inMathMode: true));
        i = closeIdx + 1;
        continue;
      }
    }

    // Inline math delimiters: \(...\)
    if (!inMathMode && ch == r'\' && i + 1 < input.length && input[i + 1] == '(') {
      final closeIdx = input.indexOf(r'\)', i + 2);
      if (closeIdx > i + 1) {
        flushText();
        final inner = input.substring(i + 2, closeIdx);
        nodes.addAll(_parseMathSequence(inner, inMathMode: true));
        i = closeIdx + 2;
        continue;
      }
    }

    // ASCII math operators
    if (ch == '<' && input.startsWith('<->', i)) {
      textBuf.write('↔');
      i += 3;
      continue;
    }
    if (ch == '-' && input.startsWith('->', i)) {
      textBuf.write('→');
      i += 2;
      continue;
    }
    if (ch == '<' && input.startsWith('<=', i)) {
      textBuf.write('≤');
      i += 2;
      continue;
    }
    if (ch == '>' && input.startsWith('>=', i)) {
      textBuf.write('≥');
      i += 2;
      continue;
    }
    if (ch == '!' && input.startsWith('!=', i)) {
      textBuf.write('≠');
      i += 2;
      continue;
    }

    // Backslash commands
    if (ch == r'\' && i + 1 < input.length) {
      final next = input[i + 1];
      if (_isAsciiLetter(next)) {
        final startCmd = i + 1;
        var endCmd = startCmd;
        while (endCmd < input.length && _isAsciiLetter(input[endCmd])) {
          endCmd++;
        }
        final cmd = input.substring(startCmd, endCmd);

        if (cmd == 'frac' || cmd == 'dfrac' || cmd == 'tfrac') {
          final numGroup = _readGroupOrToken(input, endCmd);
          if (numGroup != null) {
            final denGroup = _readGroupOrToken(input, numGroup.nextIndex);
            if (denGroup != null) {
              flushText();
              nodes.add(
                MathFracNode(
                  numerator: _parseMathSequence(numGroup.content, inMathMode: true),
                  denominator: _parseMathSequence(denGroup.content, inMathMode: true),
                ),
              );
              i = denGroup.nextIndex;
              continue;
            }
          }
        }

        if (cmd == 'sqrt') {
          var pos = _skipSpaces(input, endCmd);
          List<MathNode>? indexNodes;
          if (pos < input.length && input[pos] == '[') {
            final bracket = _readBalanced(input, pos, '[', ']');
            if (bracket != null) {
              indexNodes = _parseMathSequence(bracket.content, inMathMode: true);
              pos = bracket.nextIndex;
            }
          }
          final radGroup = _readGroupOrToken(input, pos);
          if (radGroup != null) {
            flushText();
            nodes.add(
              MathSqrtNode(
                radicand: _parseMathSequence(radGroup.content, inMathMode: true),
                index: indexNodes,
              ),
            );
            i = radGroup.nextIndex;
            continue;
          }
        }

        if (cmd == 'xrightarrow') {
          var pos = _skipSpaces(input, endCmd);
          String? below;
          if (pos < input.length && input[pos] == '[') {
            final bracket = _readBalanced(input, pos, '[', ']');
            if (bracket != null) {
              below = bracket.content;
              pos = bracket.nextIndex;
            }
          }
          final above = _readGroupOrToken(input, pos);
          if (above != null) {
            flushText();
            textBuf.write('⟶');
            flushText();
            nodes.add(
              MathScriptNode(
                sup: _parseMathSequence(above.content, inMathMode: true),
                sub: below != null
                    ? _parseMathSequence(below, inMathMode: true)
                    : null,
              ),
            );
            i = above.nextIndex;
            continue;
          }
        }

        if (cmd == 'mathbb' || cmd == 'mathcal' || cmd == 'mathfrak') {
          final arg = _readGroupOrToken(input, endCmd);
          if (arg != null) {
            final map = cmd == 'mathbb'
                ? _mathbbMap
                : (cmd == 'mathcal' ? _mathcalMap : _mathfrakMap);
            textBuf.write(_mapUnicodeChars(arg.content, map));
            i = arg.nextIndex;
            continue;
          }
        }

        if (cmd == 'mathrm' ||
            cmd == 'operatorname' ||
            cmd == 'text' ||
            cmd == 'textrm' ||
            cmd == 'mathsf' ||
            cmd == 'mathbf' ||
            cmd == 'mathit') {
          final arg = _readGroupOrToken(input, endCmd);
          if (arg != null) {
            final inner = _parseMathSequence(arg.content, inMathMode: true);
            if (cmd == 'mathbf') {
              flushText();
              nodes.add(MathStyledNode(inner, bold: true));
            } else if (cmd == 'mathit') {
              flushText();
              nodes.add(MathStyledNode(inner, italic: true));
            } else {
              flushText();
              nodes.addAll(inner);
            }
            i = arg.nextIndex;
            continue;
          }
        }

        if (cmd == 'overline') {
          final arg = _readGroupOrToken(input, endCmd);
          if (arg != null) {
            flushText();
            nodes.add(
              MathStyledNode(
                _parseMathSequence(arg.content, inMathMode: true),
                overline: true,
              ),
            );
            i = arg.nextIndex;
            continue;
          }
        }

        final accent = _combiningAccents[cmd];
        if (accent != null) {
          final arg = _readGroupOrToken(input, endCmd);
          if (arg != null) {
            final baseNodes = _parseMathSequence(arg.content, inMathMode: true);
            final baseStr = _flattenPlainText(baseNodes);
            if (baseStr.isNotEmpty) {
              textBuf.write(baseStr);
              textBuf.write(accent);
            }
            i = arg.nextIndex;
            continue;
          }
        }

        final symbol = _commandSymbols[cmd];
        if (symbol != null) {
          textBuf.write(symbol);
          i = endCmd;
          continue;
        }

        // Preserve unrecognized \Word (e.g. left quotient l^x\GL_1(A_l)).
        textBuf.write(r'\');
        i += 1;
        continue;
      } else {
        final single = _commandSymbols[next];
        if (single != null) {
          textBuf.write(single);
          i += 2;
          continue;
        }
      }
    }

    // Bare words: frac{a}{b}, sqrt(...), sum_/prod_/int_, Greek, and math-mode words.
    if (_isAsciiLetter(ch) && (i == 0 || !_isAsciiLetter(input[i - 1]))) {
      var endWord = i;
      while (endWord < input.length && _isAsciiLetter(input[endWord])) {
        endWord++;
      }
      final word = input.substring(i, endWord);

      if (word == 'frac' && endWord < input.length && input[endWord] == '{') {
        final numGroup = _readBalanced(input, endWord, '{', '}');
        if (numGroup != null) {
          final denGroup = _readGroupOrToken(input, numGroup.nextIndex);
          if (denGroup != null) {
            flushText();
            nodes.add(
              MathFracNode(
                numerator: _parseMathSequence(numGroup.content, inMathMode: true),
                denominator: _parseMathSequence(denGroup.content, inMathMode: true),
              ),
            );
            i = denGroup.nextIndex;
            continue;
          }
        }
      }

      if (word == 'sqrt' && endWord < input.length && input[endWord] == '(') {
        final radGroup = _readBalanced(input, endWord, '(', ')');
        if (radGroup != null) {
          flushText();
          nodes.add(
            MathSqrtNode(
              radicand: _parseMathSequence(radGroup.content, inMathMode: true),
            ),
          );
          i = radGroup.nextIndex;
          continue;
        }
      }

      final nextChar = endWord < input.length ? input[endWord] : '';
      final prevChar = i > 0 ? input[i - 1] : '';

      if (nextChar == '_' || nextChar == '^') {
        final op = _bareOperatorMap[word];
        if (op != null) {
          textBuf.write(op);
          i = endWord;
          continue;
        }
        final greek = _bareGreekMap[word];
        if (greek != null) {
          textBuf.write(greek);
          i = endWord;
          continue;
        }
      }

      if (inMathMode) {
        final mathWord = _bareMathModeWords[word];
        if (mathWord != null) {
          textBuf.write(mathWord);
          i = endWord;
          continue;
        }
      } else {
        final isWholeWordEnd = endWord == input.length || !_isAsciiLetter(nextChar);
        if (isWholeWordEnd) {
          final safeWord = _bareProseSafeWords[word];
          if (safeWord != null) {
            textBuf.write(safeWord);
            i = endWord;
            continue;
          }
        }
        // Bare Greek names in unambiguous math positions: theta(G, pi/2, |Lambda|, (Lambda
        final isMathContext = nextChar == '(' ||
            nextChar == '/' ||
            nextChar == '|' ||
            prevChar == '|' ||
            (word == 'Lambda' &&
                (nextChar == ' ' || nextChar == ')' || nextChar == ',' || nextChar == '⊂' || nextChar == '∈'));
        if (isMathContext && isWholeWordEnd) {
          final greek = _bareGreekMap[word];
          if (greek != null) {
            textBuf.write(greek);
            i = endWord;
            continue;
          }
        }
      }
    }

    // Superscripts and subscripts (combine adjacent _ and ^ in either order).
    if (ch == '^' || ch == '_') {
      List<MathNode>? sup;
      List<MathNode>? sub;
      var pos = i;
      var parsedAny = false;

      while (pos < input.length && (input[pos] == '^' || input[pos] == '_')) {
        final isSup = input[pos] == '^';
        if ((isSup && sup != null) || (!isSup && sub != null)) break;
        final scriptArg = _readScriptArg(input, pos + 1);
        if (scriptArg == null) break;
        parsedAny = true;
        final parsed = _parseMathSequence(scriptArg.content, inMathMode: true);
        if (isSup) {
          sup = parsed;
        } else {
          sub = parsed;
        }
        pos = scriptArg.nextIndex;
      }

      if (parsedAny) {
        flushText();
        nodes.add(MathScriptNode(sup: sup, sub: sub));
        i = pos;
        continue;
      }
    }

    // In math mode, drop unescaped braces used solely for grouping.
    if (inMathMode && (ch == '{' || ch == '}')) {
      i++;
      continue;
    }

    textBuf.write(ch);
    i++;
  }

  flushText();
  return nodes;
}

class _Slice {
  const _Slice(this.content, this.nextIndex);
  final String content;
  final int nextIndex;
}

int _skipSpaces(String input, int index) {
  var i = index;
  while (i < input.length && input[i] == ' ') {
    i++;
  }
  return i;
}

bool _isAsciiLetter(String ch) {
  if (ch.isEmpty) return false;
  final code = ch.codeUnitAt(0);
  return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
}

bool _isAsciiDigit(String ch) {
  if (ch.isEmpty) return false;
  final code = ch.codeUnitAt(0);
  return code >= 48 && code <= 57;
}

bool _isScriptSymbol(String ch) {
  return ch == '+' ||
      ch == '-' ||
      ch == '∗' ||
      ch == '*' ||
      ch == '′' ||
      ch == "'" ||
      ch == '∞' ||
      ch == '⊗';
}

_Slice? _readBalanced(String input, int start, String open, String close) {
  if (start >= input.length || input[start] != open) return null;
  var depth = 0;
  for (var i = start; i < input.length; i++) {
    final c = input[i];
    if (c == r'\' && i + 1 < input.length) {
      i++;
      continue;
    }
    if (c == open) {
      depth++;
    } else if (c == close) {
      depth--;
      if (depth == 0) {
        return _Slice(input.substring(start + 1, i), i + 1);
      }
    }
  }
  return null;
}

_Slice? _readGroupOrToken(String input, int start) {
  final pos = _skipSpaces(input, start);
  if (pos >= input.length) return null;
  if (input[pos] == '{') {
    return _readBalanced(input, pos, '{', '}');
  }
  if (input[pos] == r'\' && pos + 1 < input.length) {
    var end = pos + 1;
    if (_isAsciiLetter(input[end])) {
      while (end < input.length && _isAsciiLetter(input[end])) {
        end++;
      }
    } else {
      end++;
    }
    return _Slice(input.substring(pos, end), end);
  }
  return _Slice(input[pos], pos + 1);
}

_Slice? _readScriptArg(String input, int start) {
  if (start >= input.length) return null;
  final ch = input[start];
  if (ch == '{') {
    return _readBalanced(input, start, '{', '}');
  }
  if (ch == '(') {
    final balanced = _readBalanced(input, start, '(', ')');
    if (balanced != null) return balanced;
  }
  if (ch == r'\' && start + 1 < input.length) {
    var end = start + 1;
    if (_isAsciiLetter(input[end])) {
      while (end < input.length && _isAsciiLetter(input[end])) {
        end++;
      }
      return _Slice(input.substring(start, end), end);
    }
    return null;
  }
  if (_isAsciiLetter(ch)) {
    var end = start + 1;
    while (end < input.length && _isAsciiLetter(input[end])) {
      end++;
    }
    return _Slice(input.substring(start, end), end);
  }
  if (_isAsciiDigit(ch)) {
    var end = start + 1;
    while (end < input.length && _isAsciiDigit(input[end])) {
      end++;
    }
    return _Slice(input.substring(start, end), end);
  }
  if (_isScriptSymbol(ch)) {
    return _Slice(ch, start + 1);
  }
  return null;
}

String _mapUnicodeChars(String text, Map<String, String> map) {
  final buf = StringBuffer();
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    buf.write(map[ch] ?? ch);
  }
  return buf.toString();
}

String _flattenPlainText(List<MathNode> nodes) {
  final buf = StringBuffer();
  for (final node in nodes) {
    switch (node) {
      case MathTextNode(:final text):
        buf.write(text);
      case MathStyledNode(:final children):
        buf.write(_flattenPlainText(children));
      case MathScriptNode(:final sup, :final sub):
        if (sub != null) buf.write(_flattenPlainText(sub));
        if (sup != null) buf.write(_flattenPlainText(sup));
      case MathFracNode(:final numerator, :final denominator):
        buf.write('${_flattenPlainText(numerator)}/${_flattenPlainText(denominator)}');
      case MathSqrtNode(:final radicand):
        buf.write('√${_flattenPlainText(radicand)}');
    }
  }
  return buf.toString();
}

/// Renders inline and display mathematical notation without external dependencies.
class MathText extends StatelessWidget {
  const MathText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.selectable = false,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool selectable;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.merge(style);
    final blocks = parseMathBlocks(text);

    Widget content;
    if (blocks.length == 1 && !blocks.first.isDisplay) {
      content = _buildInlineText(context, blocks.first.nodes, baseStyle);
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final block in blocks)
            if (block.isDisplay)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Center(
                  child: _buildInlineText(
                    context,
                    block.nodes,
                    baseStyle.copyWith(fontSize: (baseStyle.fontSize ?? 14) + 1.5),
                    forceAlign: TextAlign.center,
                  ),
                ),
              )
            else
              _buildInlineText(context, block.nodes, baseStyle),
        ],
      );
    }

    if (selectable && maxLines == null) {
      return SelectionArea(child: content);
    }
    return content;
  }

  Widget _buildInlineText(
    BuildContext context,
    List<MathNode> nodes,
    TextStyle baseStyle, {
    TextAlign? forceAlign,
  }) {
    final spans = _buildSpans(nodes, baseStyle);
    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      maxLines: maxLines,
      overflow: overflow ?? (maxLines != null ? TextOverflow.ellipsis : null),
      textAlign: forceAlign ?? textAlign,
    );
  }

  List<InlineSpan> _buildSpans(List<MathNode> nodes, TextStyle style) {
    final baseFontSize = style.fontSize ?? 14.0;
    final scriptStyle = style.copyWith(
      fontSize: baseFontSize * 0.72,
      height: 1.05,
    );
    final fracStyle = style.copyWith(
      fontSize: baseFontSize * 0.78,
      height: 1.1,
    );

    final spans = <InlineSpan>[];
    for (final node in nodes) {
      switch (node) {
        case MathTextNode(:final text):
          spans.add(TextSpan(text: text, style: style));
        case MathStyledNode(:final children, :final italic, :final bold, :final overline):
          final nextStyle = style.copyWith(
            fontStyle: italic ? FontStyle.italic : style.fontStyle,
            fontWeight: bold ? FontWeight.w700 : style.fontWeight,
            decoration: overline ? TextDecoration.overline : style.decoration,
          );
          spans.addAll(_buildSpans(children, nextStyle));
        case MathScriptNode(:final sup, :final sub):
          if (sup != null && sub != null) {
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 1),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          style: scriptStyle,
                          children: _buildSpans(sup, scriptStyle),
                        ),
                        maxLines: 1,
                      ),
                      Text.rich(
                        TextSpan(
                          style: scriptStyle,
                          children: _buildSpans(sub, scriptStyle),
                        ),
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ),
            );
          } else if (sup != null) {
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: EdgeInsets.only(bottom: baseFontSize * 0.36),
                  child: Text.rich(
                    TextSpan(
                      style: scriptStyle,
                      children: _buildSpans(sup, scriptStyle),
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
            );
          } else if (sub != null) {
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: EdgeInsets.only(top: baseFontSize * 0.32),
                  child: Text.rich(
                    TextSpan(
                      style: scriptStyle,
                      children: _buildSpans(sub, scriptStyle),
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
            );
          }
        case MathFracNode(:final numerator, :final denominator):
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        TextSpan(
                          style: fracStyle,
                          children: _buildSpans(numerator, fracStyle),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(vertical: 1),
                        color: style.color ?? const Color(0xFF111827),
                      ),
                      Text.rich(
                        TextSpan(
                          style: fracStyle,
                          children: _buildSpans(denominator, fracStyle),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        case MathSqrtNode(:final radicand, :final index):
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (index != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: baseFontSize * 0.45),
                      child: Text.rich(
                        TextSpan(
                          style: scriptStyle,
                          children: _buildSpans(index, scriptStyle),
                        ),
                      ),
                    ),
                  Text('√', style: style),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: style.color ?? const Color(0xFF111827),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 1, top: 1),
                      child: Text.rich(
                        TextSpan(
                          style: style,
                          children: _buildSpans(radicand, style),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
      }
    }
    return spans;
  }
}
