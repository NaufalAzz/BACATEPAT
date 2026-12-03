import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/app_session.dart';
import 'package:mobile/app/navigation_plan.dart';
import 'package:mobile/features/teacher/teacher_demo_store.dart';

@JS('window.docNavigate')
external set navigate(JSFunction value);
@JS('window.docInspect')
external set inspect(JSFunction value);
@JS('window.docScroll')
external set scroll(JSFunction value);
@JS('window.docInventory')
external set inventory(JSAny value);

final _scrolls = <ScrollableState>[];
final _errors = <String>[];

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    _errors.add(details.exceptionAsString());
    FlutterError.presentError(details);
  };
  inventory = [
    {
      'id': 'W0',
      'title': 'Pembuka',
      'path': '/welcome',
      'role': 'public',
      'group': 'Akun',
    },
    for (final page in [...NavigationPlan.teacher, ...NavigationPlan.student])
      {
        'id': page.id,
        'title': page.title,
        'path': page.path,
        'role': page.role == AppRole.teacher ? 'guru' : 'siswa',
        'group': page.group,
      },
  ].jsify()!;
  navigate = ((JSString role, JSString path, JSNumber? argument) {
    _errors.clear();
    final store = TeacherDemoStore.instance;
    if (role.toDart == 'guru') {
      AppSession.startTeacher(
        user: AppSession.userId ?? store.demoTeacherId!,
        teacher: AppSession.teacherId ?? store.demoTeacherId!,
      );
    } else if (role.toDart.startsWith('siswa')) {
      final studentId = int.tryParse(role.toDart.split(':').last) ?? 1;
      final student = store.students.firstWhere(
        (student) => student.id == studentId,
      );
      AppSession.startStudent(user: student.userId, student: student.id);
    } else {
      AppSession.end();
    }
    AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
      path.toDart,
      (_) => false,
      arguments: argument?.toDartInt,
    );
  }).toJS;
  inspect = (() {
    final texts = <Map<String, Object?>>[];
    final positions = <Map<String, Object?>>[];
    _scrolls.clear();
    void visit(Element element) {
      if (element.widget is Offstage && (element.widget as Offstage).offstage) {
        return;
      }
      final render = element.findRenderObject();
      Rect? bounds;
      if (render is RenderBox && render.attached && render.hasSize) {
        bounds = MatrixUtils.transformRect(
          render.getTransformTo(null),
          Offset.zero & render.size,
        );
      }
      final widget = element.widget;
      final text = widget is Text
          ? widget.data ?? widget.textSpan?.toPlainText()
          : widget is Tooltip
          ? widget.message
          : null;
      if (text != null &&
          bounds != null &&
          bounds.width > 0 &&
          bounds.height > 0) {
        texts.add({
          'text': text,
          'x': bounds.left,
          'y': bounds.top,
          'w': bounds.width,
          'h': bounds.height,
        });
      }
      if (widget.key is ValueKey &&
          bounds != null &&
          bounds.width > 0 &&
          bounds.height > 0) {
        texts.add({
          'text': '#${(widget.key as ValueKey).value}',
          'x': bounds.left,
          'y': bounds.top,
          'w': bounds.width,
          'h': bounds.height,
        });
      }
      if (element is StatefulElement && element.state is ScrollableState) {
        final state = element.state as ScrollableState;
        final position = state.position;
        if (position.hasContentDimensions &&
            axisDirectionToAxis(position.axisDirection) == Axis.vertical &&
            bounds != null) {
          positions.add({
            'id': _scrolls.length,
            'offset': position.pixels,
            'max': position.maxScrollExtent,
            'viewport': position.viewportDimension,
            'x': bounds.left,
            'y': bounds.top,
            'w': bounds.width,
            'h': bounds.height,
          });
          _scrolls.add(state);
        }
      }
      element.visitChildElements(visit);
    }

    WidgetsBinding.instance.rootElement!.visitChildElements(visit);
    return {'texts': texts, 'scrolls': positions, 'errors': _errors}.jsify();
  }).toJS;
  scroll = ((JSNumber index, JSNumber offset) {
    final state = _scrolls[index.toDartInt];
    state.position.jumpTo(
      offset.toDartDouble.clamp(0, state.position.maxScrollExtent),
    );
  }).toJS;
  runApp(const BacaTepatApp());
}
