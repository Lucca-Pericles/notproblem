# Dashboard, testes e publicação

## Evidências dos critérios

| Critério | Evidência |
| --- | --- |
| Quatro indicadores reais | `DashboardSummary`, `SupabaseDashboardRepository` e `DashboardPage` |
| Somente dados do usuário autenticado | contagens exatas sem `user_id`, protegidas pelas políticas RLS de `occurrences` e `action_follow_ups` |
| Fluxos críticos testados | testes de autenticação/cadastro, registro, 5 Porquês, ação e avaliação de resultado |
| Computador e celular | testes do dashboard em larguras de desktop e telefone, além do `AppShell` responsivo |
| Execução e demonstração | instruções locais, de teste e de Vercel no README |

## Regras dos indicadores

- **Ocorrências:** quantidade de linhas visíveis em `occurrences`.
- **Ações pendentes:** acompanhamentos `not_started` ou `in_progress`.
- **Ações concluídas:** acompanhamentos `completed`.
- **Resultados registrados:** acompanhamentos cujo `outcome` não é nulo.
- Ações `cancelled` não são contadas como pendentes ou concluídas.

## Verificação de isolamento

1. Entre com o usuário A e registre uma ocorrência com acompanhamento de ação.
2. Confirme que os indicadores do usuário A foram atualizados.
3. Saia e entre com um usuário B sem registros.
4. Confirme que os quatro indicadores do usuário B permanecem zerados.
5. Confirme que o cliente não envia `user_id` nas consultas do dashboard.

As consultas retornam somente contagens exatas e aplicam filtros de `status` e
`outcome`, sem baixar as linhas. O Supabase aplica `auth.uid()` pelas políticas
RLS já versionadas, sem expor dados de outra conta.

## Roteiro de demonstração publicada

1. Abra a URL pública em uma janela de computador e em um celular.
2. Faça cadastro ou login e confirme o dashboard zerado para uma conta nova.
3. Registre uma ocorrência e conclua os 5 Porquês.
4. Crie e acompanhe a ação até registrar resultado e aprendizado.
5. Retorne ao dashboard e valide os quatro totais.
6. Abra o histórico e consulte o ciclo completo.
7. Saia da aplicação e confirme o retorno à tela de entrada.

Nenhuma senha, chave ou dado real de usuário deve ser incluído em capturas,
logs, commits ou documentação.
