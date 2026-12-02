// Catalog-driven property browser: every documented property (mpvProperties)
// with read, string read, async read/write, observe, delete, and typed or
// string writes. Rows build their own state, so observations are per row and
// cancelled when the row leaves the tree.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_widgets.dart';

/// Searchable list of every documented property.
final class PropertyBrowser extends StatefulWidget {
  /// Creates the browser bound to [ctx].
  const PropertyBrowser({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<PropertyBrowser> createState() => _PropertyBrowserState();
}

class _PropertyBrowserState extends State<PropertyBrowser> {
  final _filter = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = filterCatalog(mpvProperties, _query);
    return Column(
      children: [
        CatalogFilter(
          controller: _filter,
          hint: '${mpvProperties.length} 个属性 - 搜索',
          onChanged: (q) => setState(() => _query = q),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => _PropertyRow(
              key: ValueKey(items[i].name),
              ctx: widget.ctx,
              entry: items[i],
            ),
          ),
        ),
      ],
    );
  }
}

/// One property. The last value read or observed is kept here, not in the
/// panel, so updates rebuild only this row.
final class _PropertyRow extends StatefulWidget {
  const _PropertyRow({super.key, required this.ctx, required this.entry});

  final DebugContext ctx;
  final MpvCatalogEntry entry;

  @override
  State<_PropertyRow> createState() => _PropertyRowState();
}

class _PropertyRowState extends State<_PropertyRow> {
  /// Last value shown; `-` until the first read.
  String _shown = '-';

  /// Live subscription while observing; null otherwise.
  StreamSubscription<Object?>? _observation;

  @override
  void dispose() {
    unawaited(_observation?.cancel());
    super.dispose();
  }

  /// Stores [value] for display. Guarded because observation callbacks can
  /// arrive after the row was removed from the list.
  void _show(Object? value) {
    if (!mounted) return;
    setState(() => _shown = fmtValue(value));
  }

  Future<void> _readTyped() async {
    _show(widget.ctx.player.mpv.tryGetProperty(widget.entry.name));
  }

  Future<void> _readAsync() async {
    final value = await widget.ctx.player.mpv.getPropertyAsync(
      widget.entry.name,
    );
    _show(value);
  }

  void _toggleObserve() {
    final current = _observation;
    if (current != null) {
      unawaited(current.cancel());
      setState(() => _observation = null);
      return;
    }
    final observation = widget.ctx.player.mpv
        .observeProperty(widget.entry.name)
        .listen(_show);
    setState(() => _observation = observation);
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final mpv = ctx.player.mpv;
    final name = widget.entry.name;
    return ExpansionTile(
      dense: true,
      tilePadding: const EdgeInsets.symmetric(horizontal: 6),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      title: Text(
        '$name ${widget.entry.writable ? '(可写)' : '(只读)'}',
        style: const TextStyle(fontSize: 12),
      ),
      subtitle: Text(
        widget.entry.summary,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10),
      ),
      children: [
        Text('值: $_shown', style: const TextStyle(fontSize: 11)),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            DebugButton('读取', () => ctx.run('get $name', _readTyped)),
            DebugButton(
              '异步读取',
              () => ctx.run('getPropertyAsync $name', _readAsync),
            ),
            DebugButton(
              'OSD 字符串',
              () => ctx.run('getPropertyString $name', () {
                _show(mpv.getPropertyString(name, osd: true));
              }),
            ),
            DebugButton(
              _observation == null ? '监听' : '取消监听',
              () => ctx.run(
                _observation == null ? 'observe $name' : 'unobserve $name',
                () => _toggleObserve(),
              ),
            ),
            DebugButton(
              '删除',
              () => ctx.run('deleteProperty $name', () {
                mpv.deleteProperty(name);
              }),
            ),
          ],
        ),
        DebugTextAction(
          hint: '类型化值：true / 42 / 1.5 / 文本',
          label: '按类型设置',
          onSubmit: (s) => ctx.run('setProperty $name', () {
            mpv.setProperty(name, parseLooseValue(s));
          }),
        ),
        DebugTextAction(
          hint: '字符串值',
          label: '按字符串设置',
          onSubmit: (s) => ctx.run('setPropertyString $name', () {
            mpv.setPropertyString(name, s);
          }),
        ),
        DebugTextAction(
          hint: '异步值',
          label: '异步设置',
          onSubmit: (s) => ctx.run('setPropertyAsync $name', () async {
            await mpv.setPropertyAsync(name, parseLooseValue(s));
          }),
        ),
      ],
    );
  }
}
