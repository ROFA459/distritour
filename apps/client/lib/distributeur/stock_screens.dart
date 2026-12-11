import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/services/api.dart';

import 'data.dart';
import 'dt_ui.dart';

/// ─── D4 : Mon stock ─────────────────────────────────────────
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final items = s.stock
            .where((p) => p.nom.toLowerCase().contains(query.toLowerCase()))
            .toList();
        return DtPage(
          header: const DtHeader(),
          children: [
            const DtTitle(
              'Mon stock',
              'Vos produits prêts à prendre la route.',
            ),
            const SizedBox(height: 14),
            DarkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 10,
                    children: [
                      Text(
                        '${s.catalogue}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'références en catalogue',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${s.alertes} alertes de réapprovisionnement',
                    style: const TextStyle(color: DT.lightOnDark, fontSize: 11),
                  ),
                ],
              ),
            ),
            TextField(
              onChanged: (v) => setState(() => query = v),
              style: DT.body,
              decoration: InputDecoration(
                hintText: 'Rechercher un produit...',
                hintStyle: const TextStyle(color: DT.grey, fontSize: 13),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: DT.grey,
                ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: DT.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: DT.orange),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text('Produits prioritaires', style: DT.h2),
                ),
                InkWell(
                  onTap: () => dtToast(
                    context,
                    'Catalogue complet : à brancher à l’API',
                    icon: Icons.info_outline,
                  ),
                  child: Text(
                    'Voir les ${s.catalogue}',
                    style: const TextStyle(
                      color: DT.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final p in items) _StockRow(p),
            const SizedBox(height: 4),
            DtButton(
              '+ Ajouter un produit',
              kind: BtnKind.outline,
              onPressed: () => context.push('/distributeur/stock/ajouter'),
            ),
          ],
        );
      },
    );
  }
}

class _StockRow extends StatelessWidget {
  const _StockRow(this.p);
  final ProduitStock p;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color fg;
    late final Color bg;
    switch (p.status) {
      case StockStatus.disponible:
        label = 'Disponible';
        fg = DT.green;
        bg = DT.mint;
        break;
      case StockStatus.faible:
        label = 'Stock faible';
        fg = DT.orange;
        bg = DT.peach;
        break;
      case StockStatus.rupture:
        label = 'Rupture';
        fg = DT.red;
        bg = DT.redLight;
        break;
    }
    return DtCard(
      onTap: () => context.push('/distributeur/stock/ajouter?id=${p.id}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nom, style: DT.bold.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(p.cond, style: DT.small),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          StockTile(qte: p.qte, unite: p.unite, bg: bg, fg: fg),
        ],
      ),
    );
  }
}

/// ─── D11 : Ajouter au stock (ou modifier si editId) ─────────
class AjouterStockScreen extends StatefulWidget {
  const AjouterStockScreen({super.key, this.editId});
  final String? editId;

  @override
  State<AjouterStockScreen> createState() => _AjouterStockScreenState();
}

class _AjouterStockScreenState extends State<AjouterStockScreen> {
  final _nom = TextEditingController();
  final _cond = TextEditingController();
  final _qte = TextEditingController();
  final _seuil = TextEditingController();
  String _unite = 'colis';
  String? _err;

  @override
  void initState() {
    super.initState();
    final p = widget.editId == null
        ? null
        : DistribStore.I.produit(widget.editId!);
    if (p != null) {
      _nom.text = p.nom;
      _cond.text = p.cond;
      _qte.text = '${p.qte}';
      _seuil.text = '${p.seuil}';
      _unite = p.unite;
    }
  }

  @override
  void dispose() {
    _nom.dispose();
    _cond.dispose();
    _qte.dispose();
    _seuil.dispose();
    super.dispose();
  }

  void _save() {
    final nom = _nom.text.trim();
    final q = _qte.text.trim().isEmpty ? 0 : int.tryParse(_qte.text.trim());
    final seuil = _seuil.text.trim().isEmpty
        ? 10
        : int.tryParse(_seuil.text.trim());
    if (nom.isEmpty) {
      setState(() => _err = 'Le nom du produit est obligatoire.');
      return;
    }
    if (q == null || q < 0 || seuil == null || seuil < 0) {
      setState(
        () => _err = 'Quantité et seuil doivent être des nombres positifs.',
      );
      return;
    }
    DistribStore.I.saveProduit(
      ProduitStock(
        id: widget.editId ?? 'p${DateTime.now().millisecondsSinceEpoch}',
        nom: nom,
        cond: _cond.text.trim(),
        qte: q,
        unite: _unite,
        seuil: seuil,
      ),
    );
    dtToast(context, 'Produit enregistré', icon: Icons.check_rounded);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.editId != null;
    return DtPage(
      header: const DtHeader(action: HeaderAction.back),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DtButton('Enregistrer le produit', onPressed: _save),
          const SizedBox(height: 8),
          DtButton(
            'Annuler',
            kind: BtnKind.soft,
            onPressed: () => context.pop(),
          ),
        ],
      ),
      children: [
        DtTitle(
          edit ? 'Modifier le produit' : 'Ajouter au stock',
          'Gardez votre catalogue à jour.',
        ),
        const SizedBox(height: 16),
        DtField(
          label: 'Nom du produit',
          controller: _nom,
          hint: 'Ex. : Eau minérale',
        ),
        DtField(
          label: 'Conditionnement',
          controller: _cond,
          hint: 'Pack de 6 × 1,5 L',
        ),
        DtField(
          label: 'Quantité disponible',
          controller: _qte,
          hint: '0 $_unite',
          keyboardType: TextInputType.number,
        ),
        DtField(
          label: "Seuil d'alerte",
          controller: _seuil,
          hint: '10 $_unite',
          keyboardType: TextInputType.number,
        ),
        const Text(
          'Le seuil vous avertit lorsque le réapprovisionnement devient nécessaire.',
          style: DT.small,
        ),
        if (_err != null) ...[
          const SizedBox(height: 12),
          DtBanner(kind: BannerKind.red, text: _err!),
        ],
      ],
    );
  }
}
