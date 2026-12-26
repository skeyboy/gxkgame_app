import 'package:gxk_contracts/gxk_contracts.dart';

/// Admin-local route paths that extend the shared [AppRoutePaths].
///
/// Paths missing from the shared contract are kept here so this module never
/// has to modify `gxk_contracts`.
abstract final class AdminRoutePaths {
  static const String games = AppRoutePaths.adminGames;
  static const String drafts = AppRoutePaths.adminDrafts;
  static const String recycle = AppRoutePaths.adminRecycle;
  static const String edit = AppRoutePaths.adminEdit;
  static const String editDetail = '${AppRoutePaths.adminEdit}/:articleId';
  static const String patch = AppRoutePaths.adminPatch;
  static const String statistics = AppRoutePaths.adminStatistics;
  static const String topics = AppRoutePaths.adminTopics;
  static const String noteAudit = AppRoutePaths.adminNoteAudit;
  static const String activationGenerate = AppRoutePaths.adminActivation;
  static const String activationList = '/admin/activation/list';
  static const String orders = AppRoutePaths.adminOrders;
  static const String users = AppRoutePaths.adminUsers;
  static const String devices = AppRoutePaths.adminDevices;
  static const String favorites = '/admin/favorites';
  static const String downloads = '/admin/downloads';
  static const String person = '/admin/person';

  /// All 16 administration entries in the secondary rail order.
  static const List<({String label, String path})> entries = <({String label, String path})>[
    (label: '游戏列表', path: games),
    (label: '预发布', path: drafts),
    (label: '回收站', path: recycle),
    (label: '内容编辑', path: edit),
    (label: '数据源', path: patch),
    (label: '数据统计', path: statistics),
    (label: '专题管理', path: topics),
    (label: '留言审核', path: noteAudit),
    (label: '激活码生成', path: activationGenerate),
    (label: '激活码查询', path: activationList),
    (label: '支付订单', path: orders),
    (label: '用户列表', path: users),
    (label: '设备列表', path: devices),
    (label: '收藏记录', path: favorites),
    (label: '下载记录', path: downloads),
    (label: '管理端资料', path: person),
  ];

  static String editOf(String articleId) =>
      '${AppRoutePaths.adminEdit}/${Uri.encodeComponent(articleId)}';
}
