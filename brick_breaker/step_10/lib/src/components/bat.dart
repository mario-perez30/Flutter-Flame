// Copyright 2023 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

import '../brick_breaker.dart';

class Bat extends PositionComponent
    with DragCallbacks, HasGameReference<BrickBreaker> {
  Bat({
    required this.cornerRadius,
    required super.position,
    required super.size,
  }) : super(anchor: Anchor.center, children: [RectangleHitbox()]);

  final Radius cornerRadius;

  late Paint _shieldPaint;
  late Paint _shieldBorderPaint;
  late Paint _shieldInnerPaint;

  @override
  void onLoad() {
    super.onLoad();
    _shieldPaint = Paint()
      ..color = const Color(0xff1e6091)
      ..style = PaintingStyle.fill;
    
    _shieldBorderPaint = Paint()
      ..color = const Color(0xff0d3a5c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    
    _shieldInnerPaint = Paint()
      ..color = const Color(0xff2a7dd4)
      ..style = PaintingStyle.fill;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    
    // Dibujar el escudo
    final width = size.x;
    final height = size.y;
    
    // Crear el path del escudo
    final shieldPath = Path();
    
    // Punto inicial: esquina superior izquierda
    shieldPath.moveTo(0, 0);
    
    // Línea hasta la punta izquierda
    shieldPath.lineTo(width * 0.15, height * 0.3);
    
    // Línea hacia el centro superior
    shieldPath.lineTo(width * 0.5, 0);
    
    // Línea hacia la punta derecha
    shieldPath.lineTo(width * 0.85, height * 0.3);
    
    // Línea hacia la esquina superior derecha
    shieldPath.lineTo(width, 0);
    
    // Línea vertical derecha
    shieldPath.lineTo(width, height * 0.6);
    
    // Curva redondeada en la parte inferior derecha
    shieldPath.quadraticBezierTo(
      width,
      height,
      width * 0.5,
      height,
    );
    
    // Curva redondeada en la parte inferior izquierda
    shieldPath.quadraticBezierTo(
      0,
      height,
      0,
      height * 0.6,
    );
    
    // Cerrar el path
    shieldPath.close();
    
    // Dibujar el escudo principal
    canvas.drawPath(shieldPath, _shieldPaint);
    
    // Dibujar un gradiente de brillo interno
    final innerPath = Path();
    innerPath.moveTo(width * 0.15, height * 0.35);
    innerPath.lineTo(width * 0.85, height * 0.35);
    innerPath.quadraticBezierTo(width * 0.8, height * 0.5, width * 0.5, height * 0.9);
    innerPath.quadraticBezierTo(width * 0.2, height * 0.5, width * 0.15, height * 0.35);
    innerPath.close();
    
    canvas.drawPath(innerPath, _shieldInnerPaint);
    
    // Dibujar el borde del escudo
    canvas.drawPath(shieldPath, _shieldBorderPaint);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final leftBound = size.x / 2;
    final rightBound = game.width - size.x / 2;
    position.x = (position.x + event.localDelta.x).clamp(leftBound, rightBound);
  }

  void moveBy(double dx) {
    final leftBound = size.x / 2;
    final rightBound = game.width - size.x / 2;
    add(
      MoveToEffect(
        Vector2((position.x + dx).clamp(leftBound, rightBound), position.y),
        EffectController(duration: 0.1),
      ),
    );
  }
}
