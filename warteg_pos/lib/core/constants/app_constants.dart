class AppConstants {
  static const String appName = 'Warteg POS';
  static const String storeName = 'Warteg Nusantara';
  static const double minTouchTarget = 48;
  static const double taxRate = 0.11; // PPN 11%
  static const String defaultOwnerPin = '1234';
  static const String defaultSupervisorPin = '0000';
  static const String currencySymbol = 'Rp';
  static const String backupPasswordDefault = 'warteg-pos-backup';
}

class UserRoles {
  static const String kasir = 'kasir';
  static const String supervisor = 'supervisor';
  static const String owner = 'owner';
  static const String admin = 'admin';
}

class OrderStatus {
  static const String draft = 'draft';
  static const String held = 'held';
  static const String paid = 'paid';
  static const String cooking = 'cooking';
  static const String ready = 'ready';
  static const String completed = 'completed';
  static const String refunded = 'refunded';
  static const String cancelled = 'cancelled';
}

class PaymentTypes {
  static const String cash = 'cash';
  static const String qris = 'qris';
  static const String debit = 'debit';
  static const String transfer = 'transfer';
  static const String hutang = 'hutang';
}

class OrderModes {
  static const String dineIn = 'dine_in';
  static const String takeAway = 'take_away';
  static const String delivery = 'delivery';
}

class TableStatus {
  static const String empty = 'empty';
  static const String occupied = 'occupied';
}
