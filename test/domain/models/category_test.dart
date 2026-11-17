import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/category.dart';

void main() {
  const musik = Category(
    id: 2,
    name: 'Musik',
    icon: 'music_note',
    color: '#4F46E5',
  );

  test('copyWith tanpa argumen menghasilkan nilai yang sama', () {
    expect(musik.copyWith(), musik);
  });

  test('copyWith hanya mengganti field yang diisi', () {
    final result = musik.copyWith(name: 'Musik & Podcast');

    expect(result.name, 'Musik & Podcast');
    expect(result.id, 2);
    expect(result.icon, 'music_note');
    expect(result.color, '#4F46E5');
  });

  test('dua kategori dengan isi sama dianggap sama', () {
    const other = Category(
      id: 2,
      name: 'Musik',
      icon: 'music_note',
      color: '#4F46E5',
    );

    expect(other, musik);
    expect(other.hashCode, musik.hashCode);
    expect(musik.copyWith(color: '#000000'), isNot(musik));
  });
}
