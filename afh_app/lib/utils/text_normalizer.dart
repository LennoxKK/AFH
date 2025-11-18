// lib/utils/text_normalizer.dart

class TextNormalizer {
  /// Normalizes text by removing non-alphabet characters and standardizing format
  static String normalize(String text) {
    if (text.isEmpty) return text;
    
    // Convert to lowercase
    String normalized = text.toLowerCase();
    
    // Remove all non-alphabet characters (keep only a-z and spaces)
    normalized = normalized.replaceAll(RegExp(r'[^a-z\s]'), '');
    
    // Replace multiple spaces with single space
    normalized = normalized.replaceAll(RegExp(r'\s+'), ' ');
    
    // Trim leading/trailing spaces
    normalized = normalized.trim();
    
    return normalized;
  }
  
  /// Normalizes text but keeps Yoruba specific characters
  static String normalizeYoruba(String text) {
    if (text.isEmpty) return text;
    
    // Convert to lowercase
    String normalized = text.toLowerCase();
    
    // Keep Yoruba alphabet characters (a-z, à, è, ì, ò, ù, ẹ, ọ, ṣ, gb) and spaces
    // Add more Yoruba-specific characters as needed
    normalized = normalized.replaceAll(RegExp(r'[^a-zàèìòùẹọṣgb\s]'), '');
    
    // Replace multiple spaces with single space
    normalized = normalized.replaceAll(RegExp(r'\s+'), ' ');
    
    // Trim leading/trailing spaces
    normalized = normalized.trim();
    
    return normalized;
  }
  
  /// Normalizes for comparison - removes all diacritics and non-alphabet chars
  static String normalizeForComparison(String text) {
    if (text.isEmpty) return text;
    
    // Convert to lowercase
    String normalized = text.toLowerCase();
    
    // Remove diacritics (convert accented characters to basic latin)
    normalized = _removeDiacritics(normalized);
    
    // Remove all non-alphabet characters (keep only a-z and spaces)
    normalized = normalized.replaceAll(RegExp(r'[^a-z\s]'), '');
    
    // Replace multiple spaces with single space
    normalized = normalized.replaceAll(RegExp(r'\s+'), ' ');
    
    // Trim leading/trailing spaces
    normalized = normalized.trim();
    
    return normalized;
  }
  
  /// Removes diacritics from text (accents, etc.)
  static String _removeDiacritics(String text) {
    return text
        .replaceAll('à', 'a')
        .replaceAll('è', 'e')
        .replaceAll('ì', 'i')
        .replaceAll('ò', 'o')
        .replaceAll('ù', 'u')
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('â', 'a')
        .replaceAll('ê', 'e')
        .replaceAll('î', 'i')
        .replaceAll('ô', 'o')
        .replaceAll('û', 'u')
        .replaceAll('ä', 'a')
        .replaceAll('ë', 'e')
        .replaceAll('ï', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ẹ', 'e')
        .replaceAll('ọ', 'o')
        .replaceAll('ṣ', 's')
        // Add more character mappings as needed for Yoruba
        ;
  }
  
  /// Checks if text contains only alphabet characters after normalization
  static bool isAlphabetic(String text) {
    if (text.isEmpty) return false;
    final normalized = normalize(text);
    return normalized.isNotEmpty && RegExp(r'^[a-z\s]+$').hasMatch(normalized);
  }
  
  /// Gets the alphabet-only version of text (for display purposes)
  static String getAlphabeticPart(String text) {
    final normalized = normalize(text);
    return normalized;
  }
}