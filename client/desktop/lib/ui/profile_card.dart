import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../generated/user/api.pb.dart' as user;
import '../l10n/strings.dart';
import 'profile_background.dart';
import 'theme.dart';

class ProfileCard extends StatelessWidget {
  final user.Profile profile;
  final String? remark, relation;
  final VoidCallback? open, qr, editCover;
  const ProfileCard(
    this.profile, {
    super.key,
    this.remark,
    this.relation,
    this.open,
    this.qr,
    this.editCover,
  });
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = context.air;
    final label = remark?.isNotEmpty == true ? remark! : profile.name;
    final bg = profile.background;
    final showImage = profile.avatarUrl.isEmpty
        ? null
        : () => viewProfileImage(
            context,
            l.viewAvatar,
            profile.avatarUrl,
            userId: profile.id.toInt(),
          );
    return Material(
      color: colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileBanner(
            bg,
            child: Stack(
              children: [
                Positioned.fill(
                  child: InkWell(
                    onTap:
                        open ??
                        (bg.previewUrl.isEmpty
                            ? null
                            : () => viewProfileImage(
                                context,
                                l.profileBackground,
                                bg.previewUrl,
                              )),
                  ),
                ),
                if (qr != null) ...[
                  Positioned(
                    left: 18,
                    top: 15,
                    child: IgnorePointer(
                      child: Text(
                        l.me,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color:
                              bg.previewUrl.isEmpty &&
                                  (bg.palette.isEmpty ||
                                      bg.palette == 'default')
                              ? colors.ink
                              : Colors.white,
                          shadows: bg.previewUrl.isEmpty
                              ? null
                              : const [
                                  Shadow(blurRadius: 8, color: Colors.black87),
                                ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 14,
                    child: IconButton.filled(
                      tooltip: l.myCode,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black45,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: qr,
                      icon: const Icon(LucideIcons.qrCode),
                    ),
                  ),
                ],
                if (editCover != null)
                  Positioned(
                    bottom: 10,
                    right: 14,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.black54,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: editCover,
                      icon: const Icon(LucideIcons.camera, size: 16),
                      label: Text(l.changeBackground),
                    ),
                  ),
              ],
            ),
          ),
          InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        label: open == null ? l.viewAvatar : l.myProfileTitle,
                        button: true,
                        child: InkWell(
                          onTap: open ?? showImage,
                          child: Avatar(
                            profile.name,
                            userId: profile.id,
                            url: profile.avatarUrl,
                            size: 83,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: colors.ink,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (remark?.isNotEmpty == true)
                              Text(
                                '${l.displayName}　${profile.name}',
                                style: TextStyle(color: colors.secondary),
                              ),
                            if (relation != null)
                              Text(
                                relation!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.secondary,
                                ),
                              ),
                            if (profile.mood.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(top: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.mint,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  profile.mood,
                                  style: TextStyle(
                                    color: colors.brand,
                                    fontSize: 13,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (open != null)
                        Icon(
                          LucideIcons.chevronRight,
                          color: colors.muted,
                          size: 20,
                        ),
                    ],
                  ),
                  if (profile.signature.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 13),
                      child: Text(
                        profile.signature,
                        style: TextStyle(color: colors.secondary, height: 1.55),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AccountGroup extends StatelessWidget {
  final List<Widget> children;
  final String? title;
  const AccountGroup(this.children, {super.key, this.title});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 0, 9, 7),
            child: Text(
              title!,
              style: TextStyle(fontSize: 13, color: context.air.secondary),
            ),
          ),
        Material(
          color: context.air.surface,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 58),
                children[i],
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class AccountItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? tint;
  final bool selected;
  final Widget? trailing;
  const AccountItem(
    this.icon,
    this.label,
    this.onTap, {
    super.key,
    this.tint,
    this.selected = false,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) {
    final color = tint ?? context.air.brand;
    return ListTile(
      selected: selected,
      selectedTileColor: context.air.selected,
      leading: Container(
        width: 31,
        height: 31,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .11),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 19, color: color),
      ),
      minLeadingWidth: 31,
      horizontalTitleGap: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      title: Text(label, style: const TextStyle(fontSize: 15)),
      trailing:
          trailing ??
          Icon(LucideIcons.chevronRight, size: 17, color: context.air.muted),
      onTap: onTap,
    );
  }
}
