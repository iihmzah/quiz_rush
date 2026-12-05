/// A quiz category (id comes from Open Trivia DB).
class Category {
  const Category(this.id, this.name);

  final int id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is Category && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}
