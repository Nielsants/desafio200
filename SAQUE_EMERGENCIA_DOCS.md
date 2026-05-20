# Documentação: Saque de Emergência (Nova Lógica)

## Visão Geral

O sistema de "Saque de Emergência" foi reformulado para oferecer maior transparência e controle. Agora o sistema aplica três regras diferentes baseadas no valor total do arquivo ANTES do saque.

## Regras de Operação

### Regra 1: Total ANTES < R$ 20.100,00
**Ação**: Desmarcar automaticamente os índices necessários

**Objetivo**: Reduzir o número de depósitos para refletir o valor sacado

**Exemplo**:
```
Total ANTES: R$ 500,00 (depósitos: 1, 2, 3, ..., 50 marcados)
Saque: R$ 100,00
Total DEPOIS: R$ 400,00
Ação: Desmarcar depósitos que somam R$ 100,00
Resultado: Apenas depósitos que somam R$ 400,00 permanecem marcados
```

### Regra 2A: Total ANTES >= R$ 20.100,00 E Total DEPOIS >= R$ 20.100,00
**Ação**: NENHUM depósito é desmarcado. Apenas reduzir o excedente.

**Objetivo**: Manter todos os depósitos marcados se o usuário ainda mantiver saldo suficiente

**Exemplo**:
```
Total ANTES: R$ 25.000,00 (1-200 marcados + R$ 100,00 excedente = 20.100 + 4.900 + 100)
Saque: R$ 100,00
Total DEPOIS: R$ 24.900,00 (continua >= R$ 20.100,00)
Ação: NÃO desmarcar nenhum índice
       Apenas reduzir o excedente de R$ 100,00 para R$ 0,00
Resultado: Todos os 200 depósitos permanecem marcados
```

### Regra 2B: Total ANTES >= R$ 20.100,00 E Total DEPOIS < R$ 20.100,00
**Ação**: Desmarcar automaticamente os índices necessários

**Objetivo**: Reduzir o número de depósitos apenas se o saque fizer o total cair abaixo do limite

**Exemplo**:
```
Total ANTES: R$ 20.150,00 (1-200 marcados + R$ 50,00 excedente = 20.100 + 50)
Saque: R$ 200,00
Total DEPOIS: R$ 19.950,00 (cai para < R$ 20.100,00)
Ação: Desmarcar depósitos que somam R$ 200,00
       (ex: desmarcar os depósitos 200 e outros que faltarem)
Resultado: Depósitos restantes + excedente = R$ 19.950,00
```

## Limites e Constantes

- **Limite de Recarga**: R$ 20.100,00
- **Duração do Popup**: 3 segundos
- **Valor Mínimo de Saque**: R$ 1,00
- **Saque Máximo**: Saldo disponível total

## Exemplos de Mensagens

### Cenário 1: Sem Desmarcação (Regra 2A)
```
Você sacou R$ 100,00. Nenhum depósito foi desmarcado.
```

### Cenário 2: Com Desmarcação
```
Você sacou R$ 100,00. Foram desmarcados os depósitos: 1, 2, 3 (total: R$ 6,00)
```

### Cenário 3: Desmarcação Múltipla
```
Você sacou R$ 500,00. Foram desmarcados os depósitos: 200, 199, 198, 197 (total: R$ 794,00)
```

## Fluxo de Execução Técnico

```
1. Usuário abre "Saque de Emergência"
   ↓
2. Sistema valida valor (> 0 e <= saldo disponível)
   ↓
3. Sistema calcula:
   - Total ANTES do saque
   - Total DEPOIS do saque (estimado)
   ↓
4. Baseado nas regras, define quais índices desmarcar
   ↓
5. Estado é atualizado:
   - Índices são desmarcados
   - Excedente é reduzido
   - Total de depósitos recalculado
   ↓
6. Dados são salvos no Firestore
   ↓
7. Popup temporário exibe informações (3 segundos)
```

## Implementação Interna

### Classe ResultadoSaque
Encapsula o resultado de um saque com informações detalhadas:

```dart
class ResultadoSaque {
  final int valorSacadoReais;
  final List<int> indicesDesmarcados;
  final int totalDesmarcado;
  final bool mostrarExcedente;
  final String descricaoExcedente;
  
  String obterMensagem() { /* ... */ }
}
```

### Função calcularIndicesDesmarca()
Calcula quais índices precisam ser desmarcados para atingir um total específico:
- Usa algoritmo guloso (maior para menor)
- Retorna índices em ordem decrescente de valor
- Garante consistência entre depósitos marcados e valor total

### Função executarSaqueComNovaLogica()
Implementa as três regras de negócio:
- Verifica o total ANTES
- Calcula o total DEPOIS
- Aplica a regra apropriada
- Retorna um ResultadoSaque

## Garantias do Sistema

✓ Nunca haverá valores negativos
✓ Sempre mantém consistência entre índices e total
✓ O excedente só é reduzido se afetado pelo saque
✓ Se total < 20.100, comportamento é determinístico
✓ Se total >= 20.100, depósitos só são desmarcados se necessário

## Casos de Uso

### Caso 1: Usuário tem R$ 500 total
Qualquer saque desmarchará índices automaticamente.

### Caso 2: Usuário tem R$ 25.000 total
Saques pequenos (< 4.900) não desmarcam nada.
Saques grandes (> 4.900) desmarcam índices necessários.

### Caso 3: Usuário tem R$ 20.100 + excedente
Saques sempre desmarcam do excedente primeiro.
Se escassear o excedente, começa a desmarcar índices.

## Troubleshooting

**P: Por que meu saque desmarcou tantos índices?**
R: O sistema desmarca o mínimo necessário usando o algoritmo guloso, começando pelos maiores valores.

**P: Por que meu saque não desmarcou nenhum índice?**
R: Seu saldo total está acima de R$ 20.100,00 e permanecerá assim após o saque.

**P: E se eu sacar o valor exato que sobra?**
R: Se a soma der exata, alguns índices podem ser completamente desmarcados.
