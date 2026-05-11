# Agenda CLI

Aplicação de linha de comando para gerenciamento de contatos pessoais, escrita em Elixir.

## Requisitos

- Elixir >= 1.14
- Mix (incluso com Elixir)

## Como executar

```bash
mix run -e "AgendaCli.main([])"
```

## Comandos disponíveis

| Comando | Exemplo | Descrição |
|---|---|---|
| `add` | `add --name Ana Lima --company Acme --phone 85912345678 --email ana@acme.com` | Adiciona um novo contato |
| `edit <id>` | `edit 1713531600000 --phone 85999999999` | Edita campo(s) de um contato existente |
| `del <id>` | `del 1713531600000` | Remove um contato pelo ID |
| `show <id>` | `show 1713531600000` | Exibe todos os dados de um contato |
| `list` | `list` | Lista todos os contatos |
| `search` | `search --name ana` | Busca parcial e case-insensitive por nome, telefone ou e-mail |
| `exit` | `exit` | Encerra a aplicação |

### Exemplos de search

```
agenda> search --name ana
agenda> search --phone 85
agenda> search --email gmail
```

### Exemplo de edit (múltiplos campos)

```
agenda> edit 1713531600000 --name Ana Silva --company Nova Empresa
```

## Persistência

Os contatos são salvos automaticamente em `contacts.json` no diretório de execução. O arquivo é lido ao iniciar e atualizado a cada operação de escrita.

## Estrutura de módulos

| Módulo | Responsabilidade |
|---|---|
| `AgendaCli` | Ponto de entrada, loop recursivo e parse de comandos/flags |
| `AgendaCli.Contacts` | Funções puras de manipulação da lista (add, edit, del, search, find) |
| `AgendaCli.Store` | Leitura e escrita do `contacts.json` via Jason |
