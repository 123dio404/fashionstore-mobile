import 'package:flutter/material.dart';

import '../../core/models/fashion_models.dart';
import '../../core/state/app_scope.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../features/auth/data/models/auth_models.dart';
import '../engagement/engagement_hub_screen.dart';
import '../../shared/kit/buttons.dart';
import '../../shared/kit/cart_widgets.dart';
import '../../shared/kit/chips.dart';
import '../../shared/kit/nav.dart';
import '../../shared/kit/states.dart';

/// Perfil: identidad, métricas, accesos rápidos, modo demo y logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _showDemo = false;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      children: [
        AppTopBar(
          title: 'Mi Perfil',
          subtitle: 'FashionStore',
          right: _iconBtn(
            Icons.settings_outlined,
            () => s.openOverlay(OverlayScreen.settings),
          ),
        ),
        Expanded(
          child: _error
              ? ErrorState(onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  children: [
                    _identity(s),
                    const SizedBox(height: 20),
                    _stats(s),
                    const SizedBox(height: 20),
                    _menu(s),
                    const SizedBox(height: 20),
                    _demoPanel(s),
                    const SizedBox(height: 20),
                    _logout(s),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        elevation: 1.5,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 17, color: AppColors.dark),
          ),
        ),
      );

  Widget _identity(AppState s) {
    final user = s.currentUser;
    final name = (user?.fullName.isNotEmpty == true) ? user!.fullName : 'Ana López';
    final email = (user?.email.isNotEmpty == true) ? user!.email : 'cliente@fashionstore.com';
    final role = user?.role.value ?? 'Cliente';
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase())
        .take(2)
        .join();

    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: AppColors.dark,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            initials.isNotEmpty ? initials : 'FS',
            style: AppTextStyles.bodySize(
              24,
              color: Colors.white,
              weight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _loading
              ? const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 16, width: 150),
                    SizedBox(height: 8),
                    SkeletonBox(height: 12, width: 190),
                    SizedBox(height: 8),
                    SkeletonBox(height: 10, width: 110),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.displaySize(20)),
                    const SizedBox(height: 2),
                    Text(email,
                        style: AppTextStyles.bodySize(12,
                            color: AppColors.muted)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        ToneBadge(
                          label: role,
                          tone: role == 'Administrador'
                              ? BadgeTone.neutral
                              : (role == 'Cajero'
                                  ? BadgeTone.success
                                  : BadgeTone.accent),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            s.selectedTenantName,
                            style: AppTextStyles.bodySize(10, color: AppColors.accentDark, weight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _stats(AppState s) => Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            _stat('${s.favCount}', 'Favoritos'),
            _divider(),
            _stat('${s.cartCount}', 'Carrito'),
            _divider(),
            _stat('${s.reservCount}', 'Reservas'),
            _divider(),
            _stat('${s.purchases.length}', 'Compras'),
          ],
        ),
      );

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: AppTextStyles.bodySize(20, weight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                style: AppTextStyles.bodySize(11, color: AppColors.muted)),
          ],
        ),
      );

  Widget _divider() =>
      Container(width: 1, height: 32, color: AppColors.borderLight);

  Widget _menu(AppState s) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _menuItem(Icons.inventory_2_outlined, 'Mis compras',
                'Historial de pedidos', () => s.openOverlay(OverlayScreen.purchases)),
            _menuItem(Icons.card_giftcard, 'Tarjetas de regalo (CU-23)',
                'Gift Cards digitales y saldo', () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EngagementHubScreen(initialTab: 0)),
              );
            }),
            _menuItem(Icons.favorite_outline, 'Mis favoritos y alertas (CU-24)',
                'Lista de deseos y aviso de stock', () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EngagementHubScreen(initialTab: 1)),
              );
            }),
            _menuItem(Icons.stars_outlined, 'Puntos y cupones (CU-25)',
                'Club Bronce/Plata/Oro y descuentos', () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EngagementHubScreen(initialTab: 2)),
              );
            }),
            _menuItem(Icons.notifications_outlined, 'Notificaciones',
                'Avisos de compra y transacciones', () => s.openOverlay(OverlayScreen.notifications)),
            _menuItem(Icons.tune, 'Preferencias',
                'Marcas, colores y tallas', () => s.openOverlay(OverlayScreen.preferences)),
            _menuItem(Icons.settings_outlined, 'Configuración',
                'Tema, idioma y cuenta', () => s.openOverlay(OverlayScreen.settings)),
            _menuItem(Icons.sync, 'Cola de sincronización',
                'Ventas y reservas guardadas offline',
                () => s.openOverlay(OverlayScreen.syncQueue)),
            _menuItem(Icons.auto_awesome, 'Recomendaciones IA',
                'Sugerencias según tu estilo', () => s.openOverlay(OverlayScreen.aiRecs)),
            if (s.currentUser?.role == Role.administrador)
              _menuItem(Icons.insights_outlined, 'Reporte analítico IA',
                  'Consultas en texto o voz (CU-20)',
                  () => s.openOverlay(OverlayScreen.aiReport)),
            _menuItem(Icons.chat_bubble_outline, 'Asistente FashionStore',
                'Resuelve tus dudas', () => s.openOverlay(OverlayScreen.chatbot)),
            _menuItem(Icons.mic_none, 'Búsqueda por voz',
                'Busca hablando', () => s.openOverlay(OverlayScreen.voice)),
            _menuItem(Icons.help_outline, 'Ayuda y soporte', 'Preguntas frecuentes',
                () => s.openOverlay(OverlayScreen.support)),
            _menuItem(Icons.layers_outlined, 'Pantallas de estado',
                'Demo de errores', () => s.openOverlay(OverlayScreen.stateDemo),
                last: true),
          ],
        ),
      );

  Widget _menuItem(
    IconData icon,
    String label,
    String sub,
    VoidCallback onTap, {
    bool last = false,
  }) =>
      InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(
                    bottom: BorderSide(color: AppColors.borderLight),
                  ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 18, color: AppColors.dark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: AppTextStyles.bodySize(13,
                            weight: FontWeight.w600)),
                    Text(sub,
                        style: AppTextStyles.bodySize(11,
                            color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  size: 18, color: AppColors.mutedLight),
            ],
          ),
        ),
      );

  Widget _demoPanel(AppState s) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _showDemo = !_showDemo),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('⚙️ Modo Demo',
                          style: AppTextStyles.bodySize(13,
                              color: AppColors.muted,
                              weight: FontWeight.w700)),
                    ),
                    Icon(
                      _showDemo ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
            if (_showDemo)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PillChip(
                          label: s.isOffline ? 'Online' : 'Offline',
                          selected: s.isOffline,
                          onTap: () {
                            s.setOffline(!s.isOffline);
                            s.setToast(s.isOffline
                                ? 'Modo offline activado'
                                : 'Conexión restaurada');
                          },
                        ),
                        PillChip(
                          label: 'Error',
                          onTap: () => setState(() => _error = true),
                        ),
                        PillChip(label: '↻ Skeleton', onTap: _load),
                        PillChip(
                          label: 'Pantallas de estado',
                          onTap: () => s.openOverlay(OverlayScreen.stateDemo),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'CAMBIAR CUENTA ACTIVA',
                      style: AppTextStyles.bodySize(10,
                          color: AppColors.muted,
                          weight: FontWeight.w700,
                          letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PillChip(
                          label: '👤 Cliente',
                          selected: s.currentUser?.role == Role.cliente ||
                              s.currentUser == null,
                          onTap: () => _switchUser(
                            s,
                            id: 6,
                            email: 'cliente@fashionstore.com',
                            name: 'Ana López',
                            role: Role.cliente,
                          ),
                        ),
                        PillChip(
                          label: '💼 Cajero (POS)',
                          selected: s.currentUser?.role == Role.cajero,
                          onTap: () => _switchUser(
                            s,
                            id: 5,
                            email: 'cajero@fashionstore.com',
                            name: 'Cajero Sucursal Centro',
                            role: Role.cajero,
                          ),
                        ),
                        PillChip(
                          label: '🛡️ Administrador',
                          selected: s.currentUser?.role == Role.administrador,
                          onTap: () => _switchUser(
                            s,
                            id: 3,
                            email: 'admin@fashionstore.com',
                            name: 'Administrador FashionStore',
                            role: Role.administrador,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Código de descuento: FASHION10',
                      style: AppTextStyles.bodySize(10,
                          color: AppColors.mutedLight),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );

  void _switchUser(
    AppState s, {
    required int id,
    required String email,
    required String name,
    required Role role,
    int? tenantId,
    String? tenantName,
  }) {
    s.setCurrentUser(UserResponse(
      id: id,
      email: email,
      fullName: name,
      role: role,
      isActive: true,
      tenantId: tenantId ?? s.selectedTenantId,
      tenantName: tenantName ?? s.selectedTenantName,
    ));
    s.refreshStockFromRemote();
    s.syncRemoteSales();
    s.setToast('Sesión activa: $name ($email)');
  }

  Widget _logout(AppState s) => DButton(
        label: 'Cerrar sesión',
        icon: Icons.logout,
        tone: DButtonTone.outline,
        expanded: true,
        onPressed: () async {
          s.setToast('Sesión cerrada');
          await s.logout();
        },
      );
}
