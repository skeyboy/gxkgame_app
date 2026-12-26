import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../../data/admin_console_models.dart';
import '../../data/admin_console_service.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';

/// `/admin/edit` — create or edit an article with cloud-drive link parsing,
/// automatic main-image matching and video / screenshot / version fields.
@RoutePage()
class AdminArticleEditPage extends ConsumerWidget {
  const AdminArticleEditPage({super.key, this.articleId});

  final String? articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminArticleEditor(articleId: articleId);
}

/// `/admin/edit/:articleId` — path-parameter variant of the same editor.
@RoutePage()
class AdminArticleIdEditPage extends ConsumerWidget {
  const AdminArticleIdEditPage({super.key, @PathParam('articleId') required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminArticleEditor(articleId: articleId);
}

class AdminArticleEditor extends ConsumerStatefulWidget {
  const AdminArticleEditor({super.key, this.articleId});

  final String? articleId;

  @override
  ConsumerState<AdminArticleEditor> createState() => _AdminArticleEditorState();
}

class _AdminArticleEditorState extends ConsumerState<AdminArticleEditor> {
  final TextEditingController _panInput = TextEditingController();
  final TextEditingController _articleId = TextEditingController();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _category = TextEditingController();
  final TextEditingController _image = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _realCode = TextEditingController();
  final TextEditingController _downLink = TextEditingController();
  final TextEditingController _downLinkKQ = TextEditingController();
  final TextEditingController _downLinkXL = TextEditingController();
  final TextEditingController _video = TextEditingController();
  final TextEditingController _screenshots = TextEditingController();
  final TextEditingController _versionIntro = TextEditingController();
  final TextEditingController _contents = TextEditingController();
  bool _visible = true;
  bool _initialized = false;
  String? _extractCode;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _panInput,
      _articleId,
      _title,
      _category,
      _image,
      _code,
      _realCode,
      _downLink,
      _downLinkKQ,
      _downLinkXL,
      _video,
      _screenshots,
      _versionIntro,
      _contents,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<AdminArticleForm> formAsync = ref.watch(
      adminArticleFormProvider(widget.articleId ?? ''),
    );
    final AdminActionState action = ref.watch(adminActionControllerProvider('article-edit'));
    formAsync.whenData((AdminArticleForm form) {
      if (!_initialized) {
        _initialized = true;
        _fill(form);
      }
    });

    return AdminPageFrame(
      title: widget.articleId == null ? '新增文章' : '编辑文章',
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          AdminPageHeader(
            title: widget.articleId == null ? '新增文章' : '编辑文章 ${widget.articleId}',
            subtitle: '支持网盘链接与提取码智能解析、主图自动匹配',
            actions: <Widget>[
              FilledButton.icon(
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: action.busy ? null : _save,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('保存'),
              ),
            ],
          ),
          AdminFeedbackBanner(state: action),
          AdminSectionCard(
            title: '网盘链接智能解析',
            trailing: FilledButton.tonal(
              style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: _parsePanLink,
              child: const Text('解析链接 / 提取码'),
            ),
            child: Column(
              children: <Widget>[
                _field(_panInput, '粘贴分享链接与提取码（如 https://pan.baidu.com/s/xxx 提取码: abcd）'),
                if (_extractCode != null && _extractCode!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '识别提取码：$_extractCode',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ],
            ),
          ),
          AdminSectionCard(
            title: '基本信息',
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              children: <Widget>[
                _box(_articleId, '文章 ID（留空为新增）', width: 220),
                _box(_title, '标题 *', width: 380),
                _box(_category, '分类', width: 200),
                _box(_image, '主图链接', width: 420),
                _box(_code, '解压码', width: 200),
                _box(_realCode, '真实解压码', width: 200),
              ],
            ),
          ),
          AdminSectionCard(
            title: '下载链接',
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              children: <Widget>[
                _box(_downLink, '百度网盘链接', width: 420),
                _box(_downLinkKQ, '夸克网盘链接', width: 420),
                _box(_downLinkXL, '迅雷网盘链接', width: 420),
              ],
            ),
          ),
          AdminSectionCard(
            title: '内容展示',
            child: Column(
              children: <Widget>[
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: <Widget>[
                    _box(_video, '游戏视频地址', width: 420),
                    _box(_screenshots, '截图地址（分号 / 换行分隔）', width: 420),
                    _box(_versionIntro, '版本介绍', width: 420),
                  ],
                ),
                const SizedBox(width: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _matchMainImage,
                    icon: const Icon(Icons.image_search_outlined, size: 16),
                    label: const Text('从截图自动匹配主图'),
                  ),
                ),
                _field(_contents, '正文 / 配置要求（HTML 或纯文本）', minLines: 4, maxLines: 8),
                SwitchListTile(
                  dense: true,
                  title: const Text('发布后可见'),
                  value: _visible,
                  onChanged: (bool value) => setState(() => _visible = value),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _fill(AdminArticleForm form) {
    _articleId.text = form.articleId;
    _title.text = form.title;
    _category.text = form.categoryName;
    _image.text = form.imageUrl;
    _code.text = form.code;
    _realCode.text = form.realCode;
    _downLink.text = form.downLink;
    _downLinkKQ.text = form.downLinkKQ;
    _downLinkXL.text = form.downLinkXL;
    _video.text = form.videoUrl;
    _screenshots.text = form.screenshots;
    _versionIntro.text = form.versionIntro;
    _contents.text = form.contents;
    _visible = form.visible;
  }

  Widget _box(TextEditingController controller, String label, {double width = 260}) =>
      SizedBox(width: width, child: _field(controller, label));

  Widget _field(
    TextEditingController controller,
    String label, {
    int minLines = 1,
    int maxLines = 1,
  }) => TextField(
    controller: controller,
    minLines: minLines,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      isDense: true,
      border: const OutlineInputBorder(),
    ),
  );

  Future<void> _parsePanLink() async {
    final AdminConsoleService? service = ref.read(adminConsoleServiceProvider);
    if (service == null) return;
    await ref.read(adminActionControllerProvider('article-edit').notifier).run(() async {
      final AdminPanLinkParseResult result = await service.resolvePanLink(
        _panInput.text,
        articleId: _articleId.text,
      );
      setState(() {
        _extractCode = result.extractCode;
        if (result.link.isEmpty) return;
        if (result.link.contains('quark')) {
          _downLinkKQ.text = result.link;
        } else if (result.link.contains('xunlei') || result.link.contains('xlepark')) {
          _downLinkXL.text = result.link;
        } else {
          _downLink.text = result.link;
        }
        if (result.extractCode.isNotEmpty) {
          _code.text = result.extractCode;
          if (_realCode.text.isEmpty) _realCode.text = result.extractCode;
        }
      });
      return result;
    }, successMessage: '网盘链接解析完成');
  }

  void _matchMainImage() {
    final String main = AdminConsoleService.pickMainImage(_screenshots.text);
    if (main.isEmpty) {
      ref.read(adminActionControllerProvider('article-edit').notifier).run(() async {
        throw Exception('未在截图中找到有效的 http(s) 图片链接');
      });
      return;
    }
    setState(() => _image.text = main);
    ref.read(adminActionControllerProvider('article-edit').notifier).clear();
  }

  Future<void> _save() async {
    final AdminRepository? repository = ref.read(adminRepositoryProvider);
    if (repository == null) return;
    final AdminArticleForm form = AdminArticleForm(
      articleId: _articleId.text.trim(),
      title: _title.text,
      categoryName: _category.text,
      imageUrl: _image.text,
      code: _code.text,
      realCode: _realCode.text,
      downLink: _downLink.text,
      downLinkKQ: _downLinkKQ.text,
      downLinkXL: _downLinkXL.text,
      videoUrl: _video.text,
      screenshots: _screenshots.text,
      versionIntro: _versionIntro.text,
      contents: _contents.text,
      visible: _visible,
    );
    await ref
        .read(adminActionControllerProvider('article-edit').notifier)
        .run(() => repository.saveGame(form.toPayload()), successMessage: '文章已保存');
    ref.invalidate(adminGamesProvider);
    ref.invalidate(adminDraftsProvider);
  }
}
