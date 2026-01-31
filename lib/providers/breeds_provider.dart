import 'dart:async' as async;
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import '../constants/strings.dart';
import '../models/breed.dart';

class BreedsState {
  final List<Breed> breeds;
  final int currentPage;
  final int lastPage;
  final bool isLoadingMore;
  final bool isRefreshing;
  final BreedsException? error;
  final String searchQuery;

  const BreedsState({
    required this.breeds,
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.error,
    this.searchQuery = '',
  });

  bool get hasMorePages => currentPage < lastPage;

  List<Breed> get filteredBreeds {
    if (searchQuery.isEmpty) return breeds;
    final query = searchQuery.toLowerCase();
    return breeds.where((breed) {
      return breed.breed.toLowerCase().contains(query) ||
          breed.country.toLowerCase().contains(query);
    }).toList();
  }

  BreedsState copyWith({
    List<Breed>? breeds,
    int? currentPage,
    int? lastPage,
    bool? isLoadingMore,
    bool? isRefreshing,
    BreedsException? error,
    bool clearError = false,
    String? searchQuery,
  }) {
    return BreedsState(
      breeds: breeds ?? this.breeds,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class _ApiResponse {
  final List<Breed> breeds;
  final int currentPage;
  final int lastPage;

  _ApiResponse({
    required this.breeds,
    required this.currentPage,
    required this.lastPage,
  });
}

class BreedsNotifier extends AsyncNotifier<BreedsState> {
  static const _boxName = 'breeds';
  static const _metaBoxName = 'breeds_meta';
  static const _timeout = Duration(seconds: 10);
  static const _perPage = 10;

  Box<Breed> get _box => Hive.box<Breed>(_boxName);
  Box get _metaBox => Hive.box(_metaBoxName);

  @override
  Future<BreedsState> build() async {
    final cachedBreeds = _loadFromCache();
    final cachedPage = _metaBox.get('currentPage', defaultValue: 0) as int;
    final cachedLastPage = _metaBox.get('lastPage', defaultValue: 1) as int;

    if (cachedBreeds.isNotEmpty) {
      _refreshInBackground();
      return BreedsState(
        breeds: cachedBreeds,
        currentPage: cachedPage,
        lastPage: cachedLastPage,
      );
    }

    try {
      final response = await _fetchFromApi(page: 1);
      return BreedsState(
        breeds: response.breeds,
        currentPage: response.currentPage,
        lastPage: response.lastPage,
      );
    } on BreedsException catch (e) {
      return BreedsState(breeds: [], error: e);
    }
  }

  List<Breed> _loadFromCache() => _box.values.toList();

  void _saveToCache(List<Breed> breeds, int currentPage, int lastPage) {
    _box.clear();
    for (var i = 0; i < breeds.length; i++) {
      _box.put(i, breeds[i]);
    }
    _metaBox.put('currentPage', currentPage);
    _metaBox.put('lastPage', lastPage);
  }

  Future<_ApiResponse> _fetchFromApi({required int page}) async {
    try {
      final response = await http
          .get(Uri.parse('https://catfact.ninja/breeds?limit=$_perPage&page=$page'))
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final List<dynamic> data = json['data'];
        final breeds = data.map((item) => Breed.fromJson(item)).toList();
        return _ApiResponse(
          breeds: breeds,
          currentPage: json['current_page'] as int,
          lastPage: json['last_page'] as int,
        );
      } else {
        throw const ServerException();
      }
    } on SocketException {
      throw const NoNetworkException();
    } on async.TimeoutException {
      throw const NetworkTimeoutException();
    } on http.ClientException {
      throw const NoNetworkException();
    } on BreedsException {
      rethrow;
    } catch (e) {
      throw const UnexpectedException();
    }
  }

  Future<void> _refreshInBackground() async {
    try {
      final response = await _fetchFromApi(page: 1);
      _saveToCache(response.breeds, response.currentPage, response.lastPage);
      state = AsyncValue.data(BreedsState(
        breeds: response.breeds,
        currentPage: response.currentPage,
        lastPage: response.lastPage,
      ));
    } on BreedsException catch (e) {
      final currentState = state.value;
      if (currentState != null) {
        state = AsyncValue.data(currentState.copyWith(error: e));
      }
    }
  }

  Future<void> refresh() async {
    final currentState = state.value;
    if (currentState?.isRefreshing == true) return;

    final cachedBreeds = currentState?.breeds ?? _loadFromCache();

    if (currentState != null) {
      state = AsyncValue.data(currentState.copyWith(
        isRefreshing: true,
        clearError: true,
      ));
    } else {
      state = const AsyncValue.loading();
    }

    try {
      final response = await _fetchFromApi(page: 1);
      _saveToCache(response.breeds, response.currentPage, response.lastPage);
      state = AsyncValue.data(BreedsState(
        breeds: response.breeds,
        currentPage: response.currentPage,
        lastPage: response.lastPage,
        searchQuery: currentState?.searchQuery ?? '',
      ));
    } on BreedsException catch (e) {
      state = AsyncValue.data(BreedsState(
        breeds: cachedBreeds,
        currentPage: currentState?.currentPage ?? 1,
        lastPage: currentState?.lastPage ?? 1,
        error: e,
        searchQuery: currentState?.searchQuery ?? '',
      ));
    }
  }

  Future<void> loadMore() async {
    final currentState = state.value;
    if (currentState == null || currentState.isLoadingMore || !currentState.hasMorePages) {
      return;
    }

    state = AsyncValue.data(currentState.copyWith(isLoadingMore: true, clearError: true));

    try {
      final nextPage = currentState.currentPage + 1;
      final response = await _fetchFromApi(page: nextPage);
      final allBreeds = [...currentState.breeds, ...response.breeds];
      _saveToCache(allBreeds, response.currentPage, response.lastPage);

      state = AsyncValue.data(currentState.copyWith(
        breeds: allBreeds,
        currentPage: response.currentPage,
        lastPage: response.lastPage,
        isLoadingMore: false,
        clearError: true,
      ));
    } on BreedsException catch (e) {
      state = AsyncValue.data(currentState.copyWith(
        isLoadingMore: false,
        error: e,
      ));
    }
  }

  void setSearchQuery(String query) {
    final currentState = state.value;
    if (currentState != null) {
      state = AsyncValue.data(currentState.copyWith(searchQuery: query));
    }
  }
}

final breedsProvider =
    AsyncNotifierProvider<BreedsNotifier, BreedsState>(BreedsNotifier.new);

sealed class BreedsException implements Exception {
  final String message;
  const BreedsException(this.message);
}

class NoNetworkException extends BreedsException {
  const NoNetworkException() : super(Strings.errorNoNetwork);
}

class NetworkTimeoutException extends BreedsException {
  const NetworkTimeoutException() : super(Strings.errorTimeout);
}

class ServerException extends BreedsException {
  const ServerException() : super(Strings.errorServer);
}

class UnexpectedException extends BreedsException {
  const UnexpectedException() : super(Strings.errorUnexpected);
}
