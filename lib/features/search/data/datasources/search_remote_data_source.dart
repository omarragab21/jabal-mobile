/// Where search suggestions come from.
abstract interface class SearchRemoteDataSource {
  Future<List<String>> fetchSuggestions(String query, String languageCode);
}
