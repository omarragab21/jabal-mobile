import '../../../../core/utils/result.dart';
import '../entities/brand.dart';
import '../entities/category_page_data.dart';
import '../repositories/home_repository.dart';

class GetBrands {
  const GetBrands(this._repository);
  final HomeRepository _repository;

  Future<Result<List<Brand>>> call(String languageCode) =>
      _repository.getBrands(languageCode);
}

/// A brand and its products, shaped like a category page.
class GetBrandPage {
  const GetBrandPage(this._repository);
  final HomeRepository _repository;

  Future<Result<CategoryPageData>> call(int brandId, String languageCode) =>
      _repository.getBrandPage(brandId, languageCode);
}
