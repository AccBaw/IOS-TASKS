
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

void main() {
  runApp(const MyApp());
}

// ==================== AUTH STATES ====================

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  final String username;
  final String email;

  const AuthSuccess(this.username, this.email);

  @override
  List<Object?> get props => [username, email];
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

// ==================== AUTH CUBIT ====================

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthInitial());

  Future<void> login(String email, String password) async {
    emit(const AuthLoading());

    await Future.delayed(const Duration(seconds: 2));

    if (isClosed) return;

    if (email.trim() == 'student@narxoz.kz' &&
        password == '123456') {
      emit(AuthSuccess('Student', email.trim()));
    } else {
      emit(const AuthError('Invalid email or password'));
    }
  }
}

// ==================== PRODUCT MODEL ====================

class Product extends Equatable {
  final int id;
  final String name;
  final int price;
  final IconData icon;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.icon,
  });

  @override
  List<Object?> get props => [id, name, price, icon];
}

const products = [
  Product(
    id: 1,
    name: 'Classic Blouse',
    price: 12000,
    icon: Icons.checkroom,
  ),
  Product(
    id: 2,
    name: 'Silver Necklace',
    price: 8500,
    icon: Icons.diamond_outlined,
  ),
  Product(
    id: 3,
    name: 'Summer Dress',
    price: 18000,
    icon: Icons.checkroom,
  ),
  Product(
    id: 4,
    name: 'Gold Earrings',
    price: 9500,
    icon: Icons.diamond,
  ),
  Product(
    id: 5,
    name: 'Leather Handbag',
    price: 22000,
    icon: Icons.shopping_bag_outlined,
  ),
  Product(
    id: 6,
    name: 'Silver Bracelet',
    price: 7000,
    icon: Icons.watch_outlined,
  ),
];

// ==================== CART EVENTS ====================

abstract class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

class AddProductEvent extends CartEvent {
  final Product product;

  const AddProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}

class RemoveProductEvent extends CartEvent {
  final int productId;

  const RemoveProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}

// ==================== CART STATE ====================

class CartState extends Equatable {
  final List<Product> items;

  CartState({List<Product> items = const []})
      : items = List.unmodifiable(items);

  int get count => items.length;

  int get totalPrice {
    return items.fold(
      0,
      (total, product) => total + product.price,
    );
  }

  @override
  List<Object?> get props => [items, totalPrice, count];
}

// ==================== CART BLOC ====================

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(CartState()) {
    on<AddProductEvent>((event, emit) {
      emit(
        CartState(
          items: [...state.items, event.product],
        ),
      );
    });

    on<RemoveProductEvent>((event, emit) {
      final updatedItems = List<Product>.from(state.items);

      final index = updatedItems.indexWhere(
        (product) => product.id == event.productId,
      );

      if (index != -1) {
        updatedItems.removeAt(index);
      }

      emit(CartState(items: updatedItems));
    });

    on<ClearCartEvent>((event, emit) {
      emit(CartState());
    });
  }
}

// ==================== MAIN APP ====================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AuthCubit(),
        ),
        BlocProvider(
          create: (_) => CartBloc(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Narxoz Shop',
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.indigo,
        ),
        home: const LoginScreen(),
      ),
    );
  }
}

// ==================== LOGIN SCREEN ====================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Narxoz Shop'),
        centerTitle: true,
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }

          if (state is AuthSuccess) {
            ScaffoldMessenger.of(context)
                .hideCurrentSnackBar();

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => CatalogScreen(
                  username: state.username,
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 400,
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 80,
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Welcome Back',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium,
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Sign in to continue shopping',
                    ),

                    const SizedBox(height: 32),

                    TextField(
                      controller: emailController,
                      enabled: !isLoading,
                      keyboardType:
                          TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: passwordController,
                      enabled: !isLoading,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 24),

                    if (isLoading)
                      const CircularProgressIndicator()
                    else
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            context.read<AuthCubit>().login(
                                  emailController.text,
                                  passwordController.text,
                                );
                          },
                          child: const Text('Login'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ==================== CART BADGE ====================

class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        return IconButton(
          icon: Badge(
            isLabelVisible: state.count > 0,
            label: Text('${state.count}'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CartScreen(),
              ),
            );
          },
        );
      },
    );
  }
}

// ==================== CATALOG SCREEN ====================

class CatalogScreen extends StatelessWidget {
  final String username;

  const CatalogScreen({
    super.key,
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalog'),
        actions: const [
          CartButton(),
          SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 1000,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Welcome, $username!',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall,
                ),
              ),

              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 230,
                  ),
                  itemBuilder: (context, index) {
                    final product = products[index];

                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              color: Theme.of(context)
                                  .colorScheme
                                  .secondaryContainer,
                              child: Icon(
                                product.icon,
                                size: 64,
                              ),
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Text(
                                  product.name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 4),

                                Text('${product.price} KZT'),

                                const SizedBox(height: 8),

                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      context
                                          .read<CartBloc>()
                                          .add(
                                            AddProductEvent(
                                              product,
                                            ),
                                          );
                                    },
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== CART SCREEN ====================

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Cart'),
        actions: [
          BlocBuilder<CartBloc, CartState>(
            builder: (context, state) {
              return TextButton(
                onPressed: state.items.isEmpty
                    ? null
                    : () {
                        context.read<CartBloc>().add(
                              const ClearCartEvent(),
                            );
                      },
                child: const Text('Clear All'),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, state) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 700,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: state.items.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shopping_cart_outlined,
                                  size: 80,
                                ),
                                SizedBox(height: 16),
                                Text('Your cart is empty'),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: state.items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final product = state.items[index];

                              return Card(
                                child: ListTile(
                                  leading: Icon(
                                    product.icon,
                                    size: 36,
                                  ),
                                  title: Text(product.name),
                                  subtitle: Text(
                                    '${product.price} KZT',
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                    ),
                                    onPressed: () {
                                      context.read<CartBloc>().add(
                                            RemoveProductEvent(
                                              product.id,
                                            ),
                                          );
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  const Divider(),

                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Items'),
                            Text('${state.count}'),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${state.totalPrice} KZT',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
