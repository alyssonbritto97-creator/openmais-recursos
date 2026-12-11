# RecursoMax

Utilitário de diagnóstico e gerenciamento de recursos do Windows. Executado sob demanda, sem serviço residente ou dependências externas.

## Recursos
- RAM disponível e ocupada, consumo por processo e amostragem de CPU.
- Serviços, inicialização, tarefas agendadas, GPU e memória compartilhada.
- Encerramento opcional de aplicativos auxiliares selecionados.
- Seleção de perfis de energia existentes e restauração do perfil anterior.
- Relatórios JSON locais de diagnóstico e comparação antes/depois.

## Uso

Diagnóstico (somente leitura):

    powershell.exe -NoProfile -File .\RecursoMax.ps1

Prévia da otimização:

    powershell.exe -NoProfile -File .\RecursoMax.ps1 -Mode Plan

Encerrar widgets, notícias e Vincular ao Celular, se estiverem em execução:

    powershell.exe -NoProfile -File .\RecursoMax.ps1 -Mode Optimize -CloseOptionalApps

Use `powercfg /list` para consultar os perfis disponíveis. Acrescente `-PowerPlanGuid GUID` ao modo Optimize para selecionar um perfil existente. Para restaurar o perfil anterior, use `-Mode RestorePower -PowerPlanGuid GUID` com o GUID registrado no relatório.

## Limites

Processos opcionais podem voltar a iniciar pelo Windows. A ferramenta não encerra navegadores, agentes, serviços de segurança ou conexões remotas. Consumo baixo de CPU não comprova ociosidade. A soma da memória residente dos processos pode contar páginas compartilhadas mais de uma vez. Os contadores de GPU dependem do driver. O modo de alto desempenho pode elevar consumo e temperatura. Não há overclock nem limpeza forçada de memória.

Os relatórios são locais e podem conter nomes de processos e tarefas privados; revise antes de compartilhar. Os nomes dos scripts anteriores foram mantidos por compatibilidade.

Licença MIT.
