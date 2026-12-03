# Evidências TDD — ações para todos os métodos

## Jornada

Como usuário, quero transformar uma análise concluída com Ishikawa, PDCA ou
Matriz de Priorização em um plano de ação, para completar o mesmo ciclo já
disponível nos 5 Porquês.

## Garantias cobertas

| Garantia | Teste | Tipo |
|---|---|---|
| Um método guiado concluído exibe o CTA para registrar o plano | `analysis_methods_flow_test.dart` — `valida, conclui PDCA e exibe o resumo final` | Widget |
| Uma aplicação genérica concluída libera o formulário de ação e preserva sua referência | `action_plan_test.dart` — `método novo concluído permite registrar plano de ação` | Widget/integração |
| O plano criado a partir de método genérico pode ser revisado antes da conclusão | Mesmo fluxo de `action_plan_test.dart` | Widget/integração |
| O comportamento legado dos 5 Porquês continua coberto | Casos existentes em `action_plan_test.dart` e `investigation_review_test.dart` | Regressão |

## Evidência de execução

Comando planejado:

```text
flutter test test/features/investigations/analysis_methods_flow_test.dart test/features/actions/action_plan_test.dart
```

O ambiente local não possui o executável `flutter` no `PATH`. Portanto, os
testes foram adicionados antes da implementação, mas a evidência RED/GREEN deve
ser confirmada pela pipeline Flutter do repositório antes da integração.

## Banco de dados

A migração `202612030001_support_actions_from_all_methods.sql` mantém os planos
existentes ligados aos 5 Porquês e adiciona uma origem alternativa, mutuamente
exclusiva, para `method_applications`. A política RLS e a função de conclusão
validam propriedade, ocorrência, status concluído e resumo final.
