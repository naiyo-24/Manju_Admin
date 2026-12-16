import 'package:dio/dio.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../models/lab_test.dart';
import 'api_client.dart';

class LabTestService {
  GraphQLClient get _graphQLClient => ApiClient().graphQLClient;
  Dio get _dio => ApiClient().dio;

  // GraphQL Query
  static const String _getLabCatalogQuery = '''
    query GetLabCatalog(\$limit: Int, \$skip: Int) {
      getLabCatalog(limit: \$limit, skip: \$skip) {
        id
        type
        title
        price
        turnaroundTime
        includes
      }
    }
  ''';

  Future<List<LabTest>> getLabTests({int limit = 20, int skip = 0}) async {
    final QueryOptions options = QueryOptions(
      document: gql(_getLabCatalogQuery),
      variables: {'limit': limit, 'skip': skip},
      fetchPolicy: FetchPolicy.noCache,
    );

    final QueryResult result = await _graphQLClient.query(options);

    if (result.hasException) {
      throw Exception(ApiClient().handleError(result.exception));
    }

    final List<dynamic>? catalogData = result.data?['getLabCatalog'];
    if (catalogData == null) return [];

    return catalogData.map((json) => LabTest.fromJson(json as Map<String, dynamic>)).toList();
  }

  static const String _getLabCatalogCountsQuery = '''
    query GetLabCatalogCounts {
      getLabCatalog(limit: 10000, skip: 0) {
        id
        type
      }
    }
  ''';

  /// Fetches total Single Tests, Packages, and overall DB counts.
  Future<({int total, int singleTests, int packages})> getLabTestCounts() async {
    final result = await _graphQLClient.query(
      QueryOptions(
        document: gql(_getLabCatalogCountsQuery),
        fetchPolicy: FetchPolicy.noCache,
      ),
    );
    if (result.hasException) {
      throw Exception(ApiClient().handleError(result.exception));
    }
    final items = result.data?['getLabCatalog'] as List<dynamic>? ?? const [];
    var singleTests = 0;
    var packages = 0;
    for (final item in items) {
      if (item is Map && item['type'] == 'PACKAGE') {
        packages++;
      } else {
        singleTests++;
      }
    }
    return (total: items.length, singleTests: singleTests, packages: packages);
  }

  /// Searches lab tests & packages on the server by title or included sub-tests
  /// via `GET /api/admin/lab-tests/search`.
  Future<List<LabTest>> searchLabTests(
    String query, {
    String? type,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/admin/lab-tests/search',
        queryParameters: {
          'q': query.trim(),
          if (type != null && type.isNotEmpty) 'type': type,
          'limit': limit,
          'offset': offset,
        },
      );

      final raw = response.data;
      final List<dynamic> list = raw is List
          ? raw
          : (raw is Map<String, dynamic> && raw['items'] is List
              ? raw['items'] as List<dynamic>
              : const []);

      return list
          .map((json) => LabTest.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<LabTest> createLabTest(LabTest test) async {
    try {
      final response = await _dio.post(
        '/api/admin/lab-catalog/',
        data: test.toJson(),
      );
      
      return LabTest.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> updateLabTest(LabTest test) async {
    try {
      await _dio.patch(
        '/api/admin/lab-catalog/${test.id}',
        data: test.toJson(),
      );
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }

  Future<void> deleteLabTest(String id) async {
    try {
      await _dio.delete('/api/admin/lab-catalog/$id');
    } catch (e) {
      throw Exception(ApiClient().handleError(e));
    }
  }
}
