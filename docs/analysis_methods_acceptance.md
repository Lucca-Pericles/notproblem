# Aceite — métodos de análise

## Roteiro demonstrável

1. Entre com uma conta confirmada e registre uma ocorrência.
2. No detalhe, selecione **Escolher método de análise**.
3. Altere a situação e confirme que somente métodos ativos do catálogo podem
   aparecer como recomendados.
4. Abra Ishikawa, registre causas nas categorias e escolha uma causa já
   informada como prioritária. Salve o rascunho, reabra e conclua.
5. Abra PDCA, preencha Plan, Do, Check e Act e conclua.
6. Abra a Matriz, cadastre ao menos um critério com peso e duas alternativas
   com notas de zero a dez. Confirme o ranking ponderado no resumo.
7. Com uma conta cujo `app_metadata.role` seja `admin`, abra **Métodos de
   análise**, arquive um método e confirme que ele sai das novas escolhas.
8. Volte a uma ocorrência que já possua aplicação do método arquivado e
   confirme que o resumo anterior continua acessível.

## Evidências automatizadas

- `analysis_method_test.dart`: recomendação considera apenas registros ativos;
- `analysis_method_catalog_test.dart`: metadados e arquivamento;
- `ishikawa_analysis_test.dart`: categorias, priorização e resumo;
- `pdca_analysis_test.dart`: quatro etapas, validação e resumo;
- `prioritization_matrix_test.dart`: pesos, notas, ranking e resumo;
- `method_application_test.dart`: rascunho e exigência de resumo na conclusão;
- `app_user_test.dart`: papel administrativo seguro no modelo de autenticação.

As políticas RLS limitam aplicações ao proprietário. As funções de arquivar e
reativar validam o papel no JWT e não aceitam papel vindo do perfil público.
