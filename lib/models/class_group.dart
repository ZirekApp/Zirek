/// Represents a Firebase Class Group with an Admin, Invite Code, and members.
class ClassGroup {
  final String id;
  final String name;
  final String description;
  final String inviteCode;
  final String adminId;
  final String adminName;
  final List<String> memberIds;
  final DateTime createdAt;

  const ClassGroup({
    required this.id,
    required this.name,
    this.description = '',
    required this.inviteCode,
    required this.adminId,
    required this.adminName,
    required this.memberIds,
    required this.createdAt,
  });

  bool isAdmin(String? uid) => uid != null && uid == adminId;

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'inviteCode': inviteCode,
        'adminId': adminId,
        'adminName': adminName,
        'memberIds': memberIds,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ClassGroup.fromMap(String id, Map<String, dynamic> map) => ClassGroup(
        id: id,
        name: (map['name'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        inviteCode: (map['inviteCode'] as String?) ?? '',
        adminId: (map['adminId'] as String?) ?? '',
        adminName: (map['adminName'] as String?) ?? '',
        memberIds: List<String>.from(map['memberIds'] as List? ?? const []),
        createdAt: map['createdAt'] is String
            ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );
}

enum ChatMessageType { text, image, video }

/// Represents a real-time chat message in a Class Group (supports Cloudinary media).
class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final ChatMessageType type;
  final String? mediaUrl;
  final int? mediaSizeBytes;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.type = ChatMessageType.text,
    this.mediaUrl,
    this.mediaSizeBytes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'senderName': senderName,
        'text': text,
        'type': type.name,
        'mediaUrl': mediaUrl,
        'mediaSizeBytes': mediaSizeBytes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) =>
      ChatMessage(
        id: id,
        senderId: (map['senderId'] as String?) ?? '',
        senderName: (map['senderName'] as String?) ?? '',
        text: (map['text'] as String?) ?? '',
        type: ChatMessageType.values.firstWhere(
          (t) => t.name == map['type'],
          orElse: () => ChatMessageType.text,
        ),
        mediaUrl: map['mediaUrl'] as String?,
        mediaSizeBytes: map['mediaSizeBytes'] as int?,
        createdAt: map['createdAt'] is String
            ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );
}
