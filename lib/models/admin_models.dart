/// Modèles pour l'administration

class AdminDashboard {
  final int ecoles;
  final int eleves;
  final int enseignants;
  final int personnel;
  final Map<String, FinanceData> finance;
  final int autorisationsEnAttente;

  AdminDashboard({
    required this.ecoles,
    required this.eleves,
    required this.enseignants,
    required this.personnel,
    required this.finance,
    required this.autorisationsEnAttente,
  });

  factory AdminDashboard.fromJson(Map<String, dynamic> json) {
    final financeJson = json['finance'] as Map<String, dynamic>? ?? {};
    final finance = <String, FinanceData>{};
    financeJson.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        finance[key] = FinanceData.fromJson(value);
      }
    });

    return AdminDashboard(
      ecoles: json['ecoles'] as int? ?? 0,
      eleves: json['eleves'] as int? ?? 0,
      enseignants: json['enseignants'] as int? ?? 0,
      personnel: json['personnel'] as int? ?? 0,
      finance: finance,
      autorisationsEnAttente: json['autorisationsEnAttente'] as int? ?? 0,
    );
  }
}

class FinanceData {
  final double entrees;
  final double sorties;
  final double solde;

  FinanceData({
    required this.entrees,
    required this.sorties,
    required this.solde,
  });

  factory FinanceData.fromJson(Map<String, dynamic> json) {
    return FinanceData(
      entrees: (json['entrees'] as num?)?.toDouble() ?? 0.0,
      sorties: (json['sorties'] as num?)?.toDouble() ?? 0.0,
      solde: (json['solde'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AdminSchool {
  final int id;
  final String nom;
  final int eleves;
  final int enseignants;
  final int personnel;
  final Map<String, FinanceData> finance;

  AdminSchool({
    required this.id,
    required this.nom,
    required this.eleves,
    required this.enseignants,
    required this.personnel,
    required this.finance,
  });

  factory AdminSchool.fromJson(Map<String, dynamic> json) {
    final financeJson = json['finance'] as Map<String, dynamic>? ?? {};
    final finance = <String, FinanceData>{};
    financeJson.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        finance[key] = FinanceData.fromJson(value);
      }
    });

    return AdminSchool(
      id: json['id'] as int? ?? 0,
      nom: json['nom'] as String? ?? '',
      eleves: json['eleves'] as int? ?? 0,
      enseignants: json['enseignants'] as int? ?? 0,
      personnel: json['personnel'] as int? ?? 0,
      finance: finance,
    );
  }
}

class AdminFinanceMovement {
  final String date;
  final String sens;
  final String nature;
  final String libelle;
  final AdminSchool? ecole;
  final String montant;
  final String devise;
  final String reference;

  AdminFinanceMovement({
    required this.date,
    required this.sens,
    required this.nature,
    required this.libelle,
    this.ecole,
    required this.montant,
    required this.devise,
    required this.reference,
  });

  factory AdminFinanceMovement.fromJson(Map<String, dynamic> json) {
    final ecoleJson = json['ecole'] as Map<String, dynamic>?;
    return AdminFinanceMovement(
      date: json['date'] as String? ?? '',
      sens: json['sens'] as String? ?? '',
      nature: json['nature'] as String? ?? '',
      libelle: json['libelle'] as String? ?? '',
      ecole: ecoleJson != null
          ? AdminSchool.fromJson(ecoleJson)
          : null,
      montant: json['montant'] as String? ?? '0',
      devise: json['devise'] as String? ?? 'USD',
      reference: json['reference'] as String? ?? '',
    );
  }
}

class AdminPersonnel {
  final int id;
  final String matricule;
  final String nomComplet;
  final String fonction;
  final AdminSchoolInfo? ecole;
  final String telephone;
  final bool actif;
  final bool compte;

  AdminPersonnel({
    required this.id,
    required this.matricule,
    required this.nomComplet,
    required this.fonction,
    this.ecole,
    required this.telephone,
    required this.actif,
    required this.compte,
  });

  factory AdminPersonnel.fromJson(Map<String, dynamic> json) {
    final ecoleJson = json['ecole'] as Map<String, dynamic>?;
    return AdminPersonnel(
      id: json['id'] as int? ?? 0,
      matricule: json['matricule'] as String? ?? '',
      nomComplet: json['nomComplet'] as String? ?? '',
      fonction: json['fonction'] as String? ?? '',
      ecole: ecoleJson != null
          ? AdminSchoolInfo.fromJson(ecoleJson)
          : null,
      telephone: json['telephone'] as String? ?? '',
      actif: json['actif'] as bool? ?? false,
      compte: json['compte'] as bool? ?? false,
    );
  }
}

class AdminSchoolInfo {
  final int id;
  final String nom;

  AdminSchoolInfo({required this.id, required this.nom});

  factory AdminSchoolInfo.fromJson(Map<String, dynamic> json) {
    return AdminSchoolInfo(
      id: json['id'] as int? ?? 0,
      nom: json['nom'] as String? ?? '',
    );
  }
}

class AdminAutorisation {
  final int id;
  final String type;
  final String statut;
  final String montant;
  final String devise;
  final String? libelle;
  final AdminSchoolInfo? ecole;
  final String? beneficiaire;
  final String? mois;
  final String? creeLe;
  final String? motif;

  AdminAutorisation({
    required this.id,
    required this.type,
    required this.statut,
    required this.montant,
    required this.devise,
    this.libelle,
    this.ecole,
    this.beneficiaire,
    this.mois,
    this.creeLe,
    this.motif,
  });

  factory AdminAutorisation.fromJson(Map<String, dynamic> json) {
    final ecoleJson = json['ecole'] as Map<String, dynamic>?;
    return AdminAutorisation(
      id: json['id'] as int? ?? 0,
      type: json['type'] as String? ?? '',
      statut: json['statut'] as String? ?? '',
      montant: json['montant'] as String? ?? '0',
      devise: json['devise'] as String? ?? 'USD',
      libelle: json['libelle'] as String?,
      ecole: ecoleJson != null
          ? AdminSchoolInfo.fromJson(ecoleJson)
          : null,
      beneficiaire: json['beneficiaire'] as String?,
      mois: json['mois'] as String?,
      creeLe: json['creeLe'] as String?,
      motif: json['motif'] as String?,
    );
  }
}

class AdminClassRepartition {
  final int id;
  final String nom;
  final int eleves;
  final int elevesPayes;
  final double tauxPaiement;
  final Map<String, dynamic> encaisse;

  AdminClassRepartition({
    required this.id,
    required this.nom,
    required this.eleves,
    required this.elevesPayes,
    required this.tauxPaiement,
    required this.encaisse,
  });

  factory AdminClassRepartition.fromJson(Map<String, dynamic> json) {
    final encaisseJson = json['encaisse'];
    final Map<String, dynamic> encaisse;
    if (encaisseJson == null || (encaisseJson is List && encaisseJson.isEmpty)) {
      encaisse = {};
    } else if (encaisseJson is Map) {
      encaisse = Map<String, dynamic>.from(encaisseJson);
    } else {
      throw const FormatException('Format des montants encaissés invalide.');
    }

    return AdminClassRepartition(
      id: json['id'] as int? ?? 0,
      nom: json['nom'] as String? ?? '',
      eleves: json['eleves'] as int? ?? 0,
      elevesPayes: json['elevesPayes'] as int? ?? 0,
      tauxPaiement: (json['tauxPaiement'] as num?)?.toDouble() ?? 0.0,
      encaisse: encaisse,
    );
  }
}
