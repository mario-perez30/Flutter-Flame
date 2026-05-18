// Copyright 2023 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

import '../brick_breaker.dart';
import 'bat.dart';
import 'brick.dart';
import 'play_area.dart';

class Ball extends CircleComponent
    with CollisionCallbacks, HasGameReference<BrickBreaker> {
  Ball({
    required this.velocity,
    required super.position,
    required double radius,
    required this.difficultyModifier,
  }) : super(
         radius: radius,
         anchor: Anchor.center,
         children: [CircleHitbox()],
       );

  final Vector2 velocity;
  final double difficultyModifier;
  bool isAttachedToMagnet = false;
  
  late Paint _ballPaint;
  late Paint _linePaint;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Paint para el fondo de la pelota (amarillo/verde fluorescente)
    _ballPaint = Paint()
      ..color = const Color(0xffffd700)
      ..style = PaintingStyle.fill;
    
    // Paint para las líneas blancas
    _linePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.15;
  }

  void attachToMagnet() {
    isAttachedToMagnet = true;
    velocity.setValues(0, 0);
  }

  void releaseBall(Vector2 direction) {
    isAttachedToMagnet = false;
    velocity.setFrom(direction.normalized()..scale(game.height / 4));
  }

  @override
  void render(Canvas canvas) {
    // Dibuja el círculo principal (amarillo)
    canvas.drawCircle(Offset.zero, radius, _ballPaint);
    
    // Dibuja el borde oscuro
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..color = const Color(0xffccaa00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.05,
    );
    
    // Dibuja las líneas características de la pelota de tenis
    // Línea horizontal
    canvas.drawLine(
      Offset(-radius * 0.8, 0),
      Offset(radius * 0.8, 0),
      _linePaint,
    );
    
    // Línea curva superior izquierda
    Path pathUL = Path();
    pathUL.moveTo(-radius * 0.7, -radius * 0.3);
    pathUL.quadraticBezierTo(-radius * 0.5, -radius * 0.8, radius * 0.2, -radius * 0.7);
    canvas.drawPath(pathUL, _linePaint);
    
    // Línea curva inferior izquierda
    Path pathDL = Path();
    pathDL.moveTo(-radius * 0.7, radius * 0.3);
    pathDL.quadraticBezierTo(-radius * 0.5, radius * 0.8, radius * 0.2, radius * 0.7);
    canvas.drawPath(pathDL, _linePaint);
    
    // Efecto visual cuando está pegada al imán
    if (isAttachedToMagnet) {
      canvas.drawCircle(
        Offset.zero,
        radius * 1.3,
        Paint()
          ..color = const Color(0xffff00ff).withOpacity(0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.1,
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (isAttachedToMagnet) {
      // Si está pegada al imán, sigue a la barra
      final bats = game.world.children.query<Bat>();
      if (bats.isNotEmpty) {
        final bat = bats.first;
        position = Vector2(bat.position.x, bat.position.y - bat.size.y / 2 - radius - 5);
      }
    } else {
      position += velocity * dt;
      
      // Asegurar que no se salga de los límites horizontales
      if (position.x - radius < 0) {
        position.x = radius;
        velocity.x = -velocity.x;
      } else if (position.x + radius > game.width) {
        position.x = game.width - radius;
        velocity.x = -velocity.x;
      }
      
      // Asegurar que no se salga del límite superior
      if (position.y - radius < 0) {
        position.y = radius;
        velocity.y = -velocity.y;
      }
    }
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    
    // Si está pegada al imán, ignora colisiones normales
    if (isAttachedToMagnet) {
      return;
    }
    
    if (other is PlayArea) {
      if (intersectionPoints.first.y <= 0) {
        velocity.y = -velocity.y;
        position.y = radius; // Reposiciona para que no atraviese
      } else if (intersectionPoints.first.x <= 0) {
        velocity.x = -velocity.x;
        position.x = radius; // Reposiciona para que no atraviese
      } else if (intersectionPoints.first.x >= game.width) {
        velocity.x = -velocity.x;
        position.x = game.width - radius; // Reposiciona para que no atraviese
      } else if (intersectionPoints.first.y >= game.height) {
        add(
          RemoveEffect(
            delay: 0.35,
            onComplete: () {
              game.playState = PlayState.gameOver;
            },
          ),
        );
      }
    } else if (other is Bat) {
      velocity.y = -velocity.y;
      velocity.x =
          velocity.x +
          (position.x - other.position.x) / other.size.x * game.width * 0.3;
      // Aumenta la velocidad gradualmente con cada rebote en la barra
      velocity.setFrom(velocity * difficultyModifier);
    } else if (other is Brick) {
      if (position.y < other.position.y - other.size.y / 2) {
        velocity.y = -velocity.y;
      } else if (position.y > other.position.y + other.size.y / 2) {
        velocity.y = -velocity.y;
      } else if (position.x < other.position.x) {
        velocity.x = -velocity.x;
      } else if (position.x > other.position.x) {
        velocity.x = -velocity.x;
      }
      velocity.setFrom(velocity * difficultyModifier);
    }
  }
}
