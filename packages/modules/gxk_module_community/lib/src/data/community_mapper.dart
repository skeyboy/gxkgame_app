import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_network/gxk_network.dart';

/// Best-effort bool conversion for note fields that arrive as a string, int or
/// bool after field decryption (`isTop` is typed `String?` on the wire DTO).
bool parseCommunityBool(Object? value) => switch (value) {
  true => true,
  1 => true,
  '1' => true,
  'true' || 'True' || 'TRUE' => true,
  '是' => true,
  _ => false,
};

/// Separates a web `站长回复：...` line from a community note's body.
///
/// The live `/game/noteList` payload returns a single `content` string; the web
/// `/note` page renders webmaster replies inline. Extracting them here lets the
/// UI show the reply in a distinct card without changing the wire contract.
({String content, String? reply}) splitCommunityReply(String raw) {
  final RegExp replyLine = RegExp(r'(?:^|\n)\s*(?:站长回复|管理员回复|回复)\s*[:：]\s*(.+)$');
  final List<String> lines = raw.split('\n');
  final List<String> body = <String>[];
  final List<String> replies = <String>[];
  for (final String line in lines) {
    final RegExpMatch? match = replyLine.firstMatch(line);
    if (match != null) {
      replies.add(match.group(1)!.trim());
    } else {
      body.add(line);
    }
  }
  return (content: body.join('\n').trim(), reply: replies.isEmpty ? null : replies.join('\n'));
}

/// Maps one `GET /game/noteList` item into a [CommunityNote].
///
/// Returns `null` when both the body and the webmaster reply are blank.
CommunityNote? mapCommunityNote(GameNoteDto dto) {
  final String noteId = dto.noteId?.trim() ?? '';
  final ({String content, String? reply}) split = splitCommunityReply(dto.content ?? '');
  final String content = split.content;
  final String? reply = split.reply;
  if (content.isEmpty && reply == null) return null;
  final String? userId = dto.userId?.trim();
  return CommunityNote(
    noteId: noteId,
    content: content.isEmpty ? reply! : content,
    isTop: parseCommunityBool(dto.isTop),
    createTime: parseGxkDate(dto.createTime),
    userId: userId == null || userId.isEmpty ? null : userId,
    type: dto.type ?? 1,
    isMember: dto.isMember ?? false,
    isPermanent: dto.isPermanent ?? false,
    reply: reply,
  );
}

/// Maps a note page envelope to display-ready notes: pinned notes first, then
/// newest first; notes without a parseable date keep their original order.
List<CommunityNote> mapCommunityNotes(GameNotePageDto? page) {
  final List<CommunityNote> notes = (page?.list ?? const <GameNoteDto>[])
      .map(mapCommunityNote)
      .whereType<CommunityNote>()
      .toList();
  notes.sort((CommunityNote a, CommunityNote b) {
    if (a.isTop != b.isTop) return a.isTop ? -1 : 1;
    final DateTime? aTime = a.createTime;
    final DateTime? bTime = b.createTime;
    if (aTime == null || bTime == null)
      return aTime == null && bTime == null ? 0 : (aTime == null ? 1 : -1);
    return bTime.compareTo(aTime);
  });
  return List<CommunityNote>.unmodifiable(notes);
}

/// Maps one feedback barrage entry, tolerating missing ids.
FeedbackItem mapFeedbackItem(FeedbackDto dto, {int index = 0}) {
  final String id = dto.id.trim();
  return FeedbackItem(
    id: id.isEmpty ? 'feedback-$index' : id,
    content: dto.content.trim(),
    createTime: parseGxkDate(dto.createTime),
  );
}

/// Maps a feedback list envelope, dropping blank entries.
List<FeedbackItem> mapFeedbackItems(List<FeedbackDto> dtos) {
  final List<FeedbackItem> items = <FeedbackItem>[];
  for (int i = 0; i < dtos.length; i++) {
    final FeedbackItem item = mapFeedbackItem(dtos[i], index: i);
    if (item.content.isNotEmpty) items.add(item);
  }
  return List<FeedbackItem>.unmodifiable(items);
}
