import 'package:flutter/material.dart';

class NotificationDepositTarget {
  const NotificationDepositTarget({
    required this.challengeId,
    required this.challengeName,
    required this.completedDeposits,
    required this.totalDeposits,
    required this.progressPercent,
    required this.suggestedAmountCentavos,
    required this.bankName,
    required this.bankAccentColor,
    required this.isShared,
  });

  final String challengeId;
  final String challengeName;
  final int completedDeposits;
  final int totalDeposits;
  final double progressPercent;
  final int? suggestedAmountCentavos;
  final String bankName;
  final Color bankAccentColor;
  final bool isShared;

  String get progressLabel =>
      '$completedDeposits/$totalDeposits depósitos';
}

class NotificationDepositGatewayPage extends StatelessWidget {
  const NotificationDepositGatewayPage({
    super.key,
    required this.targets,
    required this.onOpenTarget,
  });

  final List<NotificationDepositTarget> targets;
  final Future<void> Function(NotificationDepositTarget target) onOpenTarget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colorScheme.primary.withOpacity(0.16),
              colorScheme.surface,
              colorScheme.secondary.withOpacity(0.08),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: _CabecalhoGateway(total: targets.length),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: targets.isEmpty
                    ? SliverToBoxAdapter(
                        child: _EstadoVazio(
                          onFechar: () => Navigator.of(context).maybePop(),
                        ),
                      )
                    : SliverList.separated(
                        itemCount: targets.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final target = targets[index];
                          return _TargetCard(
                            target: target,
                            onTap: () async {
                              await onOpenTarget(target);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CabecalhoGateway extends StatelessWidget {
  const _CabecalhoGateway({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            colorScheme.primaryContainer,
            colorScheme.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.18),
            blurRadius: 28,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.notifications_active_outlined, color: Colors.white),
          const SizedBox(height: 12),
          Text(
            total > 1 ? 'Escolha onde depositar' : 'Abrindo seu depósito',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            total > 1
                ? 'Selecione o desafio certo e prossiga em poucos segundos.'
                : 'Você está a um toque da tela de depósito.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.92),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.target, required this.onTap});

  final NotificationDepositTarget target;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final percent = target.progressPercent.clamp(0, 1);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () async => onTap(),
      child: Ink(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: target.bankAccentColor.withOpacity(0.18),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.08),
              blurRadius: 18,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: target.bankAccentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          target.challengeName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Badge(
                              label: target.bankName.isEmpty
                                  ? 'Desafio ativo'
                                  : target.bankName,
                            ),
                            if (target.isShared) const _Badge(label: 'Compartilhado'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: percent.toDouble(),
                  minHeight: 10,
                  backgroundColor: target.bankAccentColor.withOpacity(0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    target.bankAccentColor,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                target.progressLabel,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                target.suggestedAmountCentavos == null
                    ? 'Toque para abrir a tela de depósito.'
                    : 'Sugestão rápida: R\$ ${(target.suggestedAmountCentavos! / 100).toStringAsFixed(2).replaceAll('.', ',')}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async => onTap(),
                  icon: const Icon(Icons.savings_outlined),
                  label: const Text('Fazer depósito agora'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withOpacity(0.4),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _EstadoVazio extends StatelessWidget {
  const _EstadoVazio({required this.onFechar});

  final VoidCallback onFechar;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_outline, size: 42),
          const SizedBox(height: 10),
          const Text(
            'Nenhum desafio ativo encontrado.',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Seus desafios podem estar concluídos ou ainda não sincronizados. O app vai voltar para a lista principal.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onFechar,
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}
