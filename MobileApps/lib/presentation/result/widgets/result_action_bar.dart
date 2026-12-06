import 'package:flutter/material.dart';

import '../../theme/theme.dart';

/// Bar aksi **lengket (sticky)** di dasar halaman hasil pindai.
///
/// Bar ini berada di luar area `SingleChildScrollView` sehingga tombol aksi
/// (`SELESAI`, `PINDAI LAGI`, `AMBIL ULANG FOTO`) selalu terlihat dan dapat
/// diketuk tanpa perlu menggulir konten di atasnya. Gaya visual mengikuti
/// permukaan **Fresh Meat Culinary**: latar putih hangat, garis rambut atas,
/// dan bayangan lembut ke atas.
class ResultActionBar extends StatelessWidget {
  final List<Widget> actions;

  const ResultActionBar({super.key, required this.actions});

  static const Key actionBarKey = Key('result_sticky_action_bar');

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final children = <Widget>[];
    for (var i = 0; i < actions.length; i++) {
      if (i > 0) {
        children.add(const SizedBox(width: 12));
      }
      children.add(Expanded(child: actions[i]));
    }

    return Container(
      key: actionBarKey,
      decoration: BoxDecoration(
        color: colors.bgSurface,
        border: Border(top: BorderSide(color: colors.borderSubtle, width: 1)),
        boxShadow: [AppShadows.navBar()],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            14,
            AppSpacing.margin,
            14,
          ),
          child: Row(children: children),
        ),
      ),
    );
  }
}
