import 'package:flutter/material.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class SearchBarWidget extends StatefulWidget {
  final TextEditingController? controller;
  final Function(String)? onSearch;
  final VoidCallback? onFilterTap;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  const SearchBarWidget({
    super.key,
    this.controller,
    this.onSearch,
    this.onFilterTap,
    this.focusNode,
    this.onChanged,
  });

  @override
  State<SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<SearchBarWidget> {
  late FocusNode _internalFocusNode;
  late TextEditingController _internalController;
  bool _isFocused = false;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode;
  TextEditingController get _controller => widget.controller ?? _internalController;

  @override
  void initState() {
    super.initState();
    _internalFocusNode = FocusNode();
    _internalController = TextEditingController();

    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _internalFocusNode.dispose();
    _internalController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _controller.clear();
    if (widget.onChanged != null) {
      widget.onChanged!('');
    }
    if (widget.onSearch != null) {
      widget.onSearch!('');
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDarkMode ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: _isFocused
              ? primaryColor
              : (isDarkMode ? Colors.grey[700]! : Colors.grey.withOpacity(0.2)),
          width: _isFocused ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(
            Icons.search,
            color: _isFocused
                ? primaryColor
                : (isDarkMode ? Colors.grey[400] : Colors.grey[600]),
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              onSubmitted: widget.onSearch,
              onChanged: widget.onChanged,
              style: TextStyle(
                fontFamily: 'DarkGrotesque',
                fontSize: 14,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
              decoration: const InputDecoration(
                hintText: 'Search movies by title...',
                hintStyle: TextStyle(
                  fontFamily: 'DarkGrotesque',
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
                focusedBorder: InputBorder.none,
                enabledBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              cursorColor: primaryColor,
            ),
          ),
          if (_controller.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                icon: Icon(
                  Icons.clear,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  size: 20,
                ),
                onPressed: _clearSearch,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                splashRadius: 20,
              ),
            ),
          if (widget.onFilterTap != null)
            Container(
              margin: const EdgeInsets.only(right: 4),
              child: IconButton(
                icon: Icon(
                  Icons.tune_rounded,
                  color: _isFocused
                      ? primaryColor
                      : (isDarkMode ? Colors.grey[400] : Colors.grey[600]),
                  size: 22,
                ),
                onPressed: widget.onFilterTap,
                tooltip: 'Filters',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}