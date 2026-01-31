import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/strings.dart';
import '../models/breed.dart';
import '../providers/breeds_provider.dart';
import 'detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  bool _showFab = false;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    _updateFabVisibility();

    final state = ref.read(breedsProvider).value;
    if (state?.error != null) return;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(breedsProvider.notifier).loadMore();
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    ).then((_) => _updateFabVisibility());
  }

  Future<void> _onRefresh() async {
    await ref.read(breedsProvider.notifier).refresh();
  }

  void _navigateToDetail(Breed breed) {
    if (_isNavigating) return;

    _isNavigating = true;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailScreen(breed: breed)),
    ).then((_) => _isNavigating = false);
  }

  void _updateFabVisibility() {
    if (!_scrollController.hasClients) {
      if (_showFab) setState(() => _showFab = false);
      return;
    }
    final shouldShowFab = _scrollController.offset > 200;
    if (shouldShowFab != _showFab) {
      setState(() => _showFab = shouldShowFab);
    }
  }

  void _onSearchChanged(String query) {
    ref.read(breedsProvider.notifier).setSearchQuery(query);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(breedsProvider.notifier).setSearchQuery('');
  }

  void _showErrorToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breedsAsync = ref.watch(breedsProvider);

    ref.listen<AsyncValue<BreedsState>>(breedsProvider, (prev, next) {
      final prevError = prev?.value?.error;
      final nextError = next.value?.error;
      final hasData = next.value?.breeds.isNotEmpty ?? false;
      // Only show toast when there's data (partial error), not for full error view
      if (nextError != null && prevError == null && hasData) {
        _showErrorToast(nextError.message);
      } else if (prevError != null && nextError == null) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateFabVisibility());
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text(Strings.homeTitle),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SafeArea(
        top: false,
        child: breedsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const SizedBox.shrink(),
          data: (state) {
            if (state.breeds.isEmpty && state.error != null) {
              return _buildErrorView(state.error!);
            }
            if (state.breeds.isEmpty && state.isRefreshing) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildContent(state);
          },
        ),
      ),
      floatingActionButton: _showFab
          ? FloatingActionButton(
              onPressed: _scrollToTop,
              tooltip: Strings.scrollToTop,
              child: const Icon(Icons.vertical_align_top),
            )
          : null,
    );
  }

  Widget _buildErrorView(Object error) {
    final message = error is BreedsException
        ? error.message
        : Strings.defaultError;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text(Strings.retry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BreedsState state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: Strings.searchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: state.searchQuery.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear), onPressed: _clearSearch)
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            ),
          ),
        ),
        Expanded(child: _buildListView(state)),
      ],
    );
  }

  Widget _buildListView(BreedsState state) {
    final breeds = state.filteredBreeds;

    if (breeds.isEmpty && state.searchQuery.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              Strings.noSearchResults(state.searchQuery),
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    if (breeds.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.pets, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(Strings.noData, style: TextStyle(color: Colors.grey)),
                    SizedBox(height: 8),
                    Text(Strings.pullToRefresh, style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final showLoadMore = state.hasMorePages && state.searchQuery.isEmpty;

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: breeds.length + (showLoadMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == breeds.length) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: state.isLoadingMore
                    ? const CircularProgressIndicator()
                    : TextButton(
                        onPressed: () => ref.read(breedsProvider.notifier).loadMore(),
                        child: const Text(Strings.loadMore),
                      ),
              ),
            );
          }

          final breed = breeds[index];
          return ListTile(
            title: Text(breed.breed, style: const TextStyle(fontWeight: FontWeight.w500)),
            subtitle: Text(breed.country),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _navigateToDetail(breed),
          );
        },
      ),
    );
  }
}
