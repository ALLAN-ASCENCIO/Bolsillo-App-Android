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
    Categoria(id: 'hogar', nombre: 'Hogar', icono: Icons.home_rounded, color: Color(0xFF8A6BC9), tipo: TipoMovimiento.gasto),
    Categoria(id: 'salud', nombre: 'Salud', icono: Icons.medical_services_rounded, color: Color(0xFFD9506E), tipo: TipoMovimiento.gasto),
    Categoria(id: 'educacion', nombre: 'Escuela', icono: Icons.school_rounded, color: Color(0xFF2E9C8F), tipo: TipoMovimiento.gasto),
    Categoria(id: 'ocio', nombre: 'Ocio', icono: Icons.sports_esports_rounded, color: Color(0xFFE2A23B), tipo: TipoMovimiento.gasto),
    Categoria(id: 'compras', nombre: 'Compras', icono: Icons.shopping_bag_rounded, color: Color(0xFFC0508F), tipo: TipoMovimiento.gasto),
    Categoria(id: 'servicios', nombre: 'Servicios', icono: Icons.bolt_rounded, color: Color(0xFF5F7DD6), tipo: TipoMovimiento.gasto),
    Categoria(id: 'otros_gasto', nombre: 'Otros gastos', icono: Icons.more_horiz_rounded, color: Color(0xFF7C8A86), tipo: TipoMovimiento.gasto),
  ];

  static const List<Categoria> ingresos = <Categoria>[
    Categoria(id: 'mesada', nombre: 'Mesada o beca', icono: Icons.savings_rounded, color: Color(0xFF1B8A5A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'trabajo', nombre: 'Trabajo', icono: Icons.work_rounded, color: Color(0xFF3B82C4), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'ventas', nombre: 'Ventas', icono: Icons.storefront_rounded, color: Color(0xFFE0703A), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'regalo', nombre: 'Regalo', icono: Icons.card_giftcard_rounded, color: Color(0xFFD9506E), tipo: TipoMovimiento.ingreso),
    Categoria(id: 'otros_ingreso', nombre: 'Otros ingresos', icono: Icons.more_horiz_rounded, color: Color(0xFF7C8A86), tipo: TipoMovimiento.ingreso),
  ];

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
