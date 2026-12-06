/// @file searchable_dropdown.dart
/// قائمة منسدلة قابلة للبحث — تطبيق Terzy.
/// اختيار من قوائم طويلة عبر BottomSheet مع بحث فوري.
library;

import 'package:flutter/material.dart';
import '../core/theme.dart';

/// مكون مخصص (Widget) لإنشاء قائمة منسدلة قابلة للبحث (Searchable Dropdown)
/// نستخدم هذا المكون في الشاشات التي تحتوي على قوائم طويلة (مثل قائمة الزبائن)
/// لكي يتمكن المستخدم من البحث بكتابة جزء من الاسم بدلاً من التمرير في القائمة.
class SearchableDropdown extends StatelessWidget {
  final List<SearchOption> options; // قائمة الخيارات المتاحة
  final SearchOption? selected; // الخيار المحدد حالياً
  final String label; // عنوان الحقل (مثلاً: "اختر زبون")
  final IconData prefixIcon; // الأيقونة التي تظهر بجانب الحقل
  final ValueChanged<SearchOption?> onChanged; // الدالة التي تُستدعى عند تغيير الاختيار
  final bool enabled; // هل الحقل مفعل أم معطل؟
  final String emptyText; // النص الذي يظهر إذا كانت القائمة فارغة

  const SearchableDropdown({
    super.key,
    required this.options,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.prefixIcon = Icons.search,
    this.enabled = true,
    this.emptyText = 'لا توجد خيارات',
  });

  @override
  Widget build(BuildContext context) {
    // نستخدم FormField للتعامل مع حالة النموذج (Validation & State)
    // عند بناء الواجهة، نعرض حقل نصي مزخرف (InputDecorator) يبدو كحقل إدخال عادي
    return FormField<SearchOption?>(
      initialValue: selected,
      validator: (_) => null,
      builder: (field) {
        return InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(prefixIcon),
            suffixIcon: Icon(Icons.arrow_drop_down),
          ),
          child: InkWell(
            onTap: enabled ? () => _openPicker(context, field) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                selected?.label ?? 'اختر...',
                style: TextStyle(
                  color: selected == null ? AppTheme.textSecondaryColor : AppTheme.textPrimaryColor,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openPicker(BuildContext context, FormFieldState<SearchOption?> field) async {
    final result = await showModalBottomSheet<SearchOption>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SearchablePicker(
        options: options,
        selected: selected,
        label: label,
        emptyText: emptyText,
      ),
    );
    if (result != null) {
      field.didChange(result);
      onChanged(result);
    }
  }
}

/// خيار واحد في القائمة المنسدلة (قيمة + تسمية).
class SearchOption {
  final Object? value;
  final String label;
  final IconData? icon;
  final Color? color;

  SearchOption({this.value, required this.label, this.icon, this.color});
}

class _SearchablePicker extends StatefulWidget {
  final List<SearchOption> options;
  final SearchOption? selected;
  final String label;
  final String emptyText;

  const _SearchablePicker({
    required this.options,
    required this.selected,
    required this.label,
    required this.emptyText,
  });

  @override
  State<_SearchablePicker> createState() => _SearchablePickerState();
}

class _SearchablePickerState extends State<_SearchablePicker> {
  final _searchController = TextEditingController();
  List<SearchOption> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.options;
    _searchController.addListener(_filter);
  }

  void _filter() {
    final q = _searchController.text.trim().toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? widget.options
          : widget.options
              .where((o) => o.label.toLowerCase().contains(q))
              .toList();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_filter);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.7;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'بحث...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => _searchController.clear(),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Text(
                        widget.emptyText,
                        style: const TextStyle(color: AppTheme.textSecondaryColor),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filtered.length,
                      itemBuilder: (ctx, i) {
                        final option = _filtered[i];
                        final isSelected = widget.selected?.value == option.value;
                        return ListTile(
                          leading: option.icon != null
                              ? Icon(option.icon, color: option.color ?? AppTheme.primaryColor)
                              : null,
                          title: Text(option.label),
                          trailing: isSelected ? const Icon(Icons.check_circle, color: AppTheme.successColor) : null,
                          onTap: () => Navigator.pop(context, option),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
