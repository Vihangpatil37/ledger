class ProfileModel {
  final String id;
  final String? shopName;
  final String? upiId;
  final String? upiName;
  final String? groqApiKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProfileModel({
    required this.id,
    this.shopName,
    this.upiId,
    this.upiName,
    this.groqApiKey,
    required this.createdAt,
    required this.updatedAt,
  });

  ProfileModel copyWith({
    String? id,
    String? shopName,
    bool clearShopName = false,
    String? upiId,
    bool clearUpiId = false,
    String? upiName,
    bool clearUpiName = false,
    String? groqApiKey,
    bool clearGroqApiKey = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      shopName: clearShopName ? null : (shopName ?? this.shopName),
      upiId: clearUpiId ? null : (upiId ?? this.upiId),
      upiName: clearUpiName ? null : (upiName ?? this.upiName),
      groqApiKey: clearGroqApiKey ? null : (groqApiKey ?? this.groqApiKey),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shopName': shopName,
      'upiId': upiId,
      'upiName': upiName,
      'groqApiKey': groqApiKey,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String? ?? 'default',
      shopName: json['shopName'] as String?,
      upiId: json['upiId'] as String?,
      upiName: json['upiName'] as String?,
      groqApiKey: json['groqApiKey'] as String?,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? (DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ProfileModel && other.id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'ProfileModel(shopName: $shopName, upiId: $upiId, upiName: $upiName)';
}
