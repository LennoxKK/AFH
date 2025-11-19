// lib/utils/string_matcher.dart - WITH SCORE PRINTING

import 'package:string_similarity/string_similarity.dart';
import 'text_normalizer.dart';

class StringMatcher {
  /// Simple and effective Yoruba string matching
  static String? findBestMatchSafe(
    String transcription, 
    List<String> options, {
    double threshold = 0.6,
  }) {
    if (transcription.isEmpty || options.isEmpty) {
      return null;
    }
    
    // 1. Normalize both texts
    final normalizedTranscription = TextNormalizer.normalizeForComparison(transcription);
    print("🎯 Normalized transcription: '$normalizedTranscription'");
    print("📋 Options: $options");
    
    try {
      String? bestMatch;
      double bestScore = 0.0;
      
      for (final option in options) {
        final normalizedOption = TextNormalizer.normalizeForComparison(option);
        
        // 2. Calculate similarity score
        final score = _calculateSimilarity(normalizedTranscription, normalizedOption);
        
        print("   🔍 '$normalizedTranscription' vs '$normalizedOption' = $score");
        
        if (score > bestScore) {
          bestScore = score;
          bestMatch = option;
        }
      }
      
      print("🏆 Best match: '$bestMatch' with score: $bestScore (threshold: $threshold)");
      
      // Return best match if it meets threshold
      return (bestScore >= threshold) ? bestMatch : null;
      
    } catch (e) {
      print("❌ Error in matching: $e");
      // Fallback: exact match check
      return _simpleFallbackMatch(normalizedTranscription, options);
    }
  }
  
  /// Simple similarity calculation
  static double _calculateSimilarity(String text1, String text2) {
    // First check exact match
    if (text1 == text2) {
      print("     ✅ Exact match!");
      return 1.0;
    }
    
    // Check contains match
    if (text1.contains(text2)) {
      print("     🔹 text1 contains text2");
      return 0.8;
    }
    
    if (text2.contains(text1)) {
      print("     🔹 text2 contains text1"); 
      return 0.8;
    }
    
    // Use string_similarity for fuzzy matching
    try {
      final bestMatch = StringSimilarity.findBestMatch(text1, [text2]);
      final similarityScore = bestMatch.bestMatch?.rating ?? 0.0;
      print("     🔸 StringSimilarity score: $similarityScore");
      return similarityScore;
    } catch (e) {
      print("     ❌ StringSimilarity error: $e");
      return 0.0;
    }
  }
  
  /// Simple fallback matching
  static String? _simpleFallbackMatch(String normalizedTranscription, List<String> options) {
    print("🔄 Using fallback matching...");
    for (final option in options) {
      final normalizedOption = TextNormalizer.normalizeForComparison(option);
      if (normalizedTranscription == normalizedOption) {
        print("     ✅ Fallback exact match: '$option'");
        return option;
      }
    }
    print("     ❌ No fallback match found");
    return null;
  }
  
  /// Gets all matches for debugging
  static List<Map<String, dynamic>> getAllMatches(
    String transcription, 
    List<String> options, {
    double threshold = 0.3,
  }) {
    final normalizedTranscription = TextNormalizer.normalizeForComparison(transcription);
    final List<Map<String, dynamic>> matches = [];
    
    print("📊 getAllMatches - Transcription: '$normalizedTranscription'");
    
    for (final option in options) {
      final normalizedOption = TextNormalizer.normalizeForComparison(option);
      final score = _calculateSimilarity(normalizedTranscription, normalizedOption);
      
      if (score >= threshold) {
        matches.add({
          'option': option,
          'score': score,
          'normalized': normalizedOption
        });
      }
    }
    
    matches.sort((a, b) => b['score'].compareTo(a['score']));
    print("📈 Sorted matches: $matches");
    return matches;
  }
}