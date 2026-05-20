import 'package:flutter/material.dart';
import 'models.dart';

class AnimatedAchievementsRow extends StatefulWidget {
  final List<Achievement> achievements;
  const AnimatedAchievementsRow({super.key, required this.achievements});

  @override
  State<AnimatedAchievementsRow> createState() =>
      _AnimatedAchievementsRowState();
}

class _AnimatedAchievementsRowState extends State<AnimatedAchievementsRow>
    with TickerProviderStateMixin {
  List<AnimationController> _controllers = <AnimationController>[];
  List<Animation<double>> _scaleAnimations = <Animation<double>>[];
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    _rebuildAnimations();
  }

  @override
  void didUpdateWidget(covariant AnimatedAchievementsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_mesmaListaDeAchievements(oldWidget.achievements, widget.achievements)) {
      _rebuildAnimations();
    }
  }

  void _rebuildAnimations() {
    for (final controller in _controllers) {
      controller.dispose();
    }

    _controllers = List.generate(
      widget.achievements.length,
      (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 350),
      ),
    );
    _scaleAnimations = _controllers
        .map(
          (c) => Tween<double>(
            begin: 1.0,
            end: 1.18,
          ).animate(CurvedAnimation(parent: c, curve: Curves.elasticOut)),
        )
        .toList();
  }

  bool _mesmaListaDeAchievements(
    List<Achievement> anterior,
    List<Achievement> atual,
  ) {
    if (anterior.length != atual.length) return false;
    for (var i = 0; i < anterior.length; i++) {
      if (anterior[i].id != atual[i].id) return false;
    }
    return true;
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    _removeOverlay();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _showMessage(BuildContext context, int index) {
    _removeOverlay();
    final achievement = widget.achievements[index];
    final overlay = Overlay.maybeOf(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    if (overlay == null || renderBox == null) return;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            // Camada transparente para capturar qualquer clique
            Positioned.fill(
              child: GestureDetector(
                onTap: _removeOverlay,
                behavior: HitTestBehavior.translucent,
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              left: offset.dx + size.width / 2 - 90,
              top: offset.dy - 60,
              width: 180,
              child: _AnimatedMessage(
                title: achievement.title,
                description: achievement.description,
                icon: achievement.icon,
                onClose: _removeOverlay,
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: List.generate(widget.achievements.length, (i) {
        return GestureDetector(
          onTap: () {
            _controllers[i].forward(from: 0);
            _showMessage(context, i);
          },
          child: ScaleTransition(
            scale: _scaleAnimations[i],
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.amber.shade50,
                border: Border.all(color: Colors.amber.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withOpacity(0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(8),
              child: Text(
                widget.achievements[i].icon,
                style: const TextStyle(fontSize: 32),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _AnimatedMessage extends StatefulWidget {
  final String title;
  final String description;
  final String icon;
  final VoidCallback onClose;
  const _AnimatedMessage({
    required this.title,
    required this.description,
    required this.icon,
    required this.onClose,
  });

  @override
  State<_AnimatedMessage> createState() => _AnimatedMessageState();
}

class _AnimatedMessageState extends State<_AnimatedMessage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnim;
  late Animation<double> _fadeAnim;

  String _tituloLimpo() {
    return widget.title
        .replaceFirst(RegExp(r'^[^A-Za-zÀ-ÿ0-9]+\s*'), '')
        .trim();
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _offsetAnim = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _offsetAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Material(
          elevation: 12,
          borderRadius: BorderRadius.circular(18),
          color: Colors.amber.shade50,
          child: Container(
            width: 240,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 10),
                      child: Text(
                        widget.icon,
                        style: const TextStyle(fontSize: 56),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Text(
                      _tituloLimpo(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Color(0xFFB85C00),
                        letterSpacing: 0.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.description,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF6D4C00),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: widget.onClose,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
