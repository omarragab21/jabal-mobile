import '../../../../core/utils/result.dart';
import '../repositories/home_repository.dart';

class GetNewsBlocks {
  const GetNewsBlocks(this._repository);
  final HomeRepository _repository;

  Future<Result<String>> call(String id, String languageCode) =>
      _repository.getNewsBlocks(id, languageCode);
}
