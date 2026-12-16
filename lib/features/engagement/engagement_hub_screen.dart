import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';

/// Hub visual móvil para CU-23 (Gift Cards), CU-24 (Wishlist + Alertas) y CU-25 (Puntos + Cupones).
class EngagementHubScreen extends StatefulWidget {
  final int initialTab;
  const EngagementHubScreen({super.key, this.initialTab = 0});

  @override
  State<EngagementHubScreen> createState() => _EngagementHubScreenState();
}

class _EngagementHubScreenState extends State<EngagementHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final ApiClient _api = ApiClient();

  bool _loading = true;
  List<Map<String, dynamic>> _giftCards = [];
  List<Map<String, dynamic>> _wishlist = [];
  List<Map<String, dynamic>> _coupons = [];
  Map<String, dynamic>? _loyalty;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<dynamic> _safeGet(String path) async {
    try {
      final res = await _api.dio.get(path);
      return res.data;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait<dynamic>([
        _safeGet('/gift-cards'),
        _safeGet('/wishlist'),
        _safeGet('/coupons'),
        _safeGet('/loyalty/me'),
      ]);
      if (!mounted) return;
      setState(() {
        if (results[0] is List) {
          _giftCards = List<Map<String, dynamic>>.from(results[0] as List);
        }
        if (results[1] is List) {
          _wishlist = List<Map<String, dynamic>>.from(results[1] as List);
        }
        if (results[2] is List) {
          _coupons = List<Map<String, dynamic>>.from(results[2] as List);
        }
        if (results[3] is Map) {
          _loyalty = Map<String, dynamic>.from(results[3] as Map);
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createQuickGiftCard() async {
    final amountCtrl = TextEditingController(text: '200');
    final nameCtrl = TextEditingController();
    final msgCtrl = TextEditingController(text: '¡Disfruta tu regalo!');
    String theme = 'dorado';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Emitir Gift Card Digital'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Monto (Bs.)'),
                ),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Destinatario'),
                ),
                TextField(
                  controller: msgCtrl,
                  decoration: const InputDecoration(labelText: 'Mensaje'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: theme,
                  decoration: const InputDecoration(labelText: 'Diseño'),
                  items: const [
                    DropdownMenuItem(value: 'elegante', child: Text('Obsidiana Elegante')),
                    DropdownMenuItem(value: 'dorado', child: Text('Oro Premium')),
                    DropdownMenuItem(value: 'urbano', child: Text('Índigo Urbano')),
                    DropdownMenuItem(value: 'regalo', child: Text('Esmeralda Regalo')),
                  ],
                  onChanged: (v) => setDlg(() => theme = v ?? 'dorado'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Generar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await _api.dio.post('/gift-cards', data: {
        'initial_balance': double.tryParse(amountCtrl.text) ?? 200,
        'recipient_name': nameCtrl.text.trim().isEmpty ? null : nameCtrl.text.trim(),
        'message': msgCtrl.text.trim(),
        'design_theme': theme,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🎁 ¡Tarjeta de regalo generada con éxito!')),
        );
      }
      _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al crear tarjeta: $e')),
        );
      }
    }
  }

  Future<void> _toggleRestockAlert(Map<String, dynamic> item) async {
    final pid = item['product_id'];
    final nextVal = !(item['notify_on_restock'] == true) || item['notified_at'] != null;
    try {
      await _api.dio.patch('/wishlist/$pid/alert', data: {'notify_on_restock': nextVal});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nextVal
                  ? '🔔 Alerta activada. Te avisaremos al reponer stock.'
                  : 'Alerta de reposición desactivada.',
            ),
          ),
        );
      }
      _loadAll();
    } catch (_) {}
  }

  Future<void> _removeWishlist(int productId) async {
    try {
      await _api.dio.delete('/wishlist/$productId');
      _loadAll();
    } catch (_) {}
  }

  List<Color> _cardGradient(String theme) {
    switch (theme) {
      case 'dorado':
        return [const Color(0xFF78350F), const Color(0xFFD97706), const Color(0xFFF59E0B)];
      case 'urbano':
        return [const Color(0xFF312E81), const Color(0xFF4F46E5), const Color(0xFF7C3AED)];
      case 'regalo':
        return [const Color(0xFF064E3B), const Color(0xFF059669), const Color(0xFF10B981)];
      default:
        return [const Color(0xFF0F172A), const Color(0xFF334155)];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Club, Gift Cards y Favoritos'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.dark,
        elevation: 0.5,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAll),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.dark,
          indicatorColor: AppColors.accentDark,
          tabs: const [
            Tab(icon: Icon(Icons.card_giftcard, size: 18), text: 'Gift Cards'),
            Tab(icon: Icon(Icons.favorite_outline, size: 18), text: 'Favoritos'),
            Tab(icon: Icon(Icons.stars_outlined, size: 18), text: 'Puntos'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabs,
              children: [
                _buildGiftCardsTab(),
                _buildWishlistTab(),
                _buildLoyaltyTab(),
              ],
            ),
    );
  }

  Widget _buildGiftCardsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ElevatedButton.icon(
            onPressed: _createQuickGiftCard,
            icon: const Icon(Icons.add_card),
            label: const Text('Comprar / Emitir Tarjeta de Regalo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          if (_giftCards.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Aún no tienes tarjetas de regalo digitales.'),
              ),
            )
          else
            ..._giftCards.map((c) {
              final cur = double.tryParse('${c['current_balance']}') ?? 0;
              final init = double.tryParse('${c['initial_balance']}') ?? 1;
              final pct = init > 0 ? (cur / init).clamp(0.0, 1.0) : 0.0;
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _cardGradient('${c['design_theme'] ?? 'elegante'}'),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'FASHIONSTORE · GIFT CARD',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${c['status'] ?? 'ACTIVA'}',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Bs. ${cur.toStringAsFixed(2)}',
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'de Bs. ${init.toStringAsFixed(2)} iniciales',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${c['code']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: '${c['code']}'));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Código ${c['code']} copiado')),
                              );
                            },
                            child: const Text(
                              'COPIAR',
                              style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildWishlistTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: _wishlist.isEmpty
          ? const Center(child: Text('Tu lista de deseos está vacía ❤️'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _wishlist.length,
              itemBuilder: (_, idx) {
                final item = _wishlist[idx];
                final inStock = item['in_stock'] == true;
                final alertOn = item['notify_on_restock'] == true;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item['product_name'] ?? ''}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Bs. ${item['price'] ?? 0} · ${inStock ? 'En stock (${item['available_stock']})' : 'Agotado'}',
                                    style: TextStyle(
                                      color: inStock ? Colors.green.shade700 : Colors.red.shade700,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _removeWishlist(item['product_id'] as int),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _toggleRestockAlert(item),
                            icon: Icon(alertOn ? Icons.notifications_active : Icons.notifications_none),
                            label: Text(
                              alertOn ? 'Alerta de reposición activa' : 'Avísame cuando haya stock',
                            ),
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

  Widget _buildLoyaltyTab() {
    final acc = _loyalty;
    final tier = '${acc?['tier'] ?? 'Bronce'}';
    final pts = acc?['points_balance'] ?? 0;
    final bsVal = double.tryParse('${acc?['bs_value'] ?? 0}') ?? 0;
    final pct = ((acc?['progress_percent'] ?? 0) as num).toDouble() / 100.0;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: tier == 'Oro'
                    ? [const Color(0xFF713F12), const Color(0xFFCA8A04), const Color(0xFFFACC15)]
                    : tier == 'Plata'
                        ? [const Color(0xFF1E293B), const Color(0xFF475569), const Color(0xFF94A3B8)]
                        : [const Color(0xFF431407), const Color(0xFF9A3412), const Color(0xFFC2410C)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CLUB FASHIONSTORE · NIVEL ${tier.toUpperCase()}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  '$pts pts',
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Equivalente a Bs. ${bsVal.toStringAsFixed(2)} de descuento',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: pct.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Cupones Disponibles', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (_coupons.isEmpty)
            const Text('No hay cupones activos en tu tienda ahora mismo.')
          else
            ..._coupons.map((cp) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.dark,
                      foregroundColor: Colors.amber,
                      child: Icon(Icons.local_offer, size: 18),
                    ),
                    title: Text('${cp['code']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                      '${cp['discount_type'] == 'percentage' ? '${cp['discount_value']}% OFF' : 'Bs. ${cp['discount_value']} OFF'} · ${cp['description'] ?? 'Válido en carrito'}',
                    ),
                    trailing: TextButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: '${cp['code']}'));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Cupón ${cp['code']} copiado')),
                        );
                      },
                      child: const Text('Copiar'),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
