import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../domain/profile.dart';

extension ProfileAvatarPresentation on ProfileAvatar {
  String get label => switch (this) {
    ProfileAvatar.llama => 'Llama',
    ProfileAvatar.neko => 'Neko',
    ProfileAvatar.piggy => 'Piggy',
    ProfileAvatar.kuma => 'Kuma',
    ProfileAvatar.boba => 'Boba',
  };

  String get asset => 'assets/images/avatars/$name.svg';
}

class ProfileAvatarIcon extends StatelessWidget {
  const ProfileAvatarIcon({required this.avatar, super.key});

  final ProfileAvatar avatar;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    avatar.asset,
    width: 32,
    height: 32,
    excludeFromSemantics: true,
  );
}
