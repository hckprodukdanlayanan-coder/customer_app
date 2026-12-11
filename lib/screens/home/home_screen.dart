import 'package:flutter/material.dart';
import '../../core/config/supabase_client.dart';
import '../../core/theme/app_theme.dart';
import '../order/order_form_screen.dart';
import '../chat/live_chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _servicesKey = GlobalKey();
  int _selectedTab = 0;
  late Future<List<Map<String, dynamic>>> _allOrders;

  static const services = [
    (
      'JUJUG_PENUMPANG',
      'Jujug Motor',
      'Antar & jemput',
      Icons.two_wheeler,
      Color(0xFFE5F4EF)
    ),
    (
      'JUJUG_PESANAN',
      'Jujug Food',
      'Pesan makanan',
      Icons.restaurant,
      Color(0xFFFFF0DE)
    ),
    (
      'JUJUG_PAKETAN',
      'Jujug Kirim',
      'Pengiriman barang',
      Icons.inventory_2_outlined,
      Color(0xFFFFEDEC)
    ),
    (
      'RESIKI',
      'Jujug Resiki',
      'Jasa kebersihan',
      Icons.cleaning_services_outlined,
      Color(0xFFE8F3FF)
    ),
    (
      'UMBAIH',
      'Jujug Umbaih',
      'Jasa laundry',
      Icons.local_laundry_service_outlined,
      Color(0xFFE9EEFF)
    ),
    (
      'JAGA',
      'Jujug Jaga',
      'Jasa keamanan',
      Icons.shield_outlined,
      Color(0xFFF0EAFE)
    ),
  ];

  List<Map<String, dynamic>> activeOrders = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _allOrders = _loadAllOrders();
    _loadOrders();
  }

  Future<List<Map<String, dynamic>>> _loadAllOrders() async {
    final user = supabase.auth.currentUser;
    if (user == null) return [];
    final rows = await supabase
        .from('orders')
        .select()
        .eq('customer_id', user.id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _loadOrders() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final rows = await supabase
          .from('orders')
          .select()
          .eq('customer_id', user.id)
          .not('status', 'in', '(COMPLETED,CANCELLED)')
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          activeOrders = List<Map<String, dynamic>>.from(rows);
          loading = false;
        });
      }
    } catch (error) {
      debugPrint('Failed to load customer orders: $error');
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _refreshOrders() async {
    await _loadOrders();
    if (mounted) setState(() => _allOrders = _loadAllOrders());
  }

  Future<void> _openOrderChat(Map<String, dynamic> order) async {
    try {
      final room = await supabase
          .from('chat_rooms')
          .select('id')
          .eq('order_id', order['id'])
          .maybeSingle();
      if (!mounted) return;
      if (room == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ruang chat pesanan belum tersedia.')),
        );
        return;
      }
      await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LiveChatScreen(order: order, roomId: room['id']),
          ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chat pesanan gagal dibuka: $error')),
      );
    }
  }

  String _serviceName(String? type) {
    for (final service in services) {
      if (service.$1 == type) return service.$2;
    }
    return type?.replaceAll('_', ' ') ?? 'Pesanan';
  }

  Widget _buildTabPage() {
    switch (_selectedTab) {
      case 1:
        return _buildOrderTab(
          title: 'Riwayat pesanan',
          emptyMessage: 'Pesananmu akan muncul di sini.',
        );
      case 2:
        return _buildCartTab();
      case 3:
        return _buildOrderTab(
          title: 'Chat',
          emptyMessage: 'Chat pesananmu akan muncul di sini.',
          isChat: true,
        );
      case 4:
        return _buildProfileTab();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _tabPage(String title, Widget child) => Column(children: [
        SafeArea(
          bottom: false,
          child: Container(
            height: 58,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Center(
              child: Text(title,
                  style: const TextStyle(
                      color: AppColors.dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        Expanded(child: child),
      ]);

  Widget _buildOrderTab({
    required String title,
    required String emptyMessage,
    bool isChat = false,
  }) =>
      _tabPage(
        title,
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _allOrders,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat ${isChat ? 'chat' : 'riwayat'}: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: AppColors.teal));
            }
            final orders = snapshot.data ?? [];
            if (orders.isEmpty) {
              return _EmptyTab(
                icon: isChat ? Icons.chat_bubble_outline : Icons.history,
                title: isChat ? 'Belum ada chat' : 'Belum ada pesanan',
                message: emptyMessage,
              );
            }
            return RefreshIndicator(
              onRefresh: _refreshOrders,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _OrderListCard(
                  order: orders[index],
                  serviceName:
                      _serviceName(orders[index]['service_type']?.toString()),
                  isChat: isChat,
                  onTap: () => _openOrderChat(orders[index]),
                ),
              ),
            );
          },
        ),
      );

  Widget _buildCartTab() => _tabPage(
        'Keranjang',
        _EmptyTab(
          icon: Icons.shopping_bag_outlined,
          title: 'Keranjang masih kosong',
          message:
              'Simpan permintaan yang belum selesai dan lanjutkan kapan saja.',
        ),
      );

  Widget _buildProfileTab() {
    final user = supabase.auth.currentUser;
    final name = user?.userMetadata?['full_name']?.toString() ?? 'Pelanggan';
    return _tabPage(
      'Profil',
      ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.tosca, AppColors.background]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(children: [
              const CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.deepTeal,
                child: Icon(Icons.person, size: 44, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Text(name,
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark)),
              Text(user?.email ?? user?.phone ?? '',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(children: [
              _ProfileMenuTile(
                  icon: Icons.person_outline,
                  title: 'Informasi pribadi',
                  subtitle: 'Nama dan detail akun'),
              Divider(height: 1, color: AppColors.line),
              _ProfileMenuTile(
                  icon: Icons.help_outline,
                  title: 'Pusat bantuan',
                  subtitle: 'Bantuan untuk pesananmu'),
            ]),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: _signOut,
            child: const Text('Keluar dari akun',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await supabase.auth.signOut();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal keluar dari akun: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name =
        supabase.auth.currentUser?.userMetadata?['full_name']?.toString() ??
            'Pelanggan';
    return Scaffold(
      body: _selectedTab == 0
          ? RefreshIndicator(
              onRefresh: _refreshOrders,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.teal,
                          Color(0xFF05736D),
                          AppColors.deepTeal
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius:
                          BorderRadius.vertical(bottom: Radius.circular(28)),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.local_shipping_outlined,
                                color: Colors.white, size: 25),
                            const SizedBox(width: 8),
                            const Text('Harles Jujug',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800)),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Notifikasi',
                              onPressed: () =>
                                  ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Notifikasi akan tersedia segera.')),
                              ),
                              icon: const Icon(Icons.notifications_none,
                                  color: Colors.white),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          Text('Selamat datang,',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: .75),
                                  fontSize: 12)),
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          const Row(children: [
                            Icon(Icons.location_on_outlined,
                                size: 15, color: Colors.white),
                            SizedBox(width: 3),
                            Text('Layanan sekitar Cilacap',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 11)),
                          ]),
                          const SizedBox(height: 18),
                          Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: _scrollToServices,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 15),
                                child: Row(children: [
                                  Icon(Icons.location_on_outlined,
                                      color: AppColors.teal),
                                  SizedBox(width: 9),
                                  Expanded(
                                    child: Text('Mau ke mana atau kirim apa?',
                                        style: TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 12)),
                                  ),
                                  Icon(Icons.arrow_forward,
                                      color: AppColors.teal),
                                ]),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionHeading('Layanan untukmu'),
                        GridView.builder(
                          key: _servicesKey,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: services.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 8,
                            childAspectRatio: .82,
                          ),
                          itemBuilder: (context, index) {
                            final service = services[index];
                            return InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => OrderFormScreen(
                                      serviceType: service.$1,
                                      serviceName: service.$2,
                                    ),
                                  )),
                              child: Column(children: [
                                Container(
                                  width: 62,
                                  height: 62,
                                  decoration: BoxDecoration(
                                    color: service.$5,
                                    borderRadius: BorderRadius.circular(19),
                                  ),
                                  child: Icon(service.$4,
                                      color: AppColors.deepTeal, size: 29),
                                ),
                                const SizedBox(height: 7),
                                Text(service.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.dark)),
                                Text(service.$3,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 8, color: AppColors.muted)),
                              ]),
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        _SectionHeading(
                          'Pesanan aktif',
                          action: activeOrders.isEmpty ? null : 'Perbarui',
                          onTap: () => _loadOrders(),
                        ),
                        if (loading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(18),
                              child: CircularProgressIndicator(
                                  color: AppColors.teal),
                            ),
                          )
                        else if (activeOrders.isEmpty)
                          const _EmptyOrdersCard()
                        else
                          ...activeOrders.take(3).map((order) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _ActiveOrderCard(
                                  order: order,
                                  serviceName: _serviceName(
                                      order['service_type']?.toString()),
                                  onTap: () => _openOrderChat(order),
                                ),
                              )),
                        const SizedBox(height: 16),
                        const _SectionHeading('Promo pilihan'),
                        Container(
                          height: 140,
                          padding: const EdgeInsets.all(17),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF173F3A), AppColors.teal],
                            ),
                          ),
                          child: Row(children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('LAYANAN LOKAL, LEBIH DEKAT',
                                      style: TextStyle(
                                          color: AppColors.yellow,
                                          fontSize: 8,
                                          fontWeight: FontWeight.w800)),
                                  SizedBox(height: 7),
                                  Text('Semua kebutuhanmu,\nkami jujugkan',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          height: 1.1)),
                                  SizedBox(height: 7),
                                  Text(
                                      'Pesan layanan dengan mudah dari aplikasi.',
                                      style: TextStyle(
                                          color: Colors.white70, fontSize: 9)),
                                ],
                              ),
                            ),
                            const Icon(Icons.local_offer_outlined,
                                size: 62, color: Colors.white70),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : _buildTabPage(),
      bottomNavigationBar: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: _selectedTab,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.teal,
          unselectedItemColor: AppColors.muted,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          onTap: (index) => setState(() => _selectedTab = index),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined), label: 'Beranda'),
            BottomNavigationBarItem(
                icon: Icon(Icons.history), label: 'Riwayat'),
            BottomNavigationBarItem(
                icon: Icon(Icons.shopping_bag_outlined), label: 'Keranjang'),
            BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_outline), label: 'Profil'),
          ],
        ),
      ),
    );
  }

  void _scrollToServices() {
    final serviceContext = _servicesKey.currentContext;
    if (serviceContext == null) return;
    Scrollable.ensureVisible(
      serviceContext,
      duration: const Duration(milliseconds: 250),
      alignment: .1,
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title, {this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.dark))),
          if (action != null)
            TextButton(
              onPressed: onTap,
              child: Text(action!,
                  style: const TextStyle(color: AppColors.teal, fontSize: 11)),
            ),
        ]),
      );
}

class _EmptyOrdersCard extends StatelessWidget {
  const _EmptyOrdersCard();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(17),
        ),
        child: const Row(children: [
          CircleAvatar(
            backgroundColor: AppColors.tosca,
            child: Icon(Icons.receipt_long_outlined, color: AppColors.teal),
          ),
          SizedBox(width: 11),
          Expanded(
              child: Text('Belum ada pesanan aktif. Yuk, pilih layanan!',
                  style: TextStyle(color: AppColors.muted, fontSize: 11))),
        ]),
      );
}

class _EmptyTab extends StatelessWidget {
  const _EmptyTab({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(
              radius: 39,
              backgroundColor: AppColors.tosca,
              child: Icon(icon, color: AppColors.teal, size: 34),
            ),
            const SizedBox(height: 16),
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ]),
        ),
      );
}

class _OrderListCard extends StatelessWidget {
  const _OrderListCard({
    required this.order,
    required this.serviceName,
    required this.onTap,
    required this.isChat,
  });

  final Map<String, dynamic> order;
  final String serviceName;
  final VoidCallback onTap;
  final bool isChat;

  @override
  Widget build(BuildContext context) {
    final status = order['status']?.toString() ?? 'Pesanan';
    final pickup = order['pickup_address']?.toString() ?? 'Alamat penjemputan';
    final destination = order['destination_address']?.toString();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.receipt_long_outlined,
                    color: AppColors.teal, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(serviceName,
                      style: const TextStyle(
                          color: AppColors.dark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.tosca,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(status.replaceAll('_', ' '),
                      style: const TextStyle(
                          color: AppColors.deepTeal,
                          fontSize: 9,
                          fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 10),
              Text(
                destination == null || destination.isEmpty
                    ? pickup
                    : '$pickup → $destination',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Text(
                  isChat ? 'Buka percakapan' : 'Lihat percakapan pesanan',
                  style: const TextStyle(
                      color: AppColors.teal,
                      fontSize: 10,
                      fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right,
                    color: AppColors.teal, size: 18),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.tosca,
          child: Icon(icon, color: AppColors.teal),
        ),
        title: Text(title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 10)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
      );
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({
    required this.order,
    required this.serviceName,
    required this.onTap,
  });

  final Map<String, dynamic> order;
  final String serviceName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = order['status']?.toString() ?? 'Pesanan aktif';
    final pickup = order['pickup_address']?.toString() ?? 'Lokasi penjemputan';
    final destination = order['destination_address']?.toString();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(17),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0A173F3A),
                  blurRadius: 15,
                  offset: Offset(0, 4)),
            ],
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.tosca,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(status.replaceAll('_', ' '),
                    style: const TextStyle(
                        color: AppColors.deepTeal,
                        fontSize: 9,
                        fontWeight: FontWeight.w800)),
              ),
              const Spacer(),
              Text(serviceName,
                  style: const TextStyle(color: AppColors.muted, fontSize: 9)),
            ]),
            const Divider(height: 22, color: AppColors.line),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.trip_origin, color: AppColors.teal, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pickup,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.bold)),
                  if (destination != null && destination.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(destination,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ],
              )),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ]),
        ),
      ),
    );
  }
}
