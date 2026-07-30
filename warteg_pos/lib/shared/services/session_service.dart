import 'package:flutter/foundation.dart';

import '../../core/database/app_database.dart';

class SessionService extends ChangeNotifier {
  User? _user;
  Shift? _shift;

  User? get user => _user;
  Shift? get shift => _shift;
  bool get isLoggedIn => _user != null;
  bool get hasOpenShift => _shift != null && _shift!.isOpen;

  void setUser(User? user) {
    _user = user;
    notifyListeners();
  }

  void setShift(Shift? shift) {
    _shift = shift;
    notifyListeners();
  }

  void clear() {
    _user = null;
    _shift = null;
    notifyListeners();
  }
}
