class Employee {
  final String? id;
  final String storeId;
  final String employeeId;
  final String name;
  final String? phone;
  final String pin;
  final String? role;
  final double? salary;
  final bool isActive;
  final DateTime? createdAt;

  Employee({
    this.id,
    required this.storeId,
    required this.employeeId,
    required this.name,
    this.phone,
    required this.pin,
    this.role,
    this.salary,
    this.isActive = true,
    this.createdAt,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'],
      storeId: json['store_id'],
      employeeId: json['employee_id'],
      name: json['name'],
      phone: json['phone'],
      pin: json['pin'],
      role: json['role'],
      salary: json['salary']?.toDouble(),
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'store_id': storeId,
      'employee_id': employeeId,
      'name': name,
      'phone': phone,
      'pin': pin,
      'role': role,
      'salary': salary,
      'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  Employee copyWith({
    String? id,
    String? storeId,
    String? employeeId,
    String? name,
    String? phone,
    String? pin,
    String? role,
    double? salary,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return Employee(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      employeeId: employeeId ?? this.employeeId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      pin: pin ?? this.pin,
      role: role ?? this.role,
      salary: salary ?? this.salary,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
