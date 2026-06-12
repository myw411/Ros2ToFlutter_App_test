// 이 파일의 역할: 지도 터치 또는 위치 수정 시 장소 정보를 입력하는 모달입니다.

import 'package:flutter/material.dart';

import '../models/place_marker.dart';

class PlaceEditDialog extends StatefulWidget {
  const PlaceEditDialog({
    super.key,
    required this.initialPlace,
    this.saveLabel = '장소 임시 저장',
  });

  final PlaceMarker initialPlace;
  final String saveLabel;

  @override
  State<PlaceEditDialog> createState() => _PlaceEditDialogState();
}

class _PlaceEditDialogState extends State<PlaceEditDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _xController;
  late final TextEditingController _yController;
  late final TextEditingController _zController;
  late final TextEditingController _yawController;
  late final TextEditingController _memoController;
  late String _category;

  @override
  void initState() {
    super.initState();
    final place = widget.initialPlace;
    _nameController = TextEditingController(text: place.name);
    _xController = TextEditingController(text: place.x.toStringAsFixed(2));
    _yController = TextEditingController(text: place.y.toStringAsFixed(2));
    _zController = TextEditingController(text: place.z.toStringAsFixed(2));
    _yawController = TextEditingController(
      text: place.yawDeg.toStringAsFixed(1),
    );
    _memoController = TextEditingController(text: place.memo);
    _category = place.category;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _xController.dispose();
    _yController.dispose();
    _zController.dispose();
    _yawController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('장소 등록'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameController,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.none,
                enableSuggestions: true,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: '장소명',
                  hintText: '예: 화장실, 방1, 대기 위치',
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: '카테고리'),
                items: placeCategories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category.key,
                        child: Text(category.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _category = value ?? _category),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _NumberField(controller: _xController, label: 'X 좌표'),
                  _NumberField(controller: _yController, label: 'Y 좌표'),
                  _NumberField(controller: _zController, label: 'Z 좌표'),
                  _NumberField(controller: _yawController, label: 'Yaw 방향'),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'pixelX: ${widget.initialPlace.pixelX.toStringAsFixed(2)} / pixelY: ${widget.initialPlace.pixelY.toStringAsFixed(2)}',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _memoController,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: '설명 메모'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(onPressed: _save, child: Text(widget.saveLabel)),
      ],
    );
  }

  /// 입력값을 PlaceMarker로 다시 묶어 호출자에게 반환합니다.
  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();
    final place = widget.initialPlace.copyWith(
      name: _nameController.text.trim().isEmpty
          ? '새 장소'
          : _nameController.text.trim(),
      category: _category,
      x: double.tryParse(_xController.text) ?? widget.initialPlace.x,
      y: double.tryParse(_yController.text) ?? widget.initialPlace.y,
      z: double.tryParse(_zController.text) ?? widget.initialPlace.z,
      yawDeg:
          double.tryParse(_yawController.text) ?? widget.initialPlace.yawDeg,
      memo: _memoController.text.trim(),
      updatedAt: DateTime.now(),
    );
    Navigator.of(context).pop(place);
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
