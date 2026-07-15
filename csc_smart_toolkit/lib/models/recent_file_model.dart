/// A recent-file history entry stored in SQLite.
class RecentFileModel {
  final int? id;
  final String fileName;
  final String toolUsed;
  final String date;
  final String status; // 'Completed' | 'Processing' | 'Failed'
  final String? filePath;

  const RecentFileModel({
    this.id,
    required this.fileName,
    required this.toolUsed,
    required this.date,
    required this.status,
    this.filePath,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'fileName': fileName,
    'toolUsed': toolUsed,
    'date': date,
    'status': status,
    'filePath': filePath ?? '',
  };

  factory RecentFileModel.fromMap(Map<String, dynamic> m) => RecentFileModel(
    id: m['id'] as int?,
    fileName: m['fileName'] as String,
    toolUsed: m['toolUsed'] as String,
    date: m['date'] as String,
    status: m['status'] as String,
    filePath: m['filePath'] as String?,
  );
}
