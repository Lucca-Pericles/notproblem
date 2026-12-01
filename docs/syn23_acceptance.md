# SYN-23 — Registrar aprendizado e consultar histórico

## Fluxo entregue

1. Abra uma ocorrência com investigação e plano de ação concluídos.
2. No acompanhamento, selecione **Concluída**, informe o resultado observado,
   classifique o resultado e registre o aprendizado.
3. Salve a avaliação. Resultado, classificação, aprendizado e conclusão da
   ocorrência são persistidos na mesma transação.
4. Abra **Histórico** para filtrar por status e resultado.
5. Selecione um item para consultar o ciclo completo, da ocorrência ao
   aprendizado.

## Critérios verificados

| Critério | Evidência |
| --- | --- |
| Registra aprendizado ao avaliar uma ação | `ActionFollowUpPage` exige aprendizado para o estado concluído; `evaluate_action` salva avaliação e aprendizado atomicamente |
| Histórico exibe data, status e classificação | `HistoryPage` apresenta a data da ocorrência e badges de status e resultado |
| Abre o ciclo completo | `HistoryDetailPage` exibe ocorrência, 5 Porquês, plano, notas, avaliação e aprendizado |
| Filtra por status e resultado | `HistoryRepository.listMine` aplica os dois filtros na consulta ao Supabase |
| Usuário vê somente os próprios registros | RLS usa `auth.uid()` em todas as tabelas do ciclo e a leitura aberta de `learning_records` foi removida |

## Segurança

- `evaluate_action` é `security definer`, fixa `search_path`, valida
  `auth.uid()` e confere a propriedade de acompanhamento, plano, ocorrência e
  investigação.
- A avaliação é terminal: atualizações diretas não podem concluir um
  acompanhamento e aprendizados vinculados não podem ser alterados ou
  desvinculados.
- A interface não envia `user_id`; o banco deriva o proprietário da sessão.
- Nenhuma credencial ou dado de autenticação é registrado em logs ou mensagens.

## Verificação automatizada

```powershell
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
```

Os testes cobrem a obrigatoriedade do aprendizado, a conclusão somente leitura,
listagem, filtros, navegação para o detalhe, erro, retry e estado vazio.

## Validação manual de isolamento

1. Aplicar `202611300002_register_learning_and_history.sql` após as migrações
   anteriores.
2. Com o usuário A, avaliar uma ação e registrar um aprendizado.
3. Confirmar que o item aparece no histórico do usuário A e abre o ciclo
   completo.
4. Entrar como usuário B e confirmar que o item do usuário A não aparece por
   listagem, filtro nem acesso direto ao identificador.
5. Confirmar que uma avaliação concluída não pode ser editada.
