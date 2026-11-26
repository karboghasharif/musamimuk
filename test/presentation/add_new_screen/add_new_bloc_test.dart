import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/presentation/add_new_screen/bloc/add_new_bloc.dart';
import 'package:musamimuk/presentation/add_new_screen/models/add_new_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AddNewBloc buildBloc() => AddNewBloc(
        const AddNewState(screen3AddNewModelObj: AddNewModel()),
      );

  // 1x1 transparent PNG
  final tinyPng = Uint8List.fromList([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  group('AddNewBloc', () {
    blocTest<AddNewBloc, AddNewState>(
      'ShowContainerEvent updates bottom container flag',
      build: buildBloc,
      act: (bloc) => bloc.add(ShowContainerEvent(ishow: '4')),
      expect: () => [
        isA<AddNewState>().having((s) => s.showbottomContainer, 'flag', '4'),
      ],
    );

    blocTest<AddNewBloc, AddNewState>(
      'SetBgColorToolModeEvent switches mode',
      build: buildBloc,
      act: (bloc) => bloc.add(SetBgColorToolModeEvent(mode: 'swatch')),
      expect: () => [
        isA<AddNewState>().having((s) => s.bgColorToolMode, 'mode', 'swatch'),
      ],
    );

    blocTest<AddNewBloc, AddNewState>(
      'SetBgColorEvent stores selected color then renders bytes',
      build: buildBloc,
      act: (bloc) => bloc.add(SetBgColorEvent(color: Colors.teal)),
      wait: const Duration(milliseconds: 200),
      expect: () => [
        isA<AddNewState>().having(
          (s) => s.selectedBgColor,
          'color',
          Colors.teal,
        ),
        isA<AddNewState>()
            .having((s) => s.selectedBgColor, 'color', Colors.teal)
            .having((s) => s.transparentBytes, 'bytes', isNotNull),
      ],
    );

    blocTest<AddNewBloc, AddNewState>(
      'ToggleCanvasLockEvent flips lock',
      build: buildBloc,
      seed: () => const AddNewState(canvasLocked: true),
      act: (bloc) => bloc.add(ToggleCanvasLockEvent()),
      expect: () => [
        isA<AddNewState>().having((s) => s.canvasLocked, 'locked', false),
      ],
    );

    blocTest<AddNewBloc, AddNewState>(
      'Screen3AddNewInitialEvent seeds transparent canvas bytes',
      build: buildBloc,
      act: (bloc) => bloc.add(
        Screen3AddNewInitialEvent(
          width: 200,
          height: 300,
          unit: 'px',
          backgroundImageBytes: tinyPng,
        ),
      ),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<AddNewState>()
            .having((s) => s.selectedwidth, 'w', 200)
            .having((s) => s.selectedheight, 'h', 300)
            .having((s) => s.transparentBytes, 'bytes', isNotNull)
            .having((s) => s.editorKey, 'editorKey', isNotNull),
      ],
    );

    blocTest<AddNewBloc, AddNewState>(
      'EditorSelectionChangedEvent sets text toolbar mode',
      build: buildBloc,
      act: (bloc) => bloc.add(
        EditorSelectionChangedEvent(
          selectedElementId: 'layer-1',
          selectedElementType: 'text',
        ),
      ),
      expect: () => [
        isA<AddNewState>()
            .having((s) => s.selectedElementId, 'id', 'layer-1')
            .having((s) => s.activeToolbarMode, 'mode', 'text'),
      ],
    );
  });
}
