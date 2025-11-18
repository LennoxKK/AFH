// lib/utils/string_matcher.dart

import 'package:string_similarity/string_similarity.dart';
import 'text_normalizer.dart';

class StringMatcher {
  /// Safely finds the best match with null safety
  static String? findBestMatchSafe(
    String transcription, 
    List<String> options, {
    double threshold = 0.8,
  }) {
    // Normalize the transcription
    final normalizedTranscription = TextNormalizer.normalizeForComparison(transcription);
    
    if (normalizedTranscription.isEmpty) {
      return null;
    }
    
    try {
      // Normalize all options for comparison
      final normalizedOptions = options.map((opt) => 
        TextNormalizer.normalizeForComparison(opt)
      ).toList();
      
      // Use string_similarity package with normalized text
      final bestMatch = StringSimilarity.findBestMatch(
        normalizedTranscription, 
        normalizedOptions
      );
      
      // Safe access to best match properties
      final bestMatchRating = bestMatch.bestMatch?.rating;
      final bestMatchTarget = bestMatch.bestMatch?.target;
      
      if (bestMatchRating != null && 
          bestMatchTarget != null && 
          bestMatchRating >= threshold) {
        // Find the original case version of the matched option
        final matchedIndex = normalizedOptions.indexOf(bestMatchTarget);
        if (matchedIndex != -1) {
          return options[matchedIndex];
        }
      }
      
      return null;
    } catch (e) {
      return _fallbackMatch(normalizedTranscription, options);
    }
  }
  
  /// Gets all matches above a certain threshold
  static List<Map<String, dynamic>> getAllMatches(
    String transcription, 
    List<String> options, {
    double threshold = 0.3,
  }) {
    final normalizedTranscription = TextNormalizer.normalizeForComparison(transcription);
    
    if (normalizedTranscription.isEmpty) {
      return [];
    }
    
    try {
      final normalizedOptions = options.map((opt) => 
        TextNormalizer.normalizeForComparison(opt)
      ).toList();
      
      final bestMatch = StringSimilarity.findBestMatch(normalizedTranscription, normalizedOptions);
      
      return bestMatch.ratings
          .where((rating) => (rating.rating ?? 0.0) >= threshold)
          .map((rating) {
            final index = normalizedOptions.indexOf(rating.target ?? '');
            return {
              'target': index != -1 ? options[index] : rating.target,
              'rating': rating.rating ?? 0.0,
              'normalizedTarget': rating.target,
            };
          })
          .toList();
    } catch (e) {
      return [];
    }
  }
  
  /// Simple fallback matching
  static String? _fallbackMatch(String normalizedTranscription, List<String> options) {
    final normalizedOptions = options.map((opt) => 
      TextNormalizer.normalizeForComparison(opt)
    ).toList();
    
    // Exact match
    for (int i = 0; i < normalizedOptions.length; i++) {
      if (normalizedOptions[i] == normalizedTranscription) {
        return options[i];
      }
    }
    
    // Contains match
    for (int i = 0; i < normalizedOptions.length; i++) {
      if (normalizedTranscription.contains(normalizedOptions[i]) || 
          normalizedOptions[i].contains(normalizedTranscription)) {
        return options[i];
      }
    }
    
    return null;
  }
}