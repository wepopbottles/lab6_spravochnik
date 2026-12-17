import 'package:flutter/material.dart';

import 'product.dart';
import 'product_api_client.dart';
import 'product_repository.dart';
import 'product_state.dart';
import 'product_detail_screen.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  late ProductState state;

  final TextEditingController controller = TextEditingController();

  @override
  void initState() {
    super.initState();

    state = ProductState(ProductRepository(ProductApiClient()));

    state.loadFavorites();
    state.loadData();
  }

  @override
  void dispose() {
    controller.dispose();
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: const Color(0xFFF2F6FC),
          appBar: AppBar(
            title: const Text('Продукты'),
            backgroundColor: const Color(0xFFF2F6FC),
            actions: [
              IconButton(
                onPressed: () {
                  state.changeFavoritesOnly(!state.favoritesOnly);
                },
                icon: Icon(
                  state.favoritesOnly ? Icons.favorite : Icons.favorite_border,
                  color: state.favoritesOnly ? Colors.red : null,
                ),
                tooltip: 'Избранное',
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                searchBox(),
                if (!state.isLoading && state.error == null) categoryDropdown(),
                if (!state.isLoading && state.error == null) sortBox(),
                Expanded(child: content()),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget searchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: controller,
        onChanged: state.changeSearch,
        decoration: InputDecoration(
          hintText: 'Поиск продуктов',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    controller.clear();
                    state.changeSearch('');
                  },
                  icon: const Icon(Icons.clear),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget categoryDropdown() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DropdownButtonFormField<String>(
        value: state.selectedCategory,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Категория',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
        items: [
          for (final category in state.categories)
            DropdownMenuItem(
              value: category,
              child: Text(
                category == 'Все' ? 'Все категории' : category,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) {
          if (value != null) {
            state.changeCategory(value);
          }
        },
      ),
    );
  }

  Widget sortBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          const Text('Сортировка:'),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: state.selectedSort,
              items: const [
                DropdownMenuItem(
                  value: 'По названию',
                  child: Text('По названию'),
                ),
                DropdownMenuItem(
                  value: 'Сначала дешевле',
                  child: Text('Сначала дешевле'),
                ),
                DropdownMenuItem(
                  value: 'Сначала дороже',
                  child: Text('Сначала дороже'),
                ),
                DropdownMenuItem(
                  value: 'По рейтингу',
                  child: Text('По рейтингу'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  state.changeSort(value);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget content() {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return errorContent();
    }

    final products = state.filteredProducts;

    if (products.isEmpty) {
      return const Center(
        child: Text('Продукты не найдены', style: TextStyle(fontSize: 16)),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.62,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        return productCard(products[index]);
      },
    );
  }

  Widget productCard(Product product) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  ProductDetailScreen(product: product, state: state),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.network(
                      product.thumbnail,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.image_not_supported, size: 50);
                      },
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton(
                      onPressed: () {
                        state.toggleFavorite(product.id);
                      },
                      icon: Icon(
                        state.isFavorite(product.id)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: state.isFavorite(product.id)
                            ? Colors.red
                            : Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '\$${product.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text(product.rating.toString()),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget errorContent() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(state.error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: state.loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}
