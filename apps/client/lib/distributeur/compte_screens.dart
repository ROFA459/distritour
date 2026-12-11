import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/services/api_client.dart';
import 'package:distritour_shared/core/services/api.dart';

import 'data.dart';
import 'dt_ui.dart';

/// ─── D9 : Mon espace distributeur ───────────────────────────
class CompteScreen extends StatelessWidget {
  const CompteScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Se déconnecter ?', style: DT.h2),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await ApiClient.logout();
      if (!context.mounted) return;
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    void soon(String t) =>
        dtToast(context, '$t : à brancher', icon: Icons.info_outline);
    return DtPage(
      header: DtHeader(onAction: () => context.go('/distributeur/demandes')),
      children: [
        const DtTitle(
          'Mon espace distributeur',
          'Tout votre compte, au même endroit.',
        ),
        const SizedBox(height: 14),
        const DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Votre activité DistriTour',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Espace distributeur',
                style: TextStyle(color: DT.lightOnDark, fontSize: 11),
              ),
            ],
          ),
        ),
        DtCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              MenuRow(
                'Demandes clients',
                onTap: () => context.go('/distributeur/demandes'),
              ),
              MenuRow(
                'Ma tournée',
                onTap: () => context.go('/distributeur/tournee'),
              ),
              MenuRow(
                'Mon stock',
                onTap: () => context.go('/distributeur/stock'),
              ),
              MenuRow(
                'Mes statistiques',
                onTap: () => context.go('/distributeur/stats'),
              ),
              MenuRow(
                'Mon profil',
                onTap: () => context.push('/distributeur/compte/profil'),
              ),
              MenuRow('Aide et support', onTap: () => soon('Aide et support')),
              MenuRow(
                'Paramètres',
                last: true,
                onTap: () => soon('Paramètres'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => _logout(context),
            child: const Text(
              'Se déconnecter',
              style: TextStyle(
                color: DT.grey,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// ─── D16 : Mon profil ───────────────────────────────────────
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final s = DistribStore.I;
  late final _tel = TextEditingController(text: s.telephone);
  late final _veh = TextEditingController(text: s.vehicule);
  late final _cap = TextEditingController(text: '${s.capaciteKg}');
  late final _zone = TextEditingController(text: s.zone);
  late final _lim = TextEditingController(text: '${s.limite}');
  String? _err;

  @override
  void dispose() {
    _tel.dispose();
    _veh.dispose();
    _cap.dispose();
    _zone.dispose();
    _lim.dispose();
    super.dispose();
  }

  void _save() {
    final cap = int.tryParse(_cap.text.trim());
    final lim = int.tryParse(_lim.text.trim());
    if (_tel.text.trim().isEmpty) {
      setState(() => _err = 'Le téléphone est obligatoire.');
      return;
    }
    if (cap == null || cap <= 0 || lim == null || lim <= 0) {
      setState(
        () => _err =
            'Capacité et limite doivent être des nombres supérieurs à 0.',
      );
      return;
    }
    s.saveProfil(
      tel: _tel.text.trim(),
      veh: _veh.text.trim(),
      capacite: cap,
      zoneTxt: _zone.text.trim(),
      limiteMax: lim,
    );
    setState(() => _err = null);
    dtToast(context, 'Profil enregistré', icon: Icons.check_rounded);
  }

  @override
  Widget build(BuildContext context) {
    return DtPage(
      header: const DtHeader(action: HeaderAction.bell),
      bottom: DtButton('Enregistrer', onPressed: _save),
      children: [
        const DtTitle('Mon profil', 'Informations de votre activité'),
        const SizedBox(height: 16),
        DtField(
          label: 'Téléphone',
          controller: _tel,
          keyboardType: TextInputType.phone,
        ),
        DtField(label: 'Véhicule', controller: _veh),
        DtField(
          label: 'Capacité',
          controller: _cap,
          keyboardType: TextInputType.number,
          suffix: 'kg',
        ),
        DtField(label: "Zone d'activité", controller: _zone),
        DtField(
          label: 'Limite de demandes simultanées',
          controller: _lim,
          keyboardType: TextInputType.number,
        ),
        if (_err != null) DtBanner(kind: BannerKind.red, text: _err!),
      ],
    );
  }
}
