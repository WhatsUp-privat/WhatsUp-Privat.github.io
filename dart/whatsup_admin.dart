// WhatsUp: technische Einstellungen nur fuer den Admin anzeigen.
import 'package:fluffychat/widgets/matrix.dart';
import 'package:flutter/widgets.dart';

abstract class WhatsUpAdmin {
  static const Set<String> admins = {'@patmo:5-222-12-174.sslip.io'};

  static bool isAdmin(BuildContext context) =>
      admins.contains(Matrix.of(context).client.userID);
}
