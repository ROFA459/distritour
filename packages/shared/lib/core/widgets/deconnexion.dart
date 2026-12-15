import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../routing/app_routes.dart';
import '../services/api.dart';
import '../services/api_client.dart';

/// Demande confirmation, ferme la session, puis revient à l'accueil public.
///
/// Partagé par les deux espaces : côté commerçant le bouton se contentait
/// d'aller sur `/login` sans vider la session, et le routeur — voyant
/// l'utilisateur toujours connecté — le renvoyait aussitôt sur `/accueil`,
/// si bien que le bouton semblait ne rien faire.
///
/// Renvoie `true` si la session a bien été fermée.
Future<bool> confirmerDeconnexion(BuildContext context) async {
  final confirme = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Se déconnecter'),
      content: const Text('Voulez-vous vraiment vous déconnecter ?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Déconnexion'),
        ),
      ],
    ),
  );
  if (confirme != true) return false;

  // La session est vidée en mémoire quoi qu'il arrive ; si le nettoyage du
  // stockage échoue (plugin absent, disque en lecture seule), on quitte quand
  // même l'écran protégé plutôt que d'y laisser l'utilisateur bloqué.
  try {
    await ApiClient.logout();
  } catch (_) {
    await Api.deconnexion();
  }
  if (!context.mounted) return true;
  context.go(AppRoutes.welcome);
  return true;
}
