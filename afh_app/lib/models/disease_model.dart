// lib/models/disease_model.dart - UPDATED

class DiseaseResponse {
  final bool success;
  final dynamic data; // Changed from DiseaseData to dynamic to handle both single and list
  final String? status;
  final String? message;

  DiseaseResponse({
    required this.success,
    required this.data,
    this.status,
    this.message,
  });

  factory DiseaseResponse.fromJson(Map<String, dynamic> json) {
    return DiseaseResponse(
      success: json['success'] ?? (json['status'] == 'success'),
      data: json['data'],
      status: json['status'],
      message: json['message'],
    );
  }

  // Helper method to get as single disease
  DiseaseData? get asDisease {
    if (data is Map<String, dynamic>) {
      try {
        return DiseaseData.fromJson(data as Map<String, dynamic>);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  // Helper method to get as list of diseases
  List<DiseaseData>? get asDiseaseList {
    if (data is List) {
      try {
        return (data as List)
            .where((item) => item is Map<String, dynamic>)
            .map<DiseaseData>((item) => DiseaseData.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (e) {
        return null;
      }
    }
    return null;
  }
}

class DiseaseData {
  final int diseaseId;
  final String diseaseName;
  final String description;
  final String imagePath;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  DiseaseData({
    required this.diseaseId,
    required this.diseaseName,
    required this.description,
    required this.imagePath,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory DiseaseData.fromJson(Map<String, dynamic> json) {
    return DiseaseData(
      diseaseId: json['disease_id'] ?? 0,
      diseaseName: json['disease_name'] ?? '',
      description: json['description'] ?? '',
      imagePath: json['image_path'] ?? '',
      isActive: json['is_active'] ?? false,
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }
}