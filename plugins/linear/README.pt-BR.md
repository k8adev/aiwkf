# linear

[![Sponsor](https://img.shields.io/badge/Sponsor-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/k8adev)

[English](README.md)

Skills para o ciclo de vida das issues do Linear, pensadas para um fluxo de desenvolvimento contínuo em que humanos e agentes trabalham em harmonia. Funcionam no Claude Code e no Codex.

## Skills

| Skill | Use quando |
|---|---|
| `issue-create` | Criar uma entrega com suas fatias, uma issue avulsa ou um Project, a partir de um plano ou de uma lista |
| `issue-update` | Mover o estado de uma issue sem fechá-la e escrever o comentário da trilha de desenvolvimento |
| `issue-close` | Finalizar uma issue verificada: done-gate, Done, promoção do parent, handoff para a próxima issue |
| `project-update` | Postar um Project update com health (on track, at risk, off track), depois de confirmar com você |

## Instalação

**Claude Code**

```
/plugin marketplace add k8adev/aiwkf
/plugin install linear@aiwkf
```

**Codex**

```
codex plugin marketplace add k8adev/aiwkf
codex plugin add linear@aiwkf
```

O plugin traz o servidor MCP do [Linear](https://mcp.linear.app/mcp). Autentique no primeiro uso.

Para o agente recorrer às skills sem você precisar chamá-las, cole esta instrução no seu CLAUDE.md ou AGENTS.md.

```
Ao trabalhar com tarefas no Linear, use as skills do plugin linear. Use issue-create para criar issues, issue-update para mudar o estado ou registrar o andamento, issue-close para finalizar uma issue e project-update para postar um update no Project.
```

## Padrões

Se a sua organização não definir nada, o plugin decide sozinho. Para escrever uma issue, ele procura primeiro um template do time no Linear e pergunta qual usar quando encontra mais de um. Se não houver nenhum, usa uma estrutura simples com contexto, escopo, critérios de aceite e notas para agentes.

O estado da issue só muda quando você avisa ou quando o próprio Linear registra algo, como um pull request vinculado pela integração. E tudo é escrito no idioma da conversa.

## Personalização

Coloque as regras da sua organização no CLAUDE.md, no AGENTS.md ou injete por um hook, no formato que preferir. Elas prevalecem sobre o plugin, e o plugin preenche as lacunas onde elas não dizem nada.

## Limites

As skills escrevem direto no Linear, sem pedir confirmação quando o que você quer está claro. A exceção é o que muda o texto que outras pessoas leem. Antes de alterar a descrição de uma issue, a skill mostra o trecho e pergunta, e um Project update só sai depois da sua confirmação.

Se você já tem um MCP do Linear conectado, o do plugin roda junto e o Linear aparece duas vezes. As skills usam sempre o do plugin.

No Codex, o plugin encontra as skills e o servidor sozinho. Se as ferramentas do Linear não aparecerem, adicione o servidor na configuração do Codex.
