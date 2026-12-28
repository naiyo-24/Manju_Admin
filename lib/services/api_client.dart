import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  // Singleton instance
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  ApiClient._internal();

  // URLs
  static const String baseUrl = kReleaseMode
      ? 'https://manjuadminbackend.manjumedicalstores.com'
      : 'http://192.168.1.37:8039';
  static const String graphqlEndpoint = '$baseUrl/graphql';

  // Clients
  late Dio _dio;
  late GraphQLClient _graphQLClient;
  bool _isInitialized = false;
  bool _handlingUnauthorized = false;

  String? _authToken;
  Future<void> Function()? _onUnauthorized;

  void setOnUnauthorized(Future<void> Function()? callback) {
    _onUnauthorized = callback;
  }

  void initialize({String? token}) {
    _authToken = token;
    if (_isInitialized) {
      _graphQLClient.cache.store.reset();
      return;
    }

    // 1. Initialize Dio (for REST/HTTP requests)
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Dynamically attach the current Bearer token and handle 401 globally
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          var currentToken = _authToken;
          if (currentToken == null || currentToken.isEmpty) {
            final prefs = await SharedPreferences.getInstance();
            currentToken = prefs.getString('access_token');
            if (currentToken != null && currentToken.isNotEmpty) {
              _authToken = currentToken;
            }
          }

          if (currentToken != null && currentToken.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $currentToken';
          } else {
            options.headers.remove('Authorization');
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final isLoginRequest = err.requestOptions.path.contains('/api/auth/');
          if (err.response?.statusCode == 401 && !isLoginRequest) {
            await _triggerUnauthorized();
          }
          handler.next(err);
        },
      ),
    );

    // Add pretty logging interceptor for Dio
    _dio.interceptors.add(
      PrettyDioLogger(
        requestHeader: true,
        requestBody: true,
        responseBody: true,
        responseHeader: false,
        error: true,
        compact: true,
        maxWidth: 90,
      ),
    );

    // 2. Initialize GraphQL Client with dynamic AuthLink & 401 ErrorLink
    final HttpLink httpLink = HttpLink(graphqlEndpoint);

    final AuthLink authLink = AuthLink(
      getToken: () async {
        var currentToken = _authToken;
        if (currentToken == null || currentToken.isEmpty) {
          final prefs = await SharedPreferences.getInstance();
          currentToken = prefs.getString('access_token');
          if (currentToken != null && currentToken.isNotEmpty) {
            _authToken = currentToken;
          }
        }
        return (currentToken != null && currentToken.isNotEmpty)
            ? 'Bearer $currentToken'
            : null;
      },
    );

    final ErrorLink errorLink = ErrorLink(
      onGraphQLError: (request, forward, response) {
        final errors = response.errors ?? const [];
        final hasAuthError = errors.any((e) {
          final msg = e.message.toLowerCase();
          return msg.contains('401') ||
              msg.contains('unauthorized') ||
              msg.contains('not authenticated');
        });
        if (hasAuthError) {
          _triggerUnauthorized();
        }
        return null;
      },
      onException: (request, forward, exception) {
        if (exception is HttpLinkServerException &&
            exception.response.statusCode == 401) {
          _triggerUnauthorized();
        }
        return null;
      },
    );

    final Link link = errorLink.concat(authLink).concat(httpLink);

    _graphQLClient = GraphQLClient(
      link: link,
      cache: GraphQLCache(),
    );

    _isInitialized = true;
  }

  Future<void> _triggerUnauthorized() async {
    if (_handlingUnauthorized || _onUnauthorized == null) return;
    _handlingUnauthorized = true;
    try {
      await _onUnauthorized!.call();
    } finally {
      _handlingUnauthorized = false;
    }
  }

  // Set auth token when user logs in
  void setToken(String token) {
    _authToken = token;
    if (_isInitialized) {
      _graphQLClient.cache.store.reset();
    } else {
      initialize(token: token);
    }
  }

  void clearToken() {
    _authToken = null;
    if (_isInitialized) {
      _graphQLClient.cache.store.reset();
    } else {
      initialize(token: null);
    }
  }

  // Accessors
  Dio get dio {
    if (!_isInitialized) initialize();
    return _dio;
  }

  GraphQLClient get graphQLClient {
    if (!_isInitialized) initialize();
    return _graphQLClient;
  }

  // Generic Error Handler
  String handleError(dynamic error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final detail = data['detail'] ?? data['message'];
        if (detail != null) return detail.toString();
      }
      return error.message ?? 'Unknown network error';
    } else if (error is OperationException) {
      if (error.graphqlErrors.isNotEmpty) {
        return error.graphqlErrors.first.message;
      }
      return 'GraphQL operation failed';
    }
    return error.toString();
  }
}
