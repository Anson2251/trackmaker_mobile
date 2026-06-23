import 'package:flutter/widgets.dart';

import 'app/bootstrap/bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootstrapAndRun();
}
