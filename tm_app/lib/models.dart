class Customer {
  final int? id;
  final String idpel;
  final String name;
  final String address;
  final String tariff;
  final int powerVa;
  final String phone;
  final bool archived;

  const Customer({
    this.id,
    required this.idpel,
    required this.name,
    this.address = '',
    this.tariff = '',
    this.powerVa = 0,
    this.phone = '',
    this.archived = false,
  });

  factory Customer.fromMap(Map<String, Object?> m) => Customer(
        id: m['id'] as int?,
        idpel: (m['idpel'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        address: (m['address'] ?? '').toString(),
        tariff: (m['tariff'] ?? '').toString(),
        powerVa: (m['power_va'] as num?)?.toInt() ?? 0,
        phone: (m['phone'] ?? '').toString(),
        archived: (m['archived'] as num?)?.toInt() == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'idpel': idpel,
        'name': name,
        'address': address,
        'tariff': tariff,
        'power_va': powerVa,
        'phone': phone,
        'archived': archived ? 1 : 0,
      };
}

class Bill {
  final int? id;
  final int customerId;
  final String period; // YYYY-MM
  final int amount;
  final int adminFee;
  final String status; // 'unpaid' | 'paid'

  const Bill({
    this.id,
    required this.customerId,
    required this.period,
    required this.amount,
    this.adminFee = 0,
    this.status = 'unpaid',
  });

  int get total => amount + adminFee;
  bool get isPaid => status == 'paid';

  factory Bill.fromMap(Map<String, Object?> m) => Bill(
        id: m['id'] as int?,
        customerId: (m['customer_id'] as num).toInt(),
        period: (m['period'] ?? '').toString(),
        amount: (m['amount'] as num?)?.toInt() ?? 0,
        adminFee: (m['admin_fee'] as num?)?.toInt() ?? 0,
        status: (m['status'] ?? 'unpaid').toString(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'customer_id': customerId,
        'period': period,
        'amount': amount,
        'admin_fee': adminFee,
        'status': status,
      };
}

String currentPeriod() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}';
}
