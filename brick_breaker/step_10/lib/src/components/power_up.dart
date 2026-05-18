// Copyright 2023 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../brick_breaker.dart';
import '../config.dart';
import 'ball.dart';
import 'bat.dart';

enum PowerUpType { expandBat, slowBall, multiplier, magnet }

class PowerUp extends RectangleComponent
    with CollisionCallbacks, HasGameReference<BrickBreaker> {
  PowerUp({
    required super.position,
    required this.powerUpType,
  }) : super(
    size: Vector2(gameWidth * 0.08, gameHeight * 0.04),
    anchor: Anchor.center,
    children: [RectangleHitbox()],
  );

  final PowerUpType powerUpType;
  final double velocity = gameHeight * 0.3; // Cae a esta velocidad

  late Paint _paint;

  @override
  FutureOr<void> onLoad() async {
    super.onLoad();
    
    // Asigna colores según el tipo de power-up
    _paint = Paint()
      ..color = _getColorForType(powerUpType)
      ..style = PaintingStyle.fill;
  }

  Color _getColorForType(PowerUpType type) {
    switch (type) {
      case PowerUpType.expandBat:
        return const Color(0xfff94144); // Rojo
      case PowerUpType.slowBall:
        return const Color(0xff90be6d); // Verde
      case PowerUpType.multiplier:
        return const Color(0xfff9844a); // Naranja
      case PowerUpType.magnet:
        return const Color(0xff9d4edd); // Púrpura
    }
  }

  String _getSymbolForType(PowerUpType type) {
    switch (type) {
      case PowerUpType.expandBat:
        return '+';
      case PowerUpType.slowBall:
        return '○';
      case PowerUpType.multiplier:
        return '×';
      case PowerUpType.magnet:
        return '⚡';
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    
    // Dibuja el cuadrado del power-up
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size.toSize(),
        const Radius.circular(4),
      ),
      _paint,
    );

    // Dibuja el símbolo
    final textPainter = TextPainter(
      text: TextSpan(
        text: _getSymbolForType(powerUpType),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.x - textPainter.width) / 2,
        (size.y - textPainter.height) / 2,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    // El power-up cae
    position.y += velocity * dt;

    // Si se sale de la pantalla, se elimina
    if (position.y > game.height) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    
    if (other is Bat) {
      _applyEffect();
      removeFromParent();
    }
  }

  void _applyEffect() {
    switch (powerUpType) {
      case PowerUpType.expandBat:
        _expandBat();
      case PowerUpType.slowBall:
        _slowBall();
      case PowerUpType.multiplier:
        _increaseScore();
      case PowerUpType.magnet:
        _activateMagnet();
    }
  }

  void _expandBat() {
    final bats = game.world.children.query<Bat>();
    if (bats.isNotEmpty) {
      final bat = bats.first;
      final originalWidth = bat.size.x;
      final newWidth = originalWidth * 1.3;
      
      // Aumenta el ancho de la barra en un 30%
      bat.size = Vector2(newWidth, bat.size.y);
      
      // Ajusta la posición si la barra se sale de los márgenes
      final leftBound = bat.size.x / 2;
      final rightBound = game.width - bat.size.x / 2;
      bat.position.x = bat.position.x.clamp(leftBound, rightBound);
      
      // Actualiza el hitbox
      bat.removeAll(bat.children.query<RectangleHitbox>());
      bat.add(RectangleHitbox());
      
      // El efecto dura 8 segundos y luego vuelve al tamaño original
      Future.delayed(Duration(seconds: 8), () {
        if (bat.parent != null) {
          bat.size = Vector2(originalWidth, bat.size.y);
          
          // Reajusta la posición al tamaño original
          final newLeftBound = bat.size.x / 2;
          final newRightBound = game.width - bat.size.x / 2;
          bat.position.x = bat.position.x.clamp(newLeftBound, newRightBound);
          
          // Actualiza el hitbox
          bat.removeAll(bat.children.query<RectangleHitbox>());
          bat.add(RectangleHitbox());
        }
      });
    }
  }

  void _slowBall() {
    final balls = game.world.children.query<Ball>();
    if (balls.isNotEmpty) {
      final ball = balls.first;
      final originalVelocity = Vector2.copy(ball.velocity);
      
      // Reduce la velocidad en un 40% (multiplica por 0.6)
      ball.velocity.scale(0.6);
      
      // El efecto dura 6 segundos y luego restaura la velocidad original
      Future.delayed(Duration(seconds: 6), () {
        if (ball.parent != null) {
          ball.velocity.setFrom(originalVelocity);
        }
      });
    }
  }

  void _increaseScore() {
    game.score.value += 50;
  }

  void _activateMagnet() {
    final balls = game.world.children.query<Ball>();
    if (balls.isNotEmpty) {
      final ball = balls.first;
      ball.attachToMagnet();
      
      // El imán dura 15 segundos, después se desactiva si aún está pegada
      Future.delayed(Duration(seconds: 15), () {
        if (ball.isAttachedToMagnet && ball.parent != null) {
          // Si no fue lanzada, se suelta automáticamente hacia arriba
          ball.releaseBall(Vector2(0, -1));
        }
      });
    }
  }
}
