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

## Version 0.2: optional optimization

Preview only (default; no changes):

    powershell.exe -NoProfile -File .\OpenMais-Otimizar.ps1

Close optional UI apps in the current session (Widgets, Start feed, Phone Link):

    powershell.exe -NoProfile -File .\OpenMais-Otimizar.ps1 -Mode Optimize -CloseOptionalApps

These optional processes are terminated, so do not use this mode if you are using those apps. Windows can restart them. No browser, AI agent, remote connection, antivirus or system service is terminated.

Use `powercfg /list` to find a power plan GUID. Add `-PowerPlanGuid GUID` to Optimize to activate an existing plan. To restore, use `-Mode RestorePower -PowerPlanGuid GUID`, with the original GUID saved from the report. Higher performance can increase power consumption and heat. No overclock or RAM purge is performed.

The local JSON report includes before/after memory and verified actions. A single memory sample is not proof of lasting improvement. The tool exits after completion; no background service is installed. GPU monitoring remains in the audit script. Do not upload private reports.
