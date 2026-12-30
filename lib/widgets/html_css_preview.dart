// ignore_for_file: deprecated_member_use

import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../domain/html_css_sandbox.dart';

class HtmlCssPreview extends StatefulWidget {
  const HtmlCssPreview({super.key, required this.html, required this.css});

  final String html;
  final String css;

  @override
  State<HtmlCssPreview> createState() => _HtmlCssPreviewState();
}

class _HtmlCssPreviewState extends State<HtmlCssPreview> {
  web.HTMLIFrameElement? _frame;
  String? _error;

  @override
  void didUpdateWidget(covariant HtmlCssPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html || oldWidget.css != widget.css) {
      _renderPreview();
    }
  }

  void _onElementCreated(Object element) {
    final frame = element as web.HTMLIFrameElement
      ..setAttribute('sandbox', 'allow-same-origin')
      ..setAttribute('title', 'Sandboxed HTML and CSS preview')
      ..setAttribute('referrerpolicy', 'no-referrer');
    _frame = frame;
    frame.addEventListener('load', ((web.Event _) => _renderPreview()).toJS);
    frame.srcdoc = sandboxedHtmlPreviewDocument.toJS;
  }

  void _renderPreview() {
    final document = _frame?.contentDocument;
    if (document == null) {
      return;
    }
    try {
      applyHtmlCssToDocument(document, html: widget.html, css: widget.css);
      if (_error != null && mounted) {
        setState(() {
          _error = null;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Preview unavailable: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Sandboxed preview'),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          width: double.infinity,
          child: HtmlElementView.fromTagName(
            tagName: 'iframe',
            onElementCreated: _onElementCreated,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}
