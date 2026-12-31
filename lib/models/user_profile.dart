enum UserRole {
  member(displayName: 'Member'),
  veteran(displayName: 'Veteran'),
  admin(displayName: 'Admin');

  const UserRole({required this.displayName});

  final String displayName;

  bool get canSubmitQuestions =>
      this == UserRole.veteran || this == UserRole.admin;

  bool get isAdmin => this == UserRole.admin;

  static UserRole fromString(String? value) {
    for (final role in UserRole.values) {
      if (role.name == value) return role;
    }
    return UserRole.member;
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.email,
    this.displayName = '',
    this.city = '',
    this.state = '',
    this.denominationBackground = '',
    this.lookingFor = '',
    this.phone = '',
    this.showPhonePublicly = false,
    this.socialLinks = const {},
    this.showSocialLinksPublicly = false,
    required this.subtitle,
    required this.bio,
    required this.isDiscoverable,
    required this.role,
    this.affiliatedChurchId,
  });

  final String id;
  final String username;
  final String email;
  final String displayName;
  final String city;
  final String state;
  final String denominationBackground;
  final String lookingFor;
  final String phone;
  final bool showPhonePublicly;
  final Map<String, String> socialLinks;
  final bool showSocialLinksPublicly;
  final String subtitle;
  final String bio;
  final bool isDiscoverable;
  final UserRole role;
  final String? affiliatedChurchId;

  String get locationLabel {
    if (city.isNotEmpty && state.isNotEmpty) return '$city, $state';
    if (city.isNotEmpty) return city;
    return state;
  }

  UserProfile copyWith({
    String? username,
    String? displayName,
    String? city,
    String? state,
    String? denominationBackground,
    String? lookingFor,
    String? phone,
    bool? showPhonePublicly,
    Map<String, String>? socialLinks,
    bool? showSocialLinksPublicly,
    String? subtitle,
    String? bio,
    bool? isDiscoverable,
    UserRole? role,
    String? affiliatedChurchId,
    bool clearAffiliatedChurch = false,
  }) {
    return UserProfile(
      id: id,
      username: username ?? this.username,
      email: email,
      displayName: displayName ?? this.displayName,
      city: city ?? this.city,
      state: state ?? this.state,
      denominationBackground:
          denominationBackground ?? this.denominationBackground,
      lookingFor: lookingFor ?? this.lookingFor,
      phone: phone ?? this.phone,
      showPhonePublicly: showPhonePublicly ?? this.showPhonePublicly,
      socialLinks: socialLinks ?? this.socialLinks,
      showSocialLinksPublicly:
          showSocialLinksPublicly ?? this.showSocialLinksPublicly,
      subtitle: subtitle ?? this.subtitle,
      bio: bio ?? this.bio,
      isDiscoverable: isDiscoverable ?? this.isDiscoverable,
      role: role ?? this.role,
      affiliatedChurchId: clearAffiliatedChurch
          ? null
          : (affiliatedChurchId ?? this.affiliatedChurchId),
    );
  }
}

class ManagedUserRole {
  const ManagedUserRole({
    required this.userId,
    required this.username,
    required this.role,
  });

  final String userId;
  final String username;
  final UserRole role;
}
