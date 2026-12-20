import '../ab_packing_item_model.dart';

/// Persistable adapter around Alara's original Step 2.3 checklist model.
class AbPackingItem extends PackingPreviewItem {
  AbPackingItem(String name, String category,
      {this.id = '', int quantity = 1, bool packed = false, String suggestion = ''})
      : super(name, category, quantity: quantity, packed: packed, suggestion: suggestion);

  final String id;

  factory AbPackingItem.fromPreview(PackingPreviewItem item) =>
      AbPackingItem(item.name, item.category, quantity: item.quantity,
          packed: item.packed, suggestion: item.suggestion);

  factory AbPackingItem.fromMap(Map<String, dynamic> map) => AbPackingItem(
        map['name']?.toString() ?? '',
        map['category']?.toString() ?? 'Trip Essentials',
        id: map['id']?.toString() ?? '',
        quantity: ((map['quantity'] as num?)?.toInt() ?? 1).clamp(1, 999).toInt(),
        packed: map['packed'] == true,
        suggestion: map['suggestion']?.toString() ?? '',
      );

  Map<String, dynamic> toMap() => {
        'id': id, 'name': name, 'category': category, 'quantity': quantity,
        'packed': packed, 'suggestion': suggestion,
      };

  AbPackingItem copyWith({String? id, int? quantity, bool? packed}) =>
      AbPackingItem(name, category, id: id ?? this.id,
        quantity: quantity ?? this.quantity, packed: packed ?? this.packed,
        suggestion: suggestion);
}
