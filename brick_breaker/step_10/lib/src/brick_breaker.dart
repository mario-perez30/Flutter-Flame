// Copyright 2023 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'components/components.dart';
import 'config.dart';

enum PlayState { welcome, playing, gameOver, won }

class BrickBreaker extends FlameGame
    with HasCollisionDetection, KeyboardEvents, TapCallbacks {
  BrickBreaker()
    : super(
        camera: CameraComponent.withFixedResolution(
          width: gameWidth,
          height: gameHeight,
        ),
      );

  final ValueNotifier<int> score = ValueNotifier(0);
  final rand = math.Random();
  final Set<LogicalKeyboardKey> _keysPressed = {};
  
  double get width => size.x;
  double get height => size.y;

  late PlayState _playState;
  PlayState get playState => _playState;
  set playState(PlayState playState) {
    _playState = playState;
    switch (playState) {
      case PlayState.welcome:
      case PlayState.gameOver:
      case PlayState.won:
        overlays.add(playState.name);
      case PlayState.playing:
        overlays.remove(PlayState.welcome.name);
        overlays.remove(PlayState.gameOver.name);
        overlays.remove(PlayState.won.name);
    }
  }

  @override
  FutureOr<void> onLoad() async {
    super.onLoad();

    camera.viewfinder.anchor = Anchor.topLeft;

    world.add(PlayArea());

    playState = PlayState.welcome;
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Movimiento fluido de la barra basado en teclas presionadas
    if (playState == PlayState.playing) {
      final bats = world.children.query<Bat>();
      if (bats.isNotEmpty) {
        final bat = bats.first;
        final moveDistance = batStep * 40 * dt; // Velocidad reducida
        
        if (_keysPressed.contains(LogicalKeyboardKey.arrowLeft)) {
          final leftBound = bat.size.x / 2;
          bat.position.x = (bat.position.x - moveDistance).clamp(leftBound, width - bat.size.x / 2);
        }
        if (_keysPressed.contains(LogicalKeyboardKey.arrowRight)) {
          final rightBound = width - bat.size.x / 2;
          bat.position.x = (bat.position.x + moveDistance).clamp(bat.size.x / 2, rightBound);
        }
      }
    }
  }

  void startGame() {
    if (playState == PlayState.playing) return;

    world.removeAll(world.children.query<Ball>());
    world.removeAll(world.children.query<Bat>());
    world.removeAll(world.children.query<Brick>());
    world.removeAll(world.children.query<PowerUp>());

    playState = PlayState.playing;
    score.value = 0;

    world.add(
      Ball(
        difficultyModifier: difficultyModifier,
        radius: ballRadius,
        position: size / 2,
        velocity: Vector2(
          (rand.nextDouble() - 0.5) * width,
          height * 0.2,
        ).normalized()..scale(height / 4),
      ),
    );

    world.add(
      Bat(
        size: Vector2(batWidth, batHeight),
        cornerRadius: const Radius.circular(ballRadius / 2),
        position: Vector2(width / 2, height * 0.95),
      ),
    );

    world.addAll([
      for (var i = 0; i < brickColors.length; i++)
        for (var j = 1; j <= 5; j++)
          Brick(
            position: Vector2(
              (i + 0.5) * brickWidth + (i + 1) * brickGutter,
              (j + 2.0) * brickHeight + j * brickGutter,
            ),
            color: brickColors[i],
          ),
    ]);
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    
    final balls = world.children.query<Ball>();
    if (balls.isNotEmpty && balls.first.isAttachedToMagnet) {
      // Si la pelota está pegada al imán, calcular la dirección del tap
      final ball = balls.first;
      final tapPosition = event.localPosition;
      final direction = tapPosition - ball.position;
      
      if (direction.length > 0) {
        ball.releaseBall(direction);
      }
    } else {
      // Si no, iniciar juego normalmente
      startGame();
    }
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    super.onKeyEvent(event, keysPressed);
    
    // Rastrear qué teclas están presionadas
    _keysPressed.clear();
    _keysPressed.addAll(keysPressed);
    
    // Acciones que se ejecutan una sola vez
    if (event is KeyDownEvent) {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.space:
        case LogicalKeyboardKey.enter:
          startGame();
        default:
          break;
      }
    }
    
    return KeyEventResult.handled;
  }

  @override
  Color backgroundColor() => const Color(0xfff2e8cf);
}
