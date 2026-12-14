class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.firstname,
    required this.lastname,
    required this.roles,
    required this.espace,
  });

  final String id;
  final String username;
  final String firstname;
  final String lastname;
  final List<String> roles;
  final String espace;

  String get dashboardRole {
    final roleNames = [espace, ...roles]
        .map((role) => role.toLowerCase().replaceAll(RegExp(r'[^a-z]'), ''))
        .toList();

    if (roleNames.any((role) =>
        role.contains('admin') || role.contains('promoteur'))) {
      return 'admin';
    }
    if (roleNames.any(
      (role) => role.contains('parent') || role.contains('tuteur'),
    )) {
      return 'parent';
    }
    if (roleNames.any(
      (role) => role.contains('professeur') || role.contains('enseignant'),
    )) {
      return 'professeur';
    }
    if (roleNames.any((role) => [
          'personnel',
          'roleagent',
          'roleprefet',
          'roledirecteur',
          'rolecaissier',
        ].contains(role))) {
      return 'personnel';
    }
    return 'eleve';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'firstname': firstname,
        'lastname': lastname,
        'roles': roles,
        'espace': espace,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((role) => role.toString()).toList()
        : rawRoles is String
            ? [rawRoles]
            : const <String>[];

    return AppUser(
      id: _firstValue(json, ['id', 'userId', 'matricule']),
      username: _firstValue(json, ['username', 'matricule', 'email', 'login']),
      firstname: _firstValue(json, ['firstname', 'firstName', 'prenom']),
      lastname: _firstValue(json, ['lastname', 'lastName', 'nom']),
      roles: roles,
      espace: _firstValue(json, ['espace', 'space', 'type'], fallback: 'eleve'),
    );
  }
}

String _firstValue(
  Map<String, dynamic> json,
  List<String> keys, {
  String fallback = '',
}) {
  for (final key in keys) {
    final value = json[key]?.toString().trim();
    if (value != null && value.isNotEmpty) return value;
  }
  return fallback;
}
