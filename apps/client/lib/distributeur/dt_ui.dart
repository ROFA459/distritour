import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/theme/app_theme.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/app_text_field.dart';

import '../features/distributeur/presentation/widgets/distributor_nav_bar.dart';

/// ─────────────────────────────────────────────────────────────
/// DESIGN SYSTEM DistriTour (côté distributeur)
/// Ce fichier regroupe les couleurs et les petits widgets communs.
/// Lors de l'intégration, DtButton / DtField / DtNavBar / DtLogo
/// peuvent être remplacés par vos widgets existants (voir le prompt).
/// ─────────────────────────────────────────────────────────────
class DT {
  DT._();

  static const orange = AppColors.orange;
  static const dark = AppColors.nightBrown;
  static const bg = AppColors.background;
  static const border = AppColors.border;
  static const peach = AppColors.softPeach;
  static const green = AppColors.deliveryGreen;
  static const mint = AppColors.mint;
  static const yellow = AppColors.yellow;
  static const red = AppColors.red;
  static const redLight = AppColors.redLight;
  static const grey = AppColors.textSecondary;
  static const beige = Color(0xFFF1EBE6);
  static const lightOnDark = AppColors.textMuted;

  static const logoAsset = 'assets/images/logo-orange.svg';

  static const h1 = TextStyle(
    fontFamily: 'SpaceGrotesk',
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: dark,
    height: 1.15,
  );
  static const h2 = TextStyle(
    fontFamily: 'SpaceGrotesk',
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: dark,
  );
  static const body = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    color: dark,
    height: 1.35,
  );
  static const bold = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: dark,
  );
  static const small = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11,
    color: grey,
    height: 1.3,
  );
}

ThemeData dtTheme() => AppTheme.getThemeFor(AppType.driver);

/// ─── Actions utilitaires ────────────────────────────────────
Future<void> callPhone(String tel) =>
    launchUrl(Uri(scheme: 'tel', path: tel.replaceAll(' ', '')));

Future<void> openMaps(double lat, double lng) => launchUrl(
  Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
  mode: LaunchMode.externalApplication,
);

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    dtToast(context, 'Numéro copié', icon: Icons.check_rounded);
  }
}

void dtToast(
  BuildContext context,
  String msg, {
  IconData icon = Icons.close_rounded,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: DT.dark,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
}

/// ─── Logo ───────────────────────────────────────────────────
class DtLogo extends StatelessWidget {
  const DtLogo({super.key, this.showName = true});
  final bool showName;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          DT.logoAsset,
          package: 'distritour_shared',
          width: 28,
          height: 28,
          placeholderBuilder: (_) => const Icon(
            Icons.local_shipping_rounded,
            color: DT.orange,
            size: 26,
          ),
        ),
        if (showName) ...const [
          SizedBox(width: 6),
          Text(
            'DistriTour',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: DT.dark,
            ),
          ),
        ],
      ],
    );
  }
}

/// ─── Header ─────────────────────────────────────────────────
enum HeaderAction { menu, back, bell, none }

class DtRoundButton extends StatelessWidget {
  const DtRoundButton({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(side: BorderSide(color: DT.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: DT.dark),
        ),
      ),
    );
  }
}

class DtHeader extends StatelessWidget {
  const DtHeader({super.key, this.action = HeaderAction.menu, this.onAction});
  final HeaderAction action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return AppHeader(
      isDistributor: true,
      variant: switch (action) {
        HeaderAction.menu => AppHeaderVariant.menu,
        HeaderAction.back => AppHeaderVariant.back,
        HeaderAction.bell => AppHeaderVariant.notifications,
        HeaderAction.none => AppHeaderVariant.title,
      },
      showBackAction: action != HeaderAction.none,
      onMenu: onAction,
      onBack: onAction,
      onNotifications: onAction,
    );
  }
}

/// ─── Page (header + contenu scrollable + zone de boutons fixe) ──
class DtPage extends StatelessWidget {
  const DtPage({super.key, this.header, required this.children, this.bottom});
  final Widget? header;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DT.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ?header,
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: children,
              ),
            ),
            if (bottom != null)
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  12 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: const BoxDecoration(
                  color: DT.bg,
                  border: Border(top: BorderSide(color: DT.border)),
                ),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}

class DtTitle extends StatelessWidget {
  const DtTitle(this.title, this.subtitle, {super.key, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: DT.h1),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: DT.small),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// ─── Cartes ─────────────────────────────────────────────────
class DtCard extends StatelessWidget {
  const DtCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(14),
    this.borderColor = DT.border,
    this.borderWidth = 1,
    this.gap = 12,
  });
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsets padding;
  final Color borderColor;
  final double borderWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor, width: borderWidth),
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: padding,
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}

class DarkCard extends StatelessWidget {
  const DarkCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: DT.dark,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}

/// ─── Boutons ────────────────────────────────────────────────
enum BtnKind { primary, soft, dark, outline, danger }

class DtButton extends StatelessWidget {
  const DtButton(
    this.label, {
    super.key,
    this.onPressed,
    this.kind = BtnKind.primary,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final BtnKind kind;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      text: label,
      onPressed: onPressed,
      icon: icon,
      type: switch (kind) {
        BtnKind.primary => AppButtonType.primary,
        BtnKind.soft => AppButtonType.secondary,
        BtnKind.dark => AppButtonType.dark,
        BtnKind.outline => AppButtonType.outlined,
        BtnKind.danger => AppButtonType.danger,
      },
    );
  }
}

/// ─── Badges et bannières ────────────────────────────────────
enum BadgeKind { urgent, todo, fresh, doing, done }

class DtBadge extends StatelessWidget {
  const DtBadge(this.label, this.kind, {super.key});
  final String label;
  final BadgeKind kind;

  @override
  Widget build(BuildContext context) {
    Color bg = DT.peach;
    Color fg = DT.orange;
    if (kind == BadgeKind.todo) {
      bg = DT.beige;
      fg = DT.dark;
    } else if (kind == BadgeKind.done) {
      bg = DT.mint;
      fg = DT.green;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

enum BannerKind { yellow, mint, peach, red }

class DtBanner extends StatelessWidget {
  const DtBanner({
    super.key,
    required this.kind,
    this.title,
    required this.text,
    this.icon,
  });
  final BannerKind kind;
  final String? title;
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    Color bg = DT.yellow;
    Color fg = const Color(0xFF6B5200);
    if (kind == BannerKind.mint) {
      bg = DT.mint;
      fg = DT.green;
    } else if (kind == BannerKind.peach) {
      bg = DT.peach;
      fg = DT.orange;
    } else if (kind == BannerKind.red) {
      bg = DT.redLight;
      fg = DT.red;
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                if (title != null) const SizedBox(height: 3),
                Text(
                  text,
                  style: TextStyle(color: fg, fontSize: 12, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ─── Filtres (Semaine / Mois / Année ...) ───────────────────
class DtChips extends StatelessWidget {
  const DtChips({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == labels.length - 1 ? 0 : 8),
              child: Material(
                color: i == index ? DT.dark : Colors.white,
                shape: StadiumBorder(
                  side: BorderSide(color: i == index ? DT.dark : DT.border),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onChanged(i),
                  child: SizedBox(
                    height: 36,
                    child: Center(
                      child: Text(
                        labels[i],
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: i == index ? Colors.white : DT.dark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// ─── Champ de texte ─────────────────────────────────────────
class DtField extends StatelessWidget {
  const DtField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.suffix,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppTextField(
        label: label,
        hint: hint,
        keyboardType: keyboardType ?? TextInputType.text,
        suffixIcon: suffix == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Center(
                  widthFactor: 1,
                  child: Text(suffix!, style: AppTextStyles.bodySmall),
                ),
              ),
        controller: controller,
      ),
    );
  }
}

/// ─── Ligne de menu ──────────────────────────────────────────
class MenuRow extends StatelessWidget {
  const MenuRow(
    this.label, {
    super.key,
    required this.onTap,
    this.last = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: DT.border)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: DT.bold)),
            const Icon(Icons.chevron_right_rounded, size: 18, color: DT.grey),
          ],
        ),
      ),
    );
  }
}

/// ─── Pastille de stock ──────────────────────────────────────
class StockTile extends StatelessWidget {
  const StockTile({
    super.key,
    required this.qte,
    required this.unite,
    required this.bg,
    required this.fg,
  });
  final int qte;
  final String unite;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$qte',
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          Text(unite, style: TextStyle(color: fg, fontSize: 9)),
        ],
      ),
    );
  }
}

/// ─── Tuile statistique ──────────────────────────────────────
class StatTile extends StatelessWidget {
  const StatTile(this.value, this.label, {super.key});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DtCard(
      gap: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: DT.dark,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: DT.small),
        ],
      ),
    );
  }
}

/// ─── Graphique à barres (sans librairie) ────────────────────
class BarChartMock extends StatelessWidget {
  const BarChartMock({
    super.key,
    required this.values,
    required this.labels,
    required this.highlight,
    this.showValues = true,
    this.height = 90,
  });
  final List<int> values;
  final List<String> labels;
  final int highlight;
  final bool showValues;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(1, (m, v) => v > m ? v : m);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: values.length > 8 ? 2 : 6,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showValues)
                    Text(
                      '${values[i]}',
                      style: const TextStyle(fontSize: 8, color: DT.grey),
                    ),
                  const SizedBox(height: 3),
                  Container(
                    height: values[i] == 0 ? 6 : height * values[i] / maxV,
                    decoration: BoxDecoration(
                      color: values[i] == 0
                          ? DT.border
                          : (i == highlight ? DT.orange : DT.dark),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    labels[i],
                    style: const TextStyle(fontSize: 9, color: DT.grey),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// ─── Barre de navigation distributeur (4 onglets) ───────────
class DtNavBar extends StatelessWidget {
  const DtNavBar({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return DistributorNavBar(currentIndex: index, onTap: onTap);
  }
}
