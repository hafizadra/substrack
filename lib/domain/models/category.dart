/// Kategori langganan, misalnya Hiburan atau Musik (US-02 AC5).
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  final int id;
  final String name;

  /// Nama ikon Material, contoh `movie`.
  final String icon;

  /// Warna hex, contoh `#4F46E5`.
  final String color;

  Category copyWith({int? id, String? name, String? icon, String? color}) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.name == name &&
      other.icon == icon &&
      other.color == color;

  @override
  int get hashCode => Object.hash(id, name, icon, color);

  @override
  String toString() =>
      'Category(id: $id, name: $name, icon: $icon, color: $color)';
}
