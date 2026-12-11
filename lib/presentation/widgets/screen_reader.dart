import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class _Item {
  final String text;
  final double top;
  final double left;
  _Item(this.text, this.top, this.left);
}

/// Lee los textos que se ven AHORA en la pantalla (solo la ruta de arriba, sin las
/// pantallas de atrás ni lo que está fuera de la vista), en orden de lectura.
List<String> readScreenTexts(BuildContext? context) {
  if (context == null) return const [];
  final root = context.findRenderObject();
  if (root == null) return const [];
  final screen = Offset.zero & MediaQuery.of(context).size;
  final letter = RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]');
  final items = <_Item>[];

  void visit(RenderObject o) {
    if (o is RenderParagraph) {
      try {
        final raw = o.text.toPlainText(includeSemanticsLabels: false, includePlaceholders: false);
        final text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (text.isNotEmpty && letter.hasMatch(text) && o.attached && o.hasSize) {
          final rect = o.localToGlobal(Offset.zero) & o.size;
          if (rect.overlaps(screen)) items.add(_Item(text, rect.top, rect.left));
        }
      } catch (_) {}
    }
    // Solo hijos "visibles" (se saltan pantallas de atrás y widgets fuera de escena).
    o.visitChildrenForSemantics(visit);
  }

  visit(root);

  items.sort((a, b) {
    final dy = (a.top / 12).round() - (b.top / 12).round();
    return dy != 0 ? dy : a.left.compareTo(b.left);
  });

  final seen = <String>{};
  final out = <String>[];
  for (final i in items) {
    final t = i.text.length > 300 ? i.text.substring(0, 300) : i.text;
    if (seen.add(t)) out.add(t);
    if (out.length >= 80) break;
  }
  return out;
}
