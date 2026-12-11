# Open Mais Recursos

Ferramenta open source de diagnostico de recursos do Windows, sob demanda, sem dependencias externas ou API de IA.

## Versao 0.1
- RAM, processos e amostragem de CPU.
- Servicos, inicializacao e tarefas agendadas.
- GPU e memoria quando os contadores do Windows estiverem disponiveis.
- Relatorio JSON local; encerra automaticamente.
- Somente leitura: nao altera configuracoes ou encerra processos.

## Executar

    powershell.exe -NoProfile -File .\OpenMais-Recursos.ps1

Revise o codigo e respeite a politica local de execucao. Nao desative protecoes do sistema.
Nao publique os relatorios locais: podem conter nomes de processos e tarefas privadas.
Totais por processo podem incluir memoria compartilhada; atividade de CPU baixa nao comprova ociosidade.

## Roadmap
Otimizacao opcional e reversivel, perfis de energia, comparacao antes/depois e protecao de tarefas ativas. Ainda nao implementados.

Licenca MIT.
