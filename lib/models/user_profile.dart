enum AppThemePreference {
  system(label: 'System'),
  light(label: 'Light'),
  dark(label: 'Dark');

  const AppThemePreference({required this.label});

  final String label;

  static AppThemePreference fromDb(String? value) {
    for (final pref in AppThemePreference.values) {
      if (pref.name == value) return pref;
    }
    return AppThemePreference.system;
  }
}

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
    this.address = '',
    this.city = '',
    this.state = '',
    this.zipCode = '',
    this.showLocationPublicly = false,
    this.showAddressPublicly = false,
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
    this.themePreference = AppThemePreference.system,
  });

  final String id;
  final String username;
  final String email;
  final String displayName;
  final String address;
  final String city;
  final String state;
  final String zipCode;
  final bool showLocationPublicly;
  final bool showAddressPublicly;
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
  final AppThemePreference themePreference;

  String get locationLabel {
    if (city.isNotEmpty && state.isNotEmpty) return '$city, $state';
    if (city.isNotEmpty) return city;
    return state;
  }

  UserProfile copyWith({
    String? username,
    String? email,
    String? displayName,
    String? address,
    String? city,
    String? state,
    String? zipCode,
    bool? showLocationPublicly,
    bool? showAddressPublicly,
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
    AppThemePreference? themePreference,
  }) {
    return UserProfile(
      id: id,
      username: username ?? this.username,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      zipCode: zipCode ?? this.zipCode,
      showLocationPublicly: showLocationPublicly ?? this.showLocationPublicly,
      showAddressPublicly: showAddressPublicly ?? this.showAddressPublicly,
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
      themePreference: themePreference ?? this.themePreference,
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
