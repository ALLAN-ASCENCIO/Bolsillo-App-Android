// Categorías disponibles para clasificar ingresos y gastos.
import 'package:flutter/material.dart';

import 'movimiento.dart';

class Categoria {
  const Categoria({
    required this.id,
    required this.nombre,
    required this.icono,
    required this.color,
    required this.tipo,
  });

  final String id;
  final String nombre;
  final IconData icono;
  final Color color;
  final TipoMovimiento tipo;
}

class Categorias {
  static const List<Categoria> gastos = <Categoria>[
    Categoria(id: 'comida', nombre: 'Comida', icono: Icons.restaurant_rounded, color: Color(0xFFE0703A), tipo: TipoMovimiento.gasto),
    Categoria(id: 'transporte', nombre: 'Transporte', icono: Icons.directions_bus_rounded, color: Color(0xFF3B82C4), tipo: TipoMovimiento.gasto),
    Categoria(id: 'hogar', nombre: 'Despensa', icono: Icons.home_rounded, color: Color(0xFF8A6BC9), tipo: TipoMovimiento.gasto),
    Categoria(id: 'salud', nombre: 'Salud', icono: Icons.medical_services_rounded, color: Color(0xFFD9506E), tipo: TipoMovimiento.gasto),
    Categoria(id: 'educacion', nombre: 'Escuela', icono: Icons.school_rounded, color: Color(0xFF2E9C8F), tipo: TipoMovimiento.gasto),
    Categoria(id: 'ocio', nombre: 'Juegos y Apps', icono: Icons.sports_esports_rounded, color: Color(0xFFE2A23B), tipo: TipoMovimiento.gasto),
    Categoria(id: 'compras', nombre: 'Compras en linea', icono: Icons.shopping_bag_rounded, color: Color(0xFFC0508F), tipo: TipoMovimiento.gasto),
    Categoria(id: 'servicios', nombre: 'Servicios', icono: Icons.bolt_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),
    class Categoria {
  final String id;
  final String nombre;
  final IconData icono;
  final Color color;
  final TipoMovimiento tipo;
  final List<Categoria> subcategorias;

  const Categoria({
    required this.id,
    required this.nombre,
    required this.icono,
    required this.color,
    required this.tipo,
    this.subcategorias = const [],
  });

  bool get tieneSubmenu => subcategorias.isNotEmpty;
}

    Categoria(
  id: 'servicios',
  nombre: 'Servicios',
  icono: Icons.bolt_rounded,
  color: Color(0xFF5F7DD6),
  tipo: TipoMovimiento.gasto,
  subcategorias: [
    Categoria(id: 'servicios_luz', nombre: 'Luz', icono: Icons.lightbulb_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),
    Categoria(id: 'servicios_agua', nombre: 'Agua', icono: Icons.water_drop_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),
    Categoria(id: 'servicios_gas', nombre: 'Gas', icono: Icons.local_fire_department_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),
    Categoria(id: 'servicios_internet', nombre: 'Internet', icono: Icons.wifi_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),
    Categoria(id: 'servicios_telefono', nombre: 'Teléfono', icono: Icons.phone_android_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),
    Categoria(id: 'servicios_renta', nombre: 'Renta', icono: Icons.phone_android_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),

  ],
),
    Categoria(id: 'otros_gasto', nombre: 'Otros gastos', icono: Icons.more_horiz_rounded, color: Color(0xFF7C8A86), tipo: TipoMovimiento.gasto),
  ];

  static const List<Categoria> ingresos = <Categoria>[
    Categoria(id: 'mesada', nombre: 'Mesada', icono: Icons.savings_rounded, color: Color(0xFF1B8A5A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'becas', nombre: 'Beca', icono: Icons.savings_rounded, color: Color(0xFF1B8A5A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'transferencia', nombre: 'Transferencia o deposito', icono: Icons.savings_rounded, color: Color(0xFF1B8A5A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'banco', nombre: 'Banco', icono: Icons.savings_rounded, color: Color(0xFF1B8A5A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'deposito', nombre: 'Deposito Bancario', icono: Icons.savings_rounded, color: Color(0xFF1B8A5A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'sueldo', nombre: 'Sueldo', icono: Icons.work_rounded, color: Color(0xFF3B82C4), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'ventas', nombre: 'Ventas', icono: Icons.storefront_rounded, color: Color(0xFFE0703A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'efectivo', nombre: 'Efectivo', icono: Icons.card_giftcard_rounded, color: Color(0xFFD9506E), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'otros_ingreso', nombre: 'Otros ingresos', icono: Icons.more_horiz_rounded, color: Color(0xFF7C8A86), tipo: TipoMovimiento.ingreso),
  ];
Future<Categoria?> seleccionarCategoria(
    BuildContext context, Categoria categoria) async {
  // Sin submenú: se elige directo
  if (!categoria.tieneSubmenu) return categoria;

  return showModalBottomSheet<Categoria>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(categoria.nombre,
                style: Theme.of(ctx).textTheme.titleMedium),
          ),
          for (final sub in categoria.subcategorias)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: sub.color.withOpacity(0.15),
                child: Icon(sub.icono, color: sub.color),
              ),
              title: Text(sub.nombre),
              onTap: () => Navigator.pop(ctx, sub),
            ),
          // Opción para usar solo "Servicios" sin subcategoría
          ListTile(
            leading: const Icon(Icons.more_horiz_rounded),
            title: Text('Solo ${categoria.nombre}'),
            onTap: () => Navigator.pop(ctx, categoria),
          ),
        ],
      ),
    ),
  );
}

  onTap: () async {
  final elegida = await seleccionarCategoria(context, categoria);
  if (elegida != null) {
    setState(() => categoriaSeleccionada = elegida);
  }
},
  
  static final List<Categoria> todas = <Categoria>[...gastos, ...ingresos];

  /// Categorías que corresponden a un tipo de movimiento.
  static List<Categoria> de(TipoMovimiento tipo) {
    return tipo == TipoMovimiento.gasto ? gastos : ingresos;
  }

  /// Busca una categoría por id. Si no existe, devuelve "Otros gastos".
  static Categoria buscar(String id) {
    return todas.firstWhere(
      (Categoria c) => c.id == id,
      orElse: () => gastos.last,
    );
  }
}
