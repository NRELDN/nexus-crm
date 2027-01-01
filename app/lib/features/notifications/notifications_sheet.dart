import 'package:flutter/material.dart';

import '../../core/formatting/ar.dart';
import '../../core/i18n/lang.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../data/models/app_user.dart';
import '../../data/notifications/notification_store.dart';
import '../../design/widgets/glass_surface.dart';
import '../../design/widgets/primitives.dart';

/// The bell, made real: every assignment that lands on this user shows up here,
/// newest first, and clears when it is read.
Future<void> showNotificationsSheet(BuildContext context, AppUser? user) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('إغلاق'),
    barrierColor: AppColors.bgDeep.withValues(alpha: 0.72),
    transitionDuration: Duration(milliseconds: 200),
    pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(Gap.md),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 460, maxHeight: 560),
            child: GlassSurface(
              glow: AppColors.cyan,
              blur: 26,
              padding: EdgeInsets.all(Gap.md),
              child: _NotificationsBody(user: user),
            ),
          ),
        ),
      );
    },
  );
}

class _NotificationsBody extends StatefulWidget {
  const _NotificationsBody({required this.user});

  final AppUser? user;

  @override
  State<_NotificationsBody> createState() => _NotificationsBodyState();
}

class _NotificationsBodyState extends State<_NotificationsBody> {
  final NotificationStore _store = NotificationStore();
  late List<AppNotification> _rows = _load();

  List<AppNotification> _load() =>
      widget.user == null ? <AppNotification>[] : _store.forUser(widget.user!.id);

  @override
  void initState() {
    super.initState();
    if (NotificationStore.isRemote) {
      _store.refresh().then((_) {
        if (mounted) setState(() => _rows = _load());
      }).catchError((Object _) {});
    }
  }

  Future<void> _markAllRead() async {
    if (widget.user == null) return;
    if (NotificationStore.isRemote) {
      for (final AppNotification n in _rows.where((AppNotification n) => !n.read)) {
        await _store.markReadRemote(n.id);
      }
    } else {
      _store.markAllRead(widget.user!.id);
    }
    if (mounted) setState(() => _rows = _load());
  }

  String _title(AppNotification n) => tr(n.title);

  String _body(AppNotification n) {
    if (!isEnglish) return n.body;
    final RegExpMatch? taskAssign = RegExp(r'^(.+?)\s+أسندلك:\s+(.+)$').firstMatch(n.body);
    if (taskAssign != null) {
      return '\u2067${taskAssign.group(1)}\u2069 assigned you: \u2067${taskAssign.group(2)}\u2069';
    }
    final RegExpMatch? leadAssign = RegExp(r'^(.+?)\s+أسندلك\s+(.+?)\s+للمتابعة$').firstMatch(n.body);
    if (leadAssign != null) {
      return '\u2067${leadAssign.group(1)}\u2069 assigned \u2067${leadAssign.group(2)}\u2069 to you for follow-up';
    }
    if (n.kind == 'contact.assigned' && n.body.isNotEmpty) {
      return 'Follow up with \u2067${n.body}\u2069';
    }
    return tr(n.body);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(tr('الإشعارات'), style: AppText.titleLg)),
            if (_rows.any((AppNotification n) => !n.read))
              Pressable(
                onTap: _markAllRead,
                child: Text(tr('اقرأ الكل'),
                    style: AppText.label.copyWith(color: AppColors.cyan, fontSize: 11)),
              ),
            const SizedBox(width: Gap.sm),
            Pressable(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.fill,
                  border: Border.all(color: AppColors.strokeStrong),
                ),
                child: Icon(Icons.close_rounded, size: 17, color: AppColors.textSoft),
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.sm),
        Flexible(
          child: _rows.isEmpty
              ? Padding(
                  padding: EdgeInsets.symmetric(vertical: Gap.lg),
                  child: Column(
                    children: <Widget>[
                      Icon(Icons.notifications_none_rounded, size: 34, color: AppColors.textMuted),
                      const SizedBox(height: 8),
                      Text(tr('مفيش إشعارات جديدة'),
                          style: AppText.bodySm.copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: _rows.length,
                  separatorBuilder: (BuildContext c, int i) => const SizedBox(height: 6),
                  itemBuilder: (BuildContext context, int i) {
                    final AppNotification n = _rows[i];
                    return Pressable(
                      onTap: () async {
                        if (NotificationStore.isRemote) {
                          await _store.markReadRemote(n.id);
                        } else {
                          _store.markRead(n.id);
                        }
                        if (mounted) setState(() => _rows = _load());
                      },
                      child: Container(
                        padding: EdgeInsets.all(Gap.sm),
                        decoration: BoxDecoration(
                          borderRadius: Radii.mdAll,
                          color: n.read ? AppColors.fill : AppColors.cyan.withValues(alpha: 0.10),
                          border: Border.all(
                            color: n.read ? AppColors.stroke : AppColors.cyan.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              n.kind == 'lead.assigned'
                                  ? Icons.person_add_alt_1_rounded
                                  : Icons.notifications_rounded,
                              size: 16,
                              color: AppColors.cyan,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(_title(n), style: AppText.titleMd.copyWith(fontSize: 13)),
                                  const SizedBox(height: 2),
                                  MixedText(_body(n), style: AppText.bodySm),
                                  const SizedBox(height: 3),
                                  Text(Ar.ago(n.at),
                                      style: AppText.label.copyWith(
                                          color: AppColors.textMuted, fontSize: 10)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
