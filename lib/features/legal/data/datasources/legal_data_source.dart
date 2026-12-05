import '../../domain/entities/legal_document.dart';

/// Where the legal texts come from. Throws an `AppException`.
abstract interface class LegalDataSource {
  Future<LegalDocument> fetch(LegalDocumentType type, String languageCode);
}
