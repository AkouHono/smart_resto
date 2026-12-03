import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../utils/format.dart';

/// Looping motion-design scene that explains the app in about 11 seconds:
/// the client chooses dishes → orders from the table → the kitchen prepares →
/// a WhatsApp message says the order is ready.
class OrderStory extends StatefulWidget {
  const OrderStory({super.key});

  @override
  State<OrderStory> createState() => _OrderStoryState();
}

class _OrderStoryState extends State<OrderStory> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 11),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loopsAllowed(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0.88; // still image with every element visible
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Démonstration : le client choisit ses plats, commande depuis sa table, '
          'la cuisine prépare et il est prévenu par WhatsApp.',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: _Scene.width / _Scene.height,
        child: FittedBox(
          child: SizedBox(
            width: _Scene.width,
            height: _Scene.height,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, _) => _Scene(t: _controller.value),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Timeline (fractions of the loop) ----------

const _dishes = [
  (Icons.set_meal_rounded, 'Attiéké', 2500),
  (Icons.lunch_dining_rounded, 'Alloco', 1000),
  (Icons.local_drink_rounded, 'Bissap', 1000),
];
const _addTimes = [0.06, 0.14, 0.22]; // tap on each dish
const _orderTap = 0.32;
const _ticketStart = 0.37;
const _ticketEnd = 0.50;
const _cooking = 0.56;
const _ready = 0.76;
const _notify = 0.79;

const _steps = [
  'Le client choisit ses plats depuis sa table',
  'Il commande en un geste, sans attendre',
  'La cuisine reçoit la commande et la prépare',
  'Il est prévenu sur WhatsApp dès que c\'est prêt',
];

/// 0 → 1 between start and end.
double _seg(double t, double start, double end, [Curve curve = Curves.easeInOut]) =>
    curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));

/// Short 0 → 1 → 0 pulse starting at `start`.
double _bump(double t, double start, [double length = 0.04]) {
  if (t < start || t > start + length) return 0;
  return math.sin(math.pi * (t - start) / length);
}

const _ink = AppColors.cocoa;
const _muted = Color(0xFF8A7A72);

class _Scene extends StatelessWidget {
  const _Scene({required this.t});

  static const width = 440.0;
  static const height = 410.0;

  final double t;

  int get _step => t < 0.30
      ? 0
      : t < _ticketEnd
      ? 1
      : t < _notify
      ? 2
      : 3;

  @override
  Widget build(BuildContext context) {
    final fade = t < 0.03
        ? t / 0.03
        : t > 0.95
        ? (1 - (t - 0.95) / 0.04).clamp(0.0, 1.0)
        : 1.0;
    final added = [for (final a in _addTimes) t >= a + 0.03];
    var total = 0;
    var count = 0;
    for (var i = 0; i < _dishes.length; i++) {
      if (added[i]) {
        total += _dishes[i].$3;
        count++;
      }
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Opacity(
          opacity: fade,
          child: SizedBox(
            width: width,
            height: 340,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  width: 218,
                  height: 340,
                  child: _Phone(t: t, added: added, count: count, total: total),
                ),
                Positioned(left: 240, top: 12, width: 200, child: _Kitchen(t: t)),
                Positioned(left: 232, top: 200, width: 208, child: _WhatsApp(t: t)),
                _Ticket(t: t),
              ],
            ),
          ),
        ),
        Positioned(left: 0, right: 0, top: 356, child: _Caption(step: _step)),
      ],
    );
  }
}

class _Phone extends StatelessWidget {
  const _Phone({required this.t, required this.added, required this.count, required this.total});

  final double t;
  final List<bool> added;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final badgeBump = _addTimes.map((a) => _bump(t, a + 0.03, 0.05)).reduce(math.max);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF1E1410), width: 6),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 30, offset: Offset(0, 16))],
      ),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 22,
            child: Row(
              children: [
                const Icon(Icons.restaurant_menu, size: 16, color: AppColors.brand),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Menu · Table 4',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: _ink),
                  ),
                ),
                Transform.scale(
                  scale: 1 + 0.35 * badgeBump,
                  child: Badge(
                    isLabelVisible: count > 0,
                    label: Text('$count'),
                    backgroundColor: AppColors.brand,
                    child: const Icon(Icons.shopping_bag_outlined, size: 21, color: _ink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _dishes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _DishRow(t: t, index: i, added: added[i]),
            ),
          const Spacer(),
          _OrderButton(t: t, count: count, total: total),
        ],
      ),
    );
  }
}

class _DishRow extends StatelessWidget {
  const _DishRow({required this.t, required this.index, required this.added});

  final double t;
  final int index;
  final bool added;

  @override
  Widget build(BuildContext context) {
    final (icon, name, price) = _dishes[index];
    final tap = _addTimes[index];
    final highlight = _seg(t, tap, tap + 0.03);
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Color.lerp(const Color(0xFFFFF4EA), const Color(0xFFFFE2CF), highlight),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Color.lerp(Colors.transparent, AppColors.brand, highlight)!,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.brand, AppColors.gold]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: _ink),
                ),
                Text(
                  formatPrice(price),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.brandDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // "+1" flies from the button to the bag icon in the header
          _AddButton(t: t, tapAt: tap, done: added, flyTo: Offset(11, -(52.0 + 66 * index))),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.t, required this.tapAt, required this.done, required this.flyTo});

  final double t;
  final double tapAt;
  final bool done;
  final Offset flyTo;

  @override
  Widget build(BuildContext context) {
    final press = _bump(t, tapAt, 0.03);
    final ripple = _seg(t, tapAt, tapAt + 0.05, Curves.linear);
    final fly = _seg(t, tapAt + 0.01, tapAt + 0.07, Curves.easeOutCubic);
    return SizedBox(
      width: 28,
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (ripple > 0 && ripple < 1)
            Container(
              width: 28 + 36 * ripple,
              height: 28 + 36 * ripple,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.brand.withValues(alpha: 0.35 * (1 - ripple)),
              ),
            ),
          Transform.scale(
            scale: 1 - 0.25 * press,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppColors.leaf : AppColors.brand,
              ),
              child: Icon(
                done ? Icons.check_rounded : Icons.add_rounded,
                color: Colors.white,
                size: 17,
              ),
            ),
          ),
          if (fly > 0 && fly < 1)
            Transform.translate(
              offset: flyTo * fly,
              child: Opacity(
                opacity: 1 - fly * 0.5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: const Text(
                    '+1',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderButton extends StatelessWidget {
  const _OrderButton({required this.t, required this.count, required this.total});

  final double t;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final sent = t >= _orderTap + 0.03;
    final press = _bump(t, _orderTap, 0.04);
    final color = sent
        ? AppColors.leaf
        : count > 0
        ? AppColors.brand
        : const Color(0xFFBDB3AD);
    final label = sent
        ? 'Commande envoyée'
        : count == 0
        ? 'Choisissez vos plats'
        : 'Commander · $count plat${count > 1 ? 's' : ''}';
    return Transform.scale(
      scale: 1 - 0.07 * press,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              sent ? Icons.check_circle_rounded : Icons.send_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The order "ticket" flying from the phone to the kitchen.
class _Ticket extends StatelessWidget {
  const _Ticket({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    if (t < _ticketStart || t > _ticketEnd) return const SizedBox.shrink();
    final s = _seg(t, _ticketStart, _ticketEnd, Curves.easeInOutCubic);
    const p0 = Offset(109, 305);
    const control = Offset(190, 20);
    const p1 = Offset(340, 70);
    final p = p0 * ((1 - s) * (1 - s)) + control * (2 * (1 - s) * s) + p1 * (s * s);
    return Positioned(
      left: p.dx - 22,
      top: p.dy - 22,
      child: Transform.rotate(
        angle: 0.6 * math.sin(math.pi * s),
        child: Transform.scale(
          scale: 1.1 - 0.4 * s,
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 14, offset: Offset(0, 6))],
            ),
            child: const Icon(Icons.receipt_long_rounded, color: AppColors.brand, size: 22),
          ),
        ),
      ),
    );
  }
}

class _Kitchen extends StatelessWidget {
  const _Kitchen({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final hasOrder = t >= _ticketEnd;
    final arrive = _bump(t, _ticketEnd, 0.05);
    final progress = _seg(t, _cooking, _ready, Curves.linear);
    final (label, color) = t < _cooking
        ? ('Nouvelle', AppColors.gold)
        : t < _ready
        ? ('En préparation', AppColors.brand)
        : ('Prête', AppColors.leaf);

    return Transform.scale(
      scale: 1 + 0.06 * arrive,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: hasOrder ? color : Colors.transparent, width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, 10)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: AppColors.cream, shape: BoxShape.circle),
                  child: const Icon(Icons.soup_kitchen_rounded, color: AppColors.brand, size: 18),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Cuisine',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: _ink),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 76),
              child: !hasOrder
                  ? const Align(
                      alignment: Alignment.topLeft,
                      child: Text(
                        'En attente de commandes…',
                        style: TextStyle(fontSize: 12, color: _muted),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Commande n°12 · Table 4',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Attiéké, Alloco, Bissap',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: _muted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${(progress * 100).round()} %',
                              style: const TextStyle(fontSize: 10.5, color: _muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(100),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            color: color,
                            backgroundColor: color.withValues(alpha: 0.15),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhatsApp extends StatelessWidget {
  const _WhatsApp({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final opacity = _seg(t, _notify, _notify + 0.02);
    if (opacity == 0) return const SizedBox.shrink();
    final scale = _seg(t, _notify, _notify + 0.09, Curves.elasticOut);
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.topLeft,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, 10)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: Color(0xFF25D366),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.chat_rounded, color: Colors.white, size: 14),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'WhatsApp',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: _ink),
                    ),
                  ),
                  const Text('maintenant', style: TextStyle(fontSize: 10.5, color: _muted)),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: const BoxDecoration(
                  color: Color(0xFFDCF8C6),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: const Text(
                  'Bonjour Awa ! Votre commande n°12 est prête. Bon appétit !',
                  style: TextStyle(fontSize: 12, color: _ink, height: 1.3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _steps.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == step ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == step ? AppColors.gold : Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          switchInCurve: const Interval(0.5, 1, curve: Curves.easeOut),
          switchOutCurve: const Interval(0.5, 1, curve: Curves.easeIn),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          child: Text(
            '${step + 1}. ${_steps[step]}',
            key: ValueKey(step),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
