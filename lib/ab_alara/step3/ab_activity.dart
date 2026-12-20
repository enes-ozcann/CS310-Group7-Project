import '../ab_activity_model.dart';

/// Adds persistence and IDs without modifying the original ActivityPreview.
class AbActivity extends ActivityPreview {
  const AbActivity(String name, String type, String time, String location, String tip,
      {this.id = '', bool done = false})
      : super(name, type, time, location, tip, done: done);

  final String id;

  factory AbActivity.fromMap(Map<String, dynamic> map) => AbActivity(
      map['name']?.toString() ?? '', map['type']?.toString() ?? '',
      map['time']?.toString() ?? '', map['location']?.toString() ?? '',
      map['tip']?.toString() ?? '',
      id: map['id']?.toString() ?? '', done: map['done'] == true);

  Map<String, dynamic> toMap() => {
      'id': id, 'name': name, 'type': type, 'time': time, 'location': location,
      'tip': tip, 'done': done,
  };

  AbActivity copyWith({String? id, bool? done}) =>
      AbActivity(name, type, time, location, tip, id: id ?? this.id, done: done ?? this.done);
}
