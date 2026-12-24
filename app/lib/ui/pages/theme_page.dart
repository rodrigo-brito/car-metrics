import 'package:flutter/material.dart';

import '../../app/theme_prefs.dart';
import '../../l10n/strings.dart';
import '../theme.dart';
import '../widgets/gauge.dart';
import '../widgets/one_line.dart';

/// Escolha do tema: cada opção mostra o próprio mostrador. O toque já aplica e guarda.
class ThemePage extends StatelessWidget {
  const ThemePage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ThemePage()));

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: painelTheme,
      builder: (context, current, _) => Scaffold(
        appBar: AppBar(
          backgroundColor: Palette.panel,
          title: Text(tr.themeTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                sliver: SliverGrid.extent(
                  maxCrossAxisExtent: 240,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.84,
                  children: [for (final t in PainelTheme.all) _ThemeCard(theme: t, selected: t == current)],
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Text(tr.themeHint, style: TextStyle(color: Palette.muted, fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.theme, required this.selected});
  final PainelTheme theme;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: theme.bg,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? theme.accent : theme.line, width: 2),
        ),
        child: InkWell(
          onTap: () => ThemePrefs.choose(theme),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: LayoutBuilder(
                      builder: (context, box) => Center(
                        child: SpeedGauge(speedKmh: 87, rpm: 4200, size: box.biggest.shortestSide, theme: theme),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 24,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (selected) ...[
                        Icon(Icons.check, size: 18, color: theme.accent),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: OneLine(
                          theme.name,
                          style: TextStyle(color: theme.txt, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
