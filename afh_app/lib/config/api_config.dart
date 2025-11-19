// lib/config/api_config.dart

class API {
  // Base URLs https://kanisha-unmilitary-donetta.ngrok-free.dev
  // static const String BASE_URL = "https://06ee51446c3e.ngrok-free.app";
  static const String BASE_URL = "http://197.136.12.51:5002";
  // Base URLs ";
  static const String CLOUD_BASE_URL = "https://cloud.snap.co.ke";

  // TTS endpoints
  static String get TTS => "$BASE_URL/tts";
  static String get TRANSCRIBE => "$BASE_URL/transcribe";
  static String get HEALTH => "$BASE_URL/health";

  // Disease endpoints
  static String disease(int diseaseId) =>
      "$CLOUD_BASE_URL/api/questions/$diseaseId";
  static String get diseases => "$CLOUD_BASE_URL/api/diseases";

  // Image endpoints
  static String image(String imagePath) {
    // Handle both full URLs and relative paths
    if (imagePath.startsWith('http')) {
      return imagePath;
    }
    // Remove leading slash if present to avoid double slashes
    final cleanPath = imagePath.startsWith('/')
        ? imagePath.substring(1)
        : imagePath;
    return "$CLOUD_BASE_URL/storage/$cleanPath";
  }

  // Survey submission endpoints
  static String get submitSurvey => "$CLOUD_BASE_URL/api/responses2.php";

  // Static disease IDs for easy reference - CORRECTED IDs based on your JSON
  static const int MALARIA_DISEASE_ID = 1;
  static const int HEAT_STRESS_DISEASE_ID = 2;
  static const int CHOLERA_DISEASE_ID = 3;
}
