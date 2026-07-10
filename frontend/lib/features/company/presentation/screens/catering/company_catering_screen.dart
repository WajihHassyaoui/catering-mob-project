import 'package:flutter/material.dart';

import '../../../../client/presentation/screens/catering/client_catering_screen.dart';

/// Company admins share the same premium booking surface as client users.
///
/// The screen remains backed by the existing catering repository, whose
/// authenticated response is scoped by role on the server.
class CompanyCateringScreen extends StatelessWidget {
  const CompanyCateringScreen({super.key});

  @override
  Widget build(BuildContext context) => const ClientCateringScreen();
}
